pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "ExplorerDirParse.js" as DirParse
import "ExplorerDirJobs.js" as DirJobs

Singleton {
  id: root

  signal countReady(string path, int count)
  signal countsProgressed
  signal probeReady(string path, int count)

  readonly property string padZeros: "000000000000"
  readonly property int linkTargetChunkSize: 1000
  readonly property int countQueueLimit: 64
  readonly property int probeLimit: 20001
  readonly property int timeoutSeconds: 15
  readonly property var timeoutExitCodes: [9, 124, 137]

  property var userNames: ({})
  property var groupNames: ({})
  property var selfGids: []
  property int selfUid: -1

  property var readQueue: []
  property var activeJob: null
  property bool readBusy: false
  property real readStarted: 0
  property real parseStart: 0
  property var parseJob: null
  property string parseText: ""
  property int parsePos: 0
  property var parseEntries: []
  property bool parseDenied: false
  property int parseReadMs: 0
  property var linkJob: null

  property var countQueue: []
  property bool countBusy: false

  property var probeQueue: []
  property bool probeBusy: false

  property var headQueue: []
  property var headLatest: []
  property int headSeq: 0
  property var archiveWaits: []

  function dirContext() {
    return {
      root: root,
      archive: ExplorerArchive,
      timer: parseTimer,
      countProc: countProc,
      headProc: headProc,
      probeProc: probeProc,
      readProc: readProc,
      statProc: statProc,
      shellDir: Quickshell.shellDir,
      parse: DirParse,
      callLater: fn => Qt.callLater(fn)
    }
  }

  function bounded(command) {
    return DirParse.bounded(root.timeoutSeconds, command)
  }

  function timedOut(code) {
    return DirParse.timedOut(root.timeoutExitCodes, code)
  }

  function request(path, role, owner) {
    return DirJobs.request(dirContext(), path, role, owner)
  }

  function archiveRequest(job) {
    return DirJobs.archiveRequest(dirContext(), job)
  }

  function serveArchiveWaits() {
    DirJobs.serveArchiveWaits(dirContext())
  }

  function clearReadQueue() {
    DirJobs.clearReadQueue(dirContext())
  }

  function cancelRole(owner, role) {
    DirJobs.cancelRole(dirContext(), owner, role)
  }

  function requestProbe(path, urgent) {
    DirJobs.requestProbe(dirContext(), path, urgent)
  }

  function requestHead(path, role, owner, count, reverse, hidden) {
    DirJobs.requestHead(
      dirContext(), path, role, owner, count, reverse, hidden
    )
  }

  function headCurrent(job) {
    return DirJobs.headCurrent(dirContext(), job)
  }

  function headCommand(job) {
    return DirParse.headCommand(Quickshell.shellDir, job)
  }

  function pumpHead() {
    DirJobs.pumpHead(dirContext())
  }

  function finishHead(text, timedOut) {
    DirJobs.finishHead(dirContext(), text, timedOut)
  }

  function clearProbeQueue() {
    DirJobs.clearProbeQueue(dirContext())
  }

  function pumpProbe() {
    DirJobs.pumpProbe(dirContext())
  }

  function finishProbe(text) {
    DirJobs.finishProbe(dirContext(), text)
  }

  function finishRead(job, entries, denied, ms, buildMs, timedOut) {
    DirJobs.finishRead(
      dirContext(), job, entries, denied, ms, buildMs, timedOut
    )
  }

  function pumpRead() {
    DirJobs.pumpRead(dirContext())
  }

  function findCommand(path) {
    return DirParse.findCommand(path)
  }

  function sortKey(name, isDir) {
    return DirParse.sortKey(root.padZeros, name, isDir)
  }

  function extensionOf(name) {
    return DirParse.extensionOf(name)
  }

  function baseName(path) {
    return DirParse.baseName(path)
  }

  function childPath(path, name) {
    return DirParse.childPath(path, name)
  }

  function ownerName(uid) {
    return DirParse.ownerName(root.userNames, uid)
  }

  function groupName(gid) {
    return DirParse.groupName(root.groupNames, gid)
  }

  function parsePasswd(text) {
    root.userNames = DirParse.parsePasswd(text)
  }

  function parseGroup(text) {
    root.groupNames = DirParse.parseGroup(text)
  }

  function parseSelfStatus(text) {
    const parsed = DirParse.parseSelfStatus(text)
    if (parsed.uid !== null) {
      root.selfUid = parsed.uid
    }
    root.selfGids = parsed.gids
  }

  function beginParse(job, text, denied, ms) {
    DirJobs.beginParse(dirContext(), job, text, denied, ms)
  }

  function entryAt(text, pos, end) {
    return DirParse.entryAt(root, text, pos, end)
  }

  function parseChunk() {
    DirJobs.parseChunk(dirContext())
  }

  function finishParse(job, entries, denied, ms, buildMs) {
    DirJobs.finishParse(
      dirContext(), job, entries, denied, ms, buildMs
    )
  }

  function runLinkChunk() {
    DirJobs.runLinkChunk(dirContext())
  }

  function applyLinkTargets(entries, text) {
    DirParse.applyLinkTargets(entries, text)
  }

  function finishLinkPass(text, timedOut) {
    DirJobs.finishLinkPass(dirContext(), text, timedOut)
  }

  function requestCounts(paths) {
    DirJobs.requestCounts(dirContext(), paths)
  }

  function clearCountQueue() {
    DirJobs.clearCountQueue(dirContext())
  }

  function pumpCount() {
    DirJobs.pumpCount(dirContext())
  }

  function finishCount(code, text) {
    DirJobs.finishCount(dirContext(), code, text)
  }

  Timer {
    id: parseTimer

    interval: 0
    running: false
    onTriggered: root.parseChunk()
  }

  Connections {
    target: ExplorerArchive

    function onIndexed(archive) {
      root.serveArchiveWaits()
    }
  }

  Process {
    id: countProc

    property string job: ""

    running: false
    stdout: StdioCollector {
      id: countOut

      waitForEnd: true
    }
    stderr: StdioCollector {
      waitForEnd: true
    }
    onExited: code => root.finishCount(code, countOut.text)
  }

  Process {
    id: headProc

    property var job: null

    running: false
    stdout: StdioCollector {
      id: headOut

      waitForEnd: true
    }
    stderr: StdioCollector {
      waitForEnd: true
    }
    onExited: code => {
      const timedOut = root.timedOut(code)
      root.finishHead(timedOut ? "" : headOut.text, timedOut)
    }
  }

  Process {
    id: probeProc

    property string job: ""

    running: false
    stdout: StdioCollector {
      id: probeOut

      waitForEnd: true
    }
    stderr: StdioCollector {
      waitForEnd: true
    }
    onExited: code => root.finishProbe(root.timedOut(code) ? "" : probeOut.text)
  }

  Process {
    id: readProc

    property var job: null

    running: false
    stdout: StdioCollector {
      id: readOut

      waitForEnd: true
    }
    stderr: StdioCollector {
      waitForEnd: true
    }
    onExited: code => {
      const job = readProc.job
      const ms = Date.now() - root.readStarted
      if (root.timedOut(code)) {
        root.finishRead(job, [], true, ms, 0, true)
        return
      }
      root.beginParse(job, readOut.text, code !== 0 && readOut.text.length === 0, ms)
    }
  }

  Process {
    id: statProc

    running: false
    stdout: StdioCollector {
      id: statOut

      waitForEnd: true
    }
    stderr: StdioCollector {
      waitForEnd: true
    }
    onExited: code => root.finishLinkPass(statOut.text, root.timedOut(code))
  }

  FileView {
    path: "/etc/passwd"
    watchChanges: false
    printErrors: false
    onLoaded: root.parsePasswd(text())
  }

  FileView {
    path: "/etc/group"
    watchChanges: false
    printErrors: false
    onLoaded: root.parseGroup(text())
  }

  FileView {
    path: "/proc/self/status"
    watchChanges: false
    printErrors: false
    onLoaded: root.parseSelfStatus(text())
  }
}
