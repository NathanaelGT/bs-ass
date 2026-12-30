.pragma library

function procAgg(procs, key, cap) {
  let sum = 0
  let known = false
  for (let i = 0; i < procs.length; i++) {
    const v = procs[i][key]
    if (v >= 0) {
      known = true
      sum += v
    }
  }
  if (!known) {
    return -1
  }
  return cap ? Math.min(100, sum) : sum
}

function procCompare(root, a, b) {
  let r = 0
  if (root.procSort === "name") {
    const na = a.disp !== undefined ? a.disp : a.name
    const nb = b.disp !== undefined ? b.disp : b.name
    r = na.localeCompare(nb)
  } else {
    const va = a[root.procSort] < 0 ? -Infinity : a[root.procSort]
    const vb = b[root.procSort] < 0 ? -Infinity : b[root.procSort]
    r = vb - va
  }
  return root.procAsc ? -r : r
}

function setProcSort(root, key) {
  if (root.procSort === key) {
    root.procAsc = !root.procAsc
  } else {
    root.procSort = key
    root.procAsc = false
  }
}

function procSandboxed(comm) {
  const k = procNormal(comm)
  return k === "bwrap" || k === "firejail" || k.startsWith("flatpak") || k.startsWith("snap")
}

function procNormal(comm) {
  let s = String(comm)
  if (s.startsWith(".")) {
    s = s.substring(1)
  }
  return s.replace(/-wr(apped|a).*$/, "")
}

function procMeta(root, appIcons, quickshell, comm) {
  if (appIcons.procMetaCache[comm] !== undefined) {
    return appIcons.procMetaCache[comm]
  }
  const key = procNormal(comm)
  const d = appIcons.describe(key)
  const icon = d && d.icon ? String(d.icon) : ""
  let source = ""
  if (icon.charAt(0) === "/") {
    source = "file://" + icon
  } else if (icon.length > 0) {
    source = quickshell.iconPath(icon, "")
  }
  if (source === "" && d) {
    source = quickshell.iconPath(key, "")
  }
  if (source === "") {
    const alias = root.procIconAliases[key.toLowerCase()]
    if (alias !== undefined) {
      source = alias
    }
  }
  let hash = 0
  for (let i = 0; i < key.length; i++) {
    hash = (hash + key.charCodeAt(i) * (i + 7)) % 997
  }
  const meta = {
    name: d && d.name
      ? d.name
      : root.procNameAliases[key.toLowerCase()] !== undefined
        ? root.procNameAliases[key.toLowerCase()]
        : key,
    icon: d && d.icon ? d.icon : "",
    source: source,
    letter: key.length > 0 ? key.charAt(0).toUpperCase() : "?",
    accent: root.procAvatarPalette[hash % root.procAvatarPalette.length]
  }
  appIcons.procMetaCache[comm] = meta
  return meta
}

function procNameMatches(name, terms) {
  const hay = name.toLowerCase()
  for (let i = 0; i < terms.length; i++) {
    if (hay.indexOf(terms[i]) < 0) {
      return false
    }
  }
  return true
}

function procMatches(root, appIcons, quickshell, p, groupName, terms) {
  const pretty = procMeta(root, appIcons, quickshell, p.name).name.toLowerCase()
  const hay = p.name.toLowerCase() + " " + pretty + " " + p.pid + " " + groupName.toLowerCase()
  return procNameMatches(hay, terms)
}

function procToplevelClasses(hypr) {
  const classes = {}
  let clients = []
  try {
    clients = JSON.parse(hypr.clientsText)
  } catch (e) {
    return classes
  }
  for (let i = 0; i < clients.length; i++) {
    const client = clients[i]
    if (!client || !client.pid) {
      continue
    }
    const cls = client.class || client.initialClass || ""
    if (cls.length > 0) {
      classes[client.pid] = cls
    }
  }
  return classes
}

function procTopClass(procs, classes) {
  for (let i = 0; i < procs.length; i++) {
    const cls = classes[procs[i].pid]
    if (cls !== undefined) {
      return cls
    }
  }
  return ""
}

function procRowFor(c) {
  return {
    kind: "proc",
    key: c.pid,
    name: c.name,
    cpu: c.cpu,
    mem: c.mem,
    disk: c.disk,
    net: c.net,
    dgpu: c.dgpu,
    dvram: c.dvram,
    igpu: c.igpu,
    ivram: c.ivram
  }
}

