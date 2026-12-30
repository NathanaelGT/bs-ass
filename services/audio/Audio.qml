pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import ".."

Singleton {
  id: root

  AudioLogic {
    id: logic

    panel: root
  }

  readonly property var sink: deferredSink
  readonly property var source: deferredSource
  readonly property var out: sink ? sink.audio : null
  readonly property var mic: source ? source.audio : null

  readonly property real volume: out ? out.volume : 0
  readonly property bool muted: out ? out.muted : false
  readonly property bool micMuted: mic ? mic.muted : false

  readonly property real maxVolume: 1.5
  readonly property string feedbackSound:
    "/run/current-system/sw/share/sounds/freedesktop/stereo/audio-volume-change.oga"

  property var deferredSink: null
  property var deferredSource: null
  property var streamTargets: ({})
  property var pendingTargets: ({})
  property var streamLastActive: ({})
  property double feedbackAt: 0
  property bool targetRefreshQueued: false
  property string outputSetSig: ""
  property string inputSetSig: ""

  readonly property bool fading: fadeTimer.running
  property real fadeFrom: 0
  property real fadeTo: 0
  property real fadeStart: 0
  readonly property int fadeDuration: 500
  property var fadeDone: null

  readonly property var nodes: Pipewire.nodes ? Pipewire.nodes.values : []

  function refreshDefaults() {
    deferredSink = Pipewire.defaultAudioSink
      ? Pipewire.defaultAudioSink
      : Pipewire.preferredDefaultAudioSink
    deferredSource = Pipewire.defaultAudioSource
      ? Pipewire.defaultAudioSource
      : Pipewire.preferredDefaultAudioSource
  }

  function confirmDefaults() {
    confirmTimer.restart()
  }

  function setVolume(v) { return logic.setVolume(v) }

  function changeVolume(delta) { return logic.changeVolume(delta) }

  function playVolumeFeedback(level) { return logic.playVolumeFeedback(level) }

  function streamActive(node) { return logic.streamActive(node) }

  function streamSerial(node) { return logic.streamSerial(node) }

  function lastActiveMs(node) { return logic.lastActiveMs(node) }

  function touchActiveStreams() { return logic.touchActiveStreams() }

  function wheelAdjust(node, angleDelta) { return logic.wheelAdjust(node, angleDelta) }

  function toggleMute() { return logic.toggleMute() }

  function toggleMicMute() { return logic.toggleMicMute() }

  function refreshStreamTargets() {
    if (targetProc.running) {
      targetRefreshQueued = true
      return
    }
    targetProc.running = true
  }

  function streamTargetName(stream) { return logic.streamTargetName(stream) }

  function setStreamTarget(stream, nodeName) {
    if (!stream) {
      return
    }
    const next = {}
    for (const key in root.streamTargets) {
      next[key] = root.streamTargets[key]
    }
    if (nodeName) {
      next[String(stream.id)] = nodeName
    } else {
      delete next[String(stream.id)]
    }
    root.streamTargets = next
    if (targetProc.running) {
      const pending = {}
      for (const key in root.pendingTargets) {
        pending[key] = root.pendingTargets[key]
      }
      pending[String(stream.id)] = nodeName ? nodeName : ""
      root.pendingTargets = pending
    }
  }

  function pruneStreamTargets() { return logic.pruneStreamTargets() }

  function mediaClass(node) { return logic.mediaClass(node) }

  function deviceNames(cls) { return logic.deviceNames(cls) }

  function audioNodes() { return logic.audioNodes() }

  function nodeByName(kind, name) { return logic.nodeByName(kind, name) }

  function enforceKind(kind, present) { return logic.enforceKind(kind, present) }

  function refreshPriority() { return logic.refreshPriority() }

  function applyPriority() { return logic.applyPriority() }

  function fadeOut(done) {
    if (!root.out || root.volume <= 0) {
      done()
      return
    }
    root.startFade(root.volume, 0, done)
  }

  function fadeIn(target, start) {
    if (root.out && target > 0) {
      root.startFade(0, target, null)
    }
    start()
  }

  function startFade(from, to, done) {
    root.fadeFrom = from
    root.fadeTo = to
    root.fadeStart = Date.now()
    root.fadeDone = done
    root.out.volume = from
    fadeTimer.restart()
  }

  Timer {
    id: priorityDebounce

    interval: 200
    running: false
    repeat: false
    onTriggered: root.refreshPriority()
  }

  Timer {
    id: activeTouchTimer

    interval: 2000
    running: true
    repeat: true
    onTriggered: root.touchActiveStreams()
  }

  Timer {
    id: defaultTimer

    interval: 0
    repeat: false
    onTriggered: root.refreshDefaults()
  }

  Timer {
    id: confirmTimer

    interval: 300
    repeat: false
    onTriggered: root.refreshDefaults()
  }

  Timer {
    id: fadeTimer

    interval: 30
    repeat: true
    onTriggered: {
      if (!root.out) {
        fadeTimer.stop()
        root.fadeDone = null
        return
      }
      const t = Math.min(1, (Date.now() - root.fadeStart) / root.fadeDuration)
      const e = t * t * (3 - 2 * t)
      root.out.volume = root.fadeFrom + (root.fadeTo - root.fadeFrom) * e
      if (t >= 1) {
        fadeTimer.stop()
        const done = root.fadeDone
        root.fadeDone = null
        if (done) {
          done()
        }
      }
    }
  }

  Connections {
    target: Pipewire

    function onDefaultAudioSinkChanged() {
      defaultTimer.restart()
    }

    function onDefaultAudioSourceChanged() {
      defaultTimer.restart()
    }

    function onDefaultConfiguredAudioSinkChanged() {
      root.confirmDefaults()
    }

    function onDefaultConfiguredAudioSourceChanged() {
      root.confirmDefaults()
    }

    function onReadyChanged() {
      if (Pipewire.ready) {
        root.refreshPriority()
      }
    }
  }

  Component.onCompleted: {
    refreshDefaults()
    refreshPriority()
    touchActiveStreams()
  }

  onNodesChanged: {
    priorityDebounce.restart()
    pruneStreamTargets()
  }

  Connections {
    target: Priority

    function onLoadedChanged() {
      if (Priority.loaded) {
        root.refreshPriority()
      }
    }
  }

  Connections {
    target: Pins

    function onLoadedChanged() {
      if (Pins.loaded) {
        root.refreshPriority()
      }
    }
  }

  PwObjectTracker {
    objects: root.audioNodes()
  }

  Process {
    id: targetProc

    command: ["pw-metadata", "-n", "default"]
    stdout: StdioCollector {
      onStreamFinished: {
        const next = {}
        const lines = text.split("\n")
        for (let i = 0; i < lines.length; i++) {
          const match = lines[i].match(/^update: id:(\d+) key:'target\.object' value:'(.*)' type:/)
          if (match) {
            next[match[1]] = match[2]
          }
        }
        let pendingCount = 0
        for (const key in root.pendingTargets) {
          pendingCount++
          if (root.pendingTargets[key]) {
            next[key] = root.pendingTargets[key]
          } else {
            delete next[key]
          }
        }
        root.pendingTargets = {}
        root.streamTargets = next
        if (pendingCount > 0) {
          root.refreshStreamTargets()
        } else if (root.targetRefreshQueued) {
          root.targetRefreshQueued = false
          root.refreshStreamTargets()
        }
      }
    }
  }
}
