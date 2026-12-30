import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import Quickshell.Io
import "../theme"
import "../components"
import "../services"
import "audio"
import "base"

PanelBase {
  id: root

  panelName: "dashboard"
  align: "center"
  topMargin: Theme.barThickness + Math.round(6 * Theme.scale)
  cardWidth: Theme.dashboardWidth
  popupOpen: playerPopup.opened
  cancelItem: root.activeEditor
  onCancelRequested: {
    if (root.activeEditor) {
      root.activeEditor.cancel()
    }
  }

  property var picked: null
  property var activeEditor: null
  property bool seeking: false
  property bool seekDragging: false
  property var seekTarget: null
  property real seekPreview: 0
  property real routeDismissedAt: 0
  property real localPosition: 0

  readonly property var players: Media.players
  readonly property bool pickedValid: picked !== null && players.indexOf(picked) !== -1
  readonly property var target: pickedValid ? picked : Media.active
  readonly property bool multiPlayer: players.length > 1
  readonly property real seekFraction: root.target && root.target.length > 0
    ? Math.max(0, Math.min(1, root.localPosition / root.target.length))
    : 0

  onTargetChanged: root.syncPosition()

  function syncPosition() {
    positionProc.targetName = ""
    if (positionPoll.running) {
      positionPoll.restart()
    }
    if (root.target) {
      root.localPosition = root.target.position
    } else {
      root.localPosition = 0
    }
  }

  function s(n) {
    return Math.round(n * Theme.scale)
  }

  function hairline() {
    return Math.max(1, Math.round(Theme.scale))
  }

  function fmtTime(seconds) {
    const total = Math.max(0, Math.floor(seconds))
    const h = Math.floor(total / 3600)
    const m = Math.floor((total % 3600) / 60)
    const s = total % 60
    const ss = String(s).padStart(2, "0")
    if (h > 0) {
      return h + ":" + String(m).padStart(2, "0") + ":" + ss
    }
    return m + ":" + ss
  }

  function cycle(delta) {
    const list = root.players
    if (list.length < 2) {
      return
    }
    const current = root.target ? list.indexOf(root.target) : -1
    root.picked = list[(current + delta + list.length) % list.length]
  }

  function resetPick() {
    root.picked = null
  }

  function previewSeek(fraction) {
    if (!root.target || root.target.length <= 0 || !root.target.canSeek) {
      return
    }
    root.seeking = true
    root.seekTarget = root.target
    root.seekPreview = Math.max(0, Math.min(1, fraction))
    seekCommitTimer.restart()
  }

  function commitSeek() {
    if (!root.seeking) {
      return
    }
    root.seeking = false
    if (root.seekTarget && root.players.indexOf(root.seekTarget) !== -1
      && root.seekTarget.length > 0) {
      root.seekTarget.position = root.seekPreview * root.seekTarget.length
      if (root.target === root.seekTarget) {
        root.localPosition = root.seekTarget.position
      }
    }
  }

  function wheelSeek(delta) {
    if (!root.target || !root.target.positionSupported || !root.target.canSeek) {
      return
    }
    const notches = notch.take(delta)
    if (notches === 0) {
      return
    }
    const step = notches * 5
    const limit = root.target.length > 0 ? root.target.length : Number.MAX_VALUE
    const next = Math.max(0, Math.min(limit, root.localPosition + step))
    root.target.position = next
    root.localPosition = next
  }

  function openPopupAt(popup, anchor) {
    if (popup.opened) {
      popup.close()
      return
    }
    if (Date.now() - root.routeDismissedAt < 250) {
      return
    }
    root.routeDismissedAt = 0
    const offset = Math.round(4 * Theme.scale)
    const reference = popup.parent
    const anchorX = anchor.width - popup.width
    const anchorY = anchor.height + offset
    const point = reference
      ? anchor.mapToItem(reference, anchorX, anchorY)
      : anchor.mapToItem(null, anchorX, anchorY)
    popup.x = point.x
    popup.y = point.y
    popup.open()
  }

  function closePopup(popup) {
    root.routeDismissedAt = popup.opened ? Date.now() : 0
    popup.close()
  }

  function testDashState() {
    const rows = []
    for (let i = 0; i < root.players.length; i++) {
      rows.push({
        identity: root.players[i].identity,
        playing: root.players[i].isPlaying
      })
    }
    return JSON.stringify({
      players: rows,
      pick: root.pickedValid ? root.players.indexOf(root.picked) : -1,
      target: root.target ? root.target.identity : null,
      playing: root.target ? root.target.isPlaying : false,
      position: root.localPosition
    })
  }

  function testDashPick(index) {
    if (index < 0 || index >= root.players.length) {
      return false
    }
    root.picked = root.players[index]
    return true
  }

  function testDashPlayerOpen() {
    root.routeDismissedAt = 0
    root.openPopupAt(playerPopup, playerArt.playerButton)
    return playerPopup.opened
  }

  function testDashMonth(delta) {
    calendar.step(delta)
    return calendar.cursor.toLocaleString(Theme.locale, "MMMM yyyy")
  }

  onOpenChanged: {
    if (root.open) {
      resetPick()
      syncPosition()
      calendar.returnToToday()
    } else {
      root.seekDragging = false
      root.seeking = false
      seekCommitTimer.stop()
    }
  }

  onScrolled: root.closePopup(playerPopup)

  NotchAccumulator {
    id: notch
  }

  Connections {
    target: root.target

    function onPositionChanged() {
      root.syncPosition()
    }

    function onPostTrackChanged() {
      root.syncPosition()
    }

    function onIsPlayingChanged() {
      if (root.target && root.target.isPlaying) {
        root.syncPosition()
      }
    }
  }

  Column {
    id: mprisColumn

    visible: root.target !== null
    width: parent.width
    spacing: s(10)

    AudioDashboardPlayerArt {
      id: playerArt

      target: root.target
      multiPlayer: root.multiPlayer
      playerPopupOpened: playerPopup.opened
      scaleFn: n => root.s(n)
      hairline: () => root.hairline()
      onPlayerPressed: anchor => root.openPopupAt(playerPopup, anchor)
    }

    AudioDashboardSeek {
      target: root.target
      seeking: root.seeking
      seekPreview: root.seekPreview
      seekFraction: root.seekFraction
      localPosition: root.localPosition
      scaleFn: n => root.s(n)
      fmtTime: seconds => root.fmtTime(seconds)
      onSeekPressed: fraction => {
        root.seekDragging = true
        root.previewSeek(fraction)
      }
      onSeekReleased: {
        root.seekDragging = false
        root.commitSeek()
      }
      onSeekClicked: fraction => {
        root.previewSeek(fraction)
        root.commitSeek()
      }
      onSeekDragged: fraction => root.previewSeek(fraction)
      onSeekWheeled: angleDelta => root.wheelSeek(angleDelta)
    }

    AudioDashboardTransport {
      target: root.target
      scaleFn: n => root.s(n)
    }
  }

  Item {
    visible: root.target !== null
    width: parent.width
    height: hairline() + s(12)

    Rectangle {
      anchors.horizontalCenter: parent.horizontalCenter
      y: s(6)
      width: parent.width
      height: hairline()
      color: Theme.surfaceHigh
    }
  }

  Item {
    width: parent.width
    height: calendar.implicitHeight

    CalendarView {
      id: calendar

      width: contentWidth
      x: Math.round((parent.width - width) / 2)
    }
  }

  Connections {
    target: root

    function onOpenChanged() {
      if (!root.open) {
        playerPopup.close()
      }
    }
  }

  AudioDashboardPlayerPopup {
    id: playerPopup

    players: root.players
    target: root.target
    scaleFn: n => root.s(n)
    onPlayerPicked: player => {
      root.picked = player
      root.closePopup(playerPopup)
    }
    onClosed: {
      if (root.routeDismissedAt === 0) {
        root.routeDismissedAt = Date.now()
      }
    }
  }

  Timer {
    id: seekCommitTimer

    interval: 200
    onTriggered: {
      if (!root.seekDragging) {
        root.commitSeek()
      }
    }
  }

  Timer {
    id: positionTicker

    interval: 250
    repeat: true
    running: root.open && root.target !== null && root.target.isPlaying && !root.seeking
    onTriggered: {
      const rate = Math.min(Math.max(root.target.rate, 0), 4)
      const next = root.localPosition + 0.25 * rate
      root.localPosition = root.target.length > 0 ? Math.min(next, root.target.length) : next
    }
  }

  Timer {
    id: positionPoll

    interval: 1000
    repeat: true
    running: root.open && root.target !== null && root.target.isPlaying
      && root.target.positionSupported
    onTriggered: {
      if (root.target && !positionProc.running) {
        positionProc.command = [
          "playerctl",
          "-p",
          root.target.dbusName.replace("org.mpris.MediaPlayer2.", ""),
          "position"
        ]
        positionProc.targetName = root.target.dbusName
        positionProc.running = true
      }
    }
  }

  Process {
    id: positionProc

    command: ["true"]
    running: false
    property string targetName: ""
    stdout: StdioCollector {
      onStreamFinished: {
        const value = parseFloat(text)
        if (!isNaN(value) && root.target && root.target.dbusName === positionProc.targetName) {
          root.localPosition = Math.max(0, Math.min(
            value,
            root.target.length > 0 ? root.target.length : value))
        }
      }
    }
  }
}
