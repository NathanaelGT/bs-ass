import QtQuick
import Quickshell
import Quickshell.Io
import "BatteryCollect.js" as BatteryCollect
import "BatteryProcParse.js" as BatteryProcParse

Item {
  id: root

  property var host: null
  property var menu: null
  property var card: null

  readonly property var followUpTimer: procFollowUp
  readonly property var killProcess: procKillProc
  readonly property var cmdProcess: procCmdProc
  readonly property var stateProcess: procStateProc

  visible: false
  width: 0
  height: 0

  function refresh(stateRoot) {
    if (collectProc.running) {
      collectProc.requeue = true
      return
    }
    collectProc.gen = stateRoot.procGen
    collectProc.requeue = false
    collectProc.command = ["bash", "-lc", BatteryCollect.collectScript()]
    collectProc.running = true
  }

  function refreshProcs(stateRoot) {
    if (procProc.running) {
      procProc.requeue = true
      return
    }
    procProc.gen = stateRoot.procGen
    procProc.requeue = false
    procProc.command = ["bash", Quickshell.shellDir + "/services/procstats.sh",
      String(Quickshell.processId)]
    procProc.running = true
  }

  function refreshGpu(stateRoot) {
    if (gpuProc.running) {
      gpuProc.requeue = true
      return
    }
    gpuProc.gen = stateRoot.procGen
    gpuProc.requeue = false
    gpuProc.command = ["bash", Quickshell.shellDir + "/services/nvstats.sh"]
    gpuProc.running = true
  }

  function resetState(stateRoot) {
    stateRoot.procGen++
    stateRoot.primed = false
    stateRoot.procFill = null
    stateRoot.memPage = 0
    refresh(stateRoot)
    stateRoot.procPrev = ({})
    stateRoot.procTs = 0
    stateRoot.procRaw = []
    stateRoot.procGpu = ({})
    stateRoot.procGroupPids = ({})
    stateRoot.procExpanded = ({})
    stateRoot.procGames = ({})
    stateRoot.procNcpu = 1
    stateRoot.gpuUsage = 0
    stateRoot.gpuTemp = 0
    stateRoot.gpuWatt = 0
    stateRoot.gpuVramUsed = 0
    stateRoot.gpuVramTotal = 0
    stateRoot.gpuClock = ""
    stateRoot.gpuPstate = ""
    card.setFilterText("")
    stateRoot.procFilter = ""
    refreshProcs(stateRoot)
    refreshGpu(stateRoot)
  }

  Process {
    id: collectProc

    property int gen: 0
    property bool requeue: false

    running: false
    onExited: if (collectProc.requeue) {
      collectProc.requeue = false
      if (host.open) {
        Qt.callLater(() => host.refresh())
      }
    }
    stdout: StdioCollector {
      onStreamFinished: if (collectProc.gen === host.procGen) {
        BatteryCollect.parseStats(host, text)
      }
    }
  }

  Process {
    id: procProc

    property int gen: 0
    property bool requeue: false

    running: false
    onExited: if (procProc.requeue) {
      procProc.requeue = false
      if (host.open) {
        Qt.callLater(() => host.refreshProcs())
      }
    }
    stdout: StdioCollector {
      onStreamFinished: if (procProc.gen === host.procGen) {
        BatteryProcParse.parseProcs(host, text, procFollowUp)
      }
    }
  }

  Process {
    id: gpuProc

    property int gen: 0
    property bool requeue: false

    running: false
    onExited: if (gpuProc.requeue) {
      gpuProc.requeue = false
      if (host.open) {
        Qt.callLater(() => host.refreshGpu())
      }
    }
    stdout: StdioCollector {
      onStreamFinished: if (gpuProc.gen === host.procGen) {
        BatteryProcParse.parseGpu(host, text)
      }
    }
  }

  Connections {
    target: host

    function onOpenChanged() {
      if (host.open) {
        host.resetState()
      } else {
        menu.close()
      }
    }

    function onScrolled() {
      menu.close()
    }
  }

  Process {
    id: procStateProc

    property int queriedPid: 0
    property int queuedPid: 0

    running: false
    onExited: if (procStateProc.queuedPid !== 0) {
      Qt.callLater(() => host.procStateQuery(procStateProc.queuedPid))
    }
    stdout: StdioCollector {
      onStreamFinished: if (procStateProc.queriedPid === host.procMenuPid) {
        host.procMenuStopped = host.procStateStopped(text)
      }
    }
  }

  Process {
    id: procKillProc

    property string target: ""

    running: false
    onExited: code => {
      if (code !== 0) {
        const message = procKillProc.target.length > 0
          ? "Failed to signal " + procKillProc.target
          : "Failed to signal process"
        Quickshell.execDetached(["notify-send", "-a", "opencode", "-u", "normal",
          "opencode", message])
      }
    }
  }

  Process {
    id: procCmdProc

    running: false
    stdout: StdioCollector {
      onStreamFinished: {
        const t = text.trim()
        if (t.length > 0) {
          host.procCopy(t)
        }
      }
    }
  }

  FrameAnimation {
    running: host ? host.procFill !== null : false
    onTriggered: host.fillProcModel()
  }

  Timer {
    id: procTimer

    interval: 1000
    running: host ? host.open : false
    repeat: true
    onTriggered: host.refreshProcs()
  }

  Timer {
    id: procFollowUp

    interval: 250
    running: false
    repeat: false
    onTriggered: if (host && host.open) {
      host.refreshProcs()
    }
  }

  Timer {
    id: gpuTimer

    interval: 1000
    running: host ? host.open : false
    repeat: true
    onTriggered: host.refreshGpu()
  }

  Timer {
    id: refreshTimer

    interval: 1000
    running: host ? host.open : false
    repeat: true
    onTriggered: host.refresh()
  }
}
