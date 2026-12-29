<h1 align=center>Bloated Slop—Absolutely Shitty Shell</h1>

<div align=center>

[![Quickshell](https://img.shields.io/badge/Quickshell-0.3.2-89b4fa?style=for-the-badge&labelColor=313244)](https://quickshell.org/)
[![Lines](https://img.shields.io/endpoint?url=https%3A%2F%2Fghloc.dev%2Fapi%2FNathanaelGT%2Fbs-ass%2Fbadge%3Fformat%3Dhuman&style=for-the-badge&label=Lines&labelColor=313244&color=cba6f7)](https://ghloc.dev/NathanaelGT/bs-ass)
![Repo size](https://img.shields.io/github/repo-size/NathanaelGT/bs-ass?style=for-the-badge&labelColor=313244&color=fab387)
[![Last commit](https://img.shields.io/github/last-commit/NathanaelGT/bs-ass?style=for-the-badge&labelColor=313244&color=a6e3a1)](https://github.com/NathanaelGT/bs-ass/commits/main)
[![License](https://img.shields.io/badge/License-MIT-f9e2af?style=for-the-badge&labelColor=313244)](LICENSE)

</div>

---

## Features

### Bar and Overlay

- Per-monitor status bar with workspace groups and window icons, tray, devices,
  network, Bluetooth, volume, battery, notification bell, clock, and music pills.
- Attached menus share the bar's concave top corners and pour out of the capsule
  they belong to; the window switcher is a floating card.
- Auto-hidden bar mode on non-laptop outputs and a pinned, space-reserving bar on
  the laptop output.
- Notification banner rendered as a merged clock-and-bell island on the overlay
  layer, with DND, history, thread stacking, chime, and fullscreen fallback.
- Bottom-center OSD for volume, brightness, and microphone changes.
- Polkit authentication prompt pinned to the screen that opened it.
- Shell-owned lock screen with live compositor blur, PAM authentication, blackout
  mode, and an idle chain (Dim → DPMS off → Lock → Suspend) with media, caffeine,
  and no-lock holds.

### Panels

| Panel | What it does |
| --- | --- |
| Launcher | Token-matching app launcher, AppImage discovery, calculator, favorites, and `@provider` lookups |
| Explorer | Read-only Miller-column path picker with vim keys, previews, archive browsing, SQLite table viewer, bookmarks, zoxide jumps, and path actions |
| Dashboard | Now-playing MPRIS mini-player and month calendar attached to the clock |
| Music | MPD library browser with Folders/Queue tabs, drill-down folders, Pinned/Favorites collections, and queue controls |
| Notifications | Persisted history in SQLite, grouped by thread, with DND and clear-all |
| Network | NetworkManager Wi-Fi list, connect/forget, speed test, and Wi-Fi QR scan/share |
| Bluetooth | Adapter power, scan, pair/connect, and device actions |
| Volume | PipeWire output and stream controls, per-app routing, mute, and mic mute |
| Battery / Power | Power draw, CPU/GPU/memory stats, process view, and Caffeine/No-lock holds |
| Devices | UPower, BlueZ, KDE Connect, and input-device battery aggregation, per-model drivers, drag-and-drop sending, and phone files |
| Power menu | Lock, blackout, lock & suspend, reboot, shutdown with hold-to-confirm |
| Tray | System tray entries and their context menus |

### Launcher providers

- **Translate** — multi-language translation
- **OneLook** — English dictionary and thesaurus lookup
- **KBBI** — Indonesian dictionary lookup
- **Units** — local length, weight, temperature, volume, time, and data-size conversion

### Device drivers

Per-model drivers register in `services/Drivers.qml`: REDMI headphones ambient
mode over RFCOMM, KDE Connect phone status and files, and the Sades mouse DPI,
polling rate, and battery over HID feature reports.

## Global shortcuts

The shell registers these as `GlobalShortcut` entries for the compositor to bind:

| Name | Action |
| --- | --- |
| `launcher` | Toggle launcher |
| `explorer` | Toggle Explorer |
| `windowSwitcher` | Cycle window switcher |
| `battery` | Toggle battery/power panel |
| `volumeUp`, `volumeDown`, `volumeMute` | Change or mute output volume |
| `micMute` | Toggle microphone mute |
| `brightnessUp`, `brightnessDown` | Change laptop brightness |
| `extBrightnessUp`, `extBrightnessDown` | Change external monitor brightness |
| `mediaPlayPause`, `mediaNext`, `mediaPrevious` | Control the active MPRIS player |
| `mediaToggleAll` | Pause or resume all media and toggle headphone mode |

Additional actions are exposed through `quickshell ipc call shell <function>`,
including panel toggles, screenshots, notifications clear, lock, idle/caffeine/
no-lock state, and reload.

## Requirements

BS ASS targets **Quickshell 0.3.2**, **Qt 6**, and **Hyprland** with its Lua
dispatcher API (`hl.dsp`). Feature-specific runtime tools:

| Area | Needs |
| --- | --- |
| Session and compositor | Hyprland, `hyprctl`, `hyprshutdown`, `loginctl`, `systemctl`, PAM service from `pam.d/quickshell` |
| Audio and media | PipeWire, WirePlumber, `pw-play`, `pw-metadata`, MPD, MPRIS players |
| Notifications | `notify-send`, `pw-play` for the chime, `sqlite3` for history |
| Network and Bluetooth | NetworkManager (`nmcli`), BlueZ (`bluetoothctl`, `busctl`), `speedtest` (optional), `bun` and `tools/qrscan` for Wi-Fi QR scanning |
| Devices | KDE Connect, `busctl`, `dbus-monitor`, `jq`, `tailscale` (optional), `socat`, `od`, `bun`, `tools/hid-feature` |
| Display and screenshots | `ddcutil` for external brightness, `grim`, `slurp`, `satty`, `wl-copy` |
| Explorer and previews | `sqlite3`, `zoxide`, `inotifywait`, `fd`, `gawk`, `find`, `pdftoppm`, `pdfinfo`, `magick`, `ffmpeg`, `ffprobe`, `fc-query`, `file`, `tar`, `7z`, `unzip`, `bsdtar` |
| Desktop integration | `xdg` desktop entries, icon theme, `Noto Sans`, bundled Tabler icon font |

## Development and testing

`tools/sandbox/sandbox` runs the config in an isolated Hyprland/Quickshell
desktop with two virtual monitors, simulated devices, and a test driver. See
`docs/agents/sandbox.md` and `docs/agents/testing.md` for the workflow and
panel-specific checks.

## Credits

- [Quickshell](https://quickshell.org/) by the Quickshell project
- [Catppuccin](https://github.com/catppuccin/catppuccin) Mocha palette
- [Tabler Icons](https://tabler.io/icons) and Material icons for glyphs
- [Hyprland](https://hyprland.org/)

## License

MIT — see [LICENSE](LICENSE).
