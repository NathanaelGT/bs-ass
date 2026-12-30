pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "ExplorerPreviewLogic.js" as PreviewSvc

Singleton {
  id: root

  signal mimeReady(var token, string path, int code, string text)
  signal textReady(var token, string path, int code, string text, int lines, int total)
  signal thumbReady(var token, string path, int code, string file, int page, int pages)
  signal sqliteReady(var token, string path, int code, var tables)
  signal convertReady(var token, string path, string tempPath, bool ok)

  readonly property int lineChars: 400
  readonly property string thumbDir: "/tmp/quickshell/explorer-thumbs-" +
    Quickshell.processId + "-" + Date.now()
  readonly property string thumbScript: Quickshell.shellDir + "/services/explorer-thumb.sh"
  readonly property string sqliteScript: Quickshell.shellDir + "/services/explorer-sqlite.sh"
  property int thumbSeq: 0

  property var jobQueue: []
  property var pendingConvert: null
  property string tempPath: ""
  property bool tempActive: false

  readonly property var knownMimes: PreviewSvc.knownMimes

  function knownMime(path) {
    const cut = path.lastIndexOf(".")
    if (cut <= path.lastIndexOf("/") + 1) {
      return ""
    }
    return root.knownMimes[path.slice(cut + 1).toLowerCase()] || ""
  }

  function mimeCommand(path) {
    return PreviewSvc.mimeCommand(path)
  }

  function textCommand(path, lines, count) {
    return PreviewSvc.textCommand(path, lines, count, root.lineChars)
  }

  function requestMime(path, token, preload) {
    root.enqueue("mime", path, token, preload === true)
  }

  function requestText(path, token, preload, lines, count) {
    root.enqueue("text", path, token, preload === true, {
      lines: lines,
      count: count === true
    })
  }

  function requestThumb(source, path, token, preload, width, height, page) {
    root.enqueue("thumb", path, token, preload === true, {
      source: source,
      width: width,
      height: height,
      page: page || 1
    })
  }

  function requestSqlite(path, token, preload) {
    root.enqueue("sqlite", path, token, preload === true)
  }

  function discardThumb(file) {
    Quickshell.execDetached(["rm", "-f", "--", file])
  }

  function enqueue(kind, path, token, preload, options) {
    if (!preload) {
      root.jobQueue = root.jobQueue.filter(job => job.preload)
    }
    root.jobQueue.push({
      kind: kind,
      path: path,
      token: token,
      preload: preload,
      options: options || {}
    })
    root.pumpJob()
  }

  function clearPending() {
    root.jobQueue = root.jobQueue.filter(job => job.preload)
  }

  function clearPreloads() {
    root.jobQueue = root.jobQueue.filter(job => !job.preload)
  }

  function pumpJob() {
    root.startJob("mime", mimeProc)
    root.startJob("text", textProc)
    root.startJob("thumb", thumbProc)
    root.startJob("sqlite", sqliteProc)
  }

  function startJob(kind, proc) {
    if (proc.job) {
      return
    }
    let next = -1
    for (let i = 0; i < root.jobQueue.length; i++) {
      const candidate = root.jobQueue[i]
      if (candidate.kind !== kind) {
        continue
      }
      if (next < 0) {
        next = i
      }
      if (!candidate.preload) {
        next = i
        break
      }
    }
    if (next < 0) {
      return
    }
    const job = root.jobQueue.splice(next, 1)[0]
    const known = kind === "mime" ? root.knownMime(job.path) : ""
    if (known.length > 0) {
      root.mimeReady(job.token, job.path, 0, known)
      root.startJob(kind, proc)
      return
    }
    proc.job = job
    if (kind === "mime") {
      proc.command = root.mimeCommand(ExplorerArchive.sourcePath(job.path))
    } else if (kind === "thumb") {
      root.thumbSeq += 1
      job.file = root.thumbDir + "/" + root.thumbSeq + ".webp"
      proc.command = PreviewSvc.thumbCommand(
        root.thumbScript, job.options.source,
        ExplorerArchive.sourcePath(job.path), job.file,
        job.options.width, job.options.height, job.options.page
      )
    } else if (kind === "sqlite") {
      proc.command = [root.sqliteScript, ExplorerArchive.sourcePath(job.path)]
    } else {
      proc.command = root.textCommand(
        ExplorerArchive.sourcePath(job.path),
        job.options.lines, job.options.count
      )
    }
    proc.running = true
  }

  function finishMime(code, text) {
    const job = mimeProc.job
    mimeProc.job = null
    if (job) {
      root.mimeReady(job.token, job.path, code, text)
    }
    root.pumpJob()
  }

  function finishText(code, text) {
    const job = textProc.job
    textProc.job = null
    if (job) {
      const cut = job.options.count ? text.indexOf("\n") : -1
      const total = cut >= 0 ? parseInt(text.slice(0, cut)) : -1
      const body = cut >= 0 ? text.slice(cut + 1) : text
      root.textReady(job.token, job.path, code, body, job.options.lines, total)
    }
    root.pumpJob()
  }

  function finishThumb(code, text) {
    const job = thumbProc.job
    thumbProc.job = null
    if (job) {
      if (code !== 0) {
        root.discardThumb(job.file)
      }
      const file = code === 0 ? job.file : ""
      const pages = Math.max(1, parseInt(text) || 1)
      root.thumbReady(job.token, job.path, code, file, job.options.page, pages)
    }
    root.pumpJob()
  }

  function finishSqlite(code, text) {
    const job = sqliteProc.job
    sqliteProc.job = null
    if (job) {
      const tables = code === 0 ? text.split("\x1e")
        .filter(record => record.length > 0)
        .map(record => {
          const fields = record.split("\x1f")
          return {
            type: fields[0],
            name: fields[1],
            count: parseInt(fields[2]),
            withoutRowid: fields[3] === "1",
            columns: root.parseColumns(fields[4])
          }
        }) : []
      root.sqliteReady(job.token, job.path, code, tables)
    }
    root.pumpJob()
  }

  function parseColumns(text) {
    return PreviewSvc.parseColumns(text)
  }

  function tempPathFor(screenId) {
    return PreviewSvc.tempPathFor(Quickshell.processId, screenId)
  }

  function convert(path, token, screenId) {
    root.pendingConvert = {
      path: path,
      token: token,
      tempPath: root.tempPathFor(screenId)
    }
    root.pumpConvert()
  }

  function clearConvertQueue() {
    root.pendingConvert = null
  }

  function pumpConvert() {
    if (convertProc.running) {
      return
    }
    const job = root.pendingConvert
    root.pendingConvert = null
    if (!job) {
      return
    }
    convertProc.job = job
    convertProc.command = PreviewSvc.convertCommand(
      ExplorerArchive.sourcePath(job.path), job.tempPath
    )
    root.tempPath = job.tempPath
    root.tempActive = true
    convertProc.running = true
  }

  function finishConvert(code) {
    const job = convertProc.job
    convertProc.job = null
    if (job) {
      root.convertReady(job.token, job.path, job.tempPath, code === 0)
    }
    root.pumpConvert()
  }

  function stopConvert() {
    root.pendingConvert = null
    if (convertProc.running) {
      convertProc.running = false
    }
    root.discardTemp()
    tempCleanTimer.restart()
  }

  function discardTemp() {
    if (!root.tempActive) {
      return
    }
    Quickshell.execDetached(["rm", "-f", "--", root.tempPath])
    root.tempActive = false
  }

  function discardTempNow() {
    Quickshell.execDetached(["rm", "-f", "--", root.tempPath])
    root.tempActive = false
  }

  Component.onCompleted: Quickshell.execDetached(
    PreviewSvc.cleanupCommand(String(Quickshell.processId), root.thumbDir)
  )

  Timer {
    id: tempCleanTimer

    interval: 250
    running: false
    onTriggered: root.discardTempNow()
  }

  Process {
    id: mimeProc

    property var job: null

    running: false
    stdout: StdioCollector {
      id: mimeOut

      waitForEnd: true
    }
    stderr: StdioCollector {
      waitForEnd: true
    }
    onExited: code => root.finishMime(code, mimeOut.text)
  }

  Process {
    id: textProc

    property var job: null

    running: false
    environment: ({
        "COLORTERM": "truecolor"
      })
    stdout: StdioCollector {
      id: textOut

      waitForEnd: true
    }
    stderr: StdioCollector {
      waitForEnd: true
    }
    onExited: code => root.finishText(code, textOut.text)
  }

  Process {
    id: thumbProc

    property var job: null

    running: false
    stdout: StdioCollector {
      id: thumbOut

      waitForEnd: true
    }
    stderr: StdioCollector {
      waitForEnd: true
    }
    onExited: code => root.finishThumb(code, thumbOut.text)
  }

  Process {
    id: sqliteProc

    property var job: null

    running: false
    stdout: StdioCollector {
      id: sqliteOut

      waitForEnd: true
    }
    stderr: StdioCollector {
      waitForEnd: true
    }
    onExited: code => root.finishSqlite(code, sqliteOut.text)
  }

  Process {
    id: convertProc

    property var job: null

    running: false
    stdout: StdioCollector {
      waitForEnd: true
    }
    stderr: StdioCollector {
      waitForEnd: true
    }
    onExited: code => root.finishConvert(code)
  }
}
