# AGENTS.md

Hand-written Quickshell 0.3.2 config. NixOS, Hyprland, Catppuccin Mocha, `Theme.scale = 1.25`.

## Testing

- Test in the sandbox: `tools/sandbox/sandbox`, guide in `docs/agents/sandbox.md`. Use the real
  desktop only for what that guide lists under "What needs the real desktop", and for the mandatory
  final check of a finished change. Passing sandbox tests and `smoke` do not finish a change on
  their own: finish with the real-desktop check below so the live shell has actually loaded it.
- Nothing done inside the sandbox needs permission or a notification beforehand, including mouse,
  typing, sound, lock, device changes and the power menu. Never send the user a notification about
  sandbox testing. The ask and announce rules below are for the real desktop only.
- Run `tools/sandbox/sandbox smoke` before finishing any change to the shell.

## Testing on the real desktop

- The short final check is required before reporting a change done, and needs no permission:
  reload the live shell (the running config has watchers off, so unreloaded edits are still old
  code), re-arm the test driver, open the panel on eDP-1 through the test driver, and capture only
  the panel or bar through the test-driver IPC: `test shotPanel <name> eDP-1` or `test shotBar
  eDP-1`, poll `test shotPoll` until `done:true`, then read that tight crop. Never read a
  full-screen `grim`; it wastes tokens. Check `test reloadError`, and read the log where it is
  captured (the live shell's stdout/stderr is often `/dev/null`, so `test reloadError` is the
  reliable check). Close the panel and end test mode afterwards.
- Ask first, and wait for the answer, before anything that moves the cursor, types, makes sound,
  takes focus, or changes a device or connection. Then announce it with
  `quickshell ipc call notify send <body> normal` and wait 2 s before doing it.
- Test on **eDP-1** unless told otherwise, and do not move testing to another monitor unless the
  task needs it. The user works on HDMI-A-1, so eDP-1 testing does not disturb them; panel
  instances are per-screen. Rely on the tight driver capture; never assert a visual result
  from reading code.
- Prefer the test driver over injected input: after every reload
  `quickshell ipc call test setActive true`. `test openPanel <name>` (defaults to eDP-1) and
  `test panelState` / `test closePanel` cover any menu. Prefer idempotent setters over toggles so
  mid-test user activity cannot invert a step. The driver never moves the cursor or changes
  focus. Per-panel seam reference: `docs/agents/testing.md`.
- Real actions to treat carefully — announce first (`quickshell ipc call notify send <body>
  <urgency>`, urgency `low`/`normal`/`critical`, empty = `normal`) and snapshot/restore what they
  touch: `routeStream`, wifi join/forget, process kills, lock engages, idle Dim/DPMS/Lock.
  Power menu: NO testing here, NO driver seams — rows 2-4 are lock&suspend/reboot/shutdown and a
  completed hold executes for real; test it in the sandbox only. Never arm an idle lock timeout
  you cannot beat; while the session is locked, `shell reload` and `test reloadNow` are REFUSED,
  so never leave watch reloads enabled around a lock test.
- Fall back to input injection (`ydotool`, `wtype`, `dotool`; `/dev/uinput` is writable) only for
  interactions neither the sandbox nor the driver covers, and only after asking the user and
  notifying them 2 s beforehand
  (`notify send "about to move the cursor" normal` then sleep 2). The toast closes the focused
  panel (focus steal, 5 s lifetime), so wait it out and reopen the panel before interacting.
  Prefer `dotool` (`ydotoold` is broken here); `mousemove X Y` is RELATIVE (deltas), aim with
  `mouseto X Y` (0.0–1.0 fractions of the 3840x1080 layout) and verify with `hyprctl cursorpos`.
  Re-capture geometry immediately before aiming. Synthetic clicks do NOT grant Hyprland keyboard
  focus to `OnDemand` layer surfaces, so injected typing lands in the focused window, never in a
  panel `TextInput`. Confirm every result with a `grim` capture and state plainly what stayed
  unverified. `test beginWork`/`endWork` already toast session start/end, so a separate done
  notice is only needed for sessions that never armed test mode:
  `notify send "testing done — all yours" low`.
- Menus open on `Hypr.focusedScreenName`. Pin the monitor with
  `hyprctl dispatch 'hl.dsp.focus({ monitor = "eDP-1" })'` (this Hyprland uses Lua dispatchers;
  `movecursor` is a no-op) and confirm with `hyprctl monitors -j`; ordinary user activity silently
  redirects them mid-test. The test driver takes an explicit screen instead and needs no pinning.
