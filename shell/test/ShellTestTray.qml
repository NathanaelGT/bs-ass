import QtQuick
import Quickshell
import "../../services"
import Quickshell.Services.SystemTray

QtObject {
  id: root

  function trayActiveItems() {
    const all = SystemTray.items
    const values = all ? all.values : []
    const items = []
    for (let i = 0; i < values.length; i++) {
      if (values[i].status !== Status.Passive) {
        items.push(values[i])
      }
    }
    return items
  }

  function trayItems(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const values = trayActiveItems()
    const items = []
    for (let i = 0; i < values.length; i++) {
      items.push({
        index: i,
        id: values[i].id,
        title: values[i].title,
        hasMenu: values[i].hasMenu
      })
    }
    return JSON.stringify({
      enabled: true,
      items: items
    })
  }

  function trayOpen(index: int, screen: string): bool {
    if (!TestDriver.active) {
      return false
    }
    const item = trayActiveItems()[index]
    if (!item || !item.hasMenu) {
      return false
    }
    Panels.openTray(item, screen ? screen : "eDP-1")
    return true
  }

  function trayActivate(index: int): bool {
    if (!TestDriver.active) {
      return false
    }
    const item = trayActiveItems()[index]
    if (!item) {
      return false
    }
    TrayActions.activate(item)
    return true
  }

  function trayState(screen: string): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("tray", screen ? screen : "eDP-1")
    if (!panel || !panel.open) {
      return "{\"enabled\":true,\"open\":false}"
    }
    return JSON.stringify(panel.testTrayState())
  }

  function trayExpand(index: int, screen: string): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("tray", screen ? screen : "eDP-1")
    if (!panel || !panel.open) {
      return "{\"enabled\":true,\"open\":false}"
    }
    return JSON.stringify({
      enabled: true,
      open: true,
      expanded: panel.testTrayExpand(index)
    })
  }

  function trayInvoke(index: int, screen: string): string {
    if (!TestDriver.active) {
      return "disabled"
    }
    const panel = TestDriver.panel("tray", screen ? screen : "eDP-1")
    if (!panel || !panel.open) {
      return "no-panel"
    }
    return panel.testTrayInvoke(index)
  }

  function trayRowRect(index: int, screen: string): string {
    if (!TestDriver.active) {
      return "{}"
    }
    const panel = TestDriver.panel("tray", screen ? screen : "eDP-1")
    if (!panel || !panel.open) {
      return "{}"
    }
    const local = panel.testTrayRowRect(index)
    if (!local) {
      return "{}"
    }
    const mon = TestDriver.monitorRect(screen ? screen : "eDP-1")
    if (!mon) {
      return "{}"
    }
    return JSON.stringify({
      x: mon.x + Math.round(local.x),
      y: mon.y + Math.round(local.y),
      width: Math.round(local.width),
      height: Math.round(local.height),
      monitor: mon.name
    })
  }
}
