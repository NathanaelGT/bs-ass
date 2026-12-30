.pragma library

function parseGpu(root, text) {
  const lines = text.split("\n")
  const per = {}
  let reported = false
  for (let i = 0; i < lines.length; i++) {
    const f = lines[i].split("\t")
    if (f[0] === "N" && f.length >= 4) {
      per[f[1]] = {
        u: parseFloat(f[2]),
        m: parseFloat(f[3])
      }
    } else if (f[0] === "D" && f.length >= 8) {
      reported = true
      const u = parseFloat(f[1])
      const t = parseFloat(f[2])
      const w = parseFloat(f[3])
      const vu = parseFloat(f[4])
      const vt = parseFloat(f[5])
      root.gpuUsage = isNaN(u) ? 0 : u
      root.gpuTemp = isNaN(t) ? 0 : t
      root.gpuWatt = isNaN(w) ? 0 : w
      root.gpuVramUsed = (isNaN(vu) ? 0 : vu) * 1048576
      root.gpuVramTotal = (isNaN(vt) ? 0 : vt) * 1048576
      root.gpuClock = f[6] !== undefined ? f[6].replace(/ MHz/, "") : ""
      root.gpuName = f[7] !== undefined ? f[7] : ""
      root.gpuPstate = f[8] !== undefined ? f[8] : ""
    }
  }
  if (!reported) {
    root.gpuUsage = 0
    root.gpuTemp = 0
    root.gpuWatt = 0
    root.gpuVramUsed = 0
    root.gpuVramTotal = 0
    root.gpuClock = ""
    root.gpuPstate = ""
  }
  root.procGpu = per
  if (root.procRaw.length === 0) {
    return
  }
  let changed = false
  const merged = []
  for (let i = 0; i < root.procRaw.length; i++) {
    const r = root.procRaw[i]
    const g = per[r.pid]
    if (g !== undefined && (r.dgpu !== g.u || r.dvram !== g.m)) {
      changed = true
      merged.push(Object.assign({}, r, {
        dgpu: g.u,
        dvram: g.m
      }))
    } else {
      merged.push(r)
    }
  }
  if (changed) {
    root.procRaw = merged
  }
}

function procRate(cur, old, dt, p) {
  if (p === undefined || dt <= 0 || old < 0) {
    return 0
  }
  const d = cur - old
  return d > 0 ? d / dt : 0
}

function parseProcs(root, text, followUp) {
  const lines = text.split("\n")
  let ncpu = 0
  let ts = NaN
  for (let i = 0; i < lines.length; i++) {
    const h = lines[i].split("\t")
    if (h[0] === "H") {
      ncpu = Math.max(1, parseInt(h[1]) || 1)
      ts = parseFloat(h[2])
      break
    }
  }
  if (ncpu === 0) {
    return
  }
  root.procNcpu = ncpu
  const now = !isNaN(ts) && ts > 0 ? ts : Date.now() / 1000
  const first = root.procTs === 0
  const dt = root.procTs > 0 ? now - root.procTs : 0
  const prev = root.procPrev
  const next = {}
  const games = {}
  const rows = []
  for (let i = 0; i < lines.length; i++) {
    const f = lines[i].split("\t")
    if (f[0] === "M" && f.length >= 4) {
      games[f[1]] = {
        name: f[2],
        icon: f[3]
      }
      continue
    }
    if (f.length !== 12 || f[0] !== "P") {
      continue
    }
    const pid = f[1]
    const p = prev[pid]
    const gpu = root.procGpu[pid]
    const ticks = parseFloat(f[3])
    const io = parseFloat(f[5])
    const eng = parseFloat(f[8])
    const net = parseFloat(f[10])
    rows.push({
      pid: parseInt(pid),
      name: f[2],
      cpu: procRate(ticks, p !== undefined ? p.t : 0, dt, p) / root.procNcpu,
      mem: parseFloat(f[4]),
      disk: io < 0 ? -1 : procRate(io, p !== undefined ? p.io : 0, dt, p),
      net: net < 0 ? -1 : procRate(net, p !== undefined ? p.n : 0, dt, p),
      dgpu: gpu !== undefined ? gpu.u : parseFloat(f[6]),
      dvram: gpu !== undefined ? gpu.m : parseFloat(f[7]),
      igpu: eng < 0 ? -1
        : Math.min(100, procRate(eng, p !== undefined ? p.e : 0, dt, p) * 1e-7),
      ivram: parseFloat(f[9]),
      leader: parseInt(f[11])
    })
    next[pid] = {
      t: ticks,
      io: io,
      e: eng,
      n: net
    }
  }
  if (rows.length === 0) {
    return
  }
  root.procPrev = next
  root.procTs = now
  root.procGames = games
  root.procRaw = rows
  if (first) {
    followUp.restart()
  }
}
