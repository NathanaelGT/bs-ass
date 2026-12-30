import QtQuick
import Quickshell
import Quickshell.Io
import QtQml.WorkerScript
import "../../theme"
import "../../components"
import "../../services"
import "../../drivers"
import "../../services/explorer"

ExplorerNavigation {
  id: root

  function resetPreview() {
    root.previewKind = ""
    root.previewTarget = ""
    root.previewStamp = ""
    root.previewMime = ""
    root.previewLineCount = 0
    root.previewTotalLines = -1
    root.previewLineLimit = 0
    root.loadingMoreText = false
    root.textPendingLine = -1
    root.previewError = ""
    root.previewReason = ""
    root.previewText = ""
    root.previewMeta = ({})
    root.previewImagePath = ""
    root.previewImageState = ""
    root.previewImageSource = ""
    root.previewImageStamp = ""
    root.previewPages = 1
    root.previewPageFiles = []
    root.pdfPagePending = 0
    root.previewEntry = null
    root.previewEntries = []
    root.previewTables = []
    root.closeTable()
    root.previewFocused = false
    root.previewAll = []
    root.previewPath = ""
    root.loadingPreview = false
    root.slowPreview = false
    root.previewSlowTimerRef.stop()
  }

  function invalidatePreview() {
    root.previewGeneration += 1
    ExplorerDir.cancelRole(root, "preview")
    ExplorerPreview.clearPending()
    ExplorerPreview.clearConvertQueue()
    root.previewTimerRef.stop()
    ExplorerPreview.discardTemp()
    root.resetPreview()
  }

  function previewMatches(entry) {
    return (
      root.previewTarget === root.childPath(root.currentPath, entry.name)
      && root.previewStamp === root.stampOf(entry)
    )
  }

  function schedulePreview() {
    root.invalidatePreview()
    const entry = root.selectedEntry()
    if (!entry || !root.opensAsDir(entry)) {
      root.updateWatch()
    }
    if (!entry) {
      return
    }
    const path = root.childPath(root.currentPath, entry.name)
    root.previewTarget = path
    root.previewStamp = root.stampOf(entry)
    if (entry.broken) {
      root.markPreviewBroken()
      return
    }
    if (root.opensAsDir(entry)) {
      root.registerArchive(path, entry)
      root.previewKind = "dir"
      root.previewPath = path
      if (!root.isEntryReadable(entry)) {
        root.markPreviewDenied()
        return
      }
      if (root.validListing(path) || root.validHead(path)) {
        root.loadPreview()
        return
      }
    } else {
      const record = root.previewCacheRef.get(path, entry)
      if (record) {
        root.applyCachedPreview(path, entry, record)
        return
      }
    }
    root.previewTimerRef.restart()
  }

  function applyCachedPreview(path, entry, record) {
    root.previewEntry = entry
    root.previewMime = record.mime
    root.previewMeta = {
      size: root.previewCacheRef.contentSize(entry),
      mtime: root.previewCacheRef.contentMtime(entry)
    }
    if (record.kind === "text") {
      root.previewKind = "text"
      root.previewLineCount = record.lineCount
      root.previewTotalLines = record.totalLines
      root.previewLineLimit = record.lineLimit
      root.previewText = record.text
      root.loadMoreText()
    } else if (record.kind === "image") {
      root.showNativeImage(path)
    } else if (record.kind === "thumb") {
      root.showThumb(record)
    } else if (record.kind === "sqlite") {
      root.showTables(record.tables)
    } else {
      root.previewKind = "meta"
      root.previewError = record.error
    }
  }

  function imageUrl(path, stamp) {
    return root.fileUri(ExplorerArchive.sourcePath(path)) + (stamp.length > 0 ? "?m=" + stamp : "")
  }

  function showNativeImage(path) {
    root.previewImageStamp = String(root.previewCacheRef.contentMtime(root.previewEntry))
    root.previewKind = "image"
    root.previewImageSource = "native"
    root.previewImagePath = path
    if (root.previewImageRef.status === Image.Error) {
      root.previewImageState = "converting"
      root.requestImageConvert(path)
    } else {
      root.previewImageState = root.previewImageRef.status === Image.Ready ? "ready" : "loading"
    }
  }

  function markPreviewDenied() {
    const entry = root.selectedEntry()
    if (!entry) {
      return
    }
    root.previewKind = "dir"
    root.previewTarget = root.childPath(root.currentPath, entry.name)
    root.previewPath = root.previewTarget
    root.previewEntries = []
    root.previewAll = []
    root.previewError = "Permission denied"
    root.previewReason = "permission-denied"
  }

  function markPreviewBroken() {
    const entry = root.selectedEntry()
    if (!entry) {
      return
    }
    root.previewKind = "meta"
    root.previewTarget = root.childPath(root.currentPath, entry.name)
    root.previewMime = ""
    root.previewMeta = {
      size: entry.size,
      mtime: entry.mtime
    }
    if (entry.targetType === "L") {
      root.previewError = "Symlink loop"
      root.previewReason = "symlink-loop"
    } else {
      root.previewError = "Symlink target is missing"
      root.previewReason = "target-missing"
    }
  }

  function loadPreview() {
    const entry = root.selectedEntry()
    if (!entry) {
      root.previewTarget = ""
      return
    }
    const path = root.childPath(root.currentPath, entry.name)
    if (path !== root.previewTarget) {
      return
    }
    if (entry.broken) {
      root.markPreviewBroken()
      return
    }
    if (root.opensAsDir(entry)) {
      if (!root.isEntryReadable(entry)) {
        root.markPreviewDenied()
        return
      }
      root.loadPreviewDir(path)
      return
    }
    root.previewEntry = entry
    const archived = ExplorerArchive.contains(path)
    if (
      entry.targetType !== "f"
      || (archived && (entry.isLink || entry.size > ExplorerArchive.extractLimit))
    ) {
      root.applyMeta({
        path: path,
        gen: root.previewGeneration,
        entry: entry
      }, entry.targetType === "?" ? "Cannot read file type" : "")
      return
    }
    if (archived) {
      ExplorerArchive.extract(path)
      return
    }
    ExplorerPreview.requestMime(path, root.previewGeneration)
  }

  function loadPreviewDir(path) {
    const hit = root.validListing(path)
    if (hit) {
      root.previewError = hit.denied ? root.deniedText(path, false) : ""
      root.previewReason = (
        hit.denied
          ? (ExplorerArchive.contains(path) ? "archive-error" : "permission-denied")
          : ""
      )
      root.updateWatch()
      root.loadingPreview = true
      root.deliver("preview", path, hit)
      return
    }
    root.previewEntries = []
    root.previewAll = []
    const probed = root.probeCache[path]
    const head = root.validHead(path)
    if (head) {
      root.loadingPreview = true
      root.receiveHead("preview", path, head, root.sortReverse, root.showHidden, false)
      if (probed > root.largeDirItems) {
        root.updateWatch()
        return
      }
    }
    if (probed === undefined || probed < 0) {
      root.loadingPreview = true
      root.slowPreview = false
      root.previewSlowTimerRef.restart()
      ExplorerDir.requestProbe(path, true)
      return
    }
    if (probed > root.largeDirItems && root.sortField !== "name") {
      root.loadingPreview = false
      root.slowPreview = false
      root.previewSlowTimerRef.stop()
      root.previewError = (
        "Large directory (more than "
        + root.formatCount(root.largeDirItems)
        + " items). Press l to open."
      )
      root.previewReason = "large-directory"
      root.updateWatch()
      return
    }
    root.loadingPreview = true
    root.slowPreview = false
    root.previewSlowTimerRef.restart()
    root.updateWatch()
    if (!head && root.wantsHead(path)) {
      root.requestHead(path, "preview", root.previewColumnRef)
    }
    if (probed <= root.largeDirItems) {
      root.enqueueRead(path, "preview")
    }
  }

  function finishExtract(path, file, error) {
    const entry = root.previewEntry
    if (!entry || path !== root.previewTarget) {
      return
    }
    if (error.length > 0) {
      root.applyMeta({
        path: path,
        gen: root.previewGeneration,
        entry: entry
      }, error)
      return
    }
    ExplorerPreview.requestMime(path, root.previewGeneration)
  }

  function receiveProbe(path, count) {
    root.probeCache[path] = count
    root.preloadTimerRef.restart()
    if (
      root.open
      && root.previewKind === "dir"
      && root.previewTarget === path
      && root.previewPath === path
    ) {
      if (count < 0) {
        root.applyListing("preview", {
          entries: [],
          denied: true,
          timedOut: true
        })
        root.updateWatch()
      } else {
        root.loadPreviewDir(path)
      }
    }
  }

  function preloadOrder() {
    const ahead = root.fastScroll ? root.preloadReachFast : root.preloadReach
    const behind = root.fastScroll ? 1 : root.preloadReach
    const out = []
    for (let step = 1; step <= Math.max(ahead, behind); step++) {
      if (step <= ahead) {
        out.push(root.selectionDirection * step)
      }
      if (step <= behind) {
        out.push(-root.selectionDirection * step)
      }
    }
    return out
  }
}
