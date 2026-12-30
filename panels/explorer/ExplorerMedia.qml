import QtQuick
import Quickshell
import Quickshell.Io
import QtQml.WorkerScript
import "../../theme"
import "../../components"
import "../../services"
import "../../drivers"
import "../../services/explorer"

ExplorerTables {
  id: root

  function finishThumb(token, path, code, file, page, pages) {
    if (token && token.preload) {
      root.finishPreloadThumb(token, code, file, pages)
      return
    }
    if (page > 1) {
      root.finishPdfPage(token, path, code, file, page)
      return
    }
    const entry = root.previewEntry
    if (!entry || token !== root.previewGeneration || path !== root.previewTarget) {
      if (code === 0) {
        ExplorerPreview.discardThumb(file)
      }
      return
    }
    if (code !== 0) {
      root.applyMeta({
        path: path,
        gen: token,
        entry: entry
      }, "Cannot render this " + ({
          video: "video",
          pdf: "PDF",
          font: "font"
        })[root.thumbSource(root.previewMime, entry)])
      return
    }
    const record = root.thumbRecord(root.previewMime, file, pages)
    root.previewCacheRef.put(path, entry, record)
    root.showThumb(record)
  }

  function finishPreloadThumb(token, code, file, pages) {
    if (code !== 0) {
      return
    }
    if (root.previewCacheRef.peek(token.path, token.entry)) {
      ExplorerPreview.discardThumb(file)
      return
    }
    root.previewCacheRef.put(token.path, token.entry, root.thumbRecord(token.mime, file, pages))
  }

  function finishImageConvert(token, path, tempPath, ok) {
    if (
      token === root.previewGeneration
      && path === root.previewTarget
      && root.previewKind === "image"
    ) {
      if (ok) {
        root.previewImagePath = tempPath
        root.previewImageSource = "converted"
        root.previewImageState = "loading"
      } else {
        root.previewKind = "meta"
        root.previewImageState = "error"
        root.previewImageSource = ""
        root.previewError = "Cannot render this image"
        root.previewReason = "image-unsupported"
        ExplorerPreview.discardTemp()
      }
    } else {
      ExplorerPreview.discardTempNow()
    }
  }

  function stopImageConvert() {
    ExplorerPreview.stopConvert()
  }

  function countLines(text) {
    if (text.length === 0) {
      return 0
    }
    const lines = text.split("\n")
    if (lines[lines.length - 1] === "") {
      lines.pop()
    }
    return lines.length
  }

  function extensionOf(name) {
    const cut = name.lastIndexOf(".")
    return cut < 0 ? "" : name.slice(cut + 1).toLowerCase()
  }

  function isImageName(name) {
    const ext = root.extensionOf(name)
    return ext === "png" || ext === "jpg" || ext === "jpeg"
      || ext === "webp" || ext === "svg" || ext === "gif"
  }

  function isTextMime(mime) {
    if (mime.indexOf("text/") === 0) {
      return true
    }
    if (mime.indexOf("+xml") >= 0 || mime.indexOf("+json") >= 0) {
      return true
    }
    const exact = {
      "application/json": true,
      "application/javascript": true,
      "application/xml": true,
      "application/x-nix": true,
      "application/x-shellscript": true,
      "application/x-yaml": true,
      "application/yaml": true,
      "application/toml": true,
      "application/x-python": true,
      "application/x-ruby": true,
      "application/x-perl": true
    }
    return exact[mime] === true
  }

  function itemCountText(count) {
    return root.formatCount(count) + (count === 1 ? " item" : " items")
  }

  function selectedSizeText(entry, path) {
    if (!entry.isDir) {
      return root.formatSize(root.previewCacheRef.contentSize(entry))
    }
    if (root.probeCache[path] > root.largeDirItems) {
      return "over " + root.itemCountText(root.largeDirItems)
    }
    return ""
  }

  function previewPositionText(entry, path) {
    if (root.previewTarget !== path) {
      return ""
    }
    if (root.previewKind === "text" && root.previewTotalLines > 0) {
      return (
        (Math.floor(root.textPreviewRef.contentY / root.textLineHeight) + 1)
        + "/"
        + root.formatCount(root.previewTotalLines)
      )
    }
    if (
      root.previewKind === "dir"
      && root.opensAsDir(entry)
      && root.previewReason === ""
      && !root.loadingPreview
      && root.previewEntries.length > 0
      && !(root.probeCache[path] > root.largeDirItems)
    ) {
      const row = (
        root.previewColumnRef.pointerRow >= 0
        && root.previewColumnRef.pointerRow < root.previewEntries.length
          ? root.previewColumnRef.pointerRow
          : Math.floor(root.previewColumnRef.contentY / root.rowHeight)
      )
      return (row + 1) + "/" + root.formatCount(root.previewEntries.length)
    }
    if (root.previewKind === "sqlite" && root.previewTables.length > 0) {
      const hovered = (
        root.tableHover >= 0 && root.tableHover < root.previewTables.length
          ? root.tableHover
          : Math.floor(root.tableViewRef.contentY / root.tableRowHeight)
      )
      const row = root.tableOpen !== null
        ? root.tableIndex
        : (root.previewKeys ? root.tableSelection : hovered)
      return (row + 1) + "/" + root.formatCount(root.previewTables.length)
    }
    if (root.previewIsPdf && root.pageViewRef.height > 0) {
      return (
        (Math.floor(root.pageViewRef.contentY / root.pageViewRef.height + 0.5) + 1)
        + "/"
        + root.previewPages
      )
    }
    return ""
  }

  function selectedInfoText() {
    const entry = root.selectedEntry()
    if (!entry) {
      return ""
    }
    const path = root.childPath(root.currentPath, entry.name)
    const parts = [
      root.previewPositionText(entry, path),
      root.selectedSizeText(entry, path),
      root.formatMtime(root.previewCacheRef.contentMtime(entry))
    ]
    return parts.filter(part => part.length > 0).join("  ·  ")
  }

  function formatCount(count) {
    return String(count).replace(/\B(?=(\d{3})+(?!\d))/g, ",")
  }

  function formatSize(bytes) {
    if (bytes < 1024) {
      return bytes + " B"
    }
    const units = ["KiB", "MiB", "GiB", "TiB"]
    let value = bytes
    let unit = -1
    do {
      value = value / 1024
      unit += 1
    } while (value >= 1024 && unit < units.length - 1)
    return (value >= 10 ? value.toFixed(0) : value.toFixed(1)) + " " + units[unit]
  }

  function twoDigits(value) {
    return value < 10 ? "0" + value : "" + value
  }

  function formatMtime(seconds) {
    const date = new Date(seconds * 1000)
    const months = [
      "Jan", "Feb", "Mar", "Apr", "May", "Jun",
      "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
    ]
    const day = root.twoDigits(date.getDate())
    if (date.getFullYear() === new Date().getFullYear()) {
      return (
        months[date.getMonth()] + " " + day + " "
        + root.twoDigits(date.getHours()) + ":" + root.twoDigits(date.getMinutes())
      )
    }
    return date.getFullYear() + "-" + root.twoDigits(date.getMonth() + 1) + "-" + day
  }

  function humanSize(bytes) {
    if (bytes < 1024) {
      return bytes + "B"
    }
    const units = ["K", "M", "G", "T", "P"]
    let value = bytes
    let unit = -1
    do {
      value = value / 1024
      unit += 1
    } while (value >= 1024 && unit < units.length - 1)
    return (value >= 10 ? value.toFixed(0) : value.toFixed(1)) + units[unit]
  }

  function permissionText(entry) {
    if (!entry) {
      return ""
    }
    const bits = parseInt(entry.mode, 8)
    if (isNaN(bits)) {
      return entry.mode
    }
    const triple = value => {
      let out = ""
      out += value & 4 ? "r" : "-"
      out += value & 2 ? "w" : "-"
      out += value & 1 ? "x" : "-"
      return out
    }
    let out = (
      (entry.isLink ? "l" : entry.isDir ? "d" : "-")
      + triple((bits >> 6) & 7)
      + triple((bits >> 3) & 7)
      + triple(bits & 7)
    )
    if (bits & 2048) {
      out = out.slice(0, 3) + (out.charAt(3) === "x" ? "s" : "S") + out.slice(4)
    }
    if (bits & 1024) {
      out = out.slice(0, 6) + (out.charAt(6) === "x" ? "s" : "S") + out.slice(7)
    }
    if (bits & 512) {
      out = out.slice(0, 9) + (out.charAt(9) === "x" ? "t" : "T") + out.slice(10)
    }
    return out
  }

  function linemodeText(entry, basePath, mode) {
    if (!entry || mode.length === 0 || mode === "none") {
      return ""
    }
    if (mode === "mtime") {
      return root.formatMtime(entry.mtime)
    }
    if (mode === "permissions") {
      return root.permissionText(entry)
    }
    if (mode === "owner") {
      return entry.owner + ":" + entry.group
    }
    if (mode === "size") {
      if (!entry.isDir) {
        return root.humanSize(entry.size)
      }
      const path = basePath.length > 0 ? root.childPath(basePath, entry.name) : ""
      const count = root.countCache[path]
      if (count === undefined) {
        return ""
      }
      return count < 0 ? "?" : "" + count
    }
    return ""
  }

  function setSortKey(key) {
    const field = root.sortKeys[key.toLowerCase()]
    if (typeof field !== "string") {
      return false
    }
    root.sortField = field
    root.sortReverse = key !== key.toLowerCase()
    root.applySort()
    return true
  }

  function setLinemodeKey(key) {
    const mode = root.linemodeKeys[key]
    if (typeof mode !== "string") {
      return false
    }
    root.linemode = mode
    ExplorerDir.clearCountQueue()
    if (mode === "size") {
      root.requestVisibleCounts()
    }
    return true
  }

  function toggleBookmark() {
    const entry = root.selectedEntry()
    if (!entry || !entry.isDir) {
      root.flashBookmarkHint("Only directories can be bookmarked")
      return false
    }
    if (ExplorerArchive.contains(root.currentPath)) {
      root.flashBookmarkHint("Folders inside an archive cannot be bookmarked")
      return false
    }
    return Bookmarks.toggle(root.childPath(root.currentPath, entry.name))
  }

  function flashBookmarkHint(text) {
    root.flashText = text
    root.flashTimerRef.restart()
  }

  function openBookmarkOverlay() {
    if (root.actionOpen || root.zoxideOpen) {
      return false
    }
    root.bookmarkOpen = true
    root.bookmarkSelection = 0
    Bookmarks.refreshExistence()
    return true
  }

  function closeBookmarkOverlay() {
    if (!root.bookmarkOpen) {
      return false
    }
    root.bookmarkOpen = false
    root.disarmExitClose()
    return true
  }
}
