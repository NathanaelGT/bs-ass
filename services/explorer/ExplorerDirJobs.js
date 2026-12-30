.pragma library

function request(env, path, role, owner) {
  const root = env.root
  if (env.archive.contains(path)) {
    archiveRequest(env, { kind: "read", path: path, owner: owner })
    return
  }
  const active = root.activeJob
  if (active && active.owner === owner && active.path === path) {
    return
  }
  for (let i = 0; i < root.readQueue.length; i++) {
    const queued = root.readQueue[i]
    if (queued.owner === owner && queued.path === path) {
      if (role !== "preload") {
        queued.role = role
      }
      return
    }
  }
  root.readQueue.push({ path: path, role: role, owner: owner })
  pumpRead(env)
}

function archiveRequest(env, job) {
  const root = env.root
  if (!env.archive.ready(job.path)) {
    root.archiveWaits.push(job)
    return
  }
  const listing = env.archive.listing(job.path)
  env.callLater(() => {
    if (job.kind === "probe") {
      root.probeReady(
        job.path, listing ? Math.min(listing.length, root.probeLimit - 1) : 0
      )
    } else {
      job.owner.receiveRead?.(
        job.path, listing ? listing.slice() : [], listing === null, 0, 0, false
      )
    }
  })
}

function serveArchiveWaits(env) {
  const root = env.root
  const waits = root.archiveWaits
  root.archiveWaits = []
  waits.forEach(job => {
    if (env.archive.contains(job.path)) {
      archiveRequest(env, job)
    }
  })
}

function clearReadQueue(env) {
  env.root.readQueue = []
}

function cancelRole(env, owner, role) {
  const root = env.root
  root.readQueue = root.readQueue.filter(job => job.owner !== owner || job.role !== role)
  root.headQueue = root.headQueue.filter(job => job.owner !== owner || job.role !== role)
  root.headLatest = root.headLatest.filter(entry => entry.owner !== owner || entry.role !== role)
  if (env.headProc.job && env.headProc.job.owner === owner && env.headProc.job.role === role) {
    env.headProc.job.canceled = true
  }
}

function requestProbe(env, path, urgent) {
  const root = env.root
  if (env.archive.contains(path)) {
    archiveRequest(env, { kind: "probe", path: path })
    return
  }
  if (env.probeProc.job === path) {
    return
  }
  const at = root.probeQueue.indexOf(path)
  if (at >= 0) {
    if (!urgent || at === 0) {
      return
    }
    root.probeQueue.splice(at, 1)
  }
  if (urgent) {
    root.probeQueue.unshift(path)
  } else {
    root.probeQueue.push(path)
  }
  pumpProbe(env)
}

function requestHead(env, path, role, owner, count, reverse, hidden) {
  const root = env.root
  if (env.archive.contains(path)) {
    return
  }
  root.headSeq += 1
  const seq = root.headSeq
  root.headQueue = root.headQueue.filter(job => job.owner !== owner || job.role !== role)
  root.headLatest = root.headLatest.filter(
    entry => entry.owner !== owner || entry.role !== role
  )
  root.headLatest.push({ owner: owner, role: role, seq: seq })
  root.headQueue.push({
    path: path, role: role, owner: owner, count: count,
    reverse: reverse, hidden: hidden, seq: seq
  })
  pumpHead(env)
}

function headCurrent(env, job) {
  const root = env.root
  if (!job || job.canceled === true) {
    return false
  }
  for (let i = 0; i < root.headLatest.length; i++) {
    const entry = root.headLatest[i]
    if (entry.owner === job.owner && entry.role === job.role) {
      return entry.seq === job.seq
    }
  }
  return false
}

function pumpHead(env) {
  const root = env.root
  if (env.headProc.job || root.headQueue.length === 0) {
    return
  }
  const job = root.headQueue.shift()
  env.headProc.job = job
  env.headProc.command = env.parse.bounded(
    root.timeoutSeconds, env.parse.headCommand(env.shellDir, job)
  )
  env.headProc.running = true
}

function finishHead(env, text, timedOut) {
  const root = env.root
  const job = env.headProc.job
  env.headProc.job = null
  if (job && headCurrent(env, job)) {
    const entries = []
    const size = text.length
    let pos = 0
    while (pos < size) {
      let end = text.indexOf("\n", pos)
      if (end < 0) {
        end = size
      }
      const entry = end > pos ? env.parse.entryAt(root, text, pos, end) : null
      if (entry) {
        entries.push(entry)
      }
      pos = end + 1
    }
    job.owner.receiveHead?.(job.role, job.path, entries, job.reverse, job.hidden, timedOut)
  }
  pumpHead(env)
}

function clearProbeQueue(env) {
  env.root.probeQueue = []
}

function pumpProbe(env) {
  const root = env.root
  if (root.probeBusy || root.probeQueue.length === 0) {
    return
  }
  const path = root.probeQueue.shift()
  root.probeBusy = true
  env.probeProc.job = path
  const command = "find -H \"$1\" -mindepth 1 -maxdepth 1 -printf . " +
    "2>/dev/null | head -c " + root.probeLimit + " | wc -c"
  env.probeProc.command = env.parse.bounded(root.timeoutSeconds, [
    "sh", "-c", command, "sh", path
  ])
  env.probeProc.running = true
}

