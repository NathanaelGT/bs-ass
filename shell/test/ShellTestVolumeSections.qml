import QtQuick
import Quickshell
import "../../services"

QtObject {
  id: root

  function toggleSection(section: string): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return false
    }
    return panel.testToggleSection(section)
  }

  function setSectionExpanded(section: string, state: bool): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return false
    }
    return panel.testSetSection(section, state)
  }

  function setAppExpanded(app: string, state: bool): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return false
    }
    return panel.testSetApp(app, state)
  }

  function appRows(app: string): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return "{\"enabled\":true,\"open\":false}"
    }
    const rows = panel.testAppRows(app)
    if (!rows) {
      return "{\"enabled\":true,\"open\":true,\"found\":false}"
    }
    return JSON.stringify({
      enabled: true,
      open: true,
      found: true,
      rows: rows
    })
  }

  function routeStream(app: string, index: int, target: string): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return false
    }
    return panel.testRouteStream(app, index, target)
  }

  function toggleApp(name: string): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return false
    }
    panel.toggleApp(name)
    return true
  }

  function pinDevice(kind: string, text: string): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return false
    }
    return panel.testPinDevice(kind, text)
  }

  function defaultDevice(kind: string, text: string): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return false
    }
    return panel.testDefaultDevice(kind, text)
  }

  function currentDevice(kind: string): string {
    if (!TestDriver.active) {
      return ""
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return ""
    }
    return panel.testCurrentDevice(kind)
  }

  function appNames(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return "{\"enabled\":true,\"open\":false}"
    }
    const names = panel.testAppNames()
    return JSON.stringify({
      enabled: true,
      open: true,
      apps: names
    })
  }

  function toggleStreamPin(app: string, index: int): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return false
    }
    return panel.testToggleStreamPin(app, index)
  }

  function pinApp(app: string): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("volume")
    if (!panel || !panel.open) {
      return false
    }
    return panel.testPinApp(app)
  }
}
