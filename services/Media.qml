pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import "audio"
import "music"

Singleton {
  id: root

  readonly property string dir: Quickshell.env("HOME") + "/.local/state/quickshell"
  readonly property string file: root.dir + "/media.json"

  readonly property var players: Mpris.players ? Mpris.players.values : []

  readonly property var active: {
    const list = players
    if (!list || list.length === 0) {
      return null
    }
    for (let i = 0; i < list.length; i++) {
      if (list[i].isPlaying) {
        return list[i]
      }
    }
    return list[0]
  }

  readonly property string mpdKey: "mpd"
  readonly property string proxyName: "org.mpris.MediaPlayer2.playerctld"
  readonly property var pauseSet: persisted.pauseSet === "" ? [] : persisted.pauseSet.split("\n")
  readonly property var pausable: {
    const list = root.pausablePlayers().map(player => player.dbusName)
    if (Mpd.connected && Mpd.state === "play" && !root.holds(root.mpdKey)) {
      list.push(root.mpdKey)
    }
    return list
  }
  readonly property bool fading: Audio.fading || Mpd.fading
  readonly property real pauseVolume: persisted.pauseVolume
  property string pauseSink: ""
  property real recoverVolume: 0
  property string recoverSink: ""

  function playerState(player) {
    if (player.isPlaying) {
      return "playing"
    }
    return player.playbackState === MprisPlaybackState.Stopped ? "stopped" : "paused"
  }

  function isProxy(player) {
    return player.dbusName === root.proxyName
  }

  function pausablePlayers() {
    return root.players.filter(player =>
      root.playerState(player) === "playing"
        && player.canPause
        && !root.isProxy(player)
        && !root.holds(player.dbusName))
  }

  function holds(key) {
    return root.pauseSet.indexOf(key) >= 0
  }

  function member(key) {
    const list = root.players
    for (let i = 0; i < list.length; i++) {
      if (list[i].dbusName === key) {
        return list[i]
      }
    }
    return null
  }

  function record(key) {
    persisted.pauseSet = persisted.pauseSet.length > 0 ? persisted.pauseSet + "\n" + key : key
  }

  function empty() {
    persisted.pauseSet = ""
  }

  function toggleAll() {
    if (root.fading) {
      return
    }
    if (root.pausable.length > 0) {
      root.pauseAll()
    } else if (root.pauseSet.length > 0) {
      root.resumeAll()
    } else {
      HeadphonePark.toggleMode()
    }
  }

  function pauseAll() {
    if (root.fading) {
      return false
    }
    const keys = root.pausablePlayers().map(player => player.dbusName)
    const mpd = Mpd.connected && Mpd.state === "play" && !root.holds(root.mpdKey)
    if (keys.length === 0 && !mpd) {
      return false
    }
    for (let i = 0; i < keys.length; i++) {
      root.record(keys[i])
    }
    if (mpd) {
      root.record(root.mpdKey)
    }
    if (root.pauseVolume <= 0 && Audio.volume > 0) {
      persisted.pauseVolume = Math.round(Audio.volume * 10000) / 10000
      root.pauseSink = Audio.sink ? Audio.sink.name : ""
      root.saveState()
    }
    Audio.fadeOut(() => root.pauseMembers(keys, mpd))
    HeadphonePark.setMode("transparency")
    return true
  }

  function pauseMembers(keys, mpd) {
    for (let i = 0; i < keys.length; i++) {
      const player = root.member(keys[i])
      if (player && player.isPlaying && player.canPause) {
        player.pause()
      }
    }
    if (mpd && Mpd.state === "play") {
      Mpd.pauseNow()
    }
  }

  function resumeAll() {
    if (root.fading) {
      return false
    }
    const set = root.pauseSet
    root.empty()
    const players = []
    let mpd = false
    for (let i = 0; i < set.length; i++) {
      const key = set[i]
      if (key === root.mpdKey) {
        mpd = Mpd.connected && Mpd.state === "pause"
        continue
      }
      const player = root.member(key)
      if (player && root.playerState(player) === "paused" && player.canPlay) {
        players.push(player)
      }
    }
    const target = root.pauseVolume
    root.releaseVolume()
    if (target > 0 && Audio.volume <= 0) {
      Audio.fadeIn(target, () => root.startMembers(players, mpd))
    } else {
      root.startMembers(players, mpd)
    }
    HeadphonePark.setMode("anc")
    return true
  }

  function startMembers(players, mpd) {
    for (let i = 0; i < players.length; i++) {
      players[i].play()
    }
    if (mpd) {
      Mpd.playUnannounced()
    }
  }

  function releaseVolume() {
    persisted.pauseVolume = 0
    root.pauseSink = ""
    root.saveState()
  }

  function saveState() {
    stateView.setText(JSON.stringify({
      pauseVolume: persisted.pauseVolume,
      pauseSink: root.pauseSink
    }))
  }

  function recover(text) {
    if (root.pauseVolume > 0) {
      return
    }
    let data = null
    try {
      data = JSON.parse(text)
    } catch (e) {}
    if (!data || !(data.pauseVolume > 0)) {
      return
    }
    root.recoverVolume = data.pauseVolume
    root.recoverSink = data.pauseSink || ""
    root.applyRecovery()
  }

  function applyRecovery() {
    if (root.recoverVolume <= 0) {
      return
    }
    if (!Audio.sink || Audio.sink.name !== root.recoverSink) {
      recoverTimer.stop()
      return
    }
    if (Audio.volume > 0) {
      root.recoverVolume = 0
      root.recoverSink = ""
      root.saveState()
      recoverTimer.stop()
      return
    }
    if (Audio.out) {
      Audio.out.volume = root.recoverVolume
    }
    recoverTimer.start()
  }

  Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", root.dir])

  Connections {
    target: Audio

    function onVolumeChanged() {
      root.applyRecovery()
    }

    function onSinkChanged() {
      if (root.recoverVolume > 0) {
        recoverTimer.restart()
      }
    }
  }

  Timer {
    id: recoverTimer

    interval: 300
    onTriggered: root.applyRecovery()
  }

  FileView {
    id: stateView

    path: root.file
    watchChanges: false
    atomicWrites: true
    printErrors: false
    onLoaded: root.recover(text())
    onLoadFailed: root.recover("")
  }

  PersistentProperties {
    id: persisted

    reloadableId: "media"

    property string pauseSet: ""
    property real pauseVolume: 0
  }
}
