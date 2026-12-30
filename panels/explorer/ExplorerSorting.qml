import QtQuick
import Quickshell
import Quickshell.Io
import QtQml.WorkerScript
import "../../theme"
import "../../components"
import "../../services"
import "../../drivers"
import "../../services/explorer"

ExplorerState {
  id: root

  function sortDescending() {
    return (root.sortField === "size" || root.sortField === "mtime") !== root.sortReverse
  }

  function sortLabel() {
    return root.sortField + (root.sortDescending() ? " ↓" : " ↑")
  }

  function rankExtensions(entries) {
    const ranks = new Map()
    const unique = []
    for (let i = 0; i < entries.length; i++) {
      const ext = entries[i].ext
      if (!ranks.has(ext)) {
        ranks.set(ext, 0)
        unique.push(ext)
      }
    }
    unique.sort()
    for (let i = 0; i < unique.length; i++) {
      ranks.set(unique[i], i)
    }
    for (let i = 0; i < entries.length; i++) {
      entries[i].extRank = ranks.get(entries[i].ext)
    }
  }

  function sortList(list, field, reverse) {
    const desc = (field === "size" || field === "mtime") !== reverse
    if (field === "ext" && list.length > 0 && list[0].extRank === undefined) {
      root.rankExtensions(list)
    }
    list.sort((a, b) => {
      if (a.isDir !== b.isDir) {
        return a.isDir ? -1 : 1
      }
      let result = 0
      if (field === "mtime") {
        result = a.mtime - b.mtime
      } else if (field === "size") {
        result = a.size - b.size
      } else if (field === "ext") {
        result = a.extRank - b.extRank
      } else {
        result = a.key < b.key ? -1 : a.key > b.key ? 1 : 0
      }
      if (desc) {
        result = -result
      }
      if (result !== 0) {
        return result
      }
      return (
        a.key === b.key
          ? (a.name < b.name ? -1 : a.name > b.name ? 1 : 0)
          : (a.key < b.key ? -1 : 1)
      )
    })
  }

  function chunkLines(list) {
    const chunks = []
    let lines = []
    let size = 0
    for (let i = 0; i < list.length; i++) {
      const text = String(list[i])
      if (size + text.length + 1 > root.sortChunkChars && lines.length > 0) {
        chunks.push(lines.join("\n"))
        lines = []
        size = 0
      }
      lines.push(text)
      size += text.length + 1
    }
    chunks.push(lines.join("\n"))
    return chunks
  }

  function packFor(holder, field) {
    if (!holder.pack) {
      const keys = []
      const names = []
      for (let i = 0; i < holder.source.length; i++) {
        const entry = holder.source[i]
        keys.push(entry.key)
        names.push(entry.name)
      }
      holder.pack = {
        keys: root.chunkLines(keys),
        names: root.chunkLines(names),
        values: {}
      }
    }
    const pack = holder.pack
    let values = pack.values[field]
    if (values === undefined) {
      values = [""]
      if (field === "mtime" || field === "size" || field === "ext") {
        const list = []
        for (let i = 0; i < holder.source.length; i++) {
          const entry = holder.source[i]
          list.push(field === "mtime" ? entry.mtime : field === "size" ? entry.size : entry.ext)
        }
        values = root.chunkLines(list)
      }
      pack.values[field] = values
    }
    return {
      count: holder.source.length,
      keys: pack.keys,
      names: pack.names,
      values: values
    }
  }

  function requestSort(source, field, reverse, holder, callback) {
    if (!root.sortWorkerRef.ready || source.length === 0) {
      holder.pack = null
      root.sortList(source, field, reverse)
      callback(source)
      return
    }
    root.sortSeq += 1
    const id = root.sortSeq
    root.sortRequests[id] = {
      source: source,
      callback: callback
    }
    root.sortWorkerRef.sendMessage({
      id: id,
      field: field,
      reverse: reverse,
      entries: root.packFor(holder, field)
    })
  }

  function finishSortReply(message) {
    const request = root.sortRequests[message.id]
    if (!request) {
      return
    }
    delete root.sortRequests[message.id]
    const source = request.source
    const count = source.length
    const width = message.width
    const order = message.order
    const sorted = new Array(count)
    for (let i = 0; i < count; i++) {
      let value = 0
      const base = i * width
      for (let d = 0; d < width; d++) {
        value = value * 10 + (order.charCodeAt(base + d) - 48)
      }
      sorted[i] = source[value]
    }
    request.callback(sorted)
  }

  function abandonSorts() {
    root.sortToken += 1
    root.sortGroup = null
  }

  function entryFor(path) {
    const parent = root.parentOf(path)
    const listing = parent === path ? null : root.cache[parent]
    if (!listing) {
      return null
    }
    const list = listing.source || listing.entries
    if (list.length > root.largeDirItems) {
      return null
    }
    const name = root.baseName(path)
    for (let i = 0; i < list.length; i++) {
      if (list[i].name === name) {
        return list[i]
      }
    }
    return null
  }

  function stampFor(path) {
    const entry = root.entryFor(path)
    return entry ? root.stampMtime(entry) : null
  }

  function stampMtime(entry) {
    if (!entry.isLink) {
      return entry.mtime
    }
    return entry.contentMtime === undefined ? null : entry.contentMtime
  }

  function validListing(path) {
    const listing = root.cache[path]
    if (!listing) {
      return null
    }
    if (listing.watched && !listing.timedOut) {
      return listing
    }
    const entry = root.entryFor(path)
    if (entry && listing.stamp !== null && root.stampMtime(entry) === listing.stamp) {
      return listing
    }
    delete root.cache[path]
    return null
  }

  function stampOf(entry) {
    return root.previewCacheRef.contentMtime(entry) + ":" + root.previewCacheRef.contentSize(entry)
  }

  function isLargeListing(path) {
    const listing = root.cache[path]
    return (
      (listing !== undefined && (listing.source || listing.entries).length > root.largeDirItems)
      || root.probeCache[path] > root.largeDirItems
    )
  }

  function watchTargets() {
    const out = []
    if (!root.open || root.currentPath.length === 0) {
      return out
    }
    const add = path => {
      const listing = root.cache[path]
      if (
        path.length > 0
        && out.indexOf(path) < 0
        && !root.isLargeListing(path)
        && !(listing && listing.denied)
        && !ExplorerArchive.contains(path)
      ) {
        out.push(path)
      }
    }
    add(root.currentPath)
    add(root.parentOf(root.currentPath))
    if (root.previewKind === "dir" && root.previewError.length === 0) {
      add(root.previewPath)
    }
    return out
  }

  function updateWatch() {
    const targets = root.watchTargets()
    for (const key in root.cache) {
      const listing = root.cache[key]
      if (targets.indexOf(key) < 0) {
        listing.watched = false
      } else if (!listing.watched && root.validListing(key)) {
        listing.watched = true
        if (key === root.previewPath) {
          root.requestRead(key, "preview")
        }
      }
    }
    root.watchedPaths = targets
    root.dirWatcherRef.paths = targets
  }

  function refreshDir(path) {
    if (!root.open) {
      return
    }
    delete root.cache[path]
    if (path === root.currentPath) {
      root.freshCounts = ({})
      root.loadCurrent(root.pendingSelectName)
    } else if (path === root.parentOf(root.currentPath)) {
      root.parentRefreshed = true
      root.loadParent()
    } else if (path === root.previewPath && root.previewKind === "dir") {
      root.loadPreviewDir(path)
    }
  }

  function releaseCaches() {
    root.preloadTimerRef.stop()
    root.preloadSettleTimerRef.stop()
    root.preloadImages = []
    root.cache = ({})
    root.readStamps = ({})
    root.probeCache = ({})
    root.headCache = ({})
    root.previewCacheRef.clear()
    ExplorerArchive.reset()
    root.updateWatch()
  }

  function keepNear(map, path) {
    const kept = {}
    for (const key in map) {
      if (key === path || root.parentOf(key) === path) {
        kept[key] = map[key]
      }
    }
    return kept
  }

  function purgeCaches(path) {
    const parent = root.parentOf(path)
    for (const key in root.cache) {
      if (key !== path && key !== parent && root.parentOf(key) !== path) {
        delete root.cache[key]
      }
    }
    root.previewCacheRef.purgeExcept(path)
    root.probeCache = root.keepNear(root.probeCache, path)
    root.headCache = root.keepNear(root.headCache, path)
    root.readStamps = ({})
  }

  function slotListing(slot) {
    if (slot === "current") {
      return root.cache[root.currentPath] || null
    }
    if (slot === "parent") {
      const path = root.parentOf(root.currentPath)
      return path === root.currentPath ? null : root.cache[path] || null
    }
    return root.previewPath.length > 0 ? root.cache[root.previewPath] || null : null
  }

  function deliveryTarget(role, path) {
    if (!root.open) {
      return false
    }
    if (role === "current") {
      return path === root.currentPath
    }
    if (role === "parent") {
      return path !== root.currentPath && path === root.parentOf(root.currentPath)
    }
    return path === root.previewPath
  }
}
