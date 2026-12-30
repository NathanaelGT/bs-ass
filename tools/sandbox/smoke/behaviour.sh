locked_is() {
  [[ $(shell locked) == "$1" ]]
}

action_logged() {
  actions | grep -qE "$1"
}

nothing_logged() {
  ! action_logged "$1"
}

all_is() {
  [[ $(q allState | jq -c "$1") == "$2" ]]
}

mpris_is() {
  [[ $(mpris status "$1") == "$2" && $(mpris calls "$1") == "${3:-}" ]]
}

all_paused() {
  all_is '(.pauseSet | sort) == ["mpd","org.mpris.MediaPlayer2.mock1"] and .mpd == "pause"' true \
    && mpris_is mock1 paused Pause \
    && mpris_is radio playing \
    && mpris_is playerctld playing \
    && mpris_is mock2 stopped
}

all_toggle() {
  until_true all_is .fading false
  shell mediaToggleAll
}

master_is() {
  [[ $(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null) == "Volume: $(printf %.2f "$1")"* ]]
}

set_master() {
  wpctl set-volume @DEFAULT_AUDIO_SINK@ "$1" 2>/dev/null
}

focus_screen eDP-1
open_panel network
check "wifi connected" until_true field_is wifiState .connected HomeNet
device wifi join Neighbour
check "wifi follows a new connection" until_true field_is wifiState .connected Neighbour
close_panel

open_panel devices
device phone battery 9
q devicesRefresh >/dev/null
check "phone card" until_true field_is devicesState \
  '[.. | objects | select(.name? == "Mock Phone")] | length > 0' true
close_panel

mouse move:1736,20 wait:150 click
check "mouse click opens bluetooth" until_true panel_is_open bluetooth eDP-1
close_panel

shell launcher
sleep 0.8
keys kitty
check "typing reaches the launcher" until_true field_is launcherState .query kitty
close_panel

q osdShow >/dev/null
check "volume popup shows" until_true field_is osdState .shown true eDP-1
check "volume popup hides" until_true field_is osdState .windowVisible false eDP-1

focus_screen HDMI-A-1
q osdShowOn eDP-1 >/dev/null
check "targeted popup shows on its screen" until_true field_is osdState .shown true eDP-1
check "targeted popup ignores focused screen" until_true field_is osdState .shown false HDMI-A-1
check "targeted popup hides" until_true field_is osdState .windowVisible false eDP-1
focus_screen eDP-1

notify-send -u low Smoke "Banner test"
check "notification banner" until_true field_is bannerState .present true

shell lock
check "locks" until_true locked_is true
q lockAttempt wrong >/dev/null
check "wrong password is refused" until_true field_is lockState .attempts 1
check "still locked" locked_is true
q lockAttempt test >/dev/null
check "right password unlocks" until_true locked_is false

shell power
sleep 0.8
shot power
keys -P F4 -s 200 -p F4
sleep 0.5
check "short press does not reboot" nothing_logged reboot
keys -P F4 -s 1200 -p F4
check "held reboot runs" until_true action_logged '^hyprshutdown .*reboot'
shell power
sleep 0.8
keys -P F5 -s 1200 -p F5
check "held shutdown runs" until_true action_logged '^hyprshutdown .*poweroff'
shell setNoLock false
shell power
sleep 0.8
keys -P F3 -s 1200 -p F3
check "held suspend runs" until_true action_logged '^systemctl suspend'
check "suspend locks first" until_true locked_is true
device sleep
device wake
q lockAttempt test >/dev/null
check "unlocks after waking" until_true locked_is false
shell setNoLock true

