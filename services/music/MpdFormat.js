.pragma library

function shellQuote(s) {
  return "'" + String(s).replace(/'/g, "'\\''") + "'"
}

function esc(s) {
  if (s === null || s === undefined) {
    return ""
  }
  return String(s).replace(/\\/g, "\\\\").replace(/"/g, '\\"')
}

function baseName(file) {
  if (!file) {
    return ""
  }
  const slash = file.lastIndexOf("/")
  return slash >= 0 ? file.slice(slash + 1) : file
}

function parentDir(file) {
  if (!file) {
    return ""
  }
  const slash = file.lastIndexOf("/")
  return slash >= 0 ? file.slice(0, slash) : ""
}

function parseFileTags(file) {
  const base = baseName(file)
  const dot = base.lastIndexOf(".")
  const name = dot > 0 ? base.slice(0, dot) : base
  const idx = name.indexOf(" - ")
  if (idx > 0) {
    return {
      artist: name.slice(0, idx).trim(),
      title: name.slice(idx + 3).trim()
    }
  }
  return {
    artist: "",
    title: name.trim()
  }
}

function toNum(value) {
  const n = parseFloat(value)
  return isNaN(n) ? 0 : n
}

function toInt(value, fallback) {
  const n = parseInt(value)
  return isNaN(n) ? (fallback === undefined ? 0 : fallback) : n
}

function parsePairs(lines) {
  const out = {}
  for (let i = 0; i < lines.length; i++) {
    const idx = lines[i].indexOf(": ")
    if (idx > 0) {
      const key = lines[i].slice(0, idx)
      if (out[key] === undefined) {
        out[key] = lines[i].slice(idx + 2)
      }
    }
  }
  return out
}

function parseSongs(lines) {
  const out = []
  let current = null
  for (let i = 0; i < lines.length; i++) {
    const idx = lines[i].indexOf(": ")
    if (idx <= 0) {
      continue
    }
    const key = lines[i].slice(0, idx)
    const value = lines[i].slice(idx + 2)
    if (key === "file") {
      current = {
        file: value
      }
      out.push(current)
    } else if (current !== null && current[key] === undefined) {
      current[key] = value
    }
  }
  return out
}

function parseLsInfo(lines) {
  const out = []
  let cur = null
  for (let i = 0; i < lines.length; i++) {
    const idx = lines[i].indexOf(": ")
    if (idx <= 0) {
      continue
    }
    const key = lines[i].slice(0, idx)
    const value = lines[i].slice(idx + 2)
    if (key === "directory") {
      out.push({
        type: "dir",
        name: value.split("/").pop(),
        path: value
      })
      cur = null
    } else if (key === "file") {
      cur = {
        type: "file",
        name: value.split("/").pop(),
        path: value,
        title: "",
        artist: "",
        duration: 0
      }
      out.push(cur)
    } else if (cur) {
      if (key === "Title") {
        cur.title = value
      } else if (key === "Artist" || key === "AlbumArtist") {
        if (!cur.artist) {
          cur.artist = value
        }
      } else if (key === "Time") {
        cur.duration = toNum(value)
      } else if (key === "Album") {
        cur.album = value
      }
    }
  }
  for (let i = 0; i < out.length; i++) {
    if (out[i].type !== "file" || (out[i].title && out[i].artist)) {
      continue
    }
    const tags = parseFileTags(out[i].path)
    if (!out[i].title) {
      out[i].title = tags.title
    }
    if (!out[i].artist) {
      out[i].artist = tags.artist
    }
  }
  return out
}

function parseCount(lines) {
  const p = parsePairs(lines)
  return {
    songs: toInt(p.songs, 0),
    playtime: toInt(p.playtime, 0)
  }
}

function parseStickerFind(lines) {
  const set = {}
  const uris = []
  for (let i = 0; i < lines.length; i++) {
    const line = lines[i]
    if (line.indexOf("file: ") === 0) {
      const uri = line.slice(6)
      uris.push(uri)
    }
  }
  for (let i = 0; i < uris.length; i++) {
    set[uris[i]] = true
  }
  return set
}

function fmtTime(seconds) {
  const total = Math.max(0, Math.round(seconds))
  const h = Math.floor(total / 3600)
  const m = Math.floor((total % 3600) / 60)
  const s = total % 60
  const mm = h > 0 ? String(m).padStart(2, "0") : String(m)
  const ss = String(s).padStart(2, "0")
  return h > 0 ? h + ":" + mm + ":" + ss : mm + ":" + ss
}

function fmtCount(value) {
  const n = Math.max(0, Math.round(value))
  return String(n).replace(/\B(?=(\d{3})+(?!\d))/g, ",")
}
