import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
  id: root

  property var panel: null

  property Connections panelWatcher: Connections {
    target: panel

    function onEnabledChanged() {
      if (!panel.open) {
        return
      }
      if (panel.enabled) {
        panel.rescan()
      } else {
        panel.expanded = ""
        panel.confirmRemove = ""
        panel.activating = ""
        activatingTimerItem.stop()
        scanProcItem.running = false
      }
    }
  }

  property Connections adapterWatcher: Connections {
    target: panel.adapter

    function onDiscoveringChanged() {
      if (!panel.open || !panel.enabled || panel.adapter.discovering || !scanProcItem.running) {
        return
      }
      scanProcItem.running = false
      scanProcItem.running = true
    }
  }

  property Process scanProc: Process {
    id: scanProcItem

    running: false
    command: ["bash", "-lc", "exec bluetoothctl --timeout 3600 scan on >/dev/null 2>&1"]

    onExited: Qt.callLater(panel.maybeRescan)
  }

  property Timer activatingTimer: Timer {
    id: activatingTimerItem

    interval: 30000
    onTriggered: panel.activating = ""
  }

  property Timer scanWatchdog: Timer {
    id: scanWatchdogItem

    interval: 5000
    running: scanProcItem.running
    onTriggered: if (
      panel.open && panel.enabled && panel.adapter &&
      !panel.adapter.discovering && scanProcItem.running
    ) {
      scanProcItem.running = false
      scanProcItem.running = true
    }
  }

  property Timer failedTimer: Timer {
    id: failedTimerItem

    interval: 4000
    onTriggered: panel.failed = ""
  }
}
