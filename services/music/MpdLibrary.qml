import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
  id: root

  property var host

  function lsdir(dir, cb) {
    const key = dir || ""
    if (root.host.folders[key] && root.host.folders[key].loaded) {
      if (cb) {
        cb(root.host.folders[key].entries)
      }
      return
    }
    root.host.send('lsinfo "' + root.host.esc(dir) + '"', l => {
      const entries = root.host.parseLsInfo(l)
      const next = Object.assign({}, root.host.folders)
      next[key] = {
        loaded: true,
        entries: entries
      }
      root.host.folders = next
      if (cb) {
        cb(entries)
      }
    })
  }

  function fetchCount(dir, cb) {
    const key = dir || ""
    if (root.host.counts[key]) {
      if (cb) {
        cb(root.host.counts[key])
      }
      return
    }
    root.host.send('count "' + root.host.esc('(base "' + root.host.esc(dir) + '")') + '"', l => {
      const c = root.host.parseCount(l)
      const next = Object.assign({}, root.host.counts)
      next[key] = c
      root.host.counts = next
      if (cb) {
        cb(c)
      }
    })
  }

  function loadAllSongs(cb) {
    if (root.host.allSongsLoaded) {
      if (cb) {
        cb()
      }
      return
    }
    root.host.send("listallinfo", l => {
      const songs = root.host.parseSongs(l)
      const map = {}
      for (let i = 0; i < songs.length; i++) {
        if (songs[i].file) {
          map[songs[i].file] = songs[i]
        }
      }
      root.host.songsByUri = map
      root.host.allSongsLoaded = true
      if (cb) {
        cb()
      }
    })
  }

  function collectionEntries(set) {
    const uris = Object.keys(set)
    const out = []
    for (let i = 0; i < uris.length; i++) {
      const uri = uris[i]
      const s = root.host.songsByUri[uri]
      const tags = root.host.parseFileTags(uri)
      out.push({
        type: "file",
        name: root.host.baseName(uri),
        path: uri,
        title: s && s.Title ? s.Title : tags.title,
        artist: s ? (s.Artist || s.AlbumArtist || tags.artist || "") : tags.artist,
        album: s && s.Album ? s.Album : "",
        duration: s ? root.host.toNum(s.Time) : 0
      })
    }
    return out
  }

  function searchSubtree(dir, query, cb) {
    const q = String(query)
    const fields = ["title", "artist", "album", "file"]
    const collected = []
    const seen = {}
    let remaining = fields.length
    let done = false
    const finish = () => {
      if (done) {
        return
      }
      done = true
      if (cb) {
        cb(collected)
      }
    }
    for (let i = 0; i < fields.length; i++) {
      const field = fields[i]
      const cond = '(' + field + ' contains "' + root.host.esc(q) + '")'
      const expr = dir.length > 0 ? '((base "' + root.host.esc(dir) + '") AND ' + cond + ')' : cond
      root.host.send('search "' + root.host.esc(expr) + '"', l => {
        const songs = root.host.parseSongs(l)
        for (let j = 0; j < songs.length; j++) {
          const s = songs[j]
          if (seen[s.file]) {
            continue
          }
          seen[s.file] = true
          const tags = root.host.parseFileTags(s.file)
          collected.push({
            type: "file",
            name: root.host.baseName(s.file),
            path: s.file,
            title: s.Title || tags.title,
            artist: s.Artist || s.AlbumArtist || tags.artist || "",
            album: s.Album || "",
            duration: root.host.toNum(s.Time)
          })
        }
        remaining -= 1
        if (remaining === 0) {
          finish()
        }
      }, finish)
    }
  }

  function refreshStickers() {
    const seq = root.host.stickerSeq
    root.host.send('sticker find song "" favorite', l => {
      if (seq !== root.host.stickerSeq) {
        return
      }
      root.host.favorites = root.host.parseStickerFind(l)
    })
    root.host.send('sticker find song "" pinned', l => {
      if (seq !== root.host.stickerSeq) {
        return
      }
      root.host.pinned = root.host.parseStickerFind(l)
    })
  }

  function setFavorite(uri, on) {
    if (uri.length === 0) {
      return
    }
    root.host.stickerSeq += 1
    const next = Object.assign({}, root.host.favorites)
    if (on) {
      next[uri] = true
    } else {
      delete next[uri]
    }
    root.host.favorites = next
    if (on) {
      root.host.send('sticker set song "' + root.host.esc(uri) + '" favorite 1',
        null, () => root.host.refreshStickers())
    } else {
      root.host.send('sticker delete song "' + root.host.esc(uri) + '" favorite',
        null, () => root.host.refreshStickers())
    }
  }

  function setPinned(uri, on) {
    if (uri.length === 0) {
      return
    }
    root.host.stickerSeq += 1
    const next = Object.assign({}, root.host.pinned)
    if (on) {
      next[uri] = true
    } else {
      delete next[uri]
    }
    root.host.pinned = next
    if (on) {
      root.host.send('sticker set song "' + root.host.esc(uri) + '" pinned 1',
        null, () => root.host.refreshStickers())
    } else {
      root.host.send('sticker delete song "' + root.host.esc(uri) + '" pinned',
        null, () => root.host.refreshStickers())
    }
  }

  function isFavorite(uri) {
    return !!root.host.favorites[uri]
  }

  function isPinned(uri) {
    return !!root.host.pinned[uri]
  }

  function resolveCover() {
    if (!root.host.song) {
      root.host.coverPath = ""
      return
    }
    if (coverProc.running) {
      root.host.coverRestartPending = true
      coverProc.running = false
      return
    }
    const prev = root.host.artIndex
    root.host.artIndex = root.host.artIndex + 1
    const tag = root.host.artIndex
    coverProc.tag = tag
    const out = root.host.cacheDir + "/cover-" + tag + ".img"
    const folder = root.host.parentDir(root.host.song.file)
    const base = root.host.musicDir.endsWith("/")
      ? root.host.musicDir.slice(0, -1)
      : root.host.musicDir
    const cacheArg = root.host.shellQuote(root.host.cacheDir)
    const outArg = root.host.shellQuote(out)
    const fileArg = root.host.shellQuote(root.host.song.file)
    let cmd = "mkdir -p " + cacheArg + " && find " + cacheArg
      + " -maxdepth 1 -name 'cover-*.img' ! -name 'cover-" + prev
      + ".img' -delete && "
    if (base.length > 0) {
      const dir = base + (folder.length > 0 ? "/" + folder : "")
      cmd += "cd " + root.host.shellQuote(dir) + " 2>/dev/null && for n in "
        + root.host.coverNames.join(" ") + "; do [ -f \"$n\" ] && cat \"$n\" > "
        + outArg + " && break; done; "
    }
    cmd += "[ -s " + outArg + " ] || mpc -q readpicture " + fileArg
      + " > " + outArg + " 2>/dev/null; "
    cmd += "[ -s " + outArg + " ] || mpc -q albumart " + fileArg + " > " + outArg + " 2>/dev/null; "
    cmd += "test -s " + outArg
    coverProc.command = ["sh", "-c", cmd]
    coverProc.running = true
  }

  function trackCover(file) {
    const c = root.host.trackCovers[file]
    return typeof c === "string" ? c : ""
  }

  function ensureTrackCover(file) {
    if (file.length === 0 || root.host.trackCovers[file] !== undefined) {
      return
    }
    const next = Object.assign({}, root.host.trackCovers)
    next[file] = null
    root.host.trackCovers = next
    root.host.trackCoverQueue = root.host.trackCoverQueue.concat([file])
    root.host.pumpTrackCover()
  }

  function pumpTrackCover() {
    if (trackCoverProc.running || root.host.trackCoverQueue.length === 0) {
      return
    }
    const file = root.host.trackCoverQueue[0]
    root.host.trackCoverQueue = root.host.trackCoverQueue.slice(1)
    trackCoverProc.tag = file
    const out = root.host.cacheDir + "/track-" + Qt.md5(file) + ".img"
    trackCoverProc.out = out
    const outArg = root.host.shellQuote(out)
    const fileArg = root.host.shellQuote(file)
    let cmd = "mkdir -p " + root.host.shellQuote(root.host.cacheDir) + "; "
    cmd += "if [ -s " + outArg + " ]; then touch " + outArg
      + "; else mpc -q readpicture " + fileArg + " > " + outArg
      + " 2>/dev/null; fi; "
    cmd += "[ -s " + outArg + " ] || mpc -q albumart " + fileArg + " > " + outArg + " 2>/dev/null; "
    cmd += "[ -s " + outArg + " ] || { rm -f " + outArg + "; exit 1; }"
    trackCoverProc.command = ["sh", "-c", cmd]
    trackCoverProc.running = true
  }

  property Process coverProc: Process {
    id: coverProcObj


    property int tag: 0

    running: false
    onExited: (code, status) => {
      if (root.host.coverRestartPending) {
        root.host.coverRestartPending = false
        root.host.resolveCover()
        return
      }
      if (coverProcObj.tag !== root.host.artIndex) {
        return
      }
      root.host.coverPath = code === 0
        ? root.host.cacheDir + "/cover-" + root.host.artIndex + ".img"
        : ""
    }
  }

  property Process trackCoverProc: Process {
    id: trackCoverProcObj


    property string tag: ""
    property string out: ""

    running: false
    onExited: (code, status) => {
      const next = Object.assign({}, root.host.trackCovers)
      next[trackCoverProcObj.tag] = code === 0 ? trackCoverProcObj.out : ""
      root.host.trackCovers = next
      root.host.pumpTrackCover()
    }
  }
}
