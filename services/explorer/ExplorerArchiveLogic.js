.pragma library

function indexCommand(path) {
  return [
    "env", "LC_ALL=C.UTF-8", "timeout", "30", "bsdtar",
    "--numeric-owner", "--passphrase", "x", "-tvf", path
  ]
}

function extractCommand(job) {
  const script = "mkdir -p -- \"$1\" && cd -- \"$1\" && " +
    "exec timeout 30 bsdtar --passphrase x -xqf \"$2\" -- \"$3\""
  const inner = job.inner.replace(/[\\*?[]/g, ch => "\\" + ch)
  return ["sh", "-c", script, "sh", job.dir, job.archive, inner]
}

function cleanupCommand(processId, extractRoot) {
  const script = "for dir in /tmp/quickshell/explorer-archive-*; do " +
    "base=${dir##*/explorer-archive-}; pid=${base%%-*}; " +
    "if [ \"$dir\" != \"$2\" ] && " +
    "{ [ \"$pid\" = \"$1\" ] || [ ! -d \"/proc/$pid\" ]; }; " +
    "then rm -rf -- \"$dir\"; fi; done"
  return ["sh", "-c", script, "sh", processId, extractRoot]
}

function decodeName(text) {
  let out = ""
  let bytes = ""
  const flush = () => {
    if (bytes.length > 0) {
      try {
        out += decodeURIComponent(bytes)
      } catch (error) {
        out += "�"
      }
      bytes = ""
    }
  }
  const simple = {
    a: "\x07",
    b: "\b",
    f: "\f",
    n: "\n",
    r: "\r",
    t: "\t",
    v: "\v",
    "\\": "\\"
  }
  for (let i = 0; i < text.length; i++) {
    const ch = text.charAt(i)
    if (ch === "\\" && /^[0-7]{3}$/.test(text.substr(i + 1, 3))) {
      const code = parseInt(text.substr(i + 1, 3), 8)
      bytes += "%" + (code < 16 ? "0" : "") + code.toString(16)
      i += 3
      continue
    }
    flush()
    if (ch === "\\" && simple[text.charAt(i + 1)] !== undefined) {
      out += simple[text.charAt(i + 1)]
      i += 1
    } else {
      out += ch
    }
  }
  flush()
  return out
}

function parseTime(month, day, clock, months) {
  const now = new Date()
  if (clock.indexOf(":") < 0) {
    return new Date(parseInt(clock), months[month], parseInt(day)).getTime() / 1000
  }
  const parts = clock.split(":")
  const date = new Date(
    now.getFullYear(),
    months[month],
    parseInt(day),
    parseInt(parts[0]),
    parseInt(parts[1])
  )
  if (date.getTime() > now.getTime() + 86400000) {
    date.setFullYear(now.getFullYear() - 1)
  }
  return date.getTime() / 1000
}

function modeBits(perms, isDir) {
  let bits = 0
  for (let i = 1; i < 10; i++) {
    bits = bits * 2 + (perms.charAt(i) === "-" ? 0 : 1)
  }
  return (bits | (isDir ? 0o500 : 0o400)).toString(8)
}

function makeEntry(name, isDir, isLink, linkTarget, size, mtime, perms, dir) {
  return {
    name: name,
    key: dir.sortKey(name, isDir),
    isDir: isDir,
    isLink: isLink,
    broken: false,
    targetType: isDir ? "d" : perms.charAt(0) === "p" ? "p" : "f",
    linkTarget: linkTarget,
    uid: dir.selfUid,
    gid: -1,
    group: "",
    size: size,
    mtime: mtime,
    mode: modeBits(perms, isDir),
    owner: dir.ownerName(dir.selfUid),
    ext: dir.extensionOf(name)
  }
}

function ensureDir(maps, dir, mtime, dirApi) {
  if (maps[dir]) {
    return
  }
  maps[dir] = Object.create(null)
  const cut = dir.lastIndexOf("/")
  const parent = cut < 0 ? "" : dir.slice(0, cut)
  ensureDir(maps, parent, mtime, dirApi)
  const name = dir.slice(cut + 1)
  if (!maps[parent][name]) {
    maps[parent][name] = makeEntry(
      name, true, false, "", 0, mtime, "drwxr-xr-x", dirApi
    )
  }
}

function addLine(maps, line, months, dirApi) {
  const pattern = /^(\S{10,11})\s+\d+\s+\d+\s+\d+\s+(\d+)\s+([A-Z][a-z]{2})\s+(\d+)\s+(\S+) (.*)$/
  const match = pattern.exec(line)
  if (!match) {
    return
  }
  const perms = match[1]
  const isLink = perms.charAt(0) === "l" || perms.charAt(0) === "h"
  let raw = match[6]
  let target = ""
  if (isLink) {
    const marker = perms.charAt(0) === "l" ? " -> " : " link to "
    const at = raw.indexOf(marker)
    if (at >= 0) {
      target = decodeName(raw.slice(at + marker.length))
      raw = raw.slice(0, at)
    }
  }
  const parts = decodeName(raw).split("/")
    .filter(part => part.length > 0 && part !== ".")
  if (parts.length === 0 || parts.indexOf("..") >= 0) {
    return
  }
  const isDir = perms.charAt(0) === "d"
  const mtime = parseTime(match[3], match[4], match[5], months)
  const name = parts.pop()
  const dir = parts.join("/")
  ensureDir(maps, dir, mtime, dirApi)
  if (isDir) {
    ensureDir(maps, dir.length > 0 ? dir + "/" + name : name, mtime, dirApi)
    maps[dir][name] = makeEntry(name, true, false, "", 0, mtime, perms, dirApi)
  } else {
    maps[dir][name] = makeEntry(
      name, false, isLink, target, parseInt(match[2]), mtime, perms, dirApi
    )
  }
}