- A config write emits 1–2 reloads, and a reload resets `Panels` (closing any open menu) and reloads
  singletons, disarms the test driver, and resets `Quickshell.watchFiles` to true. The config
  pins it back to false on startup, so live reload is globally off: edits never apply until an
  explicit reload, and hand-edits need `quickshell ipc call shell reload`. Edits made while a
  reload is still in flight can be swallowed by the watcher, so space rapid edits a few seconds
  apart and always finish a batch with an explicit `reloadNow` plus a behavior check — never
  assume the running code matches the files. Wait for the reload to settle before opening a menu,
  then re-arm with `setActive true` if testing. Work sessions use one toggle each way instead:
  `test beginWork` arms the driver and suppresses reload popups (toast confirms);
  work, linting touched files with the `qmllint` binary under
  `/nix/store/*qtdeclarative-6*/bin` before reloading (grep out the import warnings, only
  `error`/`Expected` lines matter); `test reloadNow false` to apply, then re-arm since every
  reload disarms; `test endWork` disarms and toasts. Read `test reloadError` after every reload
  instead of hunting the popup; `test workState` shows armed/watch flags when diagnosing
  a stuck session (stuck watch-off recovers with `endWork`). `reloadNow false` is a SOFT
  reload: it re-reads child files but NOT the root `shell.qml` — after editing shell.qml use
  `test reloadNow true` (hard), and probe liveness (e.g. a version key in an ipc reply) when
  behavior contradicts the files; after editing `services/*`, prefer `reloadNow true`.
- Toggle once: `quickshell ipc call shell close` then `volumePanel`. Two calls in a row cancel out.
- Cursor shape is invisible to the driver: move the pointer, then `grim -c` with a tight `-g`
  crop. A hover highlight proves delivery, never the cursor. To name a cursor thief, use the
  `QT_LOGGING_RULES` recipe in docs/adr/0014.

## Design decisions to keep

- Concave top corners come from `components/BarSurface.qml`; the bar and the attached menu cards
  share it (see also docs/adr/0016).
  `layer.enabled` clips a subtree to its own rect, so widen the item rather than relying
  on overflow.
- A `Shape` (CurveRenderer) renders nothing under an ancestor `clip: true` unless its own subtree is
  layered: put `layer.enabled: true` (+ `layer.samples: 4`) on the clipped item itself, as `visual`
  and `concaveLead` in `panels/base/PanelBase.qml` do.
- Shadow = one `components/PanelShadow.qml` (`QtQuick.Effects.MultiEffect`, hidden source, shadow
  behind) around the card on all sides, tuned by `Theme.shadowPad/shadowBlur/shadowOpacity/
  shadowVerticalOffset`. Same recipe for bar and menus; `layer.effect` clips, so use the
  hidden-source pattern.
- Bar and menus fill with `Theme.base`; inner cards use `Theme.surface`, chips and dropdowns
  `Theme.surfaceHigh`, separator lines `Theme.surfaceHigher`.
- Buttons: `BarButton` (capsule) and `IconButton`; hover `Theme.surfaceHigh`, active
  `Theme.primary`.
- Interaction convention: left-click opens, right-click performs the same action immediately,
  middle-click restarts the backing service, wheel steps 5 % on the bar and 1 % inside a menu.
  Exceptions: the power menu's destructive rows ignore right-click (Lock right-clicks instantly);
  the bar clock's right-click toggles the alt-time display instead of opening the dashboard; the
  Explorer's rows take no right/middle-click action (spec:61); the bar Devices button takes no
  right/middle-click action (no single quick action, no single backing service); the music
  Pill's middle-click is the All toggle (GLOSSARY.md), not a service restart; a Devices
  driver chip with an `editValue` right-clicks into an inline editor. Dragging files, links or
  images from another app onto the bar Devices button opens the panel; dropping on a phone card
  sends them.
- All menus are built on `panels/base/PanelBase.qml` — knobs and the MouseArea.onWheel constraint:
  docs/adr/0016. `pillWell: true` makes a menu a Well panel poured from the bar rect in
  `Panels.pillRects`, with the neck morphing between two Well panels. The Tray menu is one of
  them, in the morph set with every other status panel; only the window switcher is excluded
  (`Panels.morphExcluded`).
- `Behavior` animation properties (`duration`, `easing.type`) freeze after the Behavior's first
  trigger in this Quickshell build: `duration: root.merged ? 140 : 450` inside a Behavior runs
  with whichever branch the FIRST trigger evaluated, forever. Drive
  phase-dependent fades with explicit `NumberAnimation`/`SequentialAnimation` objects restarted
  from the state change (Banner's `splitAnim`/`lobeHideAnim`, Clock's `clockShowAnim`), and keep
  PauseAnimation holds out of Behaviors for the same reason.
