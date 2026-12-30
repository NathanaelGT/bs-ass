import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
  id: root

  property var panel: null

  property Process qrProc: Process {
    id: qrProcItem
    running: false
    stdout: SplitParser {
      onRead: data => panel.scanLine(data)
    }
    onExited: code => panel.scanProcExited(code)
  }
  property Timer scanFailTimer: Timer {
    id: scanFailTimerItem
    interval: 600
    running: false
    onTriggered: if (panel.scanOpen && panel.scanPhase === "scanning" && !qrProcItem.running) {
      panel.scanPhase = "missing"
      panel.scanStatus = "Decoder missing"
    }
  }
  property Process decodeProc: Process {
    id: decodeProcItem
    running: false
    stdout: SplitParser {
      onRead: data => panel.decodeLine(data)
    }
  }
  property Process joinProc: Process {
    id: joinProcItem
    running: false
    stderr: StdioCollector {
      id: joinErr
    }
    onExited: code => {
      if (!panel.joinInFlight) {
        return
      }
      const reason = joinErr.text.trim()
      if (code === 0) {
        panel.joinInFlight = false
        joinWatchdogItem.stop()
        if (panel.scanParsed && panel.scanParsed.psk !== "") {
          panel.storePsk(panel.scanTarget, panel.scanParsed.psk)
        }
        panel.queryAutoConnect()
        panel.closeScanCard()
        return
      }
      panel.joinFailed(reason !== "" ? reason : "unknown error")
    }
  }
  property Timer joinWatchdog: Timer {
    id: joinWatchdogItem
    interval: 45000
    running: false
    onTriggered: if (panel.joinInFlight) {
      if (joinProcItem.running) {
        joinProcItem.running = false
      }
      panel.joinFailed("timed out")
    }
  }
  property Process scanProc: Process {
    id: scanProcItem
    running: false
    onExited: {
      panel.scanning = false
      panel.scanInFlight = false
      panel.lastRefresh = Date.now()
      panel.rebuildSortStrength()
    }
  }
  property Timer scanWatchdog: Timer {
    id: scanWatchdogItem
    interval: 10000
    running: false
    onTriggered: if (panel.scanInFlight && !scanProcItem.running) {
      panel.scanning = false
      panel.scanInFlight = false
      panel.rebuildSortStrength()
    }
  }
  property Connections panelWatcher: Connections {
    target: panel
    function onOpenChanged() {
      if (!panel.open) {
        panel.closeScanCard()
      }
    }
    function onShownChanged() {
      if (!panel.shown && panel.device) {
        panel.device.scannerEnabled = false
      }
    }
  }
  property Process queryProc: Process {
    id: queryProcItem
    running: false
    stdout: StdioCollector {
      onStreamFinished: {
        const next = {}
        const lines = text.split("\n")
        for (let i = 0; i < lines.length; i++) {
          const m = lines[i].match(/^(.*):(yes|no)$/)
          if (m) {
            next[m[1].replace(/\\:/g, ":")] = m[2] === "yes"
          }
        }
        panel.autoConnect = next
      }
    }
    onExited: {
      if (panel.queryPending) {
        panel.queryPending = false
        panel.queryAutoConnect()
      }
    }
  }
  property Process modifyProc: Process {
    id: modifyProcItem
    running: false
    onExited: {
      panel.modifyInFlight = false
      panel.pumpModify()
      panel.queryAutoConnect()
    }
  }
  property Timer modifyWatchdog: Timer {
    id: modifyWatchdogItem
    interval: 10000
    running: false
    onTriggered: if (panel.modifyInFlight && !modifyProcItem.running) {
      panel.modifyInFlight = false
      panel.queryAutoConnect()
    }
  }
  property Process pskProc: Process {
    id: pskProcItem
    running: false
    property string target: ""
    property string output: ""
    stdout: StdioCollector {
      onStreamFinished: pskProcItem.output = text
    }
    onExited: {
      panel.pskInFlight = false
      panel.storePsk(pskProcItem.target, pskProcItem.output)
      panel.pumpPsk()
    }
  }
  property Timer pskWatchdog: Timer {
    id: pskWatchdogItem
    interval: 10000
    running: false
    onTriggered: if (panel.pskInFlight && !pskProcItem.running) {
      panel.pskInFlight = false
      panel.pumpPsk()
    }
  }
  property Timer activatingTimer: Timer {
    id: activatingTimerItem
    interval: 30000
    onTriggered: panel.activating = ""
  }
}
