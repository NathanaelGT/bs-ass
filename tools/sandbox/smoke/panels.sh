panel_closed() {
  field_is panelState .open false "$1"
}

for panel in battery bluetooth dashboard devices explorer launcher music network notifications volume window-switcher; do
  for screen in eDP-1 HDMI-A-1; do
    check "$panel opens on $screen" open_panel "$panel" "$screen"
    [[ $screen == eDP-1 ]] && shot "$panel"
  done
done
for screen in eDP-1 HDMI-A-1; do
  q trayOpen 0 "$screen" -1 >/dev/null
  check "Tray menu opens on $screen" until_true panel_is_open tray "$screen"
done
close_panel
check "launcher closed" panel_closed launcher