function buildProcDisplay(root, appIcons, quickshell, hypr) {
  const raw = root.procRaw
  const topClasses = procToplevelClasses(hypr)
  const byPid = {}
  for (let i = 0; i < raw.length; i++) {
    byPid[raw[i].pid] = raw[i]
  }
  const groups = []
  const gmap = {}
  for (let i = 0; i < raw.length; i++) {
    const r = raw[i]
    const key = byPid[r.leader] !== undefined ? r.leader : r.pid
    let g = gmap[key]
    if (g === undefined) {
      g = gmap[key] = {
        leader: key,
        name: byPid[key].name,
        procs: []
      }
      groups.push(g)
    }
    g.procs.push(r)
  }
  const terms = root.procFilter.trim().toLowerCase().split(/\s+/).filter(t => t !== "")
  const pids = {}
  for (let i = 0; i < groups.length; i++) {
    const g = groups[i]
    let dispProc = byPid[g.leader]
    if (procSandboxed(dispProc.name)) {
      let best = null
      for (let j = 0; j < g.procs.length; j++) {
        const p = g.procs[j]
        if (procSandboxed(p.name)) {
          continue
        }
        if (best === null || p.mem > best.mem || (p.mem === best.mem && p.cpu > best.cpu)) {
          best = p
        }
      }
      if (best !== null) {
        dispProc = best
      }
    }
    const meta = procMeta(root, appIcons, quickshell,
      procTopClass(g.procs, topClasses) || dispProc.name)
    const game = root.procGames[g.leader]
    g.disp = game !== undefined && game.name.length > 0 ? game.name : meta.name
    g.icon = game !== undefined && game.icon.length > 0 ? game.icon : meta.source
    g.letter = game !== undefined && game.name.length > 0
      ? game.name.charAt(0).toUpperCase() : meta.letter
    g.accent = meta.accent
    let members = g.procs
    if (terms.length > 0) {
      if (procNameMatches(g.disp, terms)) {
        members = g.procs
      } else {
        members = g.procs.filter(p => procMatches(root, appIcons, quickshell, p, g.disp, terms))
      }
      if (members.length === 0) {
        g.skip = true
        continue
      }
      if (members.length === 1 && g.procs.length > 1) {
        g.narrowed = members[0]
      }
    }
    g.cpu = procAgg(members, "cpu", false)
    g.mem = procAgg(members, "mem", false)
    g.disk = procAgg(members, "disk", false)
    g.net = procAgg(members, "net", false)
    g.dgpu = procAgg(members, "dgpu", true)
    g.dvram = procAgg(members, "dvram", false)
    g.igpu = procAgg(members, "igpu", true)
    g.ivram = procAgg(members, "ivram", false)
    g.count = members.length
    g.members = members
    pids[g.leader] = members.map(p => p.pid)
  }
  root.procGroupPids = pids
  const shown = groups.filter(g => g.skip !== true)
  shown.sort((a, b) => procCompare(root, a, b))
  if (shown.length > root.procMax) {
    shown.length = root.procMax
  }
  const filtered = terms.length > 0
  const disp = []
  for (let i = 0; i < shown.length; i++) {
    const g = shown[i]
    if (g.narrowed !== undefined) {
      disp.push(procRowFor(g.narrowed))
      continue
    }
    const expanded = filtered || root.procExpanded[g.leader] === true
    disp.push({
      kind: "group",
      key: g.leader,
      name: g.disp,
      icon: g.icon,
      letter: g.letter,
      accent: g.accent,
      count: g.count,
      expanded: expanded,
      cpu: g.cpu,
      mem: g.mem,
      disk: g.disk,
      net: g.net,
      dgpu: g.dgpu,
      dvram: g.dvram,
      igpu: g.igpu,
      ivram: g.ivram
    })
    const kids = filtered ? g.members : (expanded ? g.procs : [])
    if (kids.length > 1) {
      const sorted = kids.slice().sort((a, b) => procCompare(root, a, b))
      for (let j = 0; j < sorted.length; j++) {
        const c = sorted[j]
        disp.push(procRowFor(c))
      }
    }
  }
  return disp
}

function toggleProcGroup(root, key) {
  if (root.procFiltered) {
    return
  }
  const next = Object.assign({}, root.procExpanded)
  if (next[key] === true) {
    delete next[key]
  } else {
    next[key] = true
  }
  root.procExpanded = next
}
