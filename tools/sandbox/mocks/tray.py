import os
import struct
import zlib

import dbus
import dbus.mainloop.glib
import dbus.service
from gi.repository import GLib

SNI = "org.kde.StatusNotifierItem"
WATCHER = "org.kde.StatusNotifierWatcher"
DBUSMENU = "com.canonical.dbusmenu"
PROPERTIES = "org.freedesktop.DBus.Properties"
ITEM = "/StatusNotifierItem"
LOG = f"{os.environ['SANDBOX']}/tray.log"
EMPTY_PIXMAP = dbus.Array([], signature="(iiay)")
NO_CHILDREN = dbus.Array([], signature="v")


def disc(dx, dy):
    return dx * dx + dy * dy <= 100


def square(dx, dy):
    return abs(dx) <= 9 and abs(dy) <= 9


def ring(dx, dy):
    return 49 < dx * dx + dy * dy <= 100


def pixels(shape, color):
    argb = int(color[1:], 16) | 0xFF000000
    return [[argb if shape(x - 11.5, y - 11.5) else 0 for x in range(24)] for y in range(24)]


def png(rows):
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data))

    def rgba(pixel):
        return bytes((pixel >> 16 & 255, pixel >> 8 & 255, pixel & 255, pixel >> 24))

    scanlines = b"".join(b"\0" + b"".join(rgba(pixel) for pixel in row) for row in rows)
    header = struct.pack(">IIBBBBB", 24, 24, 8, 6, 0, 0, 0)
    return (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", header)
        + chunk(b"IDAT", zlib.compress(scanlines))
        + chunk(b"IEND", b"")
    )


def pixmap(rows):
    argb = b"".join(struct.pack(">I", pixel) for row in rows for pixel in row)
    return dbus.Array(
        [
            dbus.Struct(
                (
                    dbus.Int32(len(rows)),
                    dbus.Int32(len(rows)),
                    dbus.ByteArray(argb),
                )
            )
        ],
        signature="(iiay)",
    )


def typed(value):
    if isinstance(value, bool):
        return dbus.Boolean(value)
    if isinstance(value, int):
        return dbus.Int32(value)
    if isinstance(value, bytes):
        return dbus.ByteArray(value)
    return dbus.String(value)


def entry(label, **props):
    values = {"type": "standard", "label": label, "visible": True, "enabled": True}
    values.update({key.replace("_", "-"): value for key, value in props.items()})
    return dbus.Dictionary({key: typed(value) for key, value in values.items()}, signature="sv")


def separator():
    return entry("", type="separator")


def layout(spec, depth, variant=1):
    kids = (
        dbus.Array([layout(kid, depth - 1) for kid in spec[2]], signature="v")
        if depth
        else NO_CHILDREN
    )
    return dbus.Struct((dbus.UInt32(spec[0]), spec[1], kids), variant_level=variant)


def index(tree, entries):
    for spec in tree:
        entries[spec[0]] = spec
        index(spec[2], entries)
    return entries


RICH = [
    (1, entry("Preferences...", icon_data=png(pixels(disc, "#cba6f7"))), []),
    (2, separator(), []),
    (3, entry("Launch at login", toggle_type="checkmark", toggle_state=1), []),
    (4, entry("Sync automatically", toggle_type="checkmark", toggle_state=0), []),
    (5, entry("Mode: Fast", toggle_type="radio", toggle_state=1), []),
    (6, entry("Mode: Thorough", toggle_type="radio", toggle_state=0), []),
    (7, entry("Unavailable action", enabled=False), []),
    (8, entry("Open recent", children_display="submenu"), [
        (9, entry("notes.txt", icon_data=png(pixels(square, "#f9e2af"))), []),
        (10, separator(), []),
        (11, entry("More...", children_display="submenu"), [(12, entry("Deep child"), [])]),
    ]),
    (13, entry("Quit", icon_data=png(pixels(ring, "#f38ba8"))), []),
]
SIMPLE = [(1, entry("Show window"), []), (2, entry("Quit"), [])]
ITEMS = [
    ("Rich", "Rich Tray App", "Every row kind", "#a6e3a1", disc, RICH),
    ("Simple", "Simple Tray App", "Two plain entries", "#fab387", square, SIMPLE),
    ("Empty", "", "", "#89b4fa", ring, []),
]


