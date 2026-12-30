pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "ExplorerArchiveLogic.js" as ArchiveSvc

Singleton {
  id: root

  signal indexed(string archive)
  signal extracted(string path, string file, string error)

  readonly property var compressedTars: [
    ".tar.gz", ".tar.bz2", ".tar.xz", ".tar.zst",
    ".tgz", ".tbz", ".tbz2", ".txz", ".tzst"
  ]
  readonly property var formats: root.compressedTars.concat([
    ".zip", ".jar", ".7z", ".rar", ".tar", ".iso"
  ])
  readonly property real compressedTarLimit: 256 * 1024 * 1024
  readonly property real extractLimit: 256 * 1024 * 1024
  readonly property string extractRoot: "/tmp/quickshell/explorer-archive-" +
    Quickshell.processId + "-" + Date.now()
  readonly property var months: ({
      Jan: 0,
      Feb: 1,
      Mar: 2,
      Apr: 3,
      May: 4,
      Jun: 5,
      Jul: 6,
      Aug: 7,
      Sep: 8,
      Oct: 9,
      Nov: 10,
      Dec: 11
    })
  property var archives: ({})
  property var indexQueue: []
  property var parse: null
  property var extractedFiles: ({})
  property var extractQueue: []
  property int extractSeq: 0

  function formatOf(name) {
    const lower = name.toLowerCase()
    return root.formats.find(suffix => lower.endsWith(suffix) && lower.length > suffix.length) || ""
  }

  function browsable(entry, size) {
    if (!entry || entry.isDir || entry.broken) {
      return false
    }
    const format = root.formatOf(entry.name)
    return format.length > 0 &&
      !(root.compressedTars.indexOf(format) >= 0 &&
        size > root.compressedTarLimit)
  }

  function locate(path) {
    for (const archive in root.archives) {
      if (path === archive) {
        return {
          archive: archive,
          inner: ""
        }
      }
      if (path.startsWith(archive + "/")) {
        return {
          archive: archive,
          inner: path.slice(archive.length + 1)
        }
      }
    }
    return null
  }

  function contains(path) {
    return root.locate(path) !== null
  }

  function register(path, size, mtime) {
    const stamp = size + ":" + mtime
    const known = root.archives[path]
    if (known && known.stamp === stamp) {
      return
    }
    root.archives[path] = {
      stamp: stamp,
      state: "pending",
      dirs: Object.create(null),
      error: ""
    }
    root.indexQueue.push(path)
    root.pumpIndex()
  }

  function recordOf(path) {
    const at = root.locate(path)
    return at ? root.archives[at.archive] : null
  }

  function ready(path) {
    const record = root.recordOf(path)
    return record !== null && record.state !== "pending"
  }

  function errorText(path) {
    const record = root.recordOf(path)
    return record ? record.error : ""
  }

  function listing(path) {
    const at = root.locate(path)
    if (!at) {
      return null
    }
    const record = root.archives[at.archive]
    if (record.state !== "ready") {
      return null
    }
    return record.dirs[at.inner] || null
  }

  function pumpIndex() {
    if (indexProc.running || root.parse !== null || root.indexQueue.length === 0) {
      return
    }
    const path = root.indexQueue.shift()
    indexProc.archive = path
    indexProc.command = ArchiveSvc.indexCommand(path)
    indexProc.running = true
  }

  function decodeName(text) {
    return ArchiveSvc.decodeName(text)
  }

  function parseTime(month, day, clock) {
    return ArchiveSvc.parseTime(month, day, clock, root.months)
  }

  function modeBits(perms, isDir) {
    return ArchiveSvc.modeBits(perms, isDir)
  }

  function makeEntry(name, isDir, isLink, linkTarget, size, mtime, perms) {
    return ArchiveSvc.makeEntry(
      name, isDir, isLink, linkTarget, size, mtime, perms, ExplorerDir
    )
  }

  function ensureDir(maps, dir, mtime) {
    return ArchiveSvc.ensureDir(maps, dir, mtime, ExplorerDir)
  }

  function addLine(maps, line) {
    ArchiveSvc.addLine(maps, line, root.months, ExplorerDir)
  }

  function finishIndex(code, text, errors) {
    const maps = Object.create(null)
    maps[""] = Object.create(null)
    root.parse = {
      path: indexProc.archive,
      code: code,
      errors: errors,
      lines: text.split("\n"),
      pos: 0,
      maps: maps
    }
    indexProc.archive = ""
    parseTimer.restart()
  }

  function parseChunk() {
    const job = root.parse
    if (!job) {
      return
    }
    const started = Date.now()
    while (job.pos < job.lines.length) {
      root.addLine(job.maps, job.lines[job.pos])
      job.pos += 1
      if (job.pos % 512 === 0 && Date.now() - started > 10) {
        parseTimer.restart()
        return
      }
    }
    root.parse = null
    const record = root.archives[job.path]
    if (record) {
      const dirs = Object.create(null)
      let count = 0
      for (const dir in job.maps) {
        dirs[dir] = Object.keys(job.maps[dir]).map(name => job.maps[dir][name])
        count += dirs[dir].length
      }
      if (/encrypt|passphrase/i.test(job.errors)) {
        record.state = "error"
        record.error = "Encrypted archive"
      } else if (job.code !== 0 && count === 0) {
        record.state = "error"
        record.error = "Cannot read archive"
      } else {
        record.state = "ready"
        record.dirs = dirs
      }
      root.indexed(job.path)
    }
    root.pumpIndex()
  }

  function extract(path) {
    const at = root.locate(path)
    const record = at ? root.archives[at.archive] : null
    if (!record || record.state !== "ready") {
      root.extracted(path, "", "Cannot extract")
      return
    }
    const key = record.stamp + ":" + path
    if (root.extractedFiles[key]) {
      root.extracted(path, root.extractedFiles[key], "")
      return
    }
    root.extractQueue = root.extractQueue.filter(job => job.path !== path)
    root.extractQueue.push({
      path: path,
      key: key,
      archive: at.archive,
      inner: at.inner
    })
    root.pumpExtract()
  }

  function pumpExtract() {
    if (extractProc.running || root.extractQueue.length === 0) {
      return
    }
    const job = root.extractQueue.pop()
    root.extractQueue = []
    root.extractSeq += 1
    job.dir = root.extractRoot + "/" + root.extractSeq
    extractProc.job = job
    extractProc.command = ArchiveSvc.extractCommand(job)
    extractProc.running = true
  }

  function finishExtract(code, errors) {
    const job = extractProc.job
    extractProc.job = null
    if (job) {
      if (code === 0) {
        const file = job.dir + "/" + job.inner
        root.extractedFiles[job.key] = file
        root.extracted(job.path, file, "")
      } else {
        const reason = /encrypt|passphrase/i.test(errors) ? "Encrypted file" : "Cannot extract"
        root.extracted(job.path, "", reason)
      }
    }
    root.pumpExtract()
  }

  function sourcePath(path) {
    const record = root.recordOf(path)
    const file = record ? root.extractedFiles[record.stamp + ":" + path] : undefined
    return file || path
  }

  function reset() {
    root.archives = {}
    root.indexQueue = []
    root.parse = null
    parseTimer.stop()
    root.extractQueue = []
    root.extractedFiles = {}
    Quickshell.execDetached(["rm", "-rf", "--", root.extractRoot])
  }

  Component.onCompleted: Quickshell.execDetached(
    ArchiveSvc.cleanupCommand(String(Quickshell.processId), root.extractRoot)
  )

  Timer {
    id: parseTimer

    interval: 0
    running: false
    onTriggered: root.parseChunk()
  }

  Process {
    id: indexProc

    property string archive: ""

    running: false
    stdout: StdioCollector {
      id: indexOut

      waitForEnd: true
    }
    stderr: StdioCollector {
      id: indexErr

      waitForEnd: true
    }
    onExited: code => root.finishIndex(code, indexOut.text, indexErr.text)
  }

  Process {
    id: extractProc

    property var job: null

    running: false
    stdout: StdioCollector {
      waitForEnd: true
    }
    stderr: StdioCollector {
      id: extractErr

      waitForEnd: true
    }
    onExited: code => root.finishExtract(code, extractErr.text)
  }
}
