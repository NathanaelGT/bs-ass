# Testing with the driver

Use these seams in the sandbox first (`docs/agents/sandbox.md`), where `q` calls
them and nothing needs announcing. The warnings below apply to the real desktop.

Per-panel seam reference. The general rules — screens, announce-first for
audible/destructive actions, reload discipline, snapshot/restore, the
input-injection fallback — live in `AGENTS.md`.

## Capture and geometry

- Capture with the driver, not full `grim`: `test panelRect <name>` /
  `test barRect` return screen-absolute geometry; `test shotPanel` /
  `test shotBar` write a tight crop to `/tmp/quickshell/test-shot-N.png` —
  poll `test shotPoll` until `done:true` (one `Process`, no blind sleep).
- Snapshot `audio-aliases.json` AND `audio-pins.json` before
  `commit`/`pinDevice`/`pinApp` tests; restore aliases by re-committing the
  original text and pins by toggling back. Snapshot default sink
  (`test currentDevice`) and volumes before audible/routing tests
  (`routeStream`, `defaultDevice`, `wpctl`); restore after.

## OSD

`test osdShow` shows the volume OSD on the focused screen; `test osdShowOn
<screen>` targets a screen explicitly (overriding a held pin) and reports
`focused`, `pin` and `target`; `test osdState <screen>` dumps that popup's
shown/exiting/slide/mask state plus the global pin and visibility. Assert on
`shown`/`windowVisible`/`pin`; brightness changes target the affected screen
(eDP-1 internal, the first DDC display external) per ADR-0025.

## Volume

`test deviceNames` → `test editorRect`,
`beginName`/`setDraft`/`dispatch`/`commit`/`cancelEdit`, reading back
`volumeState` (`dispatch` returns `idle`/`cancelled`/`passthrough`);
`toggleSection`/`toggleApp`/`pinDevice`/`defaultDevice` mirror the
chevron/button handlers (`pinApp` pins a whole app,
`routeStream <app> <index> <target|Default>` routes audibly — announce
first); mute has no seam — audible side effects. `test appRows <app>` dumps
row keys/labels/pins for deterministic assertions without screenshots.

## Wifi

`test wifiState` (pending/show/confirm/sections/networks, no cursor or focus
effects); `wifiBeginPass <name>`/`wifiSetPass`/`wifiPassEcho`/`wifiShowToggle`/
`wifiPassRect` drive the inline password without typing;
`wifiSectionToggle`/`wifiSectionSet` mirror the chevrons;
`wifiForgetAsk`/`wifiForgetCancel` stage and drop the confirm strip. Live
ammo: `wifiPassSubmit` attempts a real join, `wifiForgetConfirm` really
forgets (reconnect by hand afterwards) — announce first. Scan card:
`wifiScanOpen`/`wifiScanClose` are idempotent open/close,
`wifiScanState` reads {open, phase, status, frame, lastPayload, decoded,
target} — phase is scanning/connecting/unavailable/missing/error;
`wifiScanDecode <file>` decodes a fixture image through the tool's one-shot
mode (decode only — the readout lands in `wifiScanState.decoded`),
`wifiScanJoin` joins the last decoded payload (real join — failure paths
only for agents), `wifiScanPaste` mirrors the paste button (real join).
`tools/qrscan` needs `bun install` once; with the camera held elsewhere the
card reports "Camera unavailable" after ~4 s, without Bun "Decoder missing".

## Devices