function finishProbe(env, text) {
  const root = env.root
  const path = env.probeProc.job
  env.probeProc.job = ""
  root.probeBusy = false
  const count = parseInt(text.trim())
  root.probeReady(path, isNaN(count) ? -1 : count)
  pumpProbe(env)
}

function finishRead(env, job, entries, denied, ms, buildMs, timedOut) {
  const root = env.root
  root.activeJob = null
  root.readBusy = false
  job.owner.receiveRead?.(job.path, entries, denied, ms, buildMs, timedOut)
  pumpRead(env)
}

function pumpRead(env) {
  const root = env.root
  if (root.readBusy || root.readQueue.length === 0) {
    return
  }
  let next = 0
  for (let i = 0; i < root.readQueue.length; i++) {
    if (root.readQueue[i].role !== "preload") {
      next = i
      break
    }
  }
  const job = root.readQueue.splice(next, 1)[0]
  root.activeJob = job
  root.readBusy = true
  root.readStarted = Date.now()
  env.readProc.job = job
  env.readProc.command = env.parse.bounded(
    root.timeoutSeconds, env.parse.findCommand(job.path)
  )
  env.readProc.running = true
}

function beginParse(env, job, text, denied, ms) {
  const root = env.root
  root.parseJob = job
  root.parseText = text
  root.parsePos = 0
  root.parseEntries = []
  root.parseDenied = denied
  root.parseReadMs = ms
  root.parseStart = Date.now()
  env.timer.restart()
}

function parseChunk(env) {
  const root = env.root
  const text = root.parseText
  const entries = root.parseEntries
  const size = text.length
  const tickStart = Date.now()
  let lines = 0
  let pos = root.parsePos
  while (pos < size) {
    let end = text.indexOf("\n", pos)
    if (end < 0) {
      end = size
    }
    if (end > pos) {
      const entry = env.parse.entryAt(root, text, pos, end)
      if (entry) {
        entries.push(entry)
      }
    }
    pos = end + 1
    lines += 1
    if (lines >= 2048 && Date.now() - tickStart > 10) {
      break
    }
  }
  root.parsePos = pos
  if (pos < size) {
    env.timer.restart()
    return
  }
  const buildMs = Date.now() - root.parseStart
  const job = root.parseJob
  const denied = root.parseDenied
  const ms = root.parseReadMs
  root.parseText = ""
  root.parseJob = null
  root.parseEntries = []
  finishParse(env, job, entries, denied, ms, buildMs)
}

function finishParse(env, job, entries, denied, ms, buildMs) {
  const root = env.root
  const paths = []
  for (let i = 0; i < entries.length; i++) {
    const entry = entries[i]
    if (entry.isLink && !entry.broken) {
      paths.push(env.parse.childPath(job.path, entry.name))
    }
  }
  if (paths.length === 0) {
    finishRead(env, job, entries, denied, ms, buildMs, false)
    return
  }
  root.linkJob = {
    job: job, entries: entries, denied: denied, ms: ms,
    buildMs: buildMs, paths: paths, pos: 0
  }
  runLinkChunk(env)
}

function runLinkChunk(env) {
  const root = env.root
  const pending = root.linkJob
  if (!pending) {
    return
  }
  if (pending.pos >= pending.paths.length) {
    root.linkJob = null
    finishRead(
      env, pending.job, pending.entries, pending.denied,
      pending.ms, pending.buildMs, false
    )
    return
  }
  const chunk = pending.paths.slice(
    pending.pos, pending.pos + root.linkTargetChunkSize
  )
  pending.pos += chunk.length
  env.statProc.command = env.parse.bounded(root.timeoutSeconds, [
    "stat", "-L", "-c", "%a\t%u\t%g\t%.9Y\t%s\t%n", "--"
  ].concat(chunk))
  env.statProc.running = true
}

function finishLinkPass(env, text, timedOut) {
  const root = env.root
  const pending = root.linkJob
  if (!pending) {
    return
  }
  if (timedOut) {
    root.linkJob = null
    finishRead(env, pending.job, [], true, pending.ms, pending.buildMs, true)
    return
  }
  env.parse.applyLinkTargets(pending.entries, text)
  runLinkChunk(env)
}

function requestCounts(env, paths) {
  const root = env.root
  for (let i = 0; i < paths.length; i++) {
    const path = paths[i]
    if (env.archive.contains(path)) {
      const listing = env.archive.listing(path)
      if (listing) {
        root.countReady(path, listing.length)
      }
      continue
    }
    if (root.countQueue.indexOf(path) >= 0) {
      continue
    }
    if (root.countQueue.length >= root.countQueueLimit) {
      break
    }
    root.countQueue.push(path)
  }
  pumpCount(env)
}

function clearCountQueue(env) {
  env.root.countQueue = []
}

function pumpCount(env) {
  const root = env.root
  if (root.countBusy || root.countQueue.length === 0) {
    return
  }
  const path = root.countQueue.shift()
  root.countBusy = true
  env.countProc.job = path
  env.countProc.command = env.parse.bounded(root.timeoutSeconds, [
    "find", "-H", path, "-mindepth", "1", "-maxdepth", "1", "-printf", "."
  ])
  env.countProc.running = true
}

function finishCount(env, code, text) {
  const root = env.root
  const path = env.countProc.job
  env.countProc.job = ""
  root.countBusy = false
  if (path) {
    root.countReady(path, code === 0 ? text.length : -1)
  }
  root.countsProgressed()
}
