import QtQuick
import Quickshell
import Quickshell.Io
import QtQml.WorkerScript
import "../../theme"
import "../../components"
import "../../services"
import "../../drivers"
import "../../services/explorer"

ExplorerPreviewState {
  id: root

  function schedulePreloads() {
    ExplorerPreview.clearPreloads()
    ExplorerDir.cancelRole(root, "preload")
    const images = []
    if (root.open && root.selected >= 0) {
      root.preloadLanding(images)
      const indexes = []
      const add = index => {
        if (
          index >= 0
          && index < root.currentEntries.length
          && index !== root.selected
          && indexes.indexOf(index) < 0
        ) {
          indexes.push(index)
        }
      }
      const pointer = root.currentColumnRef.pointerRow
      if (pointer >= 0) {
        add(pointer)
        for (let step = 1; step <= 4; step++) {
          add(pointer + step)
          add(pointer - step)
        }
      }
      const deltas = root.preloadOrder()
      for (let i = 0; i < deltas.length; i++) {
        add(root.selected + deltas[i])
      }
      for (let i = 0; i < indexes.length; i++) {
        root.preloadRow(root.currentPath, root.currentEntries[indexes[i]], images)
      }
    }
    root.preloadImages = images
  }

  function preloadRow(dir, entry, images) {
    if (!entry || entry.broken || !root.isEntryReadable(entry)) {
      return
    }
    const path = root.childPath(dir, entry.name)
    if (ExplorerArchive.browsable(entry, 0) || ExplorerArchive.contains(path)) {
      return
    }
    if (entry.isDir) {
      root.preloadDir(path, entry)
    } else {
      root.preloadFile(path, entry, images)
    }
  }

  function hoverRow(dir, entry) {
    root.hoverTarget = entry ? {
      dir: dir,
      entry: entry
    } : null
    root.hoverTimerRef.restart()
  }

  function preloadHovered() {
    const target = root.hoverTarget
    if (!root.open || !target) {
      return
    }
    const images = root.preloadImages.slice()
    root.preloadRow(target.dir, target.entry, images)
    root.preloadImages = images
  }

  function flushPreview() {
    if (root.previewTimerRef.running) {
      root.previewTimerRef.stop()
      root.loadPreview()
    }
  }

  function clickRow(index) {
    root.previewFocused = false
    root.selected = index
    root.currentColumnRef.reveal(index)
    root.flushPreview()
  }

  function clickParentRow(index) {
    const entry = root.parentEntries[index]
    const parent = root.parentOf(root.currentPath)
    if (!entry || root.childPath(parent, entry.name) === root.currentPath) {
      return
    }
    root.navigateTo(parent, entry.name)
    root.flushPreview()
  }

  function clickPreviewRow(index) {
    const entry = root.previewEntries[index]
    if (!entry || root.previewKind !== "dir") {
      return
    }
    root.navigateTo(root.previewPath, entry.name)
    root.flushPreview()
  }

  function landingEntry() {
    if (
      root.previewKind !== "dir"
      || root.previewError.length > 0
      || root.previewEntries.length === 0
    ) {
      return null
    }
    const index = root.entryIndex(root.previewEntries, root.cursorMemory[root.previewPath] || "")
    return root.previewEntries[Math.max(0, index)]
  }

  function preloadLanding(images) {
    const entry = root.landingEntry()
    if (!entry || entry.broken || !root.isEntryReadable(entry)) {
      return
    }
    const path = root.childPath(root.previewPath, entry.name)
    if (ExplorerArchive.browsable(entry, 0) || ExplorerArchive.contains(path)) {
      return
    }
    if (entry.isDir) {
      root.preloadDir(path, entry)
      if (root.wantsHead(path) && !root.validHead(path)) {
        root.requestHead(path, "preload", root.previewColumnRef)
      }
    } else {
      root.preloadFile(path, entry, images)
    }
  }

  function preloadDir(path, entry) {
    if (root.validListing(path)) {
      return
    }
    const probed = root.probeCache[path]
    if (probed === undefined) {
      ExplorerDir.requestProbe(path, false)
    } else if (probed >= 0 && probed <= root.preloadDirItems) {
      root.requestRead(path, "preload")
    }
  }

  function preloadFile(path, entry, images) {
    if (entry.targetType !== "f") {
      return
    }
    if (
      root.previewCacheRef.contentSize(entry) <= root.previewMaxBytes
      && root.isImageName(entry.name)
    ) {
      images.push(root.imageUrl(path, String(root.previewCacheRef.contentMtime(entry))))
    }
    if (root.previewCacheRef.peek(path, entry)) {
      return
    }
    ExplorerPreview.requestMime(path, {
      preload: true,
      path: path,
      entry: entry
    }, true)
  }

  function finishPreloadMime(token, code, text) {
    const entry = token.entry
    const mime = text.trim().split("\n")[0] || "application/octet-stream"
    token.mime = mime
    const small = root.previewCacheRef.contentSize(entry) <= root.previewMaxBytes
    if (small && root.isImageName(entry.name) && mime.indexOf("image/") === 0) {
      root.previewCacheRef.put(token.path, entry, {
        kind: "image",
        mime: mime
      })
    } else if (root.thumbSource(mime, entry).length > 0) {
      root.requestThumb(root.thumbSource(mime, entry), token.path, token, true)
    } else if (mime === root.sqliteMime) {
      ExplorerPreview.requestSqlite(token.path, token, true)
    } else if (!small || (code === 0 && !root.isTextMime(mime))) {
      root.previewCacheRef.put(token.path, entry, {
        kind: "meta",
        mime: mime,
        error: ""
      })
    } else if (code === 0) {
      ExplorerPreview.requestText(
        token.path,
        token,
        true,
        root.textFirstLines(),
        root.previewCacheRef.contentSize(entry) < root.textCountBytes
      )
    }
  }

  function finishPreloadText(token, code, text, lines, total) {
    if (code === 0) {
      root.previewCacheRef.put(token.path, token.entry, {
        kind: "text",
        mime: token.mime,
        lineCount: root.countLines(text),
        lineLimit: lines,
        totalLines: total,
        text: root.ansiTextRef.toRich(text)
      })
    }
  }

  function textFirstLines() {
    return root.textVisibleLines + root.textBufferLines
  }

  function loadMoreText() {
    if (
      root.previewKind !== "text"
      || root.loadingMoreText
      || root.previewLineCount < root.previewLineLimit
    ) {
      return
    }
    const shown = Math.ceil(
      (root.textPreviewRef.contentY + root.textPreviewRef.height) / root.textLineHeight
    )
    if (root.previewLineLimit - shown >= root.textBufferLines) {
      return
    }
    root.loadingMoreText = true
    ExplorerPreview.requestText(
      root.previewTarget,
      root.previewGeneration,
      false,
      Math.max(root.previewLineLimit, shown) + root.textMoreLines
    )
  }

  function finishMime(token, path, code, text) {
    if (token && token.preload) {
      root.finishPreloadMime(token, code, text)
      return
    }
    const entry = root.previewEntry
    if (!entry || token !== root.previewGeneration || path !== root.previewTarget) {
      return
    }
    const job = {
      path: path,
      gen: token,
      entry: entry
    }
    const mime = text.trim().split("\n")[0]
    root.previewMime = mime.length > 0 ? mime : "application/octet-stream"
    root.previewMeta = {
      size: root.previewCacheRef.contentSize(entry),
      mtime: root.previewCacheRef.contentMtime(entry)
    }
    if (root.thumbSource(root.previewMime, entry).length > 0) {
      root.requestThumb(root.thumbSource(root.previewMime, entry), path, token, false)
    } else if (root.previewMime === root.sqliteMime) {
      ExplorerPreview.requestSqlite(path, token, false)
    } else if (root.previewCacheRef.contentSize(entry) > root.previewMaxBytes) {
      root.applyMeta(job, "")
    } else if (root.isImageName(entry.name) && root.previewMime.indexOf("image/") === 0) {
      root.previewCacheRef.put(path, entry, {
        kind: "image",
        mime: root.previewMime
      })
      root.showNativeImage(path)
    } else if (code === 0 && root.isTextMime(root.previewMime)) {
      ExplorerPreview.requestText(
        path,
        token,
        false,
        root.textFirstLines(),
        root.previewCacheRef.contentSize(entry) < root.textCountBytes
      )
    } else {
      root.applyMeta(job, code === 0 ? "" : "Cannot read file type")
    }
  }

  function finishText(token, path, code, text, lines, total) {
    if (token && token.preload) {
      root.finishPreloadText(token, code, text, lines, total)
      return
    }
    const entry = root.previewEntry
    if (!entry || token !== root.previewGeneration || path !== root.previewTarget) {
      return
    }
    root.loadingMoreText = false
    const pendingLine = root.textPendingLine
    root.textPendingLine = -1
    if (code === 0) {
      root.previewKind = "text"
      root.previewLineCount = root.countLines(text)
      root.previewLineLimit = lines
      if (total >= 0) {
        root.previewTotalLines = total
      }
      root.previewText = root.ansiTextRef.toRich(text)
      root.previewCacheRef.put(path, entry, {
        kind: "text",
        mime: root.previewMime,
        lineCount: root.previewLineCount,
        lineLimit: lines,
        totalLines: root.previewTotalLines,
        text: root.previewText
      })
      root.loadMoreText()
      if (pendingLine >= 0) {
        root.scrollTextTo(pendingLine)
      }
    } else if (root.previewKind === "text") {
      return
    } else {
      root.applyMeta({
        path: path,
        gen: token,
        entry: entry
      }, "Preview failed")
    }
  }

  function tableColumnsText(table) {
    const names = table.columns.map(column => {
      const name = column.name.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
      return column.pk > 0 ? "<font color=\"" + Theme.primary + "\">" + name + "</font>" : name
    })
    return (table.type === "view" ? "view · " : "") + names.join(", ")
  }

  function openTable(index) {
    root.tableOpen = root.previewTables[index]
    root.tableIndex = index
    root.tableSelection = index
    root.tableColumn = 0
    root.previewFocused = true
    root.tableSort = -1
    root.tableDesc = false
    root.tableFilter = ""
    root.tableFilterInputRef.text = ""
    root.tableFilterTimerRef.stop()
    root.tableWidths = []
    root.tableRows = []
    root.tableHasMore = false
    root.tableTotal = root.tableOpen.count
    root.tableError = ""
    root.goTablePage(0)
  }
}
