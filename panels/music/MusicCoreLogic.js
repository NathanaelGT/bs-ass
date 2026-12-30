.pragma library

function matchesSearch(panel, title, artist) {
  const q = panel.searchText.trim().toLowerCase()
  if (q.length === 0) {
    return true
  }
  return (title || "").toLowerCase().indexOf(q) >= 0
    || (artist || "").toLowerCase().indexOf(q) >= 0
}

function previewSeek(panel, mpd, timer, fraction) {
  const clamped = Math.max(0, Math.min(1, fraction))
  if (mpd.duration <= 0) {
    return
  }
  panel.seeking = true
  panel.seekPreview = clamped
  timer.restart()
}

function commitSeek(panel, mpd) {
  if (!panel.seeking) {
    return
  }
  panel.seeking = false
  mpd.seek(panel.seekPreview * mpd.duration)
}

function wheelSeek(mpd, delta) {
  if (mpd.duration <= 0) {
    return
  }
  mpd.seek(mpd.elapsed + (delta > 0 ? 1 : -1) * 5)
}

function wheelVolume(mpd, delta) {
  mpd.setVolume(mpd.displayVolume + (delta > 0 ? 1 : -1))
}

function switchTab(mpd, i) {
  mpd.lastTab = i
  mpd.saveState()
}

function keyPressed(panel, mpd, event, keys) {
  if (event.key === keys[0]) {
    mpd.toggle(panel.screenId)
  } else if (event.key === keys[1]) {
    mpd.seek(mpd.elapsed - 5)
  } else if (event.key === keys[2]) {
    mpd.seek(mpd.elapsed + 5)
  } else if (event.key === keys[3]) {
    mpd.setVolume(mpd.displayVolume + 1)
  } else if (event.key === keys[4]) {
    mpd.setVolume(mpd.displayVolume - 1)
  } else if (event.key === keys[5]) {
    panel.closeRoute()
  } else {
    return
  }
  event.accepted = true
}