mpc -q clear
mpc -q add track-1.flac
mpc -q play
mpris set mock1 playing
mpris set radio playing
mpris set playerctld playing
until_true all_is .mpd play
sleep 0.5
v0=$(q allState | jq .volume)
shortcut mediaToggleAll
sleep 0.1
check "the key path fades the master volume" all_is ".fading and .volume > 0 and .volume < $v0" true
check "players outlive the fade" mpris_is mock1 playing ""
until_true all_is .fading false
check "all toggle pauses every pausable player" all_paused
check "the master volume stays at zero while paused" all_is .volume 0
check "the sink itself is at zero" master_is 0
check "the pause volume is remembered" all_is .pauseVolume "$v0"
check "pause records a transparency request" all_is .headphoneMode '"transparency"'
shortcut mediaToggleAll
sleep 0.1
check "resume fades the master volume back" all_is ".fading and .volume > 0 and .volume < $v0" true
pause_filter=".fading == false and .pauseSet == [] and .mpd == \"play\""
pause_filter+=" and .volume == $v0 and .pauseVolume == 0"
until_true all_is "$pause_filter" true
check "all toggle resumes the pause set" all_is '(.pauseSet == []) and .mpd == "play"' true
check "the sink itself is back" master_is "$v0"
check "resumed player got Pause then Play" test "$(mpris calls mock1)" = $'Pause\nPlay'
check "resume records an anc request" all_is .headphoneMode '"anc"'
check "resume reveals no title" field_is musicPillState .showingTitle false eDP-1
mpris set mock1 playing
shortcut mediaToggleAll
shortcut mediaToggleAll
until_true all_is .fading false
check "a press during the fade is swallowed" until_true all_paused
all_toggle
until_true all_is "(.pauseSet == []) and .mpd == \"play\" and .volume == $v0" true
mpc -q stop
until_true all_is .mpd stop
mpris set mock1 playing
all_toggle
mpc -q play
until_true all_is .mpd play
all_toggle
check "second pause grows the pause set" until_true all_is \
  '(.pauseSet | sort) == ["mpd","org.mpris.MediaPlayer2.mock1"]' true
mpris set mock1 stopped
all_toggle
check "stopped member is not resumed" until_true mpris_is mock1 stopped ""
until_true all_is ".mpd == \"play\" and .volume == $v0" true
mpc -q stop
until_true all_is .mpd stop
mpris set mock1 playing
all_toggle
until_true all_is .pauseSet '["org.mpris.MediaPlayer2.mock1"]'
mpris quit mock1
until_true all_is \
  '([.players[] | select(.dbusName == "org.mpris.MediaPlayer2.mock1")] | length) == 0' \
  true
all_toggle
check "member that quit is dropped" until_true all_is .pauseSet '[]'
check "a resume with nothing left still frees the master volume" \
  until_true all_is ".volume == $v0 and .pauseVolume == 0" true
mpris start mock1
until_true all_is \
  '([.players[] | select(.dbusName == "org.mpris.MediaPlayer2.mock1")] | length) == 1' \
  true
mpris set mock1 playing
mpris set mock2 playing
all_toggle
sorted_filter=".fading == false and (.pauseSet | sort)"
sorted_filter+=' == ["org.mpris.MediaPlayer2.mock1","org.mpris.MediaPlayer2.mock2"]'
until_true all_is "$sorted_filter" true
mpris set mock1 playing
all_toggle
check "manually resumed member is left playing" until_true mpris_is mock1 playing ""
check "the rest still resumes" until_true mpris_is mock2 playing $'Pause\nPlay'
mpris set mock1 stopped
mpris set mock2 stopped
until_true all_is '(.pausable == []) and .pauseSet == []' true
all_toggle
check "all toggle with nothing to pause or resume flips the headphone mode" \
  all_is ".headphoneMode == \"transparency\" and .pauseSet == [] and .volume == $v0" true
all_toggle
check "the next press flips it back" all_is ".headphoneMode == \"anc\" and .volume == $v0" true
mpris set radio stopped
mpris set playerctld stopped
mpris set mock1 playing
all_toggle
until_true all_is ".fading == false and .volume == 0" true
set_master 0.4
until_true all_is .volume 0.4
all_toggle
until_true all_is ".fading == false and .pauseVolume == 0" true
check "a volume set while paused is kept" all_is .volume 0.4
mpris set mock1 stopped
set_master "$v0"
until_true all_is .volume "$v0"
mpc -q play
until_true all_is .mpd play
all_toggle
sleep 0.1
check "music alone fades through the master volume" \
  all_is ".fading and .mpd == \"play\" and .volume > 0 and .volume < $v0" true
until_true all_is ".fading == false and .mpd == \"pause\" and .volume == 0" true
all_toggle
until_true all_is ".mpd == \"play\" and .fading == false and .volume == $v0" true
mpc -q clear
