.pragma library

function isAncestorOf(ancestor, path) {
  if (ancestor.length === 0) {
    return true
  }
  return path.indexOf(ancestor + "/") === 0
}

function backPath(path) {
  const idx = path.lastIndexOf("/")
  return idx > 0 ? path.slice(0, idx) : ""
}

function loadPath(panel, mpd) {
  if (panel.inCollection) {
    mpd.loadAllSongs(() => {})
    return
  }
  mpd.lsdir(panel.browsePath, () => {})
  mpd.fetchCount(panel.browsePath, () => {})
}

function runSearch(panel, mpd) {
  const q = panel.searchText.trim()
  panel.searchSeq = panel.searchSeq + 1
  const tag = panel.searchSeq
  if (q.length === 0 || panel.inCollection) {
    panel.searchResults = []
    panel.searchPending = false
    return
  }
  panel.searchPending = true
  panel.searchResults = []
  mpd.searchSubtree(panel.browsePath, q, entries => {
    if (tag !== panel.searchSeq) {
      return
    }
    panel.searchPending = false
    panel.searchResults = entries
  })
}

function goTo(panel, mpd, list, scroll, navAnim, searchTimer, path) {
  if (path === panel.browsePath) {
    return
  }
  panel.navDirection = isAncestorOf(path, panel.browsePath) ? -1 : 1
  panel.browsePath = path
  panel.searchResults = []
  panel.searchPending = false
  searchTimer.stop()
  loadPath(panel, mpd)
  if (panel.searching) {
    runSearch(panel, mpd)
  }
  scroll.snap()
  list.contentY = 0
  list.x = panel.navDirection > 0 ? list.width : -list.width
  navAnim.to = 0
  navAnim.restart()
}

function playRowPath(panel, mpd, path) {
  if (path === "pinned") {
    mpd.playPinned("", panel.screenId)
  } else if (path === "favorites") {
    mpd.playFavorites("", panel.screenId)
  } else {
    mpd.playFolder(path, panel.screenId)
  }
}

function canPlayCurrent(panel) {
  if (panel.searching) {
    return panel.trackRows.length > 0
  }
  if (panel.inCollection) {
    return panel.collectionEntries.length > 0
  }
  return true
}

function playCurrent(panel, mpd) {
  if (panel.searching) {
    const uris = panel.trackRows.map(e => e.path)
    if (uris.length > 0) {
      mpd.playTracks(uris, panel.browsePath, "", panel.screenId)
    }
    return
  }
  if (panel.browsePath.length === 0) {
    mpd.playAll(panel.screenId)
    return
  }
  playRowPath(panel, mpd, panel.browsePath)
}

function playSearchFrom(panel, mpd, entry) {
  const uris = panel.trackRows.map(e => e.path)
  mpd.playTracks(uris, panel.browsePath, entry.path, panel.screenId)
}

function trackCountText(n) {
  return n + (n === 1 ? " track" : " tracks")
}

function metaText(panel, mpd) {
  if (panel.searching) {
    return panel.searchPending
      ? "Searching…"
      : trackCountText(panel.trackRows.length)
  }
  if (panel.inCollection) {
    return trackCountText(panel.collectionEntries.length)
  }
  const c = mpd.counts[panel.browsePath]
  if (c) {
    return trackCountText(c.songs) + " · " + mpd.fmtTime(c.playtime)
  }
  return ""
}

function playLabel(panel) {
  if (panel.searching) {
    return "Play results"
  }
  if (panel.browsePath.length === 0) {
    return "Play"
  }
  if (panel.inCollection) {
    return panel.browsePath === "pinned" ? "Play Pinned" : "Play Favorites"
  }
  return "Play"
}

function searchPlaceholder(panel) {
  if (panel.currentTab !== 0 || panel.inCollection) {
    return "Title or artist…"
  }
  return "Title, artist, album or file…"
}

function searchTextChanged(panel, searchTimer) {
  searchTimer.stop()
  panel.searchSeq = panel.searchSeq + 1
  if (panel.searchText.trim().length > 0 && !panel.inCollection) {
    panel.searchResults = []
    panel.searchPending = true
    searchTimer.restart()
  } else {
    panel.searchResults = []
    panel.searchPending = false
  }
}

function syncFolderModel(model, items) {
  for (let i = model.count - 1; i >= 0; i--) {
    const path = model.get(i).path
    let found = false
    for (let j = 0; j < items.length; j++) {
      if (items[j].path === path) {
        found = true
        break
      }
    }
    if (!found) {
      model.remove(i)
    }
  }
  for (let j = 0; j < items.length; j++) {
    const it = items[j]
    let at = -1
    for (let i = 0; i < model.count; i++) {
      if (model.get(i).path === it.path) {
        at = i
        break
      }
    }
    if (at < 0) {
      model.insert(j, {
        kind: it.kind,
        path: it.path,
        label: it.label,
        num: it.num
      })
    } else {
      if (at !== j) {
        model.move(at, j, 1)
      }
      const row = model.get(j)
      if (row.kind !== it.kind) {
        model.setProperty(j, "kind", it.kind)
      }
      if (row.label !== it.label) {
        model.setProperty(j, "label", it.label)
      }
      if (row.num !== it.num) {
        model.setProperty(j, "num", it.num)
      }
    }
  }
}

function testFolderState(panel, mpd) {
  const rows = []
  for (let i = 0; i < panel.collectionRows.length; i++) {
    rows.push({
      kind: panel.collectionRows[i].kind,
      path: panel.collectionRows[i].path,
      label: panel.collectionRows[i].label
    })
  }
  for (let i = 0; i < panel.folderRows.length; i++) {
    rows.push({
      kind: "dir",
      path: panel.folderRows[i].path,
      label: panel.folderRows[i].name
    })
  }
  const tracks = panel.trackRows
  for (let i = 0; i < tracks.length; i++) {
    rows.push({
      kind: "file",
      path: tracks[i].path,
      label: tracks[i].title || tracks[i].name
    })
  }
  return {
    open: panel.open,
    tab: panel.currentTab,
    path: panel.browsePath,
    search: panel.searchText,
    searching: panel.searching,
    pending: panel.searchPending,
    breadcrumb: panel.breadcrumb,
    meta: metaText(panel, mpd),
    rows: rows
  }
}

function testFolderNavigate(panel, mpd, list, scroll, navAnim, searchTimer, path) {
  if (path === "back") {
    goTo(panel, mpd, list, scroll, navAnim, searchTimer, backPath(panel.browsePath))
  } else {
    goTo(panel, mpd, list, scroll, navAnim, searchTimer, path)
  }
  return true
}

function testFolderSearch(panel, mpd, searchTimer, query) {
  panel.searchText = query
  searchTimer.stop()
  runSearch(panel, mpd)
  return true
}

function testFolderRowRect(list, index) {
  const del = list.itemAtIndex(index)
  if (!del) {
    return null
  }
  const p = del.mapToItem(null, del.width / 2, del.height / 2)
  return {
    x: Math.round(p.x),
    y: Math.round(p.y)
  }
}
