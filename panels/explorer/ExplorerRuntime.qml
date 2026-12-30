import QtQuick
import Quickshell
import Quickshell.Io
import QtQml.WorkerScript
import "../../theme"
import "../../components"
import "../../services"
import "../../services/explorer"

Item {
  id: root

  property var host: null
  visible: false

  readonly property alias worker: sortWorker
  readonly property alias ansi: ansiText
  readonly property alias cache: previewCache
  readonly property alias watcher: dirWatcher
  readonly property alias flash: flashTimer
  readonly property alias preload: preloadTimer
  readonly property alias preloadSettle: preloadSettleTimer
  readonly property alias hover: hoverTimer
  readonly property alias pointer: pointerTimer
  readonly property alias metrics: tableMetrics
  readonly property alias tableFilter: tableFilterTimer
  readonly property alias preview: previewTimer
  readonly property alias slow: slowTimer
  readonly property alias parentSlow: parentSlowTimer
  readonly property alias previewSlow: previewSlowTimer
  readonly property alias jumpProcess: jumpProc
  readonly property alias zoxideProcess: zoxideProc

  WorkerScript {
    id: sortWorker

    source: "ExplorerSortWorker.js"
    onMessage: message => host.finishSortReply(message)
  }

  AnsiText {
    id: ansiText
  }

  PreviewCache {
    id: previewCache

    pinnedPath: host.previewTarget
    onDropped: record => {
      if (record.kind === "thumb") {
        record.pageFiles.forEach(file => {
          if (file) {
            ExplorerPreview.discardThumb(file)
          }
        })
      }
    }
  }

  DirWatcher {
    id: dirWatcher

    onChanged: path => host.refreshDir(path)
  }

  Connections {
    target: ExplorerDir

    function onCountReady(path, count) {
      host.receiveCount(path, count)
    }

    function onCountsProgressed() {
      host.requestVisibleCounts()
    }

    function onProbeReady(path, count) {
      host.receiveProbe(path, count)
    }
  }

  Connections {
    target: Panels

    function onExplorerRevealChanged() {
      if (host.open) {
        host.takeReveal()
      }
    }
  }

  Connections {
    target: ExplorerPreview

    function onMimeReady(token, path, code, text) {
      host.finishMime(token, path, code, text)
    }

    function onTextReady(token, path, code, text, lines, total) {
      host.finishText(token, path, code, text, lines, total)
    }

    function onSqliteReady(token, path, code, tables) {
      host.finishSqlite(token, path, code, tables)
    }

    function onThumbReady(token, path, code, file, page, pages) {
      host.finishThumb(token, path, code, file, page, pages)
    }

    function onConvertReady(token, path, tempPath, ok) {
      host.finishImageConvert(token, path, tempPath, ok)
    }
  }

  Connections {
    target: ExplorerArchive

    function onExtracted(path, file, error) {
      host.finishExtract(path, file, error)
    }
  }

  Connections {
    target: ExplorerTable

    function onRowsReady(token, code, rows) {
      host.finishTableRows(token, code, rows)
    }
  }

  Timer {
    id: flashTimer

    interval: 2200
    running: false
    onTriggered: host.flashText = ""
  }

  Timer {
    id: preloadTimer

    interval: 40
    running: false
    onTriggered: host.schedulePreloads()
  }

  Timer {
    id: preloadSettleTimer

    interval: 150
    running: false
    onTriggered: host.schedulePreloads()
  }

  Item {
    visible: false

    Repeater {
      model: host.preloadImages

      Image {
        required property string modelData

        width: 1
        height: 1
        source: modelData
        asynchronous: true
        cache: true
        fillMode: Image.PreserveAspectFit
        sourceSize.width: Math.max(1, Math.round(host.previewImageRef.width * 2))
      }
    }
  }

  Timer {
    id: hoverTimer

    interval: 80
    running: false
    onTriggered: host.preloadHovered()
  }

  Timer {
    id: pointerTimer

    interval: 80
    running: false
    onTriggered: host.schedulePreloads()
  }

  FontMetrics {
    id: tableMetrics

    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSizeSmall
  }

  Timer {
    id: tableFilterTimer

    interval: 300
    running: false
    onTriggered: host.applyTableFilter()
  }

  Timer {
    id: previewTimer

    interval: 120
    running: false
    onTriggered: host.loadPreview()
  }

  Timer {
    id: slowTimer

    interval: 150
    running: false
    onTriggered: if (host.loadingCurrent) {
      host.slowRead = true
    }
  }

  Timer {
    id: parentSlowTimer

    interval: 150
    running: false
    onTriggered: if (host.loadingParent) {
      host.slowParent = true
    }
  }

  Timer {
    id: previewSlowTimer

    interval: 150
    running: false
    onTriggered: if (host.loadingPreview) {
      host.slowPreview = true
    }
  }

  Process {
    id: jumpProc

    property string job: ""

    running: false
    stdout: StdioCollector {
      waitForEnd: true
    }
    stderr: StdioCollector {
      waitForEnd: true
    }
    onExited: code => host.finishBookmarkJump(code)
  }

  Process {
    id: zoxideProc

    property string job: ""
    property int exitCode: -1

    running: false
    stdout: StdioCollector {
      id: zoxideOut

      waitForEnd: true
    }
    stderr: StdioCollector {
      waitForEnd: true
    }
    onExited: code => {
      zoxideProc.exitCode = code
    }
    onRunningChanged: {
      if (!zoxideProc.running) {
        host.finishZoxideQuery(zoxideProc.exitCode, zoxideOut.text)
      }
    }
  }
}
