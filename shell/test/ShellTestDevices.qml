import QtQuick
import Quickshell
import "../../services"
import "../../drivers"

QtObject {
  id: root

  function devicesState(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("devices")
    if (!panel || !panel.open) {
      return "{\"enabled\":true,\"open\":false}"
    }
    const state = panel.testDevicesState()
    state.enabled = true
    state.open = true
    return JSON.stringify(state)
  }

  function devicesAction(key: string, action: string): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("devices")
    if (!panel || !panel.open) {
      return false
    }
    return panel.runAction(key, action)
  }

  function devicesEdit(key: string, action: string, value: string): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("devices")
    if (!panel || !panel.open) {
      return false
    }
    return panel.editAction(key, action, value)
  }

  function devicesDrop(key: string, url: string, imageName: string, linkTarget: string): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("devices")
    if (!panel || !panel.open) {
      return false
    }
    return panel.dropOn(key, [url], imageName, null, linkTarget)
  }

  function devicesRefresh(): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("devices")
    if (!panel || !panel.open) {
      return false
    }
    Drivers.refreshAll(ConnectedDevices.devices)
    return true
  }

  function headphoneParkState(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    return JSON.stringify({
      enabled: true,
      trigger: HeadphonePark.trigger,
      connected: HeadphonePark.headphonesConnected,
      parkedMode: RedmiHeadphones.parkedMode,
      parkStep: RedmiHeadphones.parkStep,
      mode: RedmiHeadphones.mode,
      error: RedmiHeadphones.error
    })
  }

  function headphonePark(trigger: string): bool {
    if (!TestDriver.active || (trigger !== "lock" && trigger !== "screen")) {
      return false
    }
    HeadphonePark.park(trigger)
    return true
  }

  function headphoneRestore(trigger: string): bool {
    if (!TestDriver.active) {
      return false
    }
    HeadphonePark.restore(trigger)
    return true
  }

  function bluetoothState(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("bluetooth")
    if (!panel || !panel.open) {
      return "{\"enabled\":true,\"open\":false}"
    }
    const state = panel.testBluetoothState()
    state.enabled = true
    state.open = true
    return JSON.stringify(state)
  }

  function bluetoothSectionToggle(section: string): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("bluetooth")
    if (!panel || !panel.open) {
      return false
    }
    return panel.testToggleSection(section)
  }

  function bluetoothSectionSet(section: string, state: bool): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("bluetooth")
    if (!panel || !panel.open) {
      return false
    }
    return panel.testSetSection(section, state)
  }

  function bluetoothExpand(address: string): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("bluetooth")
    if (!panel || !panel.open) {
      return false
    }
    return panel.testToggleExpanded(address)
  }

  function bluetoothRemoveAsk(address: string): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("bluetooth")
    if (!panel || !panel.open) {
      return false
    }
    return panel.testAskRemove(address)
  }

  function bluetoothRemoveConfirm(): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("bluetooth")
    if (!panel || !panel.open) {
      return false
    }
    return panel.testConfirmRemove()
  }

  function bluetoothRemoveCancel(): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("bluetooth")
    if (!panel || !panel.open) {
      return false
    }
    return panel.testCancelRemove()
  }

  function bluetoothTrusted(address: string): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("bluetooth")
    if (!panel || !panel.open) {
      return false
    }
    return panel.testToggleTrusted(address)
  }

  function bluetoothConnected(address: string): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("bluetooth")
    if (!panel || !panel.open) {
      return false
    }
    return panel.testToggleConnected(address)
  }
}
