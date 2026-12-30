import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import "../../theme"
import "../../services"
import "../../services/audio"

QtObject {
  id: root

  property var panel: null
  function mediaClass(node) {
    if (!node || !node.properties) {
      return ""
    }
    const value = node.properties["media.class"]
    return value ? value : ""
  }
  function nodesOf(cls) {
    const out = []
    for (let i = 0; i < panel.nodes.length; i++) {
      if (panel.mediaClass(panel.nodes[i]) === cls) {
        out.push(panel.nodes[i])
      }
    }
    return out
  }
  function deviceList(kind) {
    return kind === "output" ? panel.sinks : panel.sources
  }
  function deviceDefault(kind) {
    return kind === "output" ? panel.defaultSink : panel.defaultSource
  }
  function devicePins(kind) {
    return kind === "output" ? Pins.outputs : Pins.inputs
  }
  function streamRouteTarget(stream) {
    const props = panel.streamProps(stream)
    const direct = props["target.object"] !== undefined
      ? props["target.object"]
      : props["node.target"]
    return direct !== undefined && direct !== null && String(direct) !== ""
      ? String(direct)
      : Audio.streamTargetName(stream)
  }
  function routeTargetMatches(node, target) {
    if (!node || !target) {
      return false
    }
    const serial = node.properties ? node.properties["object.serial"] : undefined
    return target === node.name || (serial !== undefined && String(serial) === target)
  }
  function streamTargetsNode(stream, node) {
    const target = panel.streamRouteTarget(stream)
    if (target === "") {
      const fallback = panel.deviceDefault(panel.streamKind(stream))
      return !!(fallback && fallback.name === node.name)
    }
    return panel.routeTargetMatches(node, target)
  }
  function nodeHasStreamSignal(kind, node) {
    if (!node) {
      return false
    }
    for (let i = 0; i < panel.streams.length; i++) {
      const stream = panel.streams[i]
      if (panel.streamKind(stream) !== kind) {
        continue
      }
      if (panel.streamProps(stream)["application.name"] === "Quickshell Peak Detect") {
        continue
      }
      if (!Audio.streamActive(stream)) {
        continue
      }
      if (panel.streamTargetsNode(stream, node)) {
        return true
      }
    }
    return false
  }
  function captureSnapshot(kind) {
    const list = panel.deviceList(kind)
    const current = panel.deviceDefault(kind)
    const pinned = panel.devicePins(kind)
    const sticky = []
    for (let i = 0; i < list.length; i++) {
      const name = list[i].name
      if ((current && name === current.name) || pinned.indexOf(name) >= 0) {
        sticky.push(name)
      }
    }
    return sticky
  }
  function capture() {
    panel.outputSticky = panel.captureSnapshot("output")
    panel.inputSticky = panel.captureSnapshot("input")
  }
  function deviceLabel(entry) {
    if (!entry) {
      return ""
    }
    if (entry.node) {
      return Aliases.displayName(entry.node)
    }
    return Aliases.aliasFor(entry.name) || entry.name
  }
  function devicePriority(kind, name) {
    const index = (kind === "output" ? Priority.outputs : Priority.inputs).indexOf(name)
    return index < 0 ? 100000 : index
  }
  function isLoopbackSource(node) {
    return !!(node && node.properties && node.properties["node.link-group"])
  }
  function deviceEntries(kind) {
    const list = panel.deviceList(kind)
    const current = panel.deviceDefault(kind)
    const pinned = panel.devicePins(kind)
    const sticky = kind === "output" ? panel.outputSticky : panel.inputSticky
    const remembered = kind === "output" ? Priority.outputs : Priority.inputs
    const rows = []
    const seen = {}
    for (let i = 0; i < list.length; i++) {
      const node = list[i]
      const isCurrent = !!(current && node.name === current.name)
      const signal = panel.nodeHasStreamSignal(kind, node)
      const dormant = kind === "input" && panel.isLoopbackSource(node) && !signal
      seen[node.name] = true
      rows.push({
        node: node,
        name: node.name,
        present: true,
        current: isCurrent,
        pinned: pinned.indexOf(node.name) >= 0,
        sticky: sticky.indexOf(node.name) >= 0,
        dormant: dormant,
        monitored: kind === "output" ? signal : !dormant
      })
    }
    for (let i = 0; i < remembered.length; i++) {
      const name = remembered[i]
      if (seen[name]) {
        continue
      }
      rows.push({
        node: null,
        name: name,
        present: false,
        current: false,
        pinned: pinned.indexOf(name) >= 0,
        sticky: false,
        dormant: false,
        monitored: false
      })
    }
    rows.sort((a, b) => {
      const pa = panel.devicePriority(kind, a.name)
      const pb = panel.devicePriority(kind, b.name)
      if (pa !== pb) {
        return pa - pb
      }
      if (a.present !== b.present) {
        return a.present ? -1 : 1
      }
      return a.name < b.name ? -1 : a.name > b.name ? 1 : 0
    })
    return rows
  }
  function reorderDevice(kind, name, target) {
    if (Priority.reorder(kind, name, target)) {
      Audio.applyPriority()
    }
  }
  function setDefault(kind, node) {
    if (kind === "output") {
      Pipewire.preferredDefaultAudioSink = node
    } else {
      Pipewire.preferredDefaultAudioSource = node
    }
    Audio.refreshDefaults()
    if (!node) {
      return
    }
    if (kind === "output") {
      Audio.deferredSink = node
    } else {
      Audio.deferredSource = node
    }
    Audio.confirmDefaults()
    if (Priority.promote(kind, node.name)) {
      Audio.applyPriority()
    }
  }
  function pruneSticky(kind) {
    const sticky = (kind === "output" ? panel.outputSticky : panel.inputSticky).slice()
    const current = panel.deviceDefault(kind)
    const pinned = panel.devicePins(kind)
    const kept = []
    for (let i = 0; i < sticky.length; i++) {
      const name = sticky[i]
      if ((current && name === current.name) || pinned.indexOf(name) >= 0) {
        kept.push(name)
      }
    }
    if (kept.length === sticky.length) {
      return
    }
    if (kind === "output") {
      panel.outputSticky = kept
    } else {
      panel.inputSticky = kept
    }
  }
  function togglePin(kind, name) {
    Pins.toggle(kind, name)
    if (!Pins.isPinned(kind, name)) {
      const present = panel.deviceList(kind)
      let found = false
      for (let i = 0; i < present.length; i++) {
        if (present[i].name === name) {
          found = true
          break
        }
      }
      if (!found) {
        Priority.remove(kind, name)
      }
    }
    const sticky = (kind === "output" ? panel.outputSticky : panel.inputSticky).slice()
    const at = sticky.indexOf(name)
    if (Pins.isPinned(kind, name)) {
      if (at < 0) {
        sticky.push(name)
      }
    } else if (at >= 0) {
      sticky.splice(at, 1)
    }
    if (kind === "output") {
      panel.outputSticky = sticky
    } else {
      panel.inputSticky = sticky
    }
  }
}