class Item(dbus.service.Object):
    def __init__(self, rank, key, title, description, color, shape, menu):
        self.key = key
        self.name = f"org.sandbox.Tray{key}"
        self.props = {
            "Category": dbus.String("ApplicationStatus"),
            "Id": dbus.String(f"{rank} {key}"),
            "Title": dbus.String(title),
            "Status": dbus.String("Active"),
            "WindowId": dbus.Int32(0),
            "IconName": dbus.String(""),
            "IconPixmap": pixmap(pixels(shape, color)),
            "AttentionIconName": dbus.String(""),
            "AttentionIconPixmap": EMPTY_PIXMAP,
            "AttentionMovieName": dbus.String(""),
            "OverlayIconName": dbus.String(""),
            "OverlayIconPixmap": EMPTY_PIXMAP,
            "ToolTip": dbus.Struct(
                (
                    dbus.String(""),
                    EMPTY_PIXMAP,
                    dbus.String(title),
                    dbus.String(description),
                )
            ),
            "ItemIsMenu": dbus.Boolean(False),
            "Menu": dbus.ObjectPath(ITEM),
        }
        self.entries = index(menu, {0: (0, entry("", children_display="submenu"), menu)})
        self.link = dbus.SessionBus(private=True)
        super().__init__(self.link, ITEM)
        self.link.request_name(self.name)

    def log(self, *parts):
        with open(LOG, "a") as log:
            log.write(f"{self.key} " + " ".join(str(part) for part in parts) + "\n")

    @dbus.service.method(PROPERTIES, in_signature="ss", out_signature="v")
    def Get(self, interface, key):
        return self.props[key]

    @dbus.service.method(PROPERTIES, in_signature="s", out_signature="a{sv}")
    def GetAll(self, interface):
        return dbus.Dictionary(self.props, signature="sv")

    @dbus.service.method(DBUSMENU, in_signature="iias", out_signature="u(ia{sv}av)")
    def GetLayout(self, parent_id, depth, names):
        return dbus.UInt32(1), layout(self.entries[parent_id], depth, 0)

    @dbus.service.method(DBUSMENU, in_signature="isvu")
    def Event(self, item_id, event_id, data, timestamp):
        self.log(item_id, event_id, data)

    @dbus.service.method(DBUSMENU, in_signature="i", out_signature="b")
    def AboutToShow(self, item_id):
        return dbus.Boolean(False)

    @dbus.service.method(SNI, in_signature="ii")
    def Activate(self, x, y):
        self.log("activate", x, y)

    @dbus.service.method(SNI, in_signature="ii")
    def SecondaryActivate(self, x, y):
        self.log("secondary-activate", x, y)

    @dbus.service.method(SNI, in_signature="is")
    def Scroll(self, delta, orientation):
        self.log("scroll", delta, orientation)


dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
bus = dbus.SessionBus()
items = [Item(rank, *spec) for rank, spec in enumerate(ITEMS, 1)]


def register_all():
    watcher = dbus.Interface(
        bus.get_object(WATCHER, "/StatusNotifierWatcher", introspect=False),
        WATCHER,
    )
    for item in items:
        watcher.RegisterStatusNotifierItem(item.name)


def watcher_changed(name, old, new):
    if new:
        register_all()


bus.add_signal_receiver(watcher_changed, "NameOwnerChanged", "org.freedesktop.DBus", arg0=WATCHER)
if bus.name_has_owner(WATCHER):
    register_all()
GLib.MainLoop().run()
