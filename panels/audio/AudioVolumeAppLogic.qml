import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import "../../theme"
import "../../services"

QtObject {
  id: root

  property var panel: null
  function appRows(group) {
    const rows = []
    for (let i = 0; i < group.inputs.length; i++) {
      rows.push(group.inputs[i])
    }
    if (group.inputs.length > 0 && group.outputs.length > 0) {
      rows.push({
        separator: true
      })
    }
    for (let i = 0; i < group.outputs.length; i++) {
      rows.push(group.outputs[i])
    }
    return rows
  }
  function groupIconFor(group) {
    const lists = [group.inputs, group.outputs]
    let fallback = ""
    for (let l = 0; l < lists.length; l++) {
      for (let i = 0; i < lists[l].length; i++) {
        const candidates = panel.iconCandidates(lists[l][i].node)
        for (let c = 0; c < candidates.length; c++) {
          const good = panel.resolveIcon(candidates[c])
          if (good) {
            return good
          }
        }
        if (!fallback && candidates.length > 0 && candidates[0]) {
          fallback = candidates[0]
        }
      }
    }
    if (fallback === "") {
      fallback = AppIconCache.cached(group.name) || panel.resolveIcon(group.name)
    }
    return fallback !== "" ? fallback : "application-x-executable"
  }
  function captureApps() {
    const groups = []
    const index = {}
    const names = {}
    for (let i = 0; i < panel.streams.length; i++) {
      const stream = panel.streams[i]
      if (panel.streamProps(stream)["application.name"] === "Quickshell Peak Detect"
        || panel.hiddenStream(stream)) {
        continue
      }
      const name = panel.appName(stream)
      if (index[name] === undefined) {
        const group = {
          name: name,
          icon: panel.streamIcon(stream),
          inputs: [],
          outputs: []
        }
        index[name] = group
        groups.push(group)
      }
      const kind = panel.streamKind(stream)
      const row = {
        node: stream,
        kind: kind,
        key: panel.streamKey(stream),
        fingerprint: panel.streamFingerprint(stream),
        name: panel.streamDisplayName(stream, names)
      }
      if (kind === "input") {
        index[name].inputs.push(row)
      } else {
        index[name].outputs.push(row)
      }
    }
    for (let i = 0; i < Pins.apps.length; i++) {
      const name = Pins.apps[i]
      if (index[name] !== undefined) {
        continue
      }
      const group = {
        name: name,
        icon: "",
        inputs: [],
        outputs: []
      }
      index[name] = group
      groups.push(group)
    }
    panel.streamNameCache = names
    for (let i = 0; i < groups.length; i++) {
      const group = groups[i]
      panel.sortStreamRows(group.inputs)
      panel.sortStreamRows(group.outputs)
      panel.assignViewKeys(group.inputs)
      panel.assignViewKeys(group.outputs)
      group.icon = panel.groupIconFor(group)
      group.outputCount = group.outputs.length
      group.inputCount = group.inputs.length
      group.badge = group.inputCount > 0
        ? group.outputCount + "/" + group.inputCount
        : String(group.outputCount)
      group.activeCount = panel.activeCount(group.inputs) + panel.activeCount(group.outputs)
      group.pinnedCount = panel.pinnedCount(group.inputs) + panel.pinnedCount(group.outputs)
      group.totalCount = group.outputCount + group.inputCount
      if (group.totalCount > 0 && Pins.isAppPinned(group.name)) {
        AppIconCache.remember(group.name, group.icon)
      }
      group.rows = panel.appRows(group)
    }
    groups.sort((a, b) => {
      const aApp = Pins.isAppPinned(a.name) ? 0 : 1
      const bApp = Pins.isAppPinned(b.name) ? 0 : 1
      if (aApp !== bApp) {
        return aApp - bApp
      }
      if (aApp === 0) {
        const ai = Pins.apps.indexOf(a.name)
        const bi = Pins.apps.indexOf(b.name)
        if (ai !== bi) {
          return ai - bi
        }
      }
      if (b.pinnedCount !== a.pinnedCount) {
        return b.pinnedCount - a.pinnedCount
      }
      if (b.activeCount !== a.activeCount) {
        return b.activeCount - a.activeCount
      }
      if (b.totalCount !== a.totalCount) {
        return b.totalCount - a.totalCount
      }
      const aName = a.name.toLowerCase()
      const bName = b.name.toLowerCase()
      return aName < bName ? -1 : aName > bName ? 1 : 0
    })
    const kept = {}
    for (const key in panel.appOverrides) {
      if (index[key] !== undefined) {
        kept[key] = panel.appOverrides[key]
      }
    }
    panel.appOverrides = kept
    panel.appSnapshot = groups
    panel.activeSig = panel.computeActiveSig()
    panel.syncApps()
  }
  function routeRows() {
    if (!panel.routeStream) {
      return []
    }
    const entries = panel.deviceEntries(panel.streamKind(panel.routeStream))
    const list = []
    for (let i = 0; i < entries.length; i++) {
      if (entries[i].node) {
        list.push(entries[i].node)
      }
    }
    const rows = [
      {
        node: null,
        separator: false
      }
    ]
    if (list.length > 0) {
      rows.push({
        node: null,
        separator: true
      })
    }
    for (let i = 0; i < list.length; i++) {
      rows.push({
        node: list[i],
        separator: false
      })
    }
    return rows
  }
  function resolveRouteStream(key, node) {
    if (node) {
      return node
    }
    const parts = key.split("|")
    const prefix = parts.slice(0, parts.length - 1).join("|")
    if (prefix === "") {
      return null
    }
    for (let i = 0; i < panel.streams.length; i++) {
      if (panel.streamKey(panel.streams[i]).indexOf(prefix + "|") === 0) {
        return panel.streams[i]
      }
    }
    return null
  }
  function refreshAppPercentEditor() {
    let found = null
    const cards = panel.appCards()
    for (let i = 0; i < cards.length; i++) {
      const editor = cards[i].activePercentEditor
      if (editor) {
        found = editor
        break
      }
    }
    panel.appPercentEditor = found
  }
}
