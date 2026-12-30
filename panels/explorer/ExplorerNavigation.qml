import QtQuick
import Quickshell
import Quickshell.Io
import QtQml.WorkerScript
import "../../theme"
import "../../components"
import "../../services"
import "../../drivers"
import "../../services/explorer"

ExplorerFiles {
  id: root

  function clearDrag() {
    root.dragActive = false
    root.dragPath = ""
  }

  function endDrag() {
    root.clearDrag()
    Panels.close()
  }

  function shortPath(path) {
    if (root.homeRoot.length > 0 && path === root.homeRoot) {
      return "~"
    }
    if (root.homeRoot.length > 0 && path.indexOf(root.homeRoot + "/") === 0) {
      return "~" + path.slice(root.homeRoot.length)
    }
    return path
  }

  function selectedEntry() {
    return root.currentEntries[root.selected] || null
  }

  function parentIndex() {
    const name = root.baseName(root.currentPath)
    for (let i = 0; i < root.parentEntries.length; i++) {
      if (root.parentEntries[i].name === name) {
        return i
      }
    }
    return -1
  }

  function reset() {
    root.abandonSorts()
    root.cache = ({})
    root.readStamps = ({})
    root.previewCacheRef.clear()
    ExplorerDir.clearReadQueue()
    root.currentEntries = []
    root.parentEntries = []
    root.currentAll = []
    root.parentAll = []
    root.invalidatePreview()
    root.currentPath = ""
    root.selected = -1
    root.loadingCurrent = false
    root.slowRead = false
    root.loadingParent = false
    root.slowParent = false
    root.parentRefreshed = false
    root.loadingPreview = false
    root.slowPreview = false
    root.parentSlowTimerRef.stop()
    root.previewSlowTimerRef.stop()
    root.pendingSelectName = ""
    root.showHidden = true
    root.cursorMemory = ({})
    root.previousPath = ""
    root.motionPending = false
    root.sortField = "name"
    root.sortReverse = false
    root.linemode = "none"
    root.pendingPrefix = ""
    root.bookmarkOpen = false
    root.bookmarkSelection = 0
    root.actionOpen = false
    root.actionSelection = 0
    root.actionOnCurrent = false
    root.phoneMenu = false
    root.closeZoxideOverlay()
    root.flashText = ""
    root.countCache = ({})
    root.freshCounts = ({})
    root.probeCache = ({})
    root.headCache = ({})
    ExplorerDir.clearCountQueue()
    ExplorerDir.clearProbeQueue()
    root.clearSearch()
  }

  function takeReveal() {
    const reveal = Panels.explorerReveal
    if (reveal.length === 0) {
      return false
    }
    Panels.explorerReveal = ""
    root.cursorMemory[root.parentOf(reveal)] = root.baseName(reveal)
    root.openAt(root.parentOf(reveal))
    return true
  }

  function openAt(path) {
    root.currentPath = path
    root.currentEntries = []
    root.freshCounts = ({})
    root.parentEntries = []
    root.invalidatePreview()
    root.selected = -1
    root.currentDenied = false
    root.currentTimedOut = false
    root.parentRefreshed = false
    ExplorerDir.clearCountQueue()
    root.loadCurrent("")
    root.loadParent()
  }

  function cancelReads() {
    ExplorerDir.cancelRole(root, "current")
    ExplorerDir.cancelRole(root, "parent")
    ExplorerDir.cancelRole(root, "preview")
    ExplorerDir.cancelRole(root, "preload")
  }

  function navigateTo(path, selectName) {
    if (path === root.currentPath) {
      return
    }
    const seed = root.previewPath === path ? root.previewAll : []
    root.cancelReads()
    root.purgeCaches(path)
    root.rememberCursor()
    root.clearSearch()
    root.previousPath = root.currentPath
    root.currentPath = path
    root.currentEntries = []
    root.currentAll = []
    root.freshCounts = ({})
    root.currentDenied = false
    root.currentTimedOut = false
    root.parentEntries = []
    root.parentAll = []
    root.selected = -1
    root.parentRefreshed = false
    root.invalidatePreview()
    root.motionPending = false
    root.pendingPrefix = ""
    ExplorerDir.clearCountQueue()
    root.updateWatch()
    root.loadCurrent(selectName, seed)
    root.loadParent()
  }

  function loadCurrent(selectName, seed) {
    root.pendingSelectName = selectName
    const hit = root.validListing(root.currentPath)
    if (hit) {
      root.deliver("current", root.currentPath, hit)
      return
    }
    root.loadingCurrent = true
    root.slowRead = false
    root.slowTimerRef.restart()
    if (seed && seed.length > 0) {
      root.receiveHead("current", root.currentPath, seed, root.sortReverse, root.showHidden, false)
    } else if (root.selected < 0 && root.wantsHead(root.currentPath)) {
      root.requestHead(root.currentPath, "current", root.currentColumnRef)
    }
    root.enqueueRead(root.currentPath, "current")
  }

  function wantsHead(path) {
    return root.sortField === "name" && root.probeCache[path] > root.headDirItems
  }

  function requestHead(path, role, column) {
    ExplorerDir.requestHead(
      path,
      role,
      root,
      column.viewportRows * 2,
      root.sortReverse,
      root.showHidden
    )
  }

  function validHead(path) {
    const record = root.headCache[path]
    return (
      record
      && root.sortField === "name"
      && record.reverse === root.sortReverse
      && record.hidden === root.showHidden
    ) ? record.entries : null
  }

  function receiveHead(role, path, entries, reverse, hidden, timedOut) {
    if (role !== "current" && !timedOut) {
      root.headCache[path] = {
        entries: entries,
        reverse: reverse,
        hidden: hidden
      }
    }
    if (role === "preload" || !root.deliveryTarget(role, path)) {
      return
    }
    if (role === "current") {
      if (!root.loadingCurrent || root.selected >= 0 || entries.length === 0) {
        return
      }
      root.currentAll = entries
      root.currentEntries = root.filterEntries(entries)
      const name = (
        root.pendingSelectName.length > 0
          ? root.pendingSelectName
          : (root.cursorMemory[path] || "")
      )
      root.selected = Math.max(0, root.entryIndex(root.currentEntries, name))
      root.currentColumnRef.reveal(root.selected)
    } else if (role === "preview") {
      if (!root.loadingPreview) {
        return
      }
      root.previewAll = entries
      root.previewEntries = root.filterEntries(entries)
      root.preloadTimerRef.restart()
      if (root.probeCache[path] > root.largeDirItems) {
        root.loadingPreview = false
        root.slowPreview = false
        root.previewSlowTimerRef.stop()
        if (timedOut) {
          root.previewError = "Timed out"
          root.previewReason = "timed-out"
        }
      }
    }
  }

  function applyCurrent(listing) {
    const live = root.selectedEntry()
    root.loadingCurrent = false
    root.slowRead = false
    root.slowTimerRef.stop()
    root.currentAll = listing.entries
    root.currentEntries = root.filterEntries(listing.entries)
    root.currentDenied = listing.denied
    root.currentTimedOut = listing.timedOut
    let name = live ? live.name : root.pendingSelectName
    if (name.length === 0 && root.cursorMemory[root.currentPath]) {
      name = root.cursorMemory[root.currentPath]
    }
    let index = 0
    if (name.length > 0) {
      const found = root.entryIndex(root.currentEntries, name)
      if (found >= 0) {
        index = found
      } else if (live) {
        index = Math.min(root.selected, root.currentEntries.length - 1)
      }
    }
    root.selected = root.currentEntries.length === 0 ? -1 : index
    root.pendingSelectName = ""
    const shown = root.selectedEntry()
    if (shown && root.previewKind !== "bookmark-missing" && !root.previewMatches(shown)) {
      root.schedulePreview()
    }
    root.currentColumnRef.reveal(root.selected)
    root.requestVisibleCounts()
  }

  function entryIndex(entries, name) {
    for (let i = 0; i < entries.length; i++) {
      if (entries[i].name === name) {
        return i
      }
    }
    return -1
  }

  function isHiddenName(name) {
    return name.length > 0 && name.charAt(0) === "."
  }

  function filterEntries(entries) {
    if (root.showHidden) {
      return entries
    }
    const out = []
    for (let i = 0; i < entries.length; i++) {
      if (!root.isHiddenName(entries[i].name)) {
        out.push(entries[i])
      }
    }
    return out
  }

  function rememberCursor() {
    const entry = root.selectedEntry()
    if (root.currentPath.length > 0 && entry) {
      root.cursorMemory[root.currentPath] = entry.name
    }
  }

  function loadParent() {
    const path = root.parentOf(root.currentPath)
    if (path === root.currentPath) {
      root.parentEntries = []
      root.parentAll = []
      root.loadingParent = false
      root.slowParent = false
      root.parentSlowTimerRef.stop()
      return
    }
    const hit = root.validListing(path)
    if (hit) {
      root.deliver("parent", path, hit)
      return
    }
    root.loadingParent = true
    root.slowParent = false
    root.parentSlowTimerRef.restart()
    root.enqueueRead(path, "parent")
  }
}
