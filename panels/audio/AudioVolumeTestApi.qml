import QtQuick
import Quickshell
import "../../theme"
import "../../services"
import "../../services/audio"

QtObject {
  id: root

  property var panel: null
  property var outputCard: null
  property var inputCard: null
  function testFindDevicePercentEditor(kind, displayText) {
    const entry = panel.testFindEntry(kind, displayText)
    if (!entry || !entry.node) {
      return null
    }
    const card = kind === "output" ? outputCard : inputCard
    return card.findPercentEditor(entry.node.name)
  }
  function testFindAppPercentEditor(appName, rowIndex) {
    const cards = panel.appCards()
    for (let i = 0; i < cards.length; i++) {
      const card = cards[i]
      if (card && card.group && card.group.name === appName) {
        return card.percentEditorAt(rowIndex)
      }
    }
    return null
  }
  function testPercentRect(editor) {
    if (!editor) {
      return null
    }
    const point = editor.mapToItem(null, 0, 0)
    if (!point) {
      return null
    }
    return {
      x: point.x,
      y: point.y,
      width: editor.width,
      height: editor.height,
      editing: editor.editing
    }
  }
  function testDevicePercentRect(kind, displayText) {
    return panel.testPercentRect(panel.testFindDevicePercentEditor(kind, displayText))
  }
  function testAppPercentRect(appName, rowIndex) {
    return panel.testPercentRect(panel.testFindAppPercentEditor(appName, rowIndex))
  }
  function testFindEditor(displayText) {
    const output = outputCard.findNameEditor(displayText)
    return output !== null ? output : inputCard.findNameEditor(displayText)
  }
  function testNodeName(displayText) {
    const key = outputCard.testNodeName(displayText)
    return key !== "" ? key : inputCard.testNodeName(displayText)
  }
  function testDeviceNames() {
    return {
      outputs: panel.deviceEntries("output").map(entry => panel.deviceLabel(entry)),
      inputs: panel.deviceEntries("input").map(entry => panel.deviceLabel(entry))
    }
  }
  function testPriorityOrder(kind) {
    return (kind === "output" ? Priority.outputs : Priority.inputs).slice()
  }
  function testPriorityMove(kind, name, target) {
    panel.reorderDevice(kind, name, target)
    return true
  }
  function testEditorRect(displayText) {
    const editor = panel.testFindEditor(displayText)
    if (!editor) {
      return null
    }
    const point = editor.mapToItem(null, 0, 0)
    if (!point) {
      return null
    }
    return {
      x: point.x,
      y: point.y,
      width: editor.width,
      height: editor.height,
      editing: editor.editing
    }
  }
  function testCurrentDevice(kind) {
    const list = panel.deviceEntries(kind)
    for (let i = 0; i < list.length; i++) {
      if (list[i].current) {
        return panel.deviceLabel(list[i])
      }
    }
    return ""
  }
  function testAppNames() {
    return panel.appSnapshot.map(group => group.name)
  }
  function testAppOrder() {
    return Pins.apps.slice()
  }
  function testMoveApp(name, target) {
    const moved = Pins.reorderApp(name, target)
    if (panel.open) {
      panel.captureApps()
    }
    return moved
  }
  function testClearAlias(nodeName) {
    Aliases.setAlias(nodeName, "")
    return true
  }
  function testToggleStreamPin(app, rowIndex) {
    const cards = panel.appCards()
    for (let i = 0; i < cards.length; i++) {
      const card = cards[i]
      if (card && card.group && card.group.name === app) {
        const rows = card.group.rows
        let seen = -1
        for (let j = 0; j < rows.length; j++) {
          if (rows[j].separator === true) {
            continue
          }
          seen += 1
          if (seen === rowIndex) {
            Pins.toggleStream(rows[j].key)
            return true
          }
        }
        return false
      }
    }
    return false
  }
  function testPinApp(app) {
    const cards = panel.appCards()
    for (let i = 0; i < cards.length; i++) {
      const card = cards[i]
      if (card && card.group && card.group.name === app) {
        panel.toggleAppPin(app)
        return true
      }
    }
    return false
  }
  function testToggleSection(section) {
    panel.cancelEdits()
    if (section === "output") {
      panel.outputExpanded = !panel.outputExpanded
    } else if (section === "input") {
      panel.inputExpanded = !panel.inputExpanded
    } else if (section === "apps") {
      panel.appExpanded = !panel.appExpanded
    } else {
      return false
    }
    return true
  }
  function testSetSection(section, state) {
    panel.cancelEdits()
    const value = state === true
    if (section === "output") {
      panel.outputExpanded = value
    } else if (section === "input") {
      panel.inputExpanded = value
    } else if (section === "apps") {
      panel.appExpanded = value
    } else {
      return false
    }
    return true
  }
  function testSetApp(app, state) {
    const value = state === true
    const groups = panel.appSnapshot
    let found = false
    for (let i = 0; i < groups.length; i++) {
      if (groups[i].name === app) {
        found = true
        break
      }
    }
    if (!found) {
      return false
    }
    const map = {}
    for (const key in panel.appOverrides) {
      map[key] = panel.appOverrides[key]
    }
    if (value === panel.appExpanded) {
      delete map[app]
    } else {
      map[app] = value
    }
    panel.appOverrides = map
    return true
  }
  function testAppRows(app) {
    const cards = panel.appCards()
    for (let i = 0; i < cards.length; i++) {
      const card = cards[i]
      if (card && card.group && card.group.name === app) {
        const rows = card.group.rows
        const out = []
        for (let j = 0; j < rows.length; j++) {
          const row = rows[j]
          if (row.separator === true) {
            out.push({
              separator: true,
              shown: card.anyInputShown && card.anyOutputShown
            })
          } else {
            out.push({
              separator: false,
              key: row.key,
              label: row.name,
              kind: row.kind,
              pinned: Pins.isStreamPinned(row.key),
              shown: card.streamRowShown(row.key, row.node)
            })
          }
        }
        return out
      }
    }
    return null
  }
  function testRouteStream(app, rowIndex, targetText) {
    const cards = panel.appCards()
    let stream = null
    for (let i = 0; i < cards.length; i++) {
      const card = cards[i]
      if (card && card.group && card.group.name === app) {
        const rows = card.group.rows
        let seen = -1
        for (let j = 0; j < rows.length; j++) {
          if (rows[j].separator === true) {
            continue
          }
          seen += 1
          if (seen === rowIndex) {
            stream = rows[j].node
            break
          }
        }
      }
    }
    if (!stream) {
      return false
    }
    const list = panel.routeTargets(panel.streamKind(stream))
    let node = null
    if (targetText && targetText !== "Default") {
      for (let i = 0; i < list.length; i++) {
        if (Aliases.displayName(list[i]) === targetText || list[i].name === targetText) {
          node = list[i]
          break
        }
      }
      if (!node) {
        return false
      }
    }
    if (node) {
      Quickshell.execDetached([
        "pw-metadata",
        "-n",
        "default",
        String(stream.id),
        "target.object",
        node.name,
        "Spa:String"
      ])
    } else {
      Quickshell.execDetached([
        "pw-metadata",
        "-n",
        "default",
        "-d",
        String(stream.id),
        "target.object"
      ])
    }
    Audio.setStreamTarget(stream, node ? node.name : "")
    return true
  }
  function testFindEntry(kind, displayText) {
    const list = panel.deviceEntries(kind)
    for (let i = 0; i < list.length; i++) {
      if (panel.deviceLabel(list[i]) === displayText) {
        return list[i]
      }
    }
    return null
  }
  function testPinDevice(kind, displayText) {
    const entry = panel.testFindEntry(kind, displayText)
    if (!entry) {
      return false
    }
    panel.togglePin(kind, entry.name)
    return true
  }
  function testDefaultDevice(kind, displayText) {
    const entry = panel.testFindEntry(kind, displayText)
    if (!entry) {
      return false
    }
    panel.setDefault(kind, entry.node)
    return true
  }
}