`test devicesState` dumps every row (key, name, type, battery, driver actions
with active/busy, status, detail) plus `lowBattery`, `editing`, and
`dropActive`/`dropKey`/`dropZone` (drag highlight, the card under the drag,
and the link-target half under it);
`test devicesRefresh` re-runs every Driver's status read, as hovering the bar
Devices button and opening the panel do; the REDMI read is skipped while the
last known mode is under 5 s old (wait it out to force one).
`test devicesAction <key> <action>` runs a Driver action for real:
the REDMI modes (`off`/`anc`/`transparency`) are audible — announce first and
restore the mode read from `devicesState` afterwards; a phone's `ring` really
rings it — never without the user's go-ahead; the Sades `rate:<ms>` and
`stage:<i>` write the mouse's flash — restore the values from `devicesState`.
`test devicesEdit <key> stage:<i> <dpi>` sets one DPI stage value the same way
right-click editing does. Rename has no seam.
A phone's `detail` is its route (`LAN`, `Tailscale direct`, `Tailscale
relay`); its `send` action only opens the Explorer; its `files` action
mounts the phone (`services/phone-mount.sh`, also run per scan for every
reachable phone) and reveals `~/Phones/<name>/Internal` in the Explorer, or
sets the card status to "Mount failed".
`test headphonePark lock|screen` / `test headphoneRestore lock|screen` drive
`services/HeadphonePark.qml` without a real lock or DPMS (audible: announce
first); `test headphoneParkState` shows `trigger`, `parkedMode`, `parkStep`
and the driver `mode`. A received file is
announced by `services/PhoneShares.qml`, which watches KDE Connect's
`shareReceived` signal; fake one without the phone with `busctl --user emit
/modules/kdeconnect/devices/<id>/share org.kde.kdeconnect.device.share
shareReceived s "file://<percent-encoded path>"`, then `test bannerInvoke
action1` for Show in Explorer (`action0` Open launches the default app).
Drag and drop: a drag carrying URLs over the bar Devices button opens the
panel and outlines every card whose Driver has `drop` (phones); the card
under the drag is tinted; a drop there sends. A drag of only http(s) links
splits every phone card into the Driver's `linkTargets` halves (Open |
WhatsApp), and the half under the drop picks the target.
`test devicesDrop <key> <url> <imageName> <linkTarget>` runs the drop
without a drag (REAL send; `linkTarget` `whatsapp` opens WhatsApp's chat
picker on the phone with the link typed in, empty or `open` keeps the default):
a `file://` URL or path
is sent as a file, an `http(s)` URL with a non-empty `imageName` is
downloaded to `$XDG_RUNTIME_DIR/quickshell-phone-send/` (copies older than an
hour are pruned on the next image) and the file sent, any other URL is
shared as a link (opens on the phone). Real drags need `dotool` with a press
on a Zen element, a glide onto the button, a ~1.5 s hold, a glide onto the
card, then the release, all piped into ONE `dotool` process (each run's
exit releases the button, turning the press into a click) (evidence and
injector: `~/agent/quickshell/261216-1726-external-drop/`,
`~/agent/quickshell/261216-1820-image-drop/`); Zen will not drag a
`file://` link out of an `http://` page, so serve the file fixture as a
`file://` page. For an image drag, use an image inside a link: the drop's
URL list is then the link and only `-promise-url` is the image. For a
`blob:` image, load it with `URL.createObjectURL` in the fixture page; the
drop writes the drag's `image/png` bytes to the temp folder (the
`devicesDrop` seam cannot carry bytes, so this needs a real drag). The
drag-reveal of the auto-hidden bar only exists off eDP-1; to test it there,
temporarily set `autoHide: true` in `bar/Bar.qml`, drag to y=1, and revert.

## Battery process list

