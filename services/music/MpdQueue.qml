import QtQuick

QtObject {
  id: root

  property var host

  function playFolder(dir, screen) {
    root.host.armMerge(screen)
    root.host.playSource = dir
    root.host.saveState()
    if (root.host.weightedRandom) {
      root.host.clearAndPlayWeighted(dir)
    } else {
      root.host.beginClear()
      root.host.send("clear", null)
      root.host.send("add \"" + root.host.esc(dir) + "\"", null)
      root.host.send("play", null)
      root.host.syncAll()
    }
  }

  function playTracks(uris, source, startUri, screen) {
    if (uris.length === 0) {
      return
    }
    root.host.armMerge(screen)
    root.host.playSource = source
    root.host.saveState()
    root.host.beginClear()
    root.host.send("clear", null)
    for (let i = 0; i < uris.length; i++) {
      root.host.send("add \"" + root.host.esc(uris[i]) + "\"", null)
    }
    root.host.playQueuedUri(startUri)
  }

  function playQueuedUri(uri) {
    root.host.send("playlistinfo", l => {
      const songs = root.host.parseSongs(l)
      let pos = 0
      for (let i = 0; i < songs.length; i++) {
        if (songs[i].file === uri) {
          pos = i
          break
        }
      }
      root.host.send("play " + pos, null)
      root.host.syncPlayer()
      root.host.send("playlistinfo", l => {
        root.host.applyQueue(root.host.parseSongs(l))
        if (root.host.weightedRandom) {
          root.host.reorderRemaining(root.host.song)
        }
      })
    })
  }

  function playPinned(startUri, screen) {
    root.host.playTracks(Object.keys(root.host.pinned), "pinned", startUri, screen)
  }

  function playFavorites(startUri, screen) {
    root.host.playTracks(Object.keys(root.host.favorites), "favorites", startUri, screen)
  }

  function playAll(screen) {
    root.host.armMerge(screen)
    root.host.playSource = "all"
    root.host.saveState()
    if (root.host.weightedRandom) {
      root.host.clearAndPlayWeighted("")
    } else {
      root.host.beginClear()
      root.host.send("clear", null)
      root.host.send("add \"\"", null)
      root.host.send("play", null)
      root.host.syncAll()
    }
  }

  function playFolderTrack(folder, uri, screen) {
    root.host.armMerge(screen)
    const dir = folder === root.host.musicDir ? "" : folder
    root.host.playSource = folder
    root.host.saveState()
    root.host.beginClear()
    root.host.send("clear", null)
    root.host.send("add \"" + root.host.esc(dir) + "\"", null)
    root.host.playQueuedUri(uri)
  }

  function addTrack(uri) {
    root.host.send("add \"" + root.host.esc(uri) + "\"", null)
  }

  function playQueueId(id, screen) {
    root.host.armMerge(screen)
    root.host.send("playid " + id, null)
    root.host.syncPlayer()
  }

  function deleteQueueId(id) {
    root.host.send("deleteid " + id, null)
    root.host.syncAll()
  }

  function moveQueueId(id, target) {
    root.host.send("moveid " + id + " " + target, null)
    root.host.syncAll()
  }

  function clearQueue() {
    root.host.beginClear()
    root.host.beginClear()
    root.host.send("clear", null)
    root.host.syncAll()
  }

  function beginClear() {
    root.host.clearingQueue = true
    root.host.clearSeq += 1
    clearGuardTimer.restart()
  }

  function handleQueueEnd() {
    if (root.host.queue.length === 0 || !root.host.song) {
      return
    }
    const finished = root.host.duration <= 0
      || root.host.elapsed >= root.host.duration - 3
      || root.host.song.pos === root.host.queue.length - 1
    if (!finished) {
      return
    }
    if (root.host.weightedRandom || root.host.random) {
      root.host.extendQueueRandom()
    }
  }

  function extendQueueRandom() {
    root.host.send("listallinfo", l => {
      const songs = root.host.parseSongs(l)
      const files = []
      for (let i = 0; i < songs.length; i++) {
        if (songs[i].file && root.host.inPlaySource(songs[i].file)) {
          files.push(songs[i].file)
        }
      }
      const queued = {}
      for (let i = 0; i < root.host.queue.length; i++) {
        queued[root.host.queue[i].file] = true
      }
      let candidates = files.filter(f => !queued[f])
      if (candidates.length === 0) {
        const cur = root.host.song ? root.host.song.file : ""
        candidates = files.filter(f => f !== cur)
      }
      const scored = candidates.map(f => ({
            f: f,
            key: root.host.weightedKey(root.host.weightOf(f))
          }))
      scored.sort((a, b) => b.key - a.key)
      const picks = scored.slice(0, 10)
      const start = root.host.queue.length
      for (let i = 0; i < picks.length; i++) {
        root.host.send("add \"" + root.host.esc(picks[i].f) + "\"", null)
      }
      if (picks.length > 0) {
        root.host.send("play " + start, null)
      }
      root.host.syncAll()
    })
  }

  function inPlaySource(file) {
    const source = root.host.playSource
    if (source === "pinned") {
      return !!root.host.pinned[file]
    }
    if (source === "favorites") {
      return !!root.host.favorites[file]
    }
    if (source === "" || source === "all" || source === root.host.musicDir) {
      return true
    }
    return file.indexOf(source + "/") === 0
  }

  function weightedKey(w) {
    const r = Math.random()
    return Math.pow(r, 1.0 / w)
  }

  function weightOf(uri) {
    if (root.host.pinned[uri]) {
      return 4
    }
    if (root.host.favorites[uri]) {
      return 2
    }
    return 1
  }

  function reorderRemaining(currentSong) {
    if (!root.host.connected || root.host.queue.length <= 1) {
      return
    }
    const curId = currentSong ? currentSong.id : -1
    const remaining = root.host.queue.filter(q => q.id !== curId)
    const scored = remaining.map(q => ({
          q: q,
          key: root.host.weightedKey(root.host.weightOf(q.file))
        }))
    scored.sort((a, b) => b.key - a.key)
    const cur = root.host.queue.find(q => q.id === curId)
    const ordered = cur ? [cur].concat(scored.map(s => s.q)) : scored.map(s => s.q)
    const ids = root.host.queue.map(q => q.id)
    const moves = []
    for (let i = 0; i < ordered.length; i++) {
      const id = ordered[i].id
      const from = ids.indexOf(id, i)
      if (from === i) {
        continue
      }
      ids.splice(from, 1)
      ids.splice(i, 0, id)
      moves.push("moveid " + id + " " + i)
    }
    if (moves.length === 0) {
      return
    }
    root.host.localQueuePending = true
    for (let i = 0; i < moves.length; i += 400) {
      const batch = moves.slice(i, i + 400)
      const onDone = i + 400 >= moves.length ? () => root.host.applyLocalOrder(ordered) : null
      root.host.send("command_list_begin\n" + batch.join("\n") + "\ncommand_list_end", onDone)
    }
  }

  function applyLocalOrder(ordered) {
    if (!root.host.localQueuePending) {
      return
    }
    root.host.queue = ordered.map((q, i) => Object.assign({}, q, {
        pos: i
      }))
    if (root.host.song) {
      root.host.song = Object.assign({}, root.host.song, {
        pos: 0
      })
    }
    root.host.localOrderApplied = true
    root.host.send("status", l => root.host.applyStatus(root.host.parsePairs(l)))
  }

  function clearAndPlayWeighted(dir) {
    root.host.beginClear()
    const seq = root.host.clearSeq
    root.host.send("clear", null)
    const addCmd = dir === "" ? 'add ""' : 'add "' + root.host.esc(dir) + '"'
    root.host.send(addCmd, () => {
      root.host.send("playlistinfo", l => {
        if (seq !== root.host.clearSeq) {
          return
        }
        root.host.applyQueue(root.host.parseSongs(l))
        root.host.reorderRemaining(null)
        root.host.send("play 0", null)
      })
    })
  }

  property Timer clearGuardTimer: Timer {

    interval: 1500
    repeat: false
    onTriggered: root.host.clearingQueue = false
  }
}
