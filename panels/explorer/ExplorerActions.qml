import QtQuick
import Quickshell
import Quickshell.Io
import QtQml.WorkerScript
import "../../theme"
import "../../components"
import "../../services"
import "../../drivers"
import "../../services/explorer"

ExplorerBookmarks {
  id: root

  function finishBookmarkJump(code) {
    const path = root.jumpProcRef.job
    root.jumpProcRef.job = ""
    if (path.length === 0 || !root.open) {
      return
    }
    if (code !== 0) {
      root.showBookmarkMissing(path)
      return
    }
    if (path !== root.currentPath) {
      root.navigateTo(path, "")
    }
  }

  function handleBookmarkKey(text, key) {
    if (text === "j") {
      root.moveBookmarkSelection(1)
    } else if (text === "k") {
      root.moveBookmarkSelection(-1)
    } else if (text === "J") {
      root.reorderBookmark(1)
    } else if (text === "K") {
      root.reorderBookmark(-1)
    } else if (text === "d") {
      root.deleteBookmark()
    } else if (text === "B" || key === Qt.Key_Escape) {
      root.closeBookmarkOverlay()
    }
    return true
  }

  function requestVisibleCounts() {
    if (!root.open || root.linemode !== "size") {
      return
    }
    const start = root.currentColumnRef.firstVisible
    const end = Math.min(root.currentEntries.length, start + root.currentColumnRef.visibleCount)
    const paths = []
    for (let i = start; i < end; i++) {
      const entry = root.currentEntries[i]
      if (!entry || !entry.isDir || !root.isEntryReadable(entry)) {
        continue
      }
      const path = root.childPath(root.currentPath, entry.name)
      if (root.freshCounts[path]) {
        continue
      }
      paths.push(path)
    }
    ExplorerDir.requestCounts(paths)
  }

  function receiveCount(path, count) {
    const next = {}
    for (const key in root.countCache) {
      next[key] = root.countCache[key]
    }
    next[path] = count
    root.countCache = next
    root.freshCounts[path] = true
  }

  function enqueueRead(path, role) {
    const hit = root.validListing(path)
    if (hit) {
      root.deliver(role, path, hit)
      return
    }
    root.requestRead(path, role)
  }

  function requestRead(path, role) {
    root.readStamps[path] = root.stampFor(path)
    ExplorerDir.request(path, role, root)
  }

  function shownRows(path) {
    if (root.deliveryTarget("current", path) && root.currentEntries.length > 0) {
      return root.currentAll
    }
    if (root.deliveryTarget("parent", path) && root.parentEntries.length > 0) {
      return root.parentAll
    }
    return []
  }

  function receiveRead(path, entries, denied, readMs, buildMs, timedOut) {
    const shown = timedOut ? root.shownRows(path) : []
    if (shown.length > 0) {
      entries = shown
      denied = false
      if (path === root.currentPath) {
        root.flashText = "Timed out. This list may be incomplete."
        root.flashTimerRef.restart()
      }
    }
    root.buildMs = buildMs
    const field = root.sortField
    const reverse = root.sortReverse
    const holder = {
      source: entries,
      pack: null
    }
    const sortStart = Date.now()
    root.requestSort(entries, field, reverse, holder, sorted => {
      root.sortMs = Date.now() - sortStart
      root.finishRead(path, sorted, denied, readMs, field, reverse, holder, timedOut)
    })
  }

  function deliver(role, path, listing) {
    if (!root.deliveryTarget(role, path)) {
      return
    }
    root.sortForDelivery(role, path, listing)
  }

  function finishRead(path, entries, denied, ms, field, reverse, holder, timedOut) {
    const listing = {
      entries: entries,
      denied: denied,
      timedOut: timedOut,
      field: field,
      reverse: reverse,
      source: holder ? holder.source : entries,
      pack: holder ? holder.pack : null
    }
    const stamp = root.readStamps[path]
    listing.stamp = stamp === undefined || timedOut ? null : stamp
    delete root.readStamps[path]
    root.cache[path] = listing
    listing.watched = root.watchTargets().indexOf(path) >= 0
    root.lastReadMs = ms
    root.updateWatch()
    const slots = ["current", "parent", "preview"]
    for (let i = 0; i < slots.length; i++) {
      if (root.deliveryTarget(slots[i], path)) {
        root.deliver(slots[i], path, listing)
      }
    }
  }

  function moveSelection(delta) {
    const count = root.currentEntries.length
    if (count === 0) {
      return false
    }
    const base = root.selected < 0 ? 0 : root.selected
    root.selected = Math.max(0, Math.min(count - 1, base + delta))
    root.currentColumnRef.reveal(root.selected)
    return true
  }

  function goFirst() {
    if (root.currentEntries.length === 0) {
      return false
    }
    root.selected = 0
    root.currentColumnRef.reveal(root.selected)
    return true
  }

  function goLast() {
    if (root.currentEntries.length === 0) {
      return false
    }
    root.selected = root.currentEntries.length - 1
    root.currentColumnRef.reveal(root.selected)
    return true
  }

  function moveHalfPage(direction) {
    const count = root.currentEntries.length
    if (count === 0) {
      return false
    }
    const step = Math.max(1, Math.floor(root.currentColumnRef.viewportRows / 2))
    const base = root.selected < 0 ? 0 : root.selected
    root.currentColumnRef.scrollTo(
      root.currentColumnRef.contentY + direction * step * root.rowHeight
    )
    root.selected = Math.max(0, Math.min(count - 1, base + direction * step))
    root.currentColumnRef.reveal(root.selected)
    return true
  }

  function pressG() {
    if (root.motionPending) {
      root.motionPending = false
      root.goFirst()
      return
    }
    root.motionPending = true
  }

  function clearMotion() {
    root.motionPending = false
  }

  function runMotion(name) {
    const motion = root.motions[name]
    return motion ? motion() : false
  }

  function goHome() {
    if (root.homeRoot.length === 0 || root.currentPath === root.homeRoot) {
      return false
    }
    root.navigateTo(root.homeRoot, "")
    return true
  }

  function goPrevious() {
    if (root.previousPath.length === 0 || root.previousPath === root.currentPath) {
      return false
    }
    root.navigateTo(root.previousPath, "")
    return true
  }

  function setShowHidden(value) {
    if (root.showHidden === value) {
      return false
    }
    const name = root.selectedEntry() ? root.selectedEntry().name : ""
    root.showHidden = value
    root.currentEntries = root.filterEntries(root.currentAll)
    root.parentEntries = root.filterEntries(root.parentAll)
    root.previewEntries = root.filterEntries(root.previewAll)
    if (name.length > 0) {
      const found = root.entryIndex(root.currentEntries, name)
      if (found >= 0) {
        root.selected = found
      } else if (root.currentEntries.length === 0) {
        root.selected = -1
      } else {
        root.selected = Math.max(0, Math.min(root.selected, root.currentEntries.length - 1))
      }
    } else if (root.currentEntries.length === 0) {
      root.selected = -1
    } else if (root.selected < 0) {
      root.selected = 0
    }
    const shown = root.selectedEntry()
    const previewMoved = (
      shown
      && root.previewKind !== "bookmark-missing"
      && !root.previewMatches(shown)
    )
    const previewUnlisted = root.previewKind === "dir" && !root.cache[root.previewPath]
    if (previewMoved || previewUnlisted) {
      root.schedulePreview()
    }
    root.currentColumnRef.reveal(root.selected)
    root.parentColumnRef.reveal(root.parentIndex())
    root.refreshSearch()
    return true
  }

  function toggleHidden() {
    return root.setShowHidden(!root.showHidden)
  }

  function enterSelected() {
    const entry = root.selectedEntry()
    if (!entry || !root.opensAsDir(entry)) {
      return false
    }
    if (!root.isEntryReadable(entry)) {
      root.markPreviewDenied()
      return false
    }
    const path = root.childPath(root.currentPath, entry.name)
    root.registerArchive(path, entry)
    if (ExplorerArchive.errorText(path).length > 0) {
      return false
    }
    root.navigateTo(path, "")
    return true
  }

  function focusPreview() {
    const entry = root.selectedEntry()
    if (!entry || root.previewTarget !== root.childPath(root.currentPath, entry.name)) {
      return false
    }
    root.previewFocused = true
    if (!root.previewKeys) {
      root.previewFocused = false
      return false
    }
    if (root.previewKind === "sqlite" && root.tableOpen === null) {
      root.tableSelection = Math.max(
        0,
        Math.min(
          root.previewTables.length - 1,
          Math.floor(root.tableViewRef.contentY / root.tableRowHeight)
        )
      )
    }
    return true
  }

  function scrollFlick(flick, driver, y) {
    driver.snap()
    flick.contentY = Math.max(0, Math.min(Math.max(0, flick.contentHeight - flick.height), y))
  }

  function stepFlick(flick, driver, unit, rows) {
    if (unit <= 0) {
      return
    }
    root.scrollFlick(flick, driver, Math.round(flick.contentY / unit) * unit + rows * unit)
  }

  function moveTableSelection(delta) {
    const count = root.previewTables.length
    if (count === 0) {
      return
    }
    root.tableSelection = Math.max(0, Math.min(count - 1, root.tableSelection + delta))
    const top = root.tableSelection * root.tableRowHeight
    if (top < root.tableViewRef.contentY) {
      root.scrollFlick(root.tableViewRef, root.tableScrollRef, top)
    } else if (top + root.tableRowHeight > root.tableViewRef.contentY + root.tableViewRef.height) {
      root.scrollFlick(
        root.tableViewRef,
        root.tableScrollRef,
        top + root.tableRowHeight - root.tableViewRef.height
      )
    }
  }
}
