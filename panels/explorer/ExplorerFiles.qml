import QtQuick
import Quickshell
import Quickshell.Io
import QtQml.WorkerScript
import "../../theme"
import "../../components"
import "../../services"
import "../../drivers"
import "../../services/explorer"

ExplorerSorting {
  id: root

  function applyListing(role, listing) {
    if (role === "current") {
      root.applyCurrent(listing)
    } else if (role === "parent") {
      root.parentAll = listing.entries
      root.parentEntries = root.filterEntries(listing.entries)
      root.loadingParent = false
      root.slowParent = false
      root.parentSlowTimerRef.stop()
      root.parentColumnRef.reveal(root.parentIndex())
      const parentRefreshed = root.parentRefreshed
      root.parentRefreshed = false
      const entry = (
        (root.currentDenied || root.currentTimedOut)
        && (!root.currentTimedOut || parentRefreshed)
          ? root.entryFor(root.currentPath)
          : null
      )
      if (entry && entry.isDir && root.isEntryReadable(entry)) {
        root.refreshDir(root.currentPath)
      }
    } else if (role === "preview") {
      root.previewAll = listing.entries
      root.previewEntries = root.filterEntries(listing.entries)
      root.preloadTimerRef.restart()
      root.loadingPreview = false
      root.slowPreview = false
      root.previewSlowTimerRef.stop()
      if (listing.denied) {
        root.previewError = root.deniedText(root.previewPath, listing.timedOut)
        root.previewReason = (
          ExplorerArchive.contains(root.previewPath)
            ? "archive-error"
            : (listing.timedOut ? "timed-out" : "permission-denied")
        )
      }
    }
  }

  function sortForDelivery(role, path, listing) {
    if (!listing) {
      return
    }
    const field = root.sortField
    const reverse = root.sortReverse
    if (listing.field === field && listing.reverse === reverse) {
      root.applyListing(role, listing)
      return
    }
    if (!listing.source) {
      listing.source = listing.entries
    }
    root.requestSort(listing.source, field, reverse, listing, sorted => {
      listing.entries = sorted
      listing.field = field
      listing.reverse = reverse
      if (field !== root.sortField || reverse !== root.sortReverse) {
        root.sortForDelivery(role, path, listing)
        return
      }
      if (!root.deliveryTarget(role, path)) {
        return
      }
      root.applyListing(role, listing)
    })
  }

  function applySort() {
    root.sortToken += 1
    const token = root.sortToken
    const entry = root.selectedEntry()
    const selectedName = entry ? entry.name : ""
    const currentListing = root.cache[root.currentPath] || null
    if (currentListing) {
      root.currentAll = currentListing.entries
    }
    const parentPath = root.parentOf(root.currentPath)
    const parentListing = parentPath === root.currentPath ? null : root.cache[parentPath] || null
    if (parentListing) {
      root.parentAll = parentListing.entries
    }
    const previewListing = root.previewPath.length > 0 ? root.cache[root.previewPath] || null : null
    if (previewListing) {
      root.previewAll = previewListing.entries
    }
    const group = {
      token: token,
      selectedName: selectedName,
      field: root.sortField,
      reverse: root.sortReverse,
      pending: 0,
      results: {},
      listings: {}
    }
    root.sortGroup = group
    const jobs = []
    const add = (slot, listing) => {
      if (!listing) {
        return
      }
      group.listings[slot] = listing
      for (let i = 0; i < jobs.length; i++) {
        if (jobs[i].listing === listing) {
          jobs[i].slots.push(slot)
          return
        }
      }
      jobs.push({
        listing: listing,
        slots: [slot]
      })
    }
    add("current", currentListing)
    add("parent", parentListing)
    add("preview", previewListing)
    group.pending = jobs.length
    if (jobs.length === 0) {
      root.finishSortGroup(token)
      return
    }
    for (let i = 0; i < jobs.length; i++) {
      const job = jobs[i]
      if (!job.listing.source) {
        job.listing.source = job.listing.entries
      }
      root.requestSort(
        job.listing.source,
        group.field,
        group.reverse,
        job.listing,
        sorted => root.finishSortJob(token, job, sorted)
      )
    }
  }

  function finishSortJob(token, job, sorted) {
    const group = root.sortGroup
    if (!group || group.token !== token) {
      return
    }
    job.listing.entries = sorted
    job.listing.field = group.field
    job.listing.reverse = group.reverse
    for (let i = 0; i < job.slots.length; i++) {
      group.results[job.slots[i]] = sorted
    }
    group.pending -= 1
    if (group.pending === 0) {
      root.finishSortGroup(token)
    }
  }

  function finishSortGroup(token) {
    const group = root.sortGroup
    if (!group || group.token !== token) {
      return
    }
    root.sortGroup = null
    let currentApplied = false
    if (
      group.results.current !== undefined
      && root.slotListing("current") === group.listings.current
    ) {
      root.currentAll = group.results.current
      currentApplied = true
    }
    if (
      group.results.parent !== undefined
      && root.slotListing("parent") === group.listings.parent
    ) {
      root.parentAll = group.results.parent
    }
    if (
      group.results.preview !== undefined
      && root.slotListing("preview") === group.listings.preview
    ) {
      root.previewAll = group.results.preview
    }
    root.currentAll = root.currentAll.slice(0)
    root.parentAll = root.parentAll.slice(0)
    root.previewAll = root.previewAll.slice(0)
    root.currentEntries = root.filterEntries(root.currentAll)
    root.parentEntries = root.filterEntries(root.parentAll)
    root.previewEntries = root.filterEntries(root.previewAll)
    if (currentApplied && group.selectedName.length > 0) {
      const found = root.entryIndex(root.currentEntries, group.selectedName)
      if (found >= 0) {
        root.selected = found
      }
    }
    root.currentColumnRef.reveal(root.selected)
    root.parentColumnRef.reveal(root.parentIndex())
    root.refreshSearch()
    const currentName = root.selectedEntry() ? root.selectedEntry().name : ""
    const previewUnlisted = root.previewKind === "dir" && !root.cache[root.previewPath]
    if (previewUnlisted || (currentApplied && currentName !== group.selectedName)) {
      root.schedulePreview()
    }
    root.requestVisibleCounts()
  }

  function entryPerms(entry) {
    if (entry.isLink && entry.targetMode !== undefined) {
      return {
        mode: entry.targetMode,
        uid: entry.targetUid,
        gid: entry.targetGid
      }
    }
    return {
      mode: entry.mode,
      uid: entry.uid,
      gid: entry.gid
    }
  }

  function entryClassBits(entry) {
    const perms = root.entryPerms(entry)
    const perm = parseInt(perms.mode, 8)
    if (isNaN(perm)) {
      return -1
    }
    if (perms.uid === ExplorerDir.selfUid) {
      return (perm >> 6) & 7
    }
    if (ExplorerDir.selfGids.indexOf(perms.gid) >= 0) {
      return (perm >> 3) & 7
    }
    return perm & 7
  }

  function opensAsDir(entry) {
    return entry.isDir || (
      entry.targetType === "f"
      && ExplorerArchive.browsable(entry, root.previewCacheRef.contentSize(entry))
      && !ExplorerArchive.contains(root.currentPath)
    )
  }

  function registerArchive(path, entry) {
    if (!entry.isDir && root.opensAsDir(entry)) {
      ExplorerArchive.register(
        path,
        root.previewCacheRef.contentSize(entry),
        root.previewCacheRef.contentMtime(entry)
      )
    }
  }

  function deniedText(path, timedOut) {
    return ExplorerArchive.errorText(path) || (timedOut ? "Timed out" : "Permission denied")
  }

  function isEntryReadable(entry) {
    if (!entry || !entry.isDir || ExplorerDir.selfUid === 0 || ExplorerDir.selfUid < 0) {
      return true
    }
    const bits = root.entryClassBits(entry)
    if (bits < 0) {
      return true
    }
    return (bits & 5) === 5
  }

  function entryColor(entry) {
    if (!entry) {
      return Theme.text
    }
    if (entry.broken) {
      return Theme.red
    }
    if (!root.isEntryReadable(entry)) {
      return Theme.overlay
    }
    return entry.isDir ? Theme.primary : Theme.text
  }

  function parentOf(path) {
    if (!path || path === "/") {
      return "/"
    }
    const cut = path.lastIndexOf("/")
    return cut <= 0 ? "/" : path.slice(0, cut)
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

  function fileUri(path) {
    return "file://" + path.split("/").map(encodeURIComponent).join("/")
  }

  function wheelScroll(driver, event) {
    root.activeScroll = driver
    driver.wheel(event)
    event.accepted = true
  }

  function snapScrollAll() {
    root.parentColumnRef.scrollDriver.snap()
    root.currentColumnRef.scrollDriver.snap()
    root.previewColumnRef.scrollDriver.snap()
    root.textPreviewScrollRef.snap()
    root.pageScrollRef.snap()
    root.tableScrollRef.snap()
    root.tableGridScrollRef.snap()
  }

  function scrollStateFor(column) {
    return {
      contentY: Math.round(column.contentY),
      maxScroll: Math.round(column.scrollDriver.maxScroll),
      animating: column.scrollDriver.animating
    }
  }

  function textScrollState() {
    return {
      contentY: Math.round(root.textPreviewRef.contentY),
      maxScroll: Math.round(root.textPreviewScrollRef.maxScroll),
      animating: root.textPreviewScrollRef.animating
    }
  }

  function activeScrollName() {
    if (root.activeScroll === root.currentColumnRef.scrollDriver) {
      return "current"
    }
    if (root.activeScroll === root.parentColumnRef.scrollDriver) {
      return "parent"
    }
    if (root.activeScroll === root.previewColumnRef.scrollDriver) {
      return "preview"
    }
    if (root.activeScroll === root.textPreviewScrollRef) {
      return "text"
    }
    if (root.activeScroll === root.pageScrollRef) {
      return "pages"
    }
    if (root.activeScroll === root.tableScrollRef) {
      return "tables"
    }
    return ""
  }

  function beginDrag(path) {
    if (ExplorerArchive.contains(path)) {
      return
    }
    root.dragActive = true
    root.dragPath = path
  }
}
