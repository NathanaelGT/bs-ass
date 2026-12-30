import sys
import dbus
import dbus.mainloop.glib
import dbus.service
from gi.repository import GLib

MPRIS = "org.mpris.MediaPlayer2"
ROOT = "/org/mpris/MediaPlayer2"
PLAYER = f"{MPRIS}.Player"
PROPERTIES = "org.freedesktop.DBus.Properties"
MOCK = "org.sandbox.Mock"
MANAGER = "org.sandbox.MprisMock"
PATH = "/org/sandbox/mpris"
PLAYERS = {
    "mock1": "Mock Player",
    "mock2": "Second Player",
    "radio": "Mock Radio",
    "playerctld": "playerctld",
}
STATUSES = {"playing": "Playing", "paused": "Paused", "stopped": "Stopped"}
CONST = {
    "LoopStatus": "None", "Shuffle": False, "Rate": 1.0,
    "MinimumRate": 1.0, "MaximumRate": 1.0, "Volume": 1.0,
    "CanGoNext": False, "CanGoPrevious": False, "CanSeek": True,
    "CanControl": True, "CanQuit": False, "CanRaise": False,
    "HasTrackList": False,
    "SupportedUriSchemes": dbus.Array(["file"], signature="s"),
    "SupportedMimeTypes": dbus.Array([], signature="s"),
}

USAGE = """mpris status NAME
mpris set NAME playing | paused | stopped
mpris calls NAME
mpris quit NAME | start NAME"""

players = {}
manager = None


class Player(dbus.service.Object):
    def __init__(self, key):
        self.key = key
        self.identity = PLAYERS[key]
        self.name = f"{MPRIS}.{key}"
        self.status = "Stopped"
        self.can_play = True
        self.can_pause = key != "radio"
        self.calls = []
        self.link = dbus.SessionBus(private=True)
        super().__init__(self.link, ROOT)
        self.start()

    def value(self, key):
        if key == "PlaybackStatus":
            return self.status
        if key == "CanPlay":
            return dbus.Boolean(self.can_play)
        if key == "CanPause":
            return dbus.Boolean(self.can_pause)
        if key == "Identity":
            return self.identity
        if key == "DesktopEntry":
            return self.key
        if key == "Position":
            return dbus.Int64(30_000_000)
        if key == "Metadata":
            return dbus.Dictionary(
                {
                    "mpris:trackid": dbus.ObjectPath(f"{ROOT}/TrackList/1"),
                    "mpris:length": dbus.Int64(180_000_000),
                    "xesam:title": dbus.String(f"{self.identity} track"),
                },
                signature="sv",
            )
        return CONST[key]

    @dbus.service.signal(PROPERTIES, signature="sa{sv}as")
    def PropertiesChanged(self, interface, changed, invalidated):
        pass

    def changed(self, *keys):
        self.PropertiesChanged(
            PLAYER,
            dbus.Dictionary(
                {key: self.value(key) for key in keys}, signature="sv"
            ),
            dbus.Array([], signature="s"),
        )

    def set(self, status):
        if status != self.status:
            self.status = status
            self.changed("PlaybackStatus")

    def start(self):
        self.calls = []
        self.link.request_name(self.name)

    def quit(self):
        self.calls = []
        self.link.release_name(self.name)

    @dbus.service.method(PROPERTIES, in_signature="ss", out_signature="v")
    def Get(self, interface, key):
        return self.value(key)

    @dbus.service.method(PROPERTIES, in_signature="s", out_signature="a{sv}")
    def GetAll(self, interface):
        keys = PLAYER_PROPS if interface == PLAYER else ROOT_PROPS
        return dbus.Dictionary({key: self.value(key) for key in keys}, signature="sv")

    @dbus.service.method(PLAYER)
    def Play(self):
        self.calls.append("Play")
        if self.can_play:
            self.set("Playing")

    @dbus.service.method(PLAYER)
    def Pause(self):
        self.calls.append("Pause")
        if self.can_pause:
            self.set("Paused")

    @dbus.service.method(PLAYER)
    def PlayPause(self):
        self.calls.append("PlayPause")
        self.set("Paused" if self.status == "Playing" else "Playing")

    @dbus.service.method(PLAYER)
    def Stop(self):
        self.calls.append("Stop")
        self.set("Stopped")

    @dbus.service.method(PLAYER)
    def Next(self):
        self.calls.append("Next")

    @dbus.service.method(PLAYER)
    def Previous(self):
        self.calls.append("Previous")


ROOT_PROPS = (
    "CanQuit", "CanRaise", "HasTrackList", "Identity", "DesktopEntry",
    "SupportedUriSchemes", "SupportedMimeTypes",
)
PLAYER_PROPS = (
    "PlaybackStatus", "LoopStatus", "Rate", "Shuffle", "Metadata",
    "Volume", "Position", "MinimumRate", "MaximumRate", "CanGoNext",
    "CanGoPrevious", "CanPlay", "CanPause", "CanSeek", "CanControl",
)


class Manager(dbus.service.Object):
    @dbus.service.method(MOCK, in_signature="s", out_signature="s")
    def Status(self, key):
        return players[key].status

    @dbus.service.method(MOCK, in_signature="ss")
    def Set(self, key, status):
        players[key].calls = []
        players[key].set(STATUSES[status])

    @dbus.service.method(MOCK, in_signature="s", out_signature="as")
    def Calls(self, key):
        return dbus.Array(players[key].calls, signature="s")

    @dbus.service.method(MOCK, in_signature="s")
    def Quit(self, key):
        players[key].quit()

    @dbus.service.method(MOCK, in_signature="s")
    def Start(self, key):
        players[key].start()


def serve():
    global manager
    dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
    bus = dbus.SessionBus()
    for key in PLAYERS:
        players[key] = Player(key)
    Manager(bus, PATH)
    manager = dbus.service.BusName(MANAGER, bus)
    GLib.MainLoop().run()


def run(args):
    mock = dbus.Interface(dbus.SessionBus().get_object(MANAGER, PATH), MOCK)
    command, key = args[0], args[1] if len(args) > 1 else ""
    if command == "status":
        print(mock.Status(key).lower())
    elif command == "set":
        mock.Set(key, args[2])
    elif command == "calls":
        print("\n".join(mock.Calls(key)))
    elif command == "quit":
        mock.Quit(key)
    elif command == "start":
        mock.Start(key)
    else:
        sys.exit(USAGE)


if len(sys.argv) == 1:
    serve()
else:
    run(sys.argv[1:])
