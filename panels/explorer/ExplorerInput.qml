import QtQuick
import Quickshell
import Quickshell.Io
import QtQml.WorkerScript
import "../../theme"
import "../../components"
import "../../services"
import "../../drivers"
import "../../services/explorer"

ExplorerKeys {
  id: root

  function handleKey(text, ctrl, key, shift) {
    if (root.dragActive) {
      root.endDrag()
      return true
    }
    if (root.actionOpen) {
      return root.handleActionKey(text, key)
    }
    if (root.bookmarkOpen) {
      return root.handleBookmarkKey(text, key)
    }
    if (root.zoxideOpen) {
      root.handleZoxideKey(key)
      return true
    }
    if (root.motionPending && text !== "g") {
      root.clearMotion()
    }
    if (root.previewKeys) {
      return root.handlePreviewKey(text, ctrl, key)
    }
    if (root.pendingPrefix.length > 0) {
      const prefix = root.pendingPrefix
      root.pendingPrefix = ""
      if (prefix === "sort") {
        root.setSortKey(text)
      } else {
        root.setLinemodeKey(text)
      }
      return true
    }
    if (ctrl && key === Qt.Key_D) {
      root.runMotion("halfDown")
    } else if (ctrl && key === Qt.Key_U) {
      root.runMotion("halfUp")
    } else if (key >= Qt.Key_F1 && key <= Qt.Key_F12) {
      root.jumpToBookmark(key - Qt.Key_F1 + 1)
    } else if (key === Qt.Key_Return || key === Qt.Key_Enter) {
      root.openActionOverlay(shift)
    } else if (text === "g") {
      root.pressG()
    } else if (text === "G") {
      root.runMotion("G")
    } else if (text === "j" || key === Qt.Key_Down) {
      root.moveSelection(1)
    } else if (text === "k" || key === Qt.Key_Up) {
      root.moveSelection(-1)
    } else if (text === "l" || key === Qt.Key_Right) {
      if (!root.enterSelected()) {
        root.focusPreview()
      }
    } else if (text === "h" || key === Qt.Key_Left) {
      root.goParent()
    } else if (text === "~") {
      root.goHome()
    } else if (text === "-") {
      root.goPrevious()
    } else if (text === ".") {
      root.toggleHidden()
    } else if (text === "b") {
      root.toggleBookmark()
    } else if (text === "B") {
      root.openBookmarkOverlay()
    } else if (text === "/") {
      root.beginSearch()
    } else if (text === "z") {
      root.openZoxideOverlay()
    } else if (text === ",") {
      root.pendingPrefix = "sort"
    } else if (text === "m") {
      root.pendingPrefix = "linemode"
    } else if (text === "n") {
      if (!root.stepSearch(1)) {
        return false
      }
    } else if (text === "N") {
      if (!root.stepSearch(-1)) {
        return false
      }
    } else if (text === "q") {
      Panels.close()
    } else {
      return false
    }
    return true
  }

  function visibleNames() {
    const out = []
    const start = root.currentColumnRef.firstVisible
    const end = Math.min(root.currentEntries.length, start + root.currentColumnRef.visibleCount)
    for (let i = start; i < end; i++) {
      out.push(root.currentEntries[i].name)
    }
    return out
  }

  function testState() {
    const entry = root.selectedEntry()
    return {
      open: root.open,
      path: root.currentPath,
      selection: root.selected,
      selectedName: entry ? entry.name : "",
      selectedIsDir: entry ? entry.isDir : false,
      selectedIsLink: entry ? entry.isLink : false,
      selectedBroken: entry ? entry.broken : false,
      selectedUnreadable: entry ? !root.isEntryReadable(entry) : false,
      selectedLinkTarget: entry ? entry.linkTarget : "",
      count: root.currentEntries.length,
      loading: root.loadingCurrent,
      slowRead: root.slowRead,
      spinnerVisible: root.loadingCurrent && root.slowRead,
      parentSlow: root.slowParent,
      parentSpinnerVisible: root.loadingParent && root.slowParent,
      previewSlow: root.slowPreview,
      previewSpinnerVisible: root.loadingPreview && root.slowPreview,
      denied: root.currentDenied,
      readMs: root.lastReadMs,
      buildMs: root.buildMs,
      sortMs: root.sortMs,
      hidden: root.showHidden,
      previousPath: root.previousPath,
      motionPending: root.motionPending,
      sort: root.sortField,
      sortReverse: root.sortReverse,
      sortLabel: root.sortLabel(),
      linemode: root.linemode,
      pendingPrefix: root.pendingPrefix,
      bookmarkOpen: root.bookmarkOpen,
      bookmarkSelection: root.bookmarkSelection,
      actionOpen: root.actionOpen,
      actionSelection: root.actionSelection,
      actionPath: root.actionTarget(),
      actionLetters: root.pathActions.map(action => action.letter),
      actionLabels: root.pathActions.map(action => action.label),
      actionCommands: root.pathActions.map(action => root.actionArgv(action.letter)),
      phoneMenu: root.phoneMenu,
      phones: ConnectedDevices.phones.map(phone => ({
            name: phone.name,
            reachable: phone.reachable,
            route: phone.route
          })),
      zoxideOpen: root.zoxideOpen,
      zoxideQuery: root.zoxideDraft,
      zoxideResults: root.zoxideResults,
      zoxideSelection: root.zoxideSelection,
      zoxideStatus: root.zoxideStatus,
      zoxideBusy: root.zoxideProcRef.running,
      flash: root.flashText,
      searchOpen: root.searchOpen,
      searchQuery: root.searchQuery,
      searchMatches: root.searchMatches,
      searchIndex: root.searchIndex,
      dragActive: root.dragActive,
      dragPath: root.dragPath,
      cursorMemory: root.cursorMemory,
      parentPath: root.parentOf(root.currentPath),
      parentSelection: root.parentIndex(),
      parentCount: root.parentEntries.length,
      previewPath: root.previewPath,
      previewCount: root.previewEntries.length,
      previewKind: root.previewKind,
      previewTarget: root.previewTarget,
      previewMime: root.previewMime,
      previewLineCount: root.previewLineCount,
      previewLineLimit: root.previewLineLimit,
      textVisibleLines: root.textVisibleLines,
      textLineHeight: root.textLineHeight,
      textBodyHeight: Math.round(root.textBodyRef.height),
      textContentY: Math.round(root.textPreviewRef.contentY),
      previewPlaceholder: root.previewPlaceholder,
      previewError: root.previewError,
      previewReason: root.previewReason,
      previewImageState: root.previewImageState,
      previewImageSource: root.previewImageSource,
      viewportRows: root.currentColumnRef.viewportRows,
      firstVisible: root.currentColumnRef.firstVisible,
      pointerRow: root.currentColumnRef.pointerRow,
      visibleCount: root.currentColumnRef.visibleCount,
      contentY: Math.round(root.currentColumnRef.contentY),
      contentHeight: Math.round(root.currentColumnRef.contentHeight),
      viewportHeight: Math.round(root.currentColumnRef.height),
      scrolls: {
        active: root.activeScrollName(),
        parent: root.scrollStateFor(root.parentColumnRef),
        current: root.scrollStateFor(root.currentColumnRef),
        preview: root.scrollStateFor(root.previewColumnRef),
        text: root.textScrollState(),
        pages: {
          contentY: Math.round(root.pageViewRef.contentY),
          maxScroll: Math.round(root.pageScrollRef.maxScroll),
          animating: root.pageScrollRef.animating
        },
        tables: {
          contentY: Math.round(root.tableViewRef.contentY),
          maxScroll: Math.round(root.tableScrollRef.maxScroll),
          animating: root.tableScrollRef.animating
        },
        grid: {
          contentY: Math.round(root.tableGridRef.contentY),
          maxScroll: Math.round(root.tableGridScrollRef.maxScroll),
          animating: root.tableGridScrollRef.animating
        }
      },
      previewTables: root.previewTables,
      tableHover: root.tableHover,
      previewFocused: root.previewKeys,
      tableSelection: root.tableSelection,
      table: root.tableOpen === null ? null : {
        name: root.tableOpen.name,
        page: root.tablePage,
        cursor: root.tableCursor,
        sort: root.tableSort,
        desc: root.tableDesc,
        filter: root.tableFilter,
        total: root.tableTotal,
        hasMore: root.tableHasMore,
        loading: root.tableLoading,
        error: root.tableError,
        range: root.tableRangeText(),
        rows: root.tableRows.map(row => row.map(cell => cell.text)),
        widths: root.tableWidths,
        column: root.tableColumn,
        contentX: Math.round(root.tableGridRef.contentX)
      },
      previewPages: root.previewPages,
      previewTotalLines: root.previewTotalLines,
      selectedInfo: root.selectedInfoText(),
      previewPagesLoaded: root.previewPageFiles.filter(file => file).length,
      visible: root.visibleNames()
    }
  }

  function testCacheState() {
    const listings = {}
    for (const key in root.cache) {
      const listing = root.cache[key]
      listings[key] = {
        count: listing.source ? listing.source.length : listing.entries.length,
        stamp: listing.stamp,
        watched: listing.watched
      }
    }
    return {
      listings: listings,
      previews: root.previewCacheRef.paths(),
      previewHits: root.previewCacheRef.hits,
      previewMisses: root.previewCacheRef.misses,
      preloadImages: root.preloadImages,
      probes: root.probeCache,
      heads: Object.keys(root.headCache),
      watched: root.watchedPaths,
      readQueue: ExplorerDir.readQueue.map(job => job.role + ":" + job.path),
      previewQueue: ExplorerPreview.jobQueue.map(job => (
        job.kind + ":" + job.path + (job.preload ? ":preload" : "")
      ))
    }
  }

  function testMove(delta) {
    return root.moveSelection(delta)
  }

  function testSelect(name) {
    const index = root.entryIndex(root.currentEntries, name)
    if (index < 0) {
      return false
    }
    root.selected = index
    root.currentColumnRef.reveal(index)
    return true
  }

  function testTableOpen(name) {
    const index = root.previewTables.findIndex(table => table.name === name)
    if (index < 0) {
      return false
    }
    root.openTable(index)
    return true
  }

  function testTableSort(column) {
    if (root.tableOpen === null || column < 0 || column >= root.tableOpen.columns.length) {
      return false
    }
    root.sortTable(column)
    return true
  }

  function testTablePage(page) {
    if (
      root.tableOpen === null
      || page < 0
      || (root.tableCursor && page >= root.tableAfters.length)
    ) {
      return false
    }
    root.goTablePage(page)
    return true
  }

  function testTableFilter(text) {
    if (root.tableOpen === null) {
      return false
    }
    root.tableFilterInputRef.text = text
    return true
  }

  function testEnter() {
    return root.enterSelected()
  }

  function testLeave() {
    return root.goParent()
  }

  function testNavigate(path) {
    if (!path || path.charAt(0) !== "/") {
      return false
    }
    root.navigateTo(path, "")
    return true
  }

  function testScrollEnd() {
    root.currentColumnRef.scrollToEnd()
    return true
  }
}
