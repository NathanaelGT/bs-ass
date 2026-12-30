import QtQuick

QtObject {
  id: root

  property var host: null

  function sqlText(s) {
    return "'" + String(s === undefined || s === null ? "" : s).replace(/'/g, "''") + "'"
  }

  function blobExpr(path) {
    const f = "readfile(" + host.sqlText(path) + ")"
    return "CASE WHEN length(" + f + ") <= " + host.maxImageBytes
      + " THEN " + f + " ELSE NULL END"
  }

  function parseActions(s) {
    if (!s || s.length === 0) {
      return []
    }
    try {
      const a = JSON.parse(s)
      return Array.isArray(a) ? a : []
    } catch (e) {
      return []
    }
  }

  function dayLabel(ts) {
    const cache = host.dayLabelCache
    if (Date.now() >= cache.tomorrowStart) {
      const now = new Date()
      cache.todayStart = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime()
      cache.tomorrowStart = new Date(now.getFullYear(), now.getMonth(), now.getDate() + 1).getTime()
      cache.labels = {}
    }
    const ms = ts * 1000
    if (ms >= cache.todayStart) {
      return "Today"
    }
    const quarterHour = Math.floor(ms / 900000)
    const known = cache.labels[quarterHour]
    if (known !== undefined) {
      return known
    }
    const d = new Date(ms)
    const start = new Date(d.getFullYear(), d.getMonth(), d.getDate()).getTime()
    const diff = Math.round((cache.todayStart - start) / 86400000)
    const label = diff === 1 ? "Yesterday" : Qt.formatDate(d, "dddd, d MMMM")
    cache.labels[quarterHour] = label
    return label
  }

  function chatKeyOf(entry) {
    if (!entry.appName || !entry.summary) {
      return ""
    }
    return entry.appName + "\u001f" + entry.summary
  }

  function keyHash(s) {
    let h = 2166136261
    for (let i = 0; i < s.length; i++) {
      h ^= s.charCodeAt(i)
      h = Math.imul(h, 16777619)
    }
    return (h >>> 0).toString(16)
  }
}
