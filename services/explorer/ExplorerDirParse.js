.pragma library

function bounded(timeoutSeconds, command) {
  return ["timeout", "-k", "1", String(timeoutSeconds)].concat(command)
}

function timedOut(timeoutExitCodes, code) {
  return timeoutExitCodes.indexOf(code) >= 0
}

function headCommand(shellDir, job) {
  return [
    shellDir + "/services/explorer-head.sh",
    job.path,
    String(job.count),
    job.hidden ? "1" : "0",
    job.reverse ? "r" : ""
  ]
}

function findCommand(path) {
  return [
    "find", "-H", path, "-ignore_readdir_race", "-mindepth", "1",
    "-maxdepth", "1", "-printf", "%y\t%Y\t%l\t%s\t%T@\t%m\t%U\t%G\t%f\n"
  ]
}

function sortKey(padZeros, name, isDir) {
  const lower = name.toLowerCase()
  const padded = lower.replace(/[0-9]+/g, digits => {
    const number = digits.replace(/^0+/, "") || "0"
    if (number.length >= padZeros.length) {
      return number
    }
    return padZeros.slice(0, padZeros.length - number.length) + number
  })
  return (isDir ? "0" : "1") + padded
}

function extensionOf(name) {
  const cut = name.lastIndexOf(".")
  return cut < 0 ? "" : name.slice(cut + 1).toLowerCase()
}

function baseName(path) {
  if (!path || path === "/") {
    return "/"
  }
  return path.slice(path.lastIndexOf("/") + 1)
}

function childPath(path, name) {
  return path === "/" ? "/" + name : path + "/" + name
}

function ownerName(userNames, uid) {
  return userNames[uid] || uid
}

function groupName(groupNames, gid) {
  return groupNames[gid] || gid
}

function parsePasswd(text) {
  const names = {}
  const lines = text.split("\n")
  for (let i = 0; i < lines.length; i++) {
    const parts = lines[i].split(":")
    if (parts.length >= 3 && parts[0].length > 0) {
      names[parts[2]] = parts[0]
    }
  }
  return names
}

function parseGroup(text) {
  const names = {}
  const lines = text.split("\n")
  for (let i = 0; i < lines.length; i++) {
    const parts = lines[i].split(":")
    if (parts.length >= 3 && parts[0].length > 0) {
      names[parts[2]] = parts[0]
    }
  }
  return names
}

function parseSelfStatus(text) {
  const lines = text.split("\n")
  const gids = []
  let uid = null
  for (let i = 0; i < lines.length; i++) {
    if (lines[i].indexOf("Uid:") === 0) {
      const parts = lines[i].split(/\s+/)
      if (parts.length >= 3) {
        uid = parseInt(parts[2])
      }
    } else if (lines[i].indexOf("Gid:") === 0) {
      const parts = lines[i].split(/\s+/)
      if (parts.length >= 4) {
        gids.push(parseInt(parts[3]))
      }
    } else if (lines[i].indexOf("Groups:") === 0) {
      const parts = lines[i].slice(7).trim().split(/\s+/)
      for (let j = 0; j < parts.length; j++) {
        const gid = parseInt(parts[j])
        if (!isNaN(gid)) {
          gids.push(gid)
        }
      }
    }
  }
  return { uid: uid, gids: gids }
}

function entryAt(state, text, pos, end) {
  const t1 = text.indexOf("\t", pos)
  const t2 = t1 < 0 ? -1 : text.indexOf("\t", t1 + 1)
  const t3 = t2 < 0 ? -1 : text.indexOf("\t", t2 + 1)
  const t4 = t3 < 0 ? -1 : text.indexOf("\t", t3 + 1)
  const t5 = t4 < 0 ? -1 : text.indexOf("\t", t4 + 1)
  const t6 = t5 < 0 ? -1 : text.indexOf("\t", t5 + 1)
  const t7 = t6 < 0 ? -1 : text.indexOf("\t", t6 + 1)
  const t8 = t7 < 0 ? -1 : text.indexOf("\t", t7 + 1)
  if (t8 >= 0 && t8 < end) {
    const name = text.slice(t8 + 1, end)
    const type = text.slice(pos, t1)
    const linkTarget = text.slice(t2 + 1, t3)
    const targetType = text.slice(t1 + 1, t2)
    const isLink = type === "l"
    const isDir = isLink ? targetType === "d" : type === "d"
    const uid = parseInt(text.slice(t6 + 1, t7))
    const gid = parseInt(text.slice(t7 + 1, t8))
    const key = sortKey(state.padZeros, name, isDir)
    return {
      name: name,
      key: key,
      isDir: isDir,
      isLink: isLink,
      broken: isLink && (targetType === "N" || targetType === "L"),
      targetType: targetType,
      linkTarget: linkTarget,
      uid: uid,
      gid: gid,
      group: groupName(state.groupNames, gid),
      size: parseInt(text.slice(t3 + 1, t4)),
      mtime: parseFloat(text.slice(t4 + 1, t5)),
      mode: text.slice(t5 + 1, t6),
      owner: ownerName(state.userNames, uid),
      ext: extensionOf(name)
    }
  }
  return null
}

function applyLinkTargets(entries, text) {
  const targets = {}
  const lines = text.split("\n")
  for (let i = 0; i < lines.length; i++) {
    const line = lines[i]
    if (line.length === 0) {
      continue
    }
    const t1 = line.indexOf("\t")
    const t2 = t1 < 0 ? -1 : line.indexOf("\t", t1 + 1)
    const t3 = t2 < 0 ? -1 : line.indexOf("\t", t2 + 1)
    const t4 = t3 < 0 ? -1 : line.indexOf("\t", t3 + 1)
    const t5 = t4 < 0 ? -1 : line.indexOf("\t", t4 + 1)
    if (t5 < 0) {
      continue
    }
    const name = line.slice(t5 + 1)
    targets[baseName(name)] = {
      mode: line.slice(0, t1),
      uid: parseInt(line.slice(t1 + 1, t2)),
      gid: parseInt(line.slice(t2 + 1, t3)),
      mtime: parseFloat(line.slice(t3 + 1, t4)),
      size: parseInt(line.slice(t4 + 1, t5))
    }
  }
  for (let i = 0; i < entries.length; i++) {
    const entry = entries[i]
    const target = targets[entry.name]
    if (entry.isLink && !entry.broken && target) {
      entry.targetMode = target.mode
      entry.targetUid = target.uid
      entry.targetGid = target.gid
      entry.contentMtime = target.mtime
      entry.contentSize = target.size
    }
  }
}
