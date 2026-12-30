pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import "BatteryBrightnessScripts.js" as Scripts
import "BatteryBrightnessLogic.js" as Logic

Singleton {
  id: root

  property real level: 0
  property real intLevel: 0
  property real extLevel: 0
  property real intBase: 0
  property real extBase: 0
  property bool intReadStale: false
  property bool extReadStale: false
  property bool lastTouchedInt: true
  property string lastTouchedScreen: ""
  property var ddcMap: ({})
  property alias dimmed: persisted.dimmed
  readonly property var preDim: JSON.parse(persisted.preDim)
  readonly property var dimDisplays: JSON.parse(persisted.dimDisplays)
  property bool roundTrip: false
  property bool pendingRestore: false
  property bool dimQueued: false
  property bool restoreQueued: false
  property int restoreSeq: 0
  property string restoreCancelPath: ""
  property bool notifyUpdate: false
  property var changeQueue: []
  property var intQueue: []

  signal updated

  function parseDetect(text) {
    return Scripts.parseDetect(text)
  }

  function clampLevel(v) {
    return Scripts.clampLevel(v)
  }

  function applyReading(text) {
    return Logic.applyReading(root, text)
  }

  function applyResult(text) {
    Logic.applyResult(root, runtime, Scripts, text)
  }

  function applyRefresh(text) {
    Logic.applyRefresh(root, text)
  }

  function rollBackInt() {
    Logic.rollBackInt(root)
  }

  function rollBackExt() {
    Logic.rollBackExt(root)
  }

  function readExt(display) {
    return Scripts.readExt(display)
  }

  function script(delta) {
    return Scripts.script(root.ddcMap, delta)
  }

  function refresh() {
    Logic.refresh(root, runtime, Scripts)
  }

  function detect() {
    Logic.detect(runtime)
  }

  function cancelRestore() {
    Logic.cancelRestore(root, runtime)
  }

  function change(delta) {
    Logic.change(root, runtime, Scripts, delta)
  }

  function changeExt(delta) {
    Logic.changeExt(root, runtime, Scripts, delta)
  }

  function syncInt() {
    Logic.syncInt(root, runtime, Scripts)
  }

  function enqueue(delta, ext) {
    Logic.enqueue(root, runtime, Scripts, delta, ext)
  }

  function runNext() {
    Logic.runNext(root, runtime, Scripts)
  }

  function runNextInt() {
    Logic.runNextInt(root, runtime, Scripts)
  }

  function cancelPrefix() {
    return Scripts.cancelPrefix(runtime.restoreP.running, root.restoreCancelPath)
  }

  function extScript(delta) {
    return Scripts.extScript(root.ddcMap, delta, root.cancelPrefix())
  }

  function intScript(delta) {
    return Scripts.intScript(delta, root.cancelPrefix())
  }

  function dimScript() {
    return Scripts.dimScript(root.ddcMap)
  }

  function restoreScript() {
    return Scripts.restoreScript(root.preDim, root.dimDisplays, root.restoreCancelPath)
  }

  function dim() {
    return Logic.dim(root, runtime, Scripts)
  }

  function revert() {
    return Logic.revert(root, runtime, Scripts)
  }

  function restore() {
    return Logic.restore(root, runtime, Scripts)
  }

  function applyDim(text) {
    Logic.applyDim(root, runtime, Scripts, text)
  }

  function applyRestored(line) {
    Logic.applyRestored(root, line)
  }

  function finishRestore() {
    Logic.finishRestore(root, runtime, Scripts)
  }

  function testRoundTrip() {
    return Logic.testRoundTrip(root, runtime, Scripts)
  }

  function testState() {
    return Logic.testState(root)
  }

  QtObject {
    id: runtime

    property var work: workProc
    property var intP: intProc
    property var intSync: intSyncProc
    property var refreshP: refreshProc
    property var dimP: dimProc
    property var restoreP: restoreProc
    property var roundTripT: roundTripTimer
    property var syncT: syncTimer
    property var watchdogT: procWatchdog
    property var retryT: retryTimer
    property var detectT: detectTimer
    property var detectP: detectProc
    property var store: persisted
    property var shell: Quickshell
  }

  PersistentProperties {
    id: persisted

    reloadableId: "brightness"

    property bool dimmed: false
    property string preDim: "{}"
    property string dimDisplays: "{}"
  }

  Process {
    id: detectProc
    command: ["bash", "-lc", "ddcutil detect --brief 2>/dev/null"]
    running: false
    stdout: StdioCollector {
      onStreamFinished: {
        root.ddcMap = root.parseDetect(text)
        root.refresh()
      }
    }
  }

  Process {
    id: workProc
    command: ["bash", "-lc", "true"]
    running: false
    stdout: StdioCollector {
      onStreamFinished: {
        if (text.trim() === "") {
          root.rollBackExt()
        }
        root.applyResult(text)
      }
    }
  }

  Process {
    id: intProc
    command: ["bash", "-lc", "true"]
    running: false
    stdout: StdioCollector {
      onStreamFinished: {
        if (text.trim() === "") {
          root.rollBackInt()
        }
        root.applyResult(text)
      }
    }
  }

  Process {
    id: intSyncProc
    command: ["bash", "-lc", "true"]
    running: false
    stdout: StdioCollector {
      onStreamFinished: root.applyResult(text)
    }
  }

  Process {
    id: refreshProc
    command: ["bash", "-lc", "true"]
    running: false
    stdout: StdioCollector {
      onStreamFinished: root.applyRefresh(text)
    }
  }

  Process {
    id: dimProc
    command: ["bash", "-lc", "true"]
    running: false
    stdout: StdioCollector {
      onStreamFinished: root.applyDim(text)
    }
  }

  Process {
    id: restoreProc
    command: ["bash", "-lc", "true"]
    running: false
    stdout: SplitParser {
      onRead: line => root.applyRestored(line)
    }
    onExited: root.finishRestore()
  }

  Timer {
    id: roundTripTimer
    interval: 4000
    running: false
    onTriggered: root.restore()
  }

  Timer {
    id: syncTimer

    interval: 300
    running: false
    onTriggered: {
      if (root.intQueue.length === 0) {
        root.syncInt()
      }
    }
  }

  Timer {
    id: procWatchdog

    interval: 10000
    repeat: true
    running: dimProc.running || restoreProc.running
    onTriggered: {
      if (restoreProc.running) {
        restoreProc.running = false
        restore()
      } else if (dimProc.running) {
        dimProc.running = false
        dim()
      }
    }
  }

  Timer {
    id: retryTimer

    interval: 2500
    running: false
    onTriggered: {
      if (root.restoreQueued) {
        root.restoreQueued = false
        root.restore()
      } else if (root.dimQueued) {
        root.dimQueued = false
        root.dim()
      }
    }
  }

  Timer {
    id: detectTimer

    interval: 1500
    running: true
    onTriggered: {
      if (dimProc.running || restoreProc.running || workProc.running) {
        detectTimer.restart()
        return
      }
      root.detect()
    }
  }

  Connections {
    target: Quickshell

    function onScreensChanged() {
      detectTimer.restart()
    }
  }
}