`test procRows` dumps the rows (kind/key/name/count); `test procFilter <text>`
sets the process filter through the real input path (idempotent, empty string
clears — read back with `procRows`); `test procMenu <row>` opens the
right-click context menu for a row, `test procMenuState` reads it back,
`test procMenuInvoke <index>` clicks an entry (dangerous ones arm first and
return `armed`, the second invoke executes — kills are real),
`test procMenuClose` drops it.
`test memPage <0|1>` sets the Memory card substat page (0 swap, 1 tmpfs;
idempotent, mirrors the card's right-click; reopening resets to 0).

## Media

`test allState` dumps the Pause set, what the All toggle would still pause
(`pausable`), the MPD state and every MPRIS player (dbusName, state, canPlay,
canPause, recorded), plus the master fade: `fading` (a master or music fade in
flight — the All toggle then does nothing), `volume` (master, 3 decimals),
`pauseVolume` / `pauseSink` (the Pause volume) and `headphoneMode` (the last
mode Pause all or Resume all asked for; a request only, since the sandbox has
no Redmi headphones — the switch itself needs the real desktop). `shell
mediaToggleAll` is the real action; with nothing to pause or resume it still
flips `headphoneMode` (Transparency first); `shortcut mediaToggleAll` fires it
through Hyprland, the path the media keys take. Pause all leaves the master
volume at zero, so end a manual run with a Resume all. Reload persistence and
restart recovery (`~/.local/state/quickshell/media.json`) have no smoke check
(a reload sometimes logs the ClockState warning and trips the error check):
pause something, `test reloadNow false` (or `sandbox restart`), re-arm, and
read `pauseSet`, `pauseVolume` and `volume` back. A hard reload (`reloadNow
true`) drops the Pause set but still gives the master volume back from
`media.json`.

## Music

`test musicState` dumps player+queue state; `test musicTab <0|1>` switches
tabs; `test musicCmd <toggle|play|pause|next|prev|...>` drives transport.
Folder tab (drill-down): `test folderState` (path, search, pending,
breadcrumb, meta, typed rows) is the deterministic read;
`test folderNavigate <path|pinned|favorites|back>` enters/leaves;
`test folderSearch <query>` runs the subtree search immediately (poll
`folderState` until `pending:false`); `test folderRowRect <index>` aims at a
row. None of these move the cursor or touch playback — row play and
double-click have no driver seam and are audible.

Explorer seams are in
[testing-explorer.md](testing-explorer.md).

## Dashboard

`test dashState` dumps players (identity/playing), the manual pick
(-1 = auto), and the shown target with its playing flag and ticking local
position; `test dashPick <index>` sets the manual pick (false when out of
bounds); reopening resets the pick. `test dashPlayerOpen` opens the MPRIS
player dropdown, `test dashMonth <±1>` steps the calendar month (returns the
new month; slides are not capturable — the calendar slides its day numbers
and week numbers vertically, the "wk" label and day names stay put). The
player dropdown selection and MPRIS transport/seek have no driver seam —
seeks change real state.

## Bar clock

`test clockAltTime <true|false>` sets the alt-time display directly — the
same flag the pill's right-click toggles (system zone with its own
abbreviation vs WITA: +1 hour, labelled `WITA`). Verify with `test shotBar`;
the flag is global across screens and resets on reload or restart.

## Tray

The sandbox registers three mock Tray items, left to right `Rich` (every row
kind), `Simple` (two plain entries) and `Empty` (no entries, no Title, no
ToolTip) — `docs/agents/sandbox.md`. `test trayItems` lists the non-passive
items as `{index, id, title, hasMenu}`; the Tray sorts items by Id, hence
the mock's rank prefixes (`1 Rich`). The Tray menu is a Well panel poured
from the opened item's section of the Tray; `test panelState tray` reports
its stem (`stemEnabled`, `stemX`) and `test panelRect tray` matches
`bluetooth`'s x and width. `test panelState <name>` also reports `prewarmed`
(the panel is prewarmed; present while closed too), `morphFrom`/`morphTo`
(the two panels whose swap opened this panel, empty when no swap) and
`morphing` (the panel is animating a morph in or owns one).
`test trayOpen <index> <screen>` opens an item's
menu on that screen through `Panels.openTray`, the path the bar's left-click
takes: the ipc requires both arguments; the same item on the same screen
closes the menu, and an unknown index or an item without a menu returns
false. `test trayActivate <index>` runs the bar's right-click path —
resolving the item's owning process tree, focusing its window when one
exists, else activating it — and returns true when the index exists.
`open_panel` cannot open the Tray. `test trayState <screen>` dumps the
open menu — `item` (the Title, empty for `Empty`), `title` (the header title:
Title, else ToolTip title, else Id), `placeholder` (the "No menu actions"
card is shown, only after the 300 ms empty grace following an open or an item
swap) and every rendered row's `depth`, `text`, `separator`, `enabled`,
`buttonType` (`checkbox`, `radio`, `none`), `checkState`, `hasIcon`,
`hasChildren`, `expanded`; rows load asynchronously, so wait before the first
read. `test trayExpand <row> <screen>` toggles a submenu row and reports
`expanded`; its children then follow at `depth + 1`. `test trayInvoke <row>
<screen>` clicks a row: `done`
for an entry (the menu closes and the mock logs `clicked`), `submenu`,
`disabled` for a separator or a disabled entry, `no-panel` when closed.
Expanding a submenu through `trayInvoke` takes the same path as
`trayExpand` and reveals its children with no shell error.
`test trayRowRect <row> <screen>` returns a row's screen-absolute
rect (`{}` for no such row) for `dotool`. None of these move the cursor or
take focus; `tray` prints what the mock got.

