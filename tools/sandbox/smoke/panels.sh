panel_closed() {
  field_is panelState .open false "$1"
}

tray_morphs_from() {
  [[ $(q panelState tray \
    | jq -r '"\(.open) \(.screen) \(.morphFrom) \(.morphTo)"') \
    == "true eDP-1 $1 tray" ]] &&
    panel_closed "$1"
}

tray_activated() {
  tray | grep -q '^Rich activate'
}

for panel in battery bluetooth dashboard devices explorer launcher \
  music network notifications volume window-switcher; do
  for screen in eDP-1 HDMI-A-1; do
    check "$panel opens on $screen" open_panel "$panel" "$screen"
    [[ $screen == eDP-1 ]] && shot "$panel"
  done
done
for screen in eDP-1 HDMI-A-1; do
  q trayOpen 0 "$screen" >/dev/null
  check "Tray menu opens on $screen" until_true panel_is_open tray "$screen"
done
close_panel
open_panel volume eDP-1
q trayOpen 0 eDP-1 >/dev/null
check "Tray menu morphs from volume" until_true tray_morphs_from volume
close_panel
q trayActivate 0 >/dev/null
check "Tray right click activates without window" until_true tray_activated
check "launcher closed" panel_closed launcher
