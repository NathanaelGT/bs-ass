.pragma library

function procLeaderOf(root, pid) {
  for (let i = 0; i < root.procRaw.length; i++) {
    if (root.procRaw[i].pid === pid) {
      return root.procRaw[i].leader
    }
  }
  return pid
}

function procGroupMembers(root, key) {
  const shown = root.procGroupPids[key]
  if (shown !== undefined && shown.length > 0) {
    return shown
  }
  const pids = []
  for (let i = 0; i < root.procRaw.length; i++) {
    const r = root.procRaw[i]
    if (r.pid === key || r.leader === key) {
      pids.push(r.pid)
    }
  }
  return pids.length > 0 ? pids : [key]
}

function procSignal(killProc, pids, sig, name) {
  if (killProc.running) {
    return
  }
  killProc.target = name === undefined ? "" : name
  killProc.command = ["kill", "-" + sig].concat(pids.map(p => String(p)))
  killProc.running = true
}

function procCopy(quickshell, text) {
  quickshell.execDetached(["wl-copy", text])
}

function procCopyCmdline(cmdProc, pid) {
  if (cmdProc.running) {
    return
  }
  cmdProc.command = ["bash", "-c", "tr '\\0' ' ' < /proc/" + pid + "/cmdline 2>/dev/null"]
  cmdProc.running = true
}

function procStateQuery(stateProc, pid) {
  if (stateProc.running) {
    stateProc.queuedPid = pid
    return
  }
  stateProc.queuedPid = 0
  stateProc.queriedPid = pid
  stateProc.command = ["ps", "-o", "stat=", "-p", String(pid)]
  stateProc.running = true
}

function procStateStopped(out) {
  return out.trim().indexOf("T") === 0
}

function procMenuHeight(menu, entries, scale) {
  let h = menu.padding * 2
  for (let i = 0; i < entries.length; i++) {
    h += entries[i].separator === true ? Math.round(1 * scale) : menu.rowH
  }
  h += (entries.length - 1) * Math.round(1 * scale)
  if (menu.title !== "") {
    h += menu.titleH + Math.round(1 * scale) * 3
  }
  return h
}

function procMenuOpen(root, item, x, y, menu, scale) {
  const entries = []
  root.procMenuKind = item.kind
  root.procMenuKey = item.key
  root.procMenuName = item.name
  root.procMenuPid = item.key
  root.procMenuStopped = false
  menu.title = item.name
  if (item.kind === "group" && item.count > 1) {
    const key = item.key
    const pids = procGroupMembers(root, key)
    if (!root.procFiltered) {
      entries.push({
        label: item.expanded ? "Collapse" : "Expand",
        action: () => root.toggleProcGroup(key)
      })
    }
    entries.push({
      label: "Copy app name",
      action: () => root.procCopy(item.name)
    })
    entries.push({
      separator: true
    })
    entries.push({
      label: root.procFiltered ? "Kill all shown" : "Kill all",
      danger: true,
      confirm: true,
      action: () => root.procSignal(pids, "TERM", item.name)
    })
  } else {
    let pid = item.key
    if (item.kind === "group") {
      const members = procGroupMembers(root, item.key)
      if (members.length === 1) {
        pid = members[0]
      }
    }
    const leader = procLeaderOf(root, pid)
    root.procMenuPid = pid
    root.procStateQuery(pid)
    entries.push({
      label: "Kill",
      danger: true,
      confirm: true,
      action: () => root.procSignal([pid], "TERM", item.name)
    })
    entries.push({
      label: "Force kill",
      danger: true,
      confirm: true,
      action: () => root.procSignal([pid], "KILL", item.name)
    })
    entries.push({
      labelFn: () => root.procMenuStopped ? "Resume" : "Stop",
      action: () => root.procSignal([root.procMenuPid],
        root.procMenuStopped ? "CONT" : "STOP", root.procMenuName)
    })
    entries.push({
      separator: true
    })
    entries.push({
      label: "Copy PID",
      action: () => root.procCopy(String(pid))
    })
    entries.push({
      label: "Copy name",
      action: () => root.procCopy(item.name)
    })
    entries.push({
      label: "Copy command line",
      action: () => root.procCopyCmdline(pid)
    })
    if (item.kind === "proc" && !root.procFiltered) {
      const groupPids = procGroupMembers(root, leader)
      entries.push({
        separator: true
      })
      entries.push({
        label: "Kill all in group",
        danger: true,
        confirm: true,
        action: () => root.procSignal(groupPids, "TERM", item.name)
      })
    }
  }
  const w = menu.width
  const h = procMenuHeight(menu, entries, scale)
  const inset = Math.round(4 * scale)
  const cardX = root.cardX
  const cardY = root.attached ? root.dockY : root.restingY
  let px = x
  let py = y
  if (py + h > cardY + root.cardHeight - inset) {
    py = y - h
  }
  if (px + w > cardX + root.cardWidth - inset) {
    px = x - w
  }
  py = Math.max(cardY + inset, Math.min(py, cardY + root.cardHeight - inset - h))
  px = Math.max(cardX + inset, Math.min(px, cardX + root.cardWidth - inset - w))
  menu.openAt(px, py, entries)
}
