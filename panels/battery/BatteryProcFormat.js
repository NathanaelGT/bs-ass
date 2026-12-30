.pragma library

function fmtRate(b) {
  if (b >= 1073741824) {
    return (b / 1073741824).toFixed(1) + " GB/s"
  }
  if (b >= 1048576) {
    return (b / 1048576).toFixed(1) + " MB/s"
  }
  if (b >= 1024) {
    return (b / 1024).toFixed(1) + " KB/s"
  }
  return Math.round(b) + " B/s"
}

function procCellText(item, key, formatBytes) {
  const v = item[key]
  if (key === "cpu") {
    return v.toFixed(1) + "%"
  }
  if (key === "mem") {
    return formatBytes(v)
  }
  if (key === "disk" || key === "net") {
    return v < 0 ? "—" : fmtRate(v)
  }
  if (key === "dgpu" || key === "igpu") {
    const m = item[key === "dgpu" ? "dvram" : "ivram"]
    const pct = v < 0 ? "" : Math.round(v) + "%"
    const mem = m >= 0 ? formatBytes(m * 1024) : ""
    if (pct === "" && mem === "") {
      return "—"
    }
    if (pct === "") {
      return mem
    }
    if (mem === "") {
      return pct
    }
    return pct + " · " + mem
  }
  return v < 0 ? "—" : formatBytes(v * 1024)
}

function procCellColor(item, key, theme) {
  const v = item[key]
  if (v < 0) {
    return theme.overlay
  }
  if (key === "cpu" && v > 50) {
    return theme.red
  }
  if (key === "mem" && v > 1073741824) {
    return theme.yellow
  }
  return theme.subtext
}
