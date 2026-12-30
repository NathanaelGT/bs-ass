import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
  id: root

  property var host

  function loadState() {
    stateView.reload()
  }

  function saveState() {
    saveTimer.restart()
  }

  function doSaveState() {
    const obj = {
      playSource: root.host.playSource,
      weightedRandom: root.host.weightedRandom,
      lastTab: root.host.lastTab
    }
    const json = JSON.stringify(obj)
    stateWriter.command = [
      "sh",
      "-c",
      "mkdir -p '" + root.host.stateFile.substring(0, root.host.stateFile.lastIndexOf("/"))
        + "' && printf '%s' '" + json.replace(/'/g, "'\\''")
        + "' > '" + root.host.stateFile + ".tmp' && mv '"
        + root.host.stateFile + ".tmp' '" + root.host.stateFile + "'"
    ]
    stateWriter.running = true
  }

  Component.onCompleted: mkdirProc.running = true

  property Timer saveTimer: Timer {
    interval: 400
    repeat: false
    onTriggered: root.host.doSaveState()
  }

  property Process mkdirProc: Process {

    command: [
      "sh",
      "-c",
      "mkdir -p '" + root.host.cacheDir + "' '"
        + root.host.stateFile.substring(0, root.host.stateFile.lastIndexOf("/"))
        + "' && find '" + root.host.cacheDir
        + "' -name 'track-*.img' \\( -mtime +60 -o -empty \\) -delete"
    ]
    running: false
  }

  property Process stateWriter: Process {

    running: false
  }

  property FileView stateView: FileView {

    path: root.host.stateFile
    watchChanges: false
    onLoaded: {
      try {
        const obj = JSON.parse(text())
        root.host.playSource = obj.playSource || ""
        root.host.weightedRandom = !!obj.weightedRandom
        root.host.lastTab = obj.lastTab || 0
      } catch (e) {}
    }
    onLoadFailed: error => {}
  }
}
