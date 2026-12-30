.pragma library

function applyReading(root, text) {
  const parts = text.trim().split(/\s+/)
  let parsed = false
  if (parts.length >= 4) {
    const current = parseInt(parts[2], 10)
    const max = parseInt(parts[3], 10)
    if (!isNaN(current) && max > 0) {
      const v = current / max
      parsed = true
      if (parts[0] === "EXT") {
        root.extBase = v
        if (root.changeQueue.length === 0) {
          root.extLevel = v
        }
      } else if (parts[0] === "INT") {
        root.intBase = v
        if (root.intQueue.length === 0) {
          root.intLevel = v
        }
      }
    }
  }
  return parsed
}

function applyResult(root, rt, scripts, text) {
  const parsed = applyReading(root, text)
  if (root.notifyUpdate) {
    root.notifyUpdate = false
    if (parsed) {
      root.level = root.lastTouchedInt ? root.intLevel : root.extLevel
      root.updated()
    }
  }
  runNext(root, rt, scripts)
  runNextInt(root, rt, scripts)
}

function applyRefresh(root, text) {
  const stale = text.startsWith("INT") ? root.intReadStale : root.extReadStale
  if (!stale) {
    applyReading(root, text)
  }
}

function rollBackInt(root) {
  if (root.intQueue.length > 0) {
    return
  }
  root.intLevel = root.intBase
  root.level = root.lastTouchedInt ? root.intLevel : root.extLevel
  root.updated()
}

function rollBackExt(root) {
  if (root.changeQueue.length > 0) {
    return
  }
  root.extLevel = root.extBase
  root.level = root.lastTouchedInt ? root.intLevel : root.extLevel
  root.updated()
}

function refresh(root, rt, scripts) {
  if (rt.work.running || rt.refreshP.running || root.changeQueue.length > 0) {
    return
  }
  root.intReadStale = rt.intP.running || root.intQueue.length > 0
  root.extReadStale = false
  rt.refreshP.command = ["bash", "-lc", scripts.script(root.ddcMap, null)]
  rt.refreshP.running = true
}

function detect(rt) {
  rt.detectP.running = true
}

function cancelRestore(root, rt) {
  if (!root.dimmed && !root.pendingRestore && !root.restoreQueued
    && !rt.restoreP.running && !root.roundTrip) {
    return
  }
  if (rt.restoreP.running && root.restoreCancelPath !== "") {
    rt.shell.execDetached(["touch", root.restoreCancelPath])
  }
  root.dimmed = false
  rt.store.preDim = "{}"
  rt.store.dimDisplays = "{}"
  root.pendingRestore = false
  root.restoreQueued = false
  root.roundTrip = false
  rt.roundTripT.stop()
  if (rt.retryT.running && !root.dimQueued) {
    rt.retryT.stop()
  }
}

function change(root, rt, scripts, delta) {
  if (Math.round(Math.abs(delta) * 100) <= 0) {
    return
  }
  cancelRestore(root, rt)
  root.lastTouchedScreen = "eDP-1"
  if (!rt.intP.running && root.intQueue.length === 0) {
    root.intBase = root.intLevel
  }
  root.intReadStale = true
  root.intLevel = scripts.clampLevel(root.intLevel + delta)
  root.level = root.intLevel
  root.lastTouchedInt = true
  root.updated()
  enqueue(root, rt, scripts, Math.round(delta * 100), false)
}

function changeExt(root, rt, scripts, delta) {
  if (Object.keys(root.ddcMap).length === 0) {
    rt.detectT.restart()
    return
  }
  cancelRestore(root, rt)
  root.lastTouchedScreen = Object.keys(root.ddcMap)[0]
  if (!rt.work.running && root.changeQueue.length === 0) {
    root.extBase = root.extLevel
  }
  root.extReadStale = true
  root.extLevel = scripts.clampLevel(root.extLevel + delta)
  root.level = root.extLevel
  root.lastTouchedInt = false
  root.updated()
  enqueue(root, rt, scripts, Math.round(delta * 100), true)
}

function syncInt(root, rt, scripts) {
  if (rt.intSync.running) {
    rt.syncT.restart()
    return
  }
  rt.intSync.command = ["bash", "-lc", scripts.syncIntScript()]
  rt.intSync.running = true
}

function enqueue(root, rt, scripts, delta, ext) {
  const queue = ext ? root.changeQueue : root.intQueue
  const last = queue.length > 0 ? queue[queue.length - 1] : null
  if (last && Math.abs(last.delta) < 30) {
    last.delta += delta
  } else {
    queue.push({
      delta: delta
    })
  }
  if (ext) {
    if (!rt.work.running) {
      runNext(root, rt, scripts)
    }
  } else {
    if (!rt.intP.running) {
      runNextInt(root, rt, scripts)
    }
  }
}

