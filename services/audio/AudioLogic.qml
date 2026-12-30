import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import ".."

QtObject {
  id: root

  property var panel: null

  function playVolumeFeedback(level) {
    const now = Date.now()
    if (now - panel.feedbackAt < 250) {
      return
    }
    panel.feedbackAt = now
    const clamped = Math.max(0, Math.min(1, level))
    if (clamped <= 0) {
      return
    }
    Quickshell.execDetached(["pw-play", "--volume", clamped.toFixed(2), panel.feedbackSound])
  }

  function streamActive(node) {
    if (!node || !node.properties) {
      return false
    }
    return String(node.properties["pulse.corked"]) !== "true"
  }

  function streamSerial(node) {
    if (!node) {
      return ""
    }
    if (node.properties && node.properties["object.serial"]) {
      return String(node.properties["object.serial"])
    }
    return String(node.id)
  }

  function lastActiveMs(node) {
    const value = panel.streamLastActive[panel.streamSerial(node)]
    return value ? Number(value) : 0
  }

  function touchActiveStreams() {
    const seen = {}
    for (let i = 0; i < panel.nodes.length; i++) {
      const node = panel.nodes[i]
      if (node.properties && node.properties["application.name"] === "Quickshell Peak Detect") {
        continue
      }
      const cls = panel.mediaClass(node)
      if (cls !== "Stream/Output/Audio" && cls !== "Stream/Input/Audio") {
        continue
      }
      const key = panel.streamSerial(node)
      seen[key] = true
      if (panel.streamActive(node)) {
        panel.streamLastActive[key] = Date.now()
      }
    }
    for (const key in panel.streamLastActive) {
      if (!seen[key]) {
        delete panel.streamLastActive[key]
      }
    }
  }

  function wheelAdjust(node, angleDelta) {
    if (!node || !node.audio) {
      return
    }
    const notches = Math.max(1, Math.round(Math.abs(angleDelta) / 120))
    const step = 0.01 * notches
    node.audio.volume = Math.max(0, Math.min(
      panel.maxVolume,
      node.audio.volume + (angleDelta > 0 ? step : -step)))
  }

  function toggleMute() {
    if (panel.out) {
      panel.out.muted = !panel.out.muted
    }
    if (!panel.muted) {
      panel.playVolumeFeedback(panel.volume)
    }
  }

  function toggleMicMute() {
    if (panel.mic) {
      panel.mic.muted = !panel.mic.muted
    }
  }

  function streamTargetName(stream) {
    if (!stream) {
      return ""
    }
    const value = panel.streamTargets[String(stream.id)]
    return value ? value : ""
  }

  function pruneStreamTargets() {
    const seen = {}
    for (let i = 0; i < panel.nodes.length; i++) {
      const cls = panel.mediaClass(panel.nodes[i])
      if (cls !== "Stream/Output/Audio" && cls !== "Stream/Input/Audio") {
        continue
      }
      seen[String(panel.nodes[i].id)] = true
    }
    let changed = false
    const next = {}
    for (const key in panel.streamTargets) {
      if (seen[key]) {
        next[key] = panel.streamTargets[key]
      } else {
        changed = true
      }
    }
    if (changed) {
      panel.streamTargets = next
    }
  }

  function mediaClass(node) {
    if (!node || !node.properties) {
      return ""
    }
    const value = node.properties["media.class"]
    return value ? value : ""
  }

  function deviceNames(cls) {
    const out = []
    for (let i = 0; i < panel.nodes.length; i++) {
      if (panel.mediaClass(panel.nodes[i]) === cls) {
        out.push(panel.nodes[i].name)
      }
    }
    return out
  }

  function audioNodes() {
    const out = []
    for (let i = 0; i < panel.nodes.length; i++) {
      if (panel.nodes[i].audio) {
        out.push(panel.nodes[i])
      }
    }
    return out
  }

  function nodeByName(kind, name) {
    const cls = kind === "output" ? "Audio/Sink" : "Audio/Source"
    for (let i = 0; i < panel.nodes.length; i++) {
      if (panel.mediaClass(panel.nodes[i]) === cls && panel.nodes[i].name === name) {
        return panel.nodes[i]
      }
    }
    return null
  }

  function enforceKind(kind, present) {
    const target = Priority.topPresent(kind, present)
    if (!target) {
      return
    }
    const current = kind === "output"
      ? Pipewire.preferredDefaultAudioSink
      : Pipewire.preferredDefaultAudioSource
    if (current && current.name === target) {
      return
    }
    const node = panel.nodeByName(kind, target)
    if (!node) {
      return
    }
    if (kind === "output") {
      Pipewire.preferredDefaultAudioSink = node
    } else {
      Pipewire.preferredDefaultAudioSource = node
    }
  }

  function refreshPriority() {
    if (!Priority.loaded) {
      return
    }
    const output = panel.deviceNames("Audio/Sink")
    const input = panel.deviceNames("Audio/Source")
    const outputDefault = Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.name : ""
    const inputDefault = Pipewire.defaultAudioSource ? Pipewire.defaultAudioSource.name : ""
    Priority.merge("output", output, outputDefault)
    Priority.merge("input", input, inputDefault)
    if (Pipewire.ready && Pins.loaded) {
      Priority.prune("output", output, Pins.outputs)
      Priority.prune("input", input, Pins.inputs)
    }
    const outSig = output.slice().sort().join("|")
    const inSig = input.slice().sort().join("|")
    if (outSig !== panel.outputSetSig) {
      panel.outputSetSig = outSig
      panel.enforceKind("output", output)
    }
    if (inSig !== panel.inputSetSig) {
      panel.inputSetSig = inSig
      panel.enforceKind("input", input)
    }
  }

  function applyPriority() {
    panel.enforceKind("output", panel.deviceNames("Audio/Sink"))
    panel.enforceKind("input", panel.deviceNames("Audio/Source"))
  }

  function setVolume(v) {
    if (panel.out) {
      panel.out.volume = Math.max(0, Math.min(panel.maxVolume, v))
    }
    if (!panel.muted) {
      panel.playVolumeFeedback(panel.volume)
    }
  }

  function changeVolume(delta) {
    panel.setVolume(panel.volume + delta)
  }
}
