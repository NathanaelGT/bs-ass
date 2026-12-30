import QtQuick
import Quickshell
import "../../services"

QtObject {
  id: root

  function volumeState(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return "{\"enabled\":true,\"open\":false}"
    }
    const nameEditor = panel.activeNameEditor
    const percentEditor = panel.activePercentEditor
    const editor = nameEditor ? nameEditor : percentEditor
    return JSON.stringify({
      enabled: true,
      open: true,
      editing: editor !== null && editor !== undefined,
      editorKind: nameEditor ? "name" : (percentEditor ? "percent" : ""),
      displayText: editor ? (nameEditor ? editor.text : String(Math.round(editor.percent))) : "",
      draft: editor ? editor.testDraft : "",
      caret: editor ? editor.testCursorPosition : -1
    })
  }

  function deviceNames(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return "{\"enabled\":true,\"open\":false}"
    }
    const names = panel.testDeviceNames()
    names.enabled = true
    names.open = true
    return JSON.stringify(names)
  }

  function editorRect(text: string): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return "{\"enabled\":true,\"open\":false}"
    }
    const rect = panel.testEditorRect(text)
    if (!rect) {
      return "{\"enabled\":true,\"open\":true,\"found\":false}"
    }
    rect.enabled = true
    rect.open = true
    rect.found = true
    return JSON.stringify(rect)
  }

  function priorityOrder(kind: string): string {
    if (!TestDriver.active) {
      return "[]"
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return "[]"
    }
    return JSON.stringify(panel.testPriorityOrder(kind))
  }

  function priorityMove(kind: string, name: string, target: int): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return false
    }
    return panel.testPriorityMove(kind, name, target)
  }

  function appOrder(): string {
    if (!TestDriver.active) {
      return "[]"
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return "[]"
    }
    return JSON.stringify(panel.testAppOrder())
  }

  function appMove(name: string, target: int): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return false
    }
    return panel.testMoveApp(name, target)
  }

  function beginName(text: string): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return false
    }
    const editor = panel.testFindEditor(text)
    if (!editor) {
      return false
    }
    editor.begin()
    return true
  }

  function setDraft(text: string): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open || !panel.activeEditor) {
      return false
    }
    panel.activeEditor.testSetText(text)
    return true
  }

  function dispatch(x: real, y: real): string {
    if (!TestDriver.active) {
      return "disabled"
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return "no-panel"
    }
    return panel.testDispatch(x, y)
  }

  function commit(): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open || !panel.activeEditor) {
      return false
    }
    panel.activeEditor.testCommit()
    return true
  }

  function cancelEdit(): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open || !panel.activeEditor) {
      return false
    }
    panel.activeEditor.testCancel()
    return true
  }

  function beginDevicePercent(kind: string, text: string): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return false
    }
    const editor = panel.testFindDevicePercentEditor(kind, text)
    if (!editor) {
      return false
    }
    editor.begin()
    return true
  }

  function beginAppPercent(app: string, index: int): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return false
    }
    const editor = panel.testFindAppPercentEditor(app, index)
    if (!editor) {
      return false
    }
    editor.begin()
    return true
  }

  function devicePercentRect(kind: string, text: string): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return "{\"enabled\":true,\"open\":false}"
    }
    const rect = panel.testDevicePercentRect(kind, text)
    if (!rect) {
      return "{\"enabled\":true,\"open\":true,\"found\":false}"
    }
    rect.enabled = true
    rect.open = true
    rect.found = true
    return JSON.stringify(rect)
  }

  function appPercentRect(app: string, index: int): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return "{\"enabled\":true,\"open\":false}"
    }
    const rect = panel.testAppPercentRect(app, index)
    if (!rect) {
      return "{\"enabled\":true,\"open\":true,\"found\":false}"
    }
    rect.enabled = true
    rect.open = true
    rect.found = true
    return JSON.stringify(rect)
  }

  function nodeName(text: string): string {
    if (!TestDriver.active) {
      return ""
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return ""
    }
    return panel.testNodeName(text)
  }

  function clearAlias(node: string): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return false
    }
    return panel.testClearAlias(node)
  }
}
