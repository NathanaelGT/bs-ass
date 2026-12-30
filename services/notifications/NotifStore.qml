pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  readonly property string dbPath: Quickshell.env("HOME")
    + "/.local/state/quickshell/notifications.db"
  readonly property string sqlite: "sqlite3"
  readonly property int retentionDays: 90
  readonly property int pageSize: 100
  readonly property int initialCount: 200
  readonly property int maxImageBytes: 2 * 1024 * 1024

  property var history: []
  property int unreadCount: 0
  property int lastSeen: 0
  property bool ready: false
  property bool exhausted: false
  property bool loadingMore: false
  property var imageUrls: ({})
  readonly property var dayLabelCache: ({
      todayStart: 0,
      tomorrowStart: 0,
      labels: {}
    })
  property var avatarKeys: ({})
  property string lastRaw: ""
  property int rawCode: 0
  property int rawSeq: 0

  property var queue: []
  property bool busy: false
  property var current: null
  property int insertSeq: 0
  property int clearCutoffSeq: 0
  property real clearStamp: 0
  property string lastError: ""

  readonly property string imageTmpDir: "/tmp/quickshell/notif-img"
  readonly property int busyTimeoutMs: 3000

  function sqlText(s) { return storeFormat.sqlText(s) }

  function blobExpr(path) { return storeFormat.blobExpr(path) }

  function run(argv, onDone) {
    const full = argv[0] === root.sqlite
      ? [argv[0], "-cmd", ".timeout " + root.busyTimeoutMs].concat(argv.slice(1))
      : argv
    queue.push({
      argv: full,
      onDone: onDone
    })
    pump()
  }

  function pump() {
    if (busy || queue.length === 0) {
      return
    }
    busy = true
    current = queue.shift()
    dbProc.command = current.argv
    dbProc.running = true
    dbWatchdog.restart()
  }

  function settle(code) {
    dbWatchdog.stop()
    busy = false
    const job = current
    current = null
    if (job && job.onDone) {
      job.onDone(code, dbOut.text, dbErr.text)
    }
    pump()
  }

  function parseActions(s) { return storeFormat.parseActions(s) }

  function dayLabel(ts) { return storeFormat.dayLabel(ts) }

  function open() { storeLoad.open() }

  function fetchPage(limit, initial, onDone) { storeLoad.fetchPage(limit, initial, onDone) }

  function loadMore() { storeLoad.loadMore() }

  function stageImage(src, dst) { storeLoad.stageImage(src, dst) }

  function saveAvatar(key, imagePath, stamp) { storeLoad.saveAvatar(key, imagePath, stamp) }

  function markAvatarHistory(key) { storeLoad.markAvatarHistory(key) }

  function record(entry) { storeLoad.record(entry) }

  function removeEntry(id) { storeLoad.removeEntry(id) }

  function clearHistory() {
    root.clearCutoffSeq = root.insertSeq
    root.clearStamp = Date.now()
    run([sqlite, dbPath,
      "UPDATE notifications SET deleted_at=" + root.clearStamp
        + " WHERE deleted_at IS NULL"])
    root.history = []
    root.imageUrls = ({})
    Quickshell.execDetached(["bash", "-c", "rm -f " + root.imageTmpDir + "/hist-*.png"])
    exhausted = true
    root.unreadCount = 0
    markSeen()
  }

  function undoClear(onDone) {
    run([sqlite, dbPath,
      "UPDATE notifications SET deleted_at=NULL WHERE deleted_at=" + root.clearStamp], () => {
      root.clearStamp = 0
      root.history = []
      exhausted = false
      fetchPage(initialCount, true, onDone)
      const countSql = "SELECT COUNT(*) AS n FROM notifications "
        + "WHERE deleted_at IS NULL AND ts > " + root.lastSeen
      run([sqlite, "-json", dbPath, countSql], (c2, out2) => {
        if (c2 === 0 && out2.trim().length > 0) {
          try {
            root.unreadCount = JSON.parse(out2)[0].n || 0
          } catch (e) {}
        }
      })
    })
  }

  function setLastSeenNow() {
    root.lastSeen = Math.floor(Date.now() / 1000)
    run([sqlite, dbPath,
      "INSERT OR REPLACE INTO meta (key,value) VALUES ('lastSeen',"
        + root.lastSeen + ")"])
  }

  function markSeen() {
    root.unreadCount = 0
    setLastSeenNow()
  }

  function noteArrival() {
    root.unreadCount += 1
  }

  function chatKeyOf(entry) { return storeFormat.chatKeyOf(entry) }

  function avatarPathFor(entry) {
    const key = chatKeyOf(entry)
    return root.imageTmpDir + "/avatar-" + keyHash(key) + "-" + root.avatarKeys[key] + ".png"
  }

  function keyHash(s) { return storeFormat.keyHash(s) }

  function historyEntry(id) {
    for (let i = 0; i < root.history.length; i++) {
      if (root.history[i].id === id) {
        return root.history[i]
      }
    }
    return null
  }

  function requestImage(id) {
    if (imageUrls[id] !== undefined) {
      return
    }
    const entry = historyEntry(id)
    if (!entry || entry.imageKind === "") {
      return
    }
    const reserved = Object.assign({}, imageUrls)
    reserved[id] = ""
    imageUrls = reserved
    const avatar = entry.imageKind === "avatar"
    const dst = avatar ? avatarPathFor(entry) : root.imageTmpDir + "/hist-" + id + ".png"
    const sql = avatar
      ? "SELECT writefile(" + sqlText(dst) + ", image) AS n FROM avatars WHERE key="
        + sqlText(chatKeyOf(entry)) + " AND length(image) <= " + root.maxImageBytes
      : "SELECT writefile(" + sqlText(dst)
        + ", image) AS n FROM notifications WHERE id=" + id
        + " AND image IS NOT NULL AND length(image) <= " + root.maxImageBytes
    run([sqlite, "-json", dbPath, sql], (code, out) => {
      let ok = false
      if (code === 0 && out.trim().length > 0) {
        try {
          ok = (JSON.parse(out)[0].n || 0) > 0
        } catch (e) {}
      }
      const upd = Object.assign({}, root.imageUrls)
      upd[id] = ok ? "file://" + dst : null
      root.imageUrls = upd
    })
  }

  function forgetImage(id) {
    if (imageUrls[id] === undefined) {
      return
    }
    const upd = Object.assign({}, imageUrls)
    delete upd[id]
    imageUrls = upd
    Quickshell.execDetached(["rm", "-f", root.imageTmpDir + "/hist-" + id + ".png"])
  }

  function imageUrlFor(id) {
    return imageUrls[id] === undefined ? "" : imageUrls[id]
  }

  function runRaw(sql) { storeLoad.runRaw(sql) }

  Component.onCompleted: open()

  NotifStoreFormat {
    id: storeFormat

    host: root
  }

  NotifStoreLoad {
    id: storeLoad

    host: root
  }

  Process {
    id: dbProc

    stdout: StdioCollector {
      id: dbOut
    }
    stderr: StdioCollector {
      id: dbErr
    }
    onExited: code => root.settle(code)
  }

  Timer {
    id: dbWatchdog

    interval: 10000
    running: false
    onTriggered: {
      if (dbProc.running) {
        dbProc.running = false
      } else if (root.busy) {
        root.settle(125)
      }
    }
  }
}
