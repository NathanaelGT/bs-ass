# Testing in the sandbox

`tools/sandbox/sandbox` runs this config in an invisible second desktop: real
Quickshell and Hyprland (with the user's own Hyprland config, minus autostart
and monitor setup), two virtual 1920x1080 monitors named `eDP-1` and
`HDMI-A-1`, and simulated devices. It cannot reach the user's session, network
or hardware, apart from the AMD GPU it draws with. Its home folder
holds sample files plus copies of the config folders listed in `home_paths`;
writes are thrown away. Other drives are not visible. Nothing done
inside it needs permission or a notification to the user, including the power
menu.

## Commands

```
tools/sandbox/sandbox start [-n NAME] [--ref REF | --tree DIR] [--show DIR] [--minutes N]
tools/sandbox/sandbox run [-n NAME] 'COMMANDS' | FILE
tools/sandbox/sandbox restart [-n NAME]
tools/sandbox/sandbox log [-n NAME]
tools/sandbox/sandbox stop [-n NAME | --all]
tools/sandbox/sandbox list
tools/sandbox/sandbox smoke [--ref REF | --tree DIR]
tools/sandbox/sandbox compare REF 'COMMANDS' | FILE
```

1. Start one, keep it for the whole task, and stop it at the end. It is ready
   in about 3 s, each `run` adds about 0.2 s, and it stops itself after 120
   minutes. One sandbox uses about 420 MB, so run at most three at once
   (`smoke` and `compare` use two each) and stop only the ones you started.
   With four or more, starts and clicks have failed at random; rerun with
   fewer before trusting such a failure.
2. It uses the working tree. After an edit, `restart` loads it (about 1 s).
   Simulated devices keep their state; `stop` and `start` reset them.
3. `smoke` checks every panel on both screens, the Tray menu, input, lock,
   popups, the power menu and shell errors in about 30 s. Run it before
   finishing any change. On failure it prints where it left the log and a
   screenshot of each failed check.
4. `compare` runs the same commands on `REF` and on the working tree, then
   compares the output, exit code and every screenshot. It prints where the
   results are; delete them afterwards. The clock can cause differences.
5. `start` refuses to run when its isolation check fails. Fix the cause; never
   skip `check.py`.
6. `--show DIR` makes one real folder visible, read-only, for example to test
   the Explorer on a large directory.

## Helpers inside `run`

`run` takes bash and returns when everything it started has closed its output,
so end background commands with `>/dev/null 2>&1 &`. Interrupting `run` does
not stop the commands inside; after a timeout, `stop` and `start` again. Screenshots land in
`/tmp/agent/quickshell/sandbox/<name>/box/out/`, which `stop` deletes.

| Helper | Use |
|---|---|
| `q FN ARGS` | test driver call, already armed (`docs/agents/testing.md`) |
| `shell FN ARGS` | `quickshell ipc call shell` |
| `open_panel NAME [SCREEN]`, `close_panel` | open or close a panel and wait for the animation |
| `shell power` | open the power menu on the focused monitor; `F2` to `F5` (blackout, suspend, reboot, shutdown) need a hold of 750 ms |
| `focus_screen SCREEN` | focus a monitor; closes an open panel |
| `shot NAME [SCREEN]` | save `NAME.png` |
| `mouse STEP...` | `move:X,Y` (3840x1080 layout), `click[:right]`, `down`, `up`, `scroll:N` (positive is down), `wait:MS`; a held button is released when the command ends |
| `keys TEXT`, `keys -k Escape`, `keys -P F5 -s 1200 -p F5` | type, press, hold |
| `device ...` | change a simulated device; without arguments it prints the list |
| `mpris ...` | drive a mock MPRIS player (`set`, `status`, `calls`, `quit`, `start`); an unknown command prints the usage, a bare `mpris` starts a second server and hangs |
| `tray` | every event the mock Tray items got so far, one per line: `<item> <id> opened\|closed\|clicked` from the menu, `<item> activate\|secondary-activate\|scroll` from the bar |
| `shortcut NAME` | fire `quickshell:NAME` through Hyprland, the path a bound global shortcut takes without the key itself |
| `monitor unplug`, `monitor plug` | remove or add `HDMI-A-1` |
| `actions` | what `systemctl` and `hyprshutdown` were asked to do |
| `until_true CMD` | wait up to 5 s for a command to succeed |
| `shell_errors` | print QML errors that are not in `known-errors`; no output means none |

```
tools/sandbox/sandbox start
tools/sandbox/sandbox run 'open_panel network; device wifi drop; sleep 1; q wifiState; shot wifi'
tools/sandbox/sandbox stop
```

## What is simulated

1. Wi-Fi: `HomeNet` (connected), `Cafe Guest` (open), `Neighbour`. Any
   password is accepted. `nmcli` works.
2. Bluetooth: `Test Headphones` (connected), `Test Keyboard`.
3. Battery at 62 %, a phone named `Mock Phone`, logind.
4. PipeWire and MPD are real, with two silent outputs, one microphone and three
   generated tracks. The master volume is real too and starts at 1.0; set it
   with `wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.4`.
5. MPRIS: four mock players, all stopped at start — `mock1`, `mock2`, `radio`
   (cannot pause) and `playerctld` (a stand-in for the playerctl proxy).
   `mpris calls NAME` lists the calls a player got since its last `set`.
6. The lock screen password is `test`.
7. `systemctl` and `hyprshutdown` only write to a log.
8. Caffeine and No-lock are on. Caffeine only skips Suspend and No-lock
   only skips Lock: without No-lock an idle sandbox locked itself at the
   330 s Lock stage and every panel open was silently refused. Dim and DPMS
   still fire, so a session idle for five minutes renders black (panels
   still open) until `shell wakeScreen`. Turn them off with
   `shell setCaffeine false` and `shell setNoLock false` to test them.
9. Notification history starts empty.
10. Tray: three mock items, left to right `Rich` (every row kind: an entry
    with an icon, a separator, a checked and an unchecked checkbox, a
    two-member radio group, a disabled entry, and a submenu holding an icon
    entry, a separator and a nested submenu, closed by a second icon entry),
    `Simple` (two plain entries) and `Empty` (no entries, no Title, no
    ToolTip). The Tray sorts items by Id, so the Ids carry a rank prefix
    (`1 Rich`). The icons are embedded pixmaps, the items' and the entries'
    alike: the sandbox has no full icon theme, so a named icon it lacks
    renders as a missing-texture checker. The mock outlives a shell restart
    and re-registers on its own. `open_panel` cannot open the Tray: use
    `q trayOpen INDEX SCREEN ANCHORX` (`docs/agents/testing.md`).

## What needs the real desktop

1. Real Wi-Fi or Bluetooth hardware, headphone modes, mouse settings.
2. NVIDIA, monitor brightness, suspend, flicker and tearing.
3. Real transfers with the phone, and anything that needs the internet.
4. Memory growth over hours or days.

The rules for that are in `AGENTS.md`.