- Cursor ownership (docs/adr/0014): Qt takes the cursor from the topmost item that has one, not
  from the item under the pointer, and a bare `MouseArea` has `Qt.ArrowCursor`. So nothing
  full-surface may sit above interactive content — in `panels/base/PanelBase.qml` the press catcher
  and the wheel catcher stay below `headerArea`/`scroller`. Buttons and clickable rows set
  `cursorShape: Qt.PointingHandCursor`; plain `Item` overlays (`overlayArea`, `keyCatcher`,
  `layer.effect`) claim nothing and are safe.
- Anything that must outlive a restart lives in `~/.local/state/quickshell/*.json`;
  `PersistentProperties` only survives reloads. Exception: notification history is
  `~/.local/state/quickshell/notifications.db`, SQLite driven through the `sqlite3` CLI
  (docs/adr/0004) — the one state file that is not JSON.
- A `GlobalShortcut` fires its handler by name — `shellIpc[modelData.name]()` — so every
  shortcut `name` must equal its `shell` IpcHandler function name. A mismatch throws
  `TypeError: undefined is not a function` on press and nothing happens. Injected `XF86*`
  keys never reach binds in the sandbox; check a shortcut there with `shortcut NAME`.
- The All toggle fades through the master volume and leaves it at zero while paused
  (GLOSSARY.md, Pause volume). Inside it music takes `Mpd.pauseNow()` / `playUnannounced()`,
  never its own stream fade, so it pauses the moment the master volume is zero. With
  nothing to pause or resume it still flips the headphone mode, Transparency then ANC.
- Arrivals display as the Banner pinned to eDP-1 (docs/adr/0005, docs/adr/0012); its state
  machine lives in `services/notifications/Notifs.qml`.
- PipeWire stream facts: `properties["pulse.corked"]` means paused, `object.serial` is the
  per-instance identity, `application.icon-name` carries a `-symbolic` suffix to strip, and the app
  icon resolves from the toplevel appId/`class` through `services/AppIcons.qml` (desktop
  entry icon).
- `PwNode.properties` is invalid unless the node is bound with `PwObjectTracker`.
- Reuse before rewriting: `BarSurface`, `Slider`, `EditablePercent`, `EditableLabel`, `MuteButton`,
  `VolumeIcon`, `SectionHeader`, `PlaceholderCard`, `Pins`, `Aliases`, `Audio`.
- Launcher providers (docs/adr/0015): one file in `providers/<name>/` + one registry line in
  `services/Providers.qml`; providers are stateless, the launcher owns the per-provider session.
- Music: Folders tab is a single drill-down browser (docs/adr/0001); Queue and Folders track cards
  share one design (docs/adr/0002) — the two delegates in `panels/music/MusicPanel.qml` mirror each
  other's metrics and must be kept in sync by hand.
- Notifications: `panels/notifications/NotificationCardMetrics.qml` computes card heights
  without rendering them and the scrollbar trusts it, so any layout change to the card delegate
  in `panels/notifications/NotificationsPanel.qml` must be mirrored there. Check with
  `heightMismatches` in `test notifScrollState` (must be 0 at rest).

## Style

- 2-space indent, no comments, `id: root`, functions before the markup.
- `panels/` screens, `components/` reusable items, `services/` singletons, `providers/` launcher
  providers, `theme/` tokens.
- Prefer `Column`/`Flickable` over `ListView`; the notification history list is the one exception.
  Quickshell 0.3.2 models are `ObjectModel` — read `.values`.
- Format as the last step of the task, after the behavior checks: `find . -name '*.qml' | sort >
  /tmp/opencode/qmlformat-files.txt` then the `qmlformat` binary under
  `/nix/store/*qtdeclarative-6*/bin`
  with `-F /tmp/opencode/qmlformat-files.txt` (in-place, whole tree, idempotent; the root
  `.qmlformat.ini` pins 2-space indent and essential semicolons). It lands after verification,
  so the formatted file is never the version that was behavior-checked and only goes live on the
  next reload.
- Always brace control-flow bodies (`if`/`else`/`for`/`while`), even when the body is a single
  statement; `else if` chains stay chained.
- Report every finding with severity and a `file:line` proof; ask before assuming; keep edits
  surgical; propose extra features instead of adding them; never commit.

## Agent skills

### Issue tracker

Local markdown: issues live as files under `.scratch/<feature>/`. See
`docs/agents/issue-tracker.md`.

### Triage labels

Defaults: the five canonical roles (`needs-triage`, `needs-info`, `ready-for-agent`,
`ready-for-human`, `wontfix`). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` + `docs/adr/` at repo root. See `docs/agents/domain.md`.
