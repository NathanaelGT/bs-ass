.pragma library

function matchesQuery(entry, q) {
  return (entry.title || "").toLowerCase().indexOf(q) >= 0
    || (entry.artist || "").toLowerCase().indexOf(q) >= 0
}

function trackEntry(tracks, path) {
  for (let i = 0; i < tracks.length; i++) {
    if (tracks[i].path === path) {
      return tracks[i]
    }
  }
  return null
}

function dirEntries(mpd, path) {
  const folder = mpd.folders[path]
  return folder && folder.entries ? folder.entries : []
}

function breadcrumb(panel) {
  const segs = [
    {
      path: "",
      label: "Music"
    }
  ]
  if (panel.inCollection) {
    segs.push({
      path: panel.browsePath,
      label: panel.browsePath === "pinned" ? "Pinned" : "Favorites"
    })
    return segs
  }
  if (panel.browsePath.length === 0) {
    return segs
  }
  const parts = panel.browsePath.split("/")
  let cur = ""
  for (let i = 0; i < parts.length; i++) {
    cur = cur.length > 0 ? cur + "/" + parts[i] : parts[i]
    segs.push({
      path: cur,
      label: parts[i]
    })
  }
  return segs
}

function trackRows(panel) {
  if (panel.searching) {
    if (panel.inCollection) {
      const q = panel.searchText.trim().toLowerCase()
      return panel.collectionEntries.filter(e => matchesQuery(e, q))
    }
    return panel.searchResults
  }
  if (panel.inCollection) {
    return panel.collectionEntries
  }
  return panel.currentDirEntries.filter(e => e.type === "file")
}

function folderListRows(panel) {
  const out = []
  for (let i = 0; i < panel.collectionRows.length; i++) {
    const c = panel.collectionRows[i]
    out.push({
      kind: c.kind,
      path: c.path,
      label: c.label,
      num: 0,
      entry: null
    })
  }
  for (let i = 0; i < panel.folderRows.length; i++) {
    const d = panel.folderRows[i]
    out.push({
      kind: "dir",
      path: d.path,
      label: d.name,
      num: 0,
      entry: null
    })
  }
  const tracks = panel.trackRows
  for (let i = 0; i < tracks.length; i++) {
    out.push({
      kind: "file",
      path: tracks[i].path,
      label: "",
      num: i + 1,
      entry: tracks[i]
    })
  }
  return out
}

function folderStops(panel) {
  const out = []
  let y = 0
  const rows = panel.folderListRows
  for (let i = 0; i < rows.length; i++) {
    out.push(y)
    y += (rows[i].kind === "file" ? panel.s(44) : panel.s(31)) + panel.s(4)
  }
  return out
}
