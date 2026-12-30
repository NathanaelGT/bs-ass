import QtQuick
import Quickshell.Bluetooth
import "../../bar/widgets"

QtObject {
  id: root

  property var panel: null

  function matchingDevices(predicate) {
    const out = []
    for (let i = 0; i < panel.allDevices.length; i++) {
      if (predicate(panel.allDevices[i])) {
        out.push(panel.allDevices[i])
      }
    }
    out.sort((a, b) => panel.sortNameOf(a).localeCompare(panel.sortNameOf(b)))
    return out
  }

  function sortNameOf(device) {
    const s = panel.sortNames[device.address]
    return s === undefined ? panel.nameOf(device) : s
  }

  function rebuildSortNames() {
    if (panel.interacting) {
      return
    }
    const next = {}
    for (let i = 0; i < panel.allDevices.length; i++) {
      next[panel.allDevices[i].address] = panel.nameOf(panel.allDevices[i])
    }
    panel.sortNames = next
  }

  function nameOf(device) {
    if (device.name && device.name.length > 0) {
      return device.name
    }
    return device.deviceName && device.deviceName.length > 0 ? device.deviceName : device.address
  }

  function findDevice(address) {
    for (let i = 0; i < panel.allDevices.length; i++) {
      if (panel.allDevices[i].address === address) {
        return panel.allDevices[i]
      }
    }
    return null
  }

  function glyphFor(device) {
    const icon = device.icon ? device.icon : ""
    if (icon.indexOf("audio") === 0) {
      return "headphones"
    }
    if (icon.indexOf("keyboard") >= 0) {
      return "keyboard"
    }
    if (icon.indexOf("mouse") >= 0) {
      return "devices"
    }
    if (icon.indexOf("input") === 0) {
      return "devices"
    }
    if (icon.indexOf("computer") === 0) {
      return "device-laptop"
    }
    if (icon.indexOf("phone") === 0) {
      return "devices"
    }
    return "bluetooth"
  }

  function batteryPct(device) {
    return Math.round((device.battery ? device.battery : 0) * 100)
  }

  function batteryGlyph(device) {
    const pct = panel.batteryPct(device)
    if (pct >= 80) {
      return "battery-4"
    }
    if (pct >= 55) {
      return "battery-3"
    }
    if (pct >= 30) {
      return "battery-2"
    }
    if (pct >= 10) {
      return "battery-1"
    }
    return "battery"
  }

  function busy(device) {
    if (!device) {
      return false
    }
    if (device.pairing) {
      return true
    }
    return device.state === BluetoothDeviceState.Connecting ||
      device.state === BluetoothDeviceState.Disconnecting
  }

  function failDevice(address) {
    if (!address) {
      return
    }
    panel.failed = address
    panel.workers.failedTimer.restart()
  }

  function clearFailure(address) {
    if (panel.failed === address) {
      panel.failed = ""
      panel.workers.failedTimer.stop()
    }
  }

  function rescan() {
    if (!panel.adapter || !panel.enabled) {
      return
    }
    panel.lastRefresh = Date.now()
    panel.workers.scanProc.running = true
  }

  function maybeRescan() {
    if (!panel.open || panel.scanning || Date.now() - panel.lastRefresh <= 5000) {
      return
    }
    panel.rescan()
  }

  function pairedOrBonded(device) {
    return !!device && (device.paired || device.bonded)
  }

  function activate(device) {
    if (!panel.pairedOrBonded(device)) {
      return false
    }
    panel.confirmRemove = ""
    panel.expanded = panel.expanded === device.address ? "" : device.address
    return true
  }

  function requestPair(device) {
    if (!device || panel.pairedOrBonded(device) || device.pairing) {
      return
    }
    panel.clearFailure(device.address)
    device.pair()
  }

  function requestRemove(device) {
    if (!device) {
      return
    }
    panel.expanded = ""
    panel.confirmAt = Date.now()
    panel.confirmRemove = panel.confirmRemove === device.address ? "" : device.address
  }

  function rowSection(address) {
    const device = panel.findDevice(address)
    if (!device) {
      return ""
    }
    if (device.connected) {
      return "connected"
    }
    return panel.pairedOrBonded(device) ? "paired" : "available"
  }

  function applySection(section, value) {
    if (section === "connected") {
      panel.connectedExpanded = value
    } else if (section === "paired") {
      panel.pairedExpanded = value
    } else if (section === "available") {
      panel.availableExpanded = value
    } else {
      return false
    }
    if (!value) {
      if (panel.expanded !== "" && panel.rowSection(panel.expanded) === section) {
        panel.expanded = ""
      }
      if (panel.confirmRemove !== "" && panel.rowSection(panel.confirmRemove) === section) {
        panel.confirmRemove = ""
      }
    }
    return true
  }

  function toggleSection(section) {
    return panel.applySection(section, !panel.sectionExpanded(section))
  }

  function sectionExpanded(section) {
    if (section === "connected") {
      return panel.connectedExpanded
    }
    if (section === "paired") {
      return panel.pairedExpanded
    }
    if (section === "available") {
      return panel.availableExpanded
    }
    return false
  }

  function toggleTrusted(device) {
    if (!device) {
      return false
    }
    device.trusted = !device.trusted
    return true
  }

  function toggleConnected(device) {
    if (!device) {
      return false
    }
    panel.activating = device.address
    panel.activatingIsConnect = !device.connected
    panel.clearFailure(device.address)
    panel.workers.activatingTimer.restart()
    if (device.connected) {
      device.disconnect()
    } else {
      device.connect()
    }
    return true
  }

  function testBluetoothState() {
    const names = list => list.map(d => panel.nameOf(d))
    const trusted = {}
    const battery = {}
    for (let i = 0; i < panel.allDevices.length; i++) {
      const device = panel.allDevices[i]
      trusted[panel.nameOf(device)] = device.trusted
      battery[panel.nameOf(device)] = device.batteryAvailable ? panel.batteryPct(device) : -1
    }
    return {
      enabled: panel.enabled,
      expanded: panel.expanded,
      confirm: panel.confirmRemove,
      activating: panel.activating,
      failed: panel.failed,
      scanning: panel.scanning,
      lastRefresh: panel.lastRefresh,
      connectedExpanded: panel.connectedExpanded,
      pairedExpanded: panel.pairedExpanded,
      availableExpanded: panel.availableExpanded,
      connected: names(panel.connectedDevices),
      paired: names(panel.pairedDevices),
      available: names(panel.availableDevices),
      trusted: trusted,
      battery: battery
    }
  }

  function testToggleSection(section) {
    return panel.toggleSection(section)
  }

  function testSetSection(section, state) {
    return panel.applySection(section, state === true)
  }

  function testToggleExpanded(address) {
    const device = panel.findDevice(address)
    if (!device) {
      return false
    }
    return panel.activate(device)
  }

  function testAskRemove(address) {
    const device = panel.findDevice(address)
    if (!device) {
      return false
    }
    panel.requestRemove(device)
    return true
  }

  function testConfirmRemove() {
    if (!panel.confirmRemove) {
      return false
    }
    const device = panel.findDevice(panel.confirmRemove)
    panel.confirmRemove = ""
    if (!device) {
      return false
    }
    device.forget()
    return true
  }

  function testCancelRemove() {
    if (!panel.confirmRemove) {
      return false
    }
    panel.confirmRemove = ""
    return true
  }

  function testToggleTrusted(address) {
    return panel.toggleTrusted(panel.findDevice(address))
  }

  function testToggleConnected(address) {
    return panel.toggleConnected(panel.findDevice(address))
  }
}