function runNext(root, rt, scripts) {
  if (rt.work.running || root.changeQueue.length === 0) {
    return
  }
  if (Object.keys(root.ddcMap).length === 0) {
    root.changeQueue = []
    root.notifyUpdate = false
    return
  }
  const entry = root.changeQueue.shift()
  root.notifyUpdate = true
  const prefix = scripts.cancelPrefix(rt.restoreP.running, root.restoreCancelPath)
  rt.work.command = ["bash", "-lc", scripts.extScript(root.ddcMap, entry.delta, prefix)]
  rt.work.running = true
}

function runNextInt(root, rt, scripts) {
  if (rt.intP.running || root.intQueue.length === 0) {
    return
  }
  const entry = root.intQueue.shift()
  root.notifyUpdate = true
  const prefix = scripts.cancelPrefix(rt.restoreP.running, root.restoreCancelPath)
  rt.intP.command = ["bash", "-lc", scripts.intScript(entry.delta, prefix)]
  rt.intP.running = true
}

function dim(root, rt, scripts) {
  if (root.dimmed || rt.dimP.running) {
    return false
  }
  if (rt.detectP.running || rt.work.running || root.changeQueue.length > 0
    || rt.intP.running || root.intQueue.length > 0) {
    root.dimQueued = true
    rt.retryT.restart()
    return false
  }
  root.dimQueued = false
  rt.dimP.command = ["bash", "-lc", scripts.dimScript(root.ddcMap)]
  rt.dimP.running = true
  return true
}

function revert(root, rt, scripts) {
  root.dimQueued = false
  if (rt.dimP.running) {
    root.pendingRestore = true
    return true
  }
  return restore(root, rt, scripts)
}

function restore(root, rt, scripts) {
  if (!root.dimmed) {
    root.roundTrip = false
    return false
  }
  if (rt.restoreP.running) {
    return false
  }
  if (rt.detectP.running || rt.work.running || root.changeQueue.length > 0
    || rt.intP.running || root.intQueue.length > 0) {
    root.restoreQueued = true
    rt.retryT.restart()
    return false
  }
  root.restoreQueued = false
  root.restoreSeq += 1
  root.restoreCancelPath = "/tmp/brightness-restore-" + root.restoreSeq + ".cancel"
  rt.restoreP.command = ["bash", "-lc",
    scripts.restoreScript(root.preDim, root.dimDisplays, root.restoreCancelPath)]
  rt.restoreP.running = true
  rt.watchdogT.restart()
  return true
}

function applyDim(root, rt, scripts, text) {
  const stored = {}
  const displays = {}
  const lines = text.trim().split("\n")
  for (let i = 0; i < lines.length; i++) {
    const parts = lines[i].trim().split(/\s+/)
    if (parts.length < 3 || parts[0] !== "DIM") {
      continue
    }
    const value = parseInt(parts[2], 10)
    stored[parts[1]] = isNaN(value) ? 0 : value
    const display = parseInt(parts[3], 10)
    if (!isNaN(display)) {
      displays[parts[1]] = display
    }
  }
  rt.store.dimDisplays = JSON.stringify(displays)
  rt.store.preDim = JSON.stringify(stored)
  root.dimmed = true
  root.intReadStale = true
  root.extReadStale = true
  root.intLevel = 0
  root.extLevel = 0
  root.level = 0
  if (root.pendingRestore) {
    root.pendingRestore = false
    restore(root, rt, scripts)
    return
  }
  if (root.roundTrip) {
    rt.roundTripT.restart()
  }
}

function applyRestored(root, line) {
  const parts = line.trim().split(/\s+/)
  if (parts.length < 3 || parts[0] !== "RST") {
    return
  }
  const value = parseInt(parts[2], 10)
  if (isNaN(value)) {
    return
  }
  if (parts[1] === "eDP-1") {
    root.intReadStale = true
    root.intBase = value / 100
    root.intLevel = root.intBase
  } else {
    root.extReadStale = true
    root.extBase = value / 100
    root.extLevel = root.extBase
  }
  root.level = root.lastTouchedInt ? root.intLevel : root.extLevel
}

function finishRestore(root, rt, scripts) {
  root.roundTrip = false
  root.dimmed = false
  if (root.restoreCancelPath !== "") {
    rt.shell.execDetached(["rm", "-f", root.restoreCancelPath])
    root.restoreCancelPath = ""
  }
  refresh(root, rt, scripts)
}

function testRoundTrip(root, rt, scripts) {
  rt.shell.execDetached(["notify-send", "-a", "opencode", "-u", "normal", "opencode",
    "idle chain round trip: dimming every monitor to 0, restoring in 4 s"])
  root.roundTrip = true
  if (!dim(root, rt, scripts)) {
    rt.roundTripT.restart()
  }
  return testState(root)
}

function testState(root) {
  return {
    dimmed: root.dimmed,
    roundTrip: root.roundTrip,
    preDim: root.preDim,
    lastTouchedScreen: root.lastTouchedScreen,
    level: root.level,
    intLevel: root.intLevel,
    extLevel: root.extLevel,
    queue: root.changeQueue.length,
    intQueue: root.intQueue.length,
    ddc: root.ddcMap
  }
}
