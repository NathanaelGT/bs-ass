import QtQuick
import Quickshell
import Quickshell.Io

Item {
  id: root

  property var host: null

  function startBlurRestore() {
    blurRestoreAnim.startRestore()
  }

  function startSuspend() {
    suspendProc.running = true
  }

  function restartBlackout() {
    blackoutTimer.restart()
  }

  function restartDark() {
    darkTimer.restart()
  }

  Timer {
    id: blurRestoreAnim

    interval: 50
    repeat: true
    property int step: 0
    readonly property int steps: 9

    function startRestore() {
      step = 0
      restart()
    }

    onTriggered: {
      if (host.sessionLocked || host.previewActive) {
        stop()
        step = 0
        return
      }
      step += 1
      if (step >= steps) {
        stop()
        step = 0
        host.restoreBlur()
        return
      }
      const size = Math.max(0, Math.round(host.blurLockSize * (1 - step / steps)))
      Quickshell.execDetached(["hyprctl", "eval",
        "hl.config({ decoration = { blur = { size = " + size + " } } })"])
    }
  }

  Timer {
    id: blackoutTimer

    interval: 700

    onTriggered: {
      host.engage()
      suspendProc.running = true
    }
  }

  Timer {
    id: darkTimer

    interval: 700

    onTriggered: host.ensureDark()
  }

  Process {
    id: suspendProc

    command: ["systemctl", "suspend"]

    onExited: exitCode => {
      if (exitCode !== 0) {
        host.suspending = false
        host.blackout = false
        Quickshell.execDetached(["notify-send", "-a", "opencode", "-u", "critical",
          "opencode", "Suspend refused or failed"])
      }
    }
  }

  Process {
    id: sleepWatch

    running: true
    command: ["dbus-monitor", "--system",
      "type='signal',interface='org.freedesktop.login1.Manager',member='PrepareForSleep'"]

    stdout: SplitParser {
      onRead: line => {
        if (line.trim() === "boolean false") {
          host.suspending = false
          if (host.stayDark) {
            host.ensureDark()
          } else {
            host.blackout = false
          }
          refocusTimer.restart()
        }
      }
    }
  }

  Timer {
    id: refocusTimer

    interval: 300

    onTriggered: if (host.sessionLocked) {
      host.refocusRequested()
    }
  }

  Process {
    id: capsProc

    stdout: StdioCollector {
      id: capsOut

      onStreamFinished: host.capsLock = capsOut.text.trim() === "1"
    }
  }

  function readCaps() {
    capsProc.command = ["bash", "-c",
      "v=0; for f in /sys/class/leds/*::capslock/brightness; do [ -r \"$f\" ] " +
        "&& [ \"$(cat \"$f\")\" != \"0\" ] && v=1; done; echo $v"]
    capsProc.running = true
  }
}
