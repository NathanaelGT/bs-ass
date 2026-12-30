import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
  id: root

  property var host

  property var sock

  function reset() {
    root.host.greeted = false
    root.host.version = ""
    root.host.awaiting = null
    root.host.sendQueue = []
    root.host.idleInFlight = false
    root.host.state = "stop"
    root.host.song = null
    root.host.bitrate = 0
    root.host.audioFormat = ""
    root.host.setElapsed(0)
    root.host.repeat = false
    root.host.random = false
    root.host.single = false
    root.host.queue = []
    root.host.localQueuePending = false
    root.host.localOrderApplied = false
    root.host.musicDir = ""
    root.host.artIndex = 0
    root.host.coverRestartPending = false
    root.host.favorites = ({})
    root.host.pinned = ({})
    root.host.stickerSeq = 0
    root.host.folders = ({})
    root.host.counts = ({})
    root.host.songsByUri = ({})
    root.host.allSongsLoaded = false
    root.host.coverPath = ""
  }

  function write(text) {
    if (sock.item) {
      sock.item.write(text)
    }
  }

  function onLine(line) {
    if (!root.host.greeted) {
      if (line.indexOf("OK MPD") === 0) {
        root.host.greeted = true
        root.host.version = line.slice(7)
        root.host.bootstrap()
      } else {
        console.warn("mpd: unexpected greeting:" + line)
        if (sock.item) {
          sock.item.connected = false
        }
      }
      return
    }
    if (root.host.awaiting === null) {
      return
    }
    if (line === "OK") {
      const done = root.host.awaiting
      root.host.awaiting = null
      if (done.command === "idle") {
        root.host.idleInFlight = false
      }
      if (done.callback) {
        done.callback(done.lines)
      }
      root.host.pump()
    } else if (line.indexOf("ACK") === 0) {
      const failed = root.host.awaiting
      root.host.awaiting = null
      if (failed.command === "idle") {
        root.host.idleInFlight = false
      }
      if (failed.command.indexOf("command_list_begin") === 0) {
        root.host.localQueuePending = false
        root.host.localOrderApplied = false
      }
      if (failed.onError) {
        failed.onError()
      }
      console.warn("mpd:" + (failed.command || "") + " failed:" + line)
      root.host.pump()
    } else {
      root.host.awaiting.lines.push(line)
    }
  }

  function send(command, callback, onError) {
    root.host.sendQueue.push({
      command: command,
      callback: callback,
      onError: onError
    })
    if (root.host.idleInFlight) {
      root.host.idleInFlight = false
      root.host.write("noidle\n")
    } else {
      root.host.pump()
    }
  }

  function pump() {
    if (!root.host.greeted || root.host.awaiting !== null) {
      return
    }
    if (root.host.sendQueue.length > 0) {
      const next = root.host.sendQueue.shift()
      root.host.awaiting = {
        command: next.command,
        callback: next.callback,
        onError: next.onError,
        lines: []
      }
      root.host.write(next.command + "\n")
      return
    }
    root.host.awaiting = {
      command: "idle",
      callback: root.host.onIdle,
      lines: []
    }
    root.host.idleInFlight = true
    root.host.write("idle player mixer options playlist database sticker\n")
  }

  function onIdle(lines) {
    let needStatus = false
    let needQueue = false
    let needDb = false
    let needSticker = false
    for (let i = 0; i < lines.length; i++) {
      const raw = lines[i]
      const system = raw.indexOf("changed: ") === 0 ? raw.slice(9) : raw
      if (
        system === "player" || system === "mixer"
        || system === "output" || system === "options"
      ) {
        needStatus = true
      } else if (system === "playlist") {
        needQueue = true
      } else if (system === "database") {
        needDb = true
      } else if (system === "sticker") {
        needSticker = true
      }
    }
    if (needStatus) {
      root.host.send("status", l => root.host.applyStatus(root.host.parsePairs(l)))
      root.host.send("currentsong", l => root.host.applySong(root.host.parseSongs(l)[0] || null))
    }
    if (needQueue) {
      if (root.host.localQueuePending) {
        if (root.host.localOrderApplied) {
          root.host.localQueuePending = false
          root.host.localOrderApplied = false
        }
      } else {
        root.host.send("playlistinfo", l => root.host.applyQueue(root.host.parseSongs(l)))
      }
    }
    if (needSticker) {
      root.host.refreshStickers()
    }
    if (needDb) {
      root.host.folders = ({})
      root.host.counts = ({})
      root.host.songsByUri = ({})
      root.host.allSongsLoaded = false
      root.host.seedLibrary()
    }
  }

  function bootstrap() {
    root.host.send("config", l => root.host.applyConfig(root.host.parsePairs(l)))
    root.host.fetchStatus(true)
    root.host.send("currentsong", l => root.host.applySong(root.host.parseSongs(l)[0] || null))
    root.host.send("playlistinfo", l => root.host.applyQueue(root.host.parseSongs(l)))
    root.host.refreshStickers()
    root.host.loadState()
    root.host.updateDb()
  }

  function applyConfig(pairs) {
    let dir = pairs.music_directory || ""
    if (dir.startsWith("\"") && dir.endsWith("\"")) {
      dir = dir.slice(1, -1)
    }
    root.host.musicDir = dir
  }

  function applyStatus(pairs, force) {
    const prevState = root.host.state
    root.host.state = pairs.state || "stop"
    if (root.host.state === "play" && prevState !== "play") {
      root.host.noteTitleEvent()
    }
    root.host.repeat = pairs.repeat === "1"
    if (pairs.bitrate !== undefined) {
      root.host.bitrate = root.host.toInt(pairs.bitrate, 0)
    }
    if (pairs.audio !== undefined) {
      root.host.audioFormat = pairs.audio
    }
    root.host.random = pairs.random === "1"
    root.host.single = pairs.single !== undefined && pairs.single !== "0"
    if (pairs.time && (force || Date.now() - root.host.songChangedAt > 1000)) {
      root.host.setElapsed(root.host.toNum(pairs.time.split(":")[0]))
    }
    if (root.host.weightedRandom) {
      root.host.send("random 0", null)
    }
    if (root.host.state !== "play"
      && !root.host.fading
      && root.host.restoreVolume < 0
      && root.host.streamAudio
      && root.host.volume === 0
      && root.host.lastVolume > 0) {
      root.host.setVolume(root.host.lastVolume)
    }
    if (prevState === "play" && root.host.state === "stop" && !root.host.clearingQueue) {
      root.host.handleQueueEnd()
    }
  }

  function applySong(obj) {
    const id = obj ? root.host.toInt(obj.Id, -1) : -1
    const prevId = root.host.song ? root.host.song.id : -1
    const tags = obj ? root.host.parseFileTags(obj.file) : null
    root.host.song = obj ? {
      file: obj.file,
      title: obj.Title || tags.title || root.host.baseName(obj.file),
      artist: obj.Artist || obj.AlbumArtist || tags.artist || "",
      album: obj.Album || obj.AlbumTitle || "",
      duration: root.host.toNum(obj.Time),
      pos: root.host.toInt(obj.Pos, -1),
      id: id
    } : null
    if (id !== prevId) {
      root.host.songChangedAt = Date.now()
      root.host.noteTitleEvent()
      root.host.fetchStatus(true)
      root.host.resolveCover()
    }
  }

  function applyQueue(lines) {
    root.host.queue = lines.map(s => {
      const tags = root.host.parseFileTags(s.file)
      return {
        pos: root.host.toInt(s.Pos, -1),
        id: root.host.toInt(s.Id, -1),
        file: s.file,
        title: s.Title || tags.title || root.host.baseName(s.file),
        artist: s.Artist || s.AlbumArtist || tags.artist || "",
        duration: root.host.toNum(s.Time)
      }
    })
  }

  function fetchStatus(force) {
    root.host.send("status", l => root.host.applyStatus(root.host.parsePairs(l), force))
  }

  function syncStatus() {
    root.host.fetchStatus(true)
  }

  function syncPlayer() {
    root.host.syncStatus()
    root.host.send("currentsong", l => root.host.applySong(root.host.parseSongs(l)[0] || null))
  }

  function syncAll() {
    root.host.syncPlayer()
    root.host.send("playlistinfo", l => root.host.applyQueue(root.host.parseSongs(l)))
  }

  function refresh() {
    if (!root.host.connected) {
      return
    }
    root.host.syncAll()
  }

  function updateDb() {
    if (!root.host.connected) {
      return
    }
    root.host.send("update", null)
  }

  function seedLibrary() {
    root.host.lsdir("", entries => {
      for (let i = 0; i < entries.length; i++) {
        if (entries[i].type !== "dir") {
          continue
        }
        root.host.lsdir(entries[i].path, () => {})
        root.host.fetchCount(entries[i].path, () => {})
      }
    })
    root.host.fetchCount("", () => {})
  }

  function armMerge(screen) {
    root.host.pendingTag = screen && screen.length > 0 ? screen : "eDP-1"
    root.host.pendingTagAt = Date.now()
  }

  function noteTitleEvent() {
    if (root.host.state !== "play") {
      root.host.pendingTag = ""
      return
    }
    if (root.host.unannouncedAt > 0) {
      const quiet = Date.now() - root.host.unannouncedAt < 3000
      root.host.unannouncedAt = 0
      if (quiet) {
        root.host.pendingTag = ""
        return
      }
    }
    mergeTimer.restart()
  }

  function attemptConnect() {
    root.host.reset()
    root.host.sockActive = false
    root.host.sockActive = true
  }

  property Timer tickTimer: Timer {

    interval: 200
    running: root.host.connected && root.host.state === "play"
    repeat: true
    triggeredOnStart: false
    onTriggered: {
      const limit = root.host.duration
      let next = root.host.elapsedBase + (Date.now() - root.host.elapsedAt) / 1000
      if (limit > 0 && next > limit) {
        next = limit
      }
      root.host.elapsed = next
    }
  }

  property Timer mergeTimer: Timer {

    interval: 150
    onTriggered: {
      const tagged = root.host.pendingTag !== "" && Date.now() - root.host.pendingTagAt <= 2000
      const screen = tagged ? root.host.pendingTag : "eDP-1"
      root.host.pendingTag = ""
      root.host.titleArrival(screen)
    }
  }

  property Timer retryTimer: Timer {

    property int attempts: 0

    interval: Math.min(10000, 500 * 2 ** attempts)
    running: !root.host.greeted
    repeat: true
    triggeredOnStart: true
    onRunningChanged: attempts = 0
    onTriggered: {
      attempts++
      root.host.attemptConnect()
    }
  }
}