## Notifications

`test notifState` dumps dnd/idle/locked, tracked notifications (urgency,
sticky, ticking remaining ms, hoverPause) and store state (unread, lastSeen,
loaded history count, exhausted); `test bannerState` dumps the banner
(present, pending, screen, app/summary/body/urgency/actions, hasImage,
ticking banner remaining ms, suppressed) — the active screen's clock/bell
pill morph is driven by the same arrival. When eDP-1 is fullscreen the
banner targets another connected non-fullscreen screen (focused first),
waits for that screen's hidden bar to slide down (`pending:true` while it
does), and `bannerShot`/`bannerInvoke` follow that target screen. Senders drive the live
paths through an external D-Bus sender:
`env -u LD_LIBRARY_PATH notify-send -u critical …` (sticky, red border),
`-h string:sound-name:bell` (chime override), transient/resident via
`-h boolean:transient:true` / `-h boolean:resident:true`.
`quickshell ipc call shell setIdle <bool>` / `setLocked <bool>` drive the
countdown gate and the lock suppression — manual overrides of the shell-owned
idle detection (docs/adr/0010); nothing else writes `Notifs.locked`.
`test bannerShot` captures the morphed pill (poll `shotPoll`);
`test bannerDismiss` mirrors the banner right-click (dismiss early — real,
announces first), `bannerDismissAll` mirrors middle-click.
`test notifQuery <sql>` / `test notifRaw` run read-only sqlite against
`~/.local/state/quickshell/notifications.db` and poll the result — use for
retention, soft-delete and lastSeen assertions, never for writes (the mirror
would desync). `test notifScrollState [screen]` dumps the notification list's
scroll state (position, contentLength, heightMismatches, contentY,
contentHeight, viewportHeight, count, maxScroll, thumbY, thumbHeight,
dragIndex, topIndex, firstCardY, lastEnd) — read-only, the scroll-position
seam for thumb/wheel assertions. Assert on `position`/`contentLength`:
`contentY`/`contentHeight` are the ListView's own estimates. Card heights are
computed in `panels/notifications/NotificationCardMetrics.qml`; at rest `heightMismatches`
must be 0, anything else means the card layout changed without it.
`test notifScrollTo <position> <screen>` moves the list to a `position` in px
without the cursor, clamped to the list (0 is the top, 999999 the end; reaching
the end loads older history); false when the panel is closed. History row delete and
panel action buttons have no driver seam (clicks are real); the countdown
only advances while not idle, so idle pause is asserted via `remaining`
freezing in `notifState`/`bannerState`, not wall-clock.
`test notifStacks '{"entries":[{"app":"WhatsApp","summary":"Alice","body":"a1","ts":1700000000}]}'`
feeds synthetic entries (absolute numeric `ts` required; optional
`urgency`/`transient`/`active`/`sortId`) to `NotifStacks.stacksFor` and returns the
resulting stacks — thread key, count, day, newest `ts`, `sortId` and members with
their own day — so gap splits, chaining and midnight-crossing cards are asserted
without waiting an hour or writing the archive. Called with no fixture (or
`'{"screen":"eDP-1"}'`) it dumps the open panel's live stack model plus
`closingCount`/`frozen`. Quickshell IPC reads a bare `[...]` argument as an
argument list, so the array must sit inside the object.

## Lock

`test lockPreview <true|false>` opens/closes the eDP-1 preview (no arg
toggles); `test lockAttempt <password>` submits through the REAL PAM stack —
wrong passwords are safe and expected in tests, the correct password closes
the preview or unlocks for real; `test lockState` dumps
preview/locked/secure/attempts/error/capsLock/authenticating/passwordLength —
never the password itself; capture with `test shotPanel lock eDP-1`. Locking
engages IMMEDIATELY on the trigger (~90 ms after SUPER+L via
`~/.local/state/quickshell/lock-trigger`, FileView watch; the trigger
protocol in docs/adr/0008 guards against stale content). The real lock
(SUPER+L, power-menu rows) is user-tested manually.

Blackout (the power-menu row between Lock and Lock & Suspend) is also
user-tested manually: it really locks, switches every output off through
DPMS and swallows input until Alt+Enter. `test lockState` reports `dark` so a
state inspection can confirm it ended; waking goes through
`quickshell ipc call shell wakeScreen`, which also does a plain DPMS on when
not dark.

## Idle chain (docs/adr/0010)

`test idleState` dumps the loaded config
(loaded/configEnabled/idleSeconds/stages), detection (detected/manual/idle),
dim state (dimmed/preDim/brightness), chain state
(chainRunning/chainApplied/chainElapsed/chainArmed) and the media hold
(audioPlaying/mediaHold) — read-only, no cursor or focus effects.
`test idleArm <idleSec> <dimSec> <dpmsSec> <lockSec>`
(all four args required by the ipc; 0 keeps that loaded timeout) arms a
short-timeout IN-MEMORY config (idle.json is never written; pass 0 to keep a
loaded timeout, suspend has no override); `test idleDisarm` restores the
loaded config. Arm is NOT idempotent — a second arm while armed returns
`armed:false`, disarm first. Real effects when the elapsed time is reached:
Dim (every monitor to 0, ddcutil first, brightnessctl last), DPMS off
(global), Lock (the same engage as SUPER+L — the session is LOCKED for real,
reloads are refused and the password is needed) — announce first and snapshot
brightness (`dimmed`/`preDim`/`brightness` in `idleState`); any input reverts
applied stages (DPMS on, pre-dim brightness back). While Blackout is active,
input does not revert DPMS and the Suspend stage is skipped like Caffeine.
`test idleDimRoundTrip`
does a real dim to 0 with its own announce toast and auto-restores after 4 s
— read `dimmed`/`preDim` back through `idleState` while it runs. Suspend
never fires while armed (gated in the engine, not time-skipped), so a live
suspend test is user-run. Arming also bypasses the Media hold, so `idleArm`
still fires with media playing; verify the hold on the unarmed config
instead: play real audio with `test musicCmd play` and watch
`audioPlaying`/`mediaHold`/`chainRunning` — the hold arms after three
seconds of playback, and `chainRunning` drops to false with `chainElapsed`
reset. Reload caveats: after editing idle services prefer
`reloadNow true`; a soft reload while dimmed keeps `dimmed`/`preDim`. When
the session is idle, the next input restores; when it is active, the restore
comes about 6 s after the reload, even if input arrives sooner. A hard reload
(`reloadNow true`) or restart while dimmed, or any
reload while the Dim is still being applied, loses them (`dimmed:false` with
hardware still at 0) — restore manually (`brightnessctl set <n>%`,
`ddcutil setvcp 10 <n>`).
