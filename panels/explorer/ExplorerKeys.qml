import QtQuick
import Quickshell
import Quickshell.Io
import QtQml.WorkerScript
import "../../theme"
import "../../components"
import "../../services"
import "../../drivers"
import "../../services/explorer"

ExplorerActions {
  id: root

  function moveTableColumn(delta) {
    const count = root.tableOpen.columns.length
    root.tableColumn = Math.max(0, Math.min(count - 1, root.tableColumn + delta))
    if (root.tablePinned && root.tableColumn === 0) {
      return
    }
    const left = root.tableOffsets[root.tableColumn]
    const right = left + root.tableColumnWidth(root.tableColumn)
    let x = root.tableGridRef.contentX
    if (left < x + root.tablePinWidth) {
      x = left - root.tablePinWidth
    } else if (right > x + root.tableGridRef.width) {
      x = right - root.tableGridRef.width
    }
    root.tableGridRef.contentX = Math.max(
      0,
      Math.min(
        Math.max(0, root.tableGridRef.contentWidth - root.tableGridRef.width),
        x
      )
    )
  }

  function scrollTextTo(line) {
    const target = Math.max(
      0,
      Math.min(
        line,
        root.previewTotalLines > 0 ? root.previewTotalLines : root.previewLineLimit
      )
    )
    const wanted = target + root.textVisibleLines
    if (
      wanted > root.previewLineLimit
      && root.previewLineCount >= root.previewLineLimit
      && !root.loadingMoreText
    ) {
      root.textPendingLine = target
      root.loadingMoreText = true
      ExplorerPreview.requestText(
        root.previewTarget,
        root.previewGeneration,
        false,
        root.previewTotalLines > 0
          ? Math.min(root.previewTotalLines, wanted + root.textMoreLines)
          : wanted + root.textMoreLines
      )
    }
    root.scrollFlick(root.textPreviewRef, root.textPreviewScrollRef, target * root.textLineHeight)
  }

  function movePreview(rows) {
    root.textPendingLine = -1
    if (root.tableOpen !== null) {
      root.stepFlick(root.tableGridRef, root.tableGridScrollRef, root.tableCellHeight, rows)
    } else if (root.previewKind === "sqlite") {
      root.moveTableSelection(rows)
    } else if (root.previewKind === "text") {
      root.scrollTextTo(Math.round(root.textPreviewRef.contentY / root.textLineHeight) + rows)
    } else {
      root.stepFlick(root.pageViewRef, root.pageScrollRef, root.pageViewRef.height, rows)
    }
  }

  function previewHalfPage() {
    if (root.tableOpen !== null) {
      return Math.max(1, Math.floor(root.tableGridRef.height / root.tableCellHeight / 2))
    }
    if (root.previewKind === "sqlite") {
      return Math.max(1, Math.floor(root.tableViewRef.height / root.tableRowHeight / 2))
    }
    if (root.previewKind === "text") {
      return Math.max(1, Math.floor(root.textVisibleLines / 2))
    }
    return 1
  }

  function handlePreviewKey(text, ctrl, key) {
    const table = root.tableOpen !== null
    const list = root.previewKind === "sqlite" && !table && root.previewTables.length > 0
    if (key === Qt.Key_Escape) {
      root.previewFocused = false
    } else if (ctrl && key === Qt.Key_D) {
      root.movePreview(root.previewHalfPage())
    } else if (ctrl && key === Qt.Key_U) {
      root.movePreview(-root.previewHalfPage())
    } else if (text === "g") {
      if (root.motionPending) {
        root.motionPending = false
        root.movePreview(-root.previewEdgeRows)
      } else {
        root.motionPending = true
      }
    } else if (text === "G") {
      root.movePreview(root.previewEdgeRows)
    } else if (text === "j" || key === Qt.Key_Down) {
      root.movePreview(1)
    } else if (text === "k" || key === Qt.Key_Up) {
      root.movePreview(-1)
    } else if (text === "h" || key === Qt.Key_Left) {
      if (table && root.tableColumn > 0) {
        root.moveTableColumn(-1)
      } else if (table) {
        root.closeTable()
      } else {
        root.previewFocused = false
      }
    } else if (text === "l" || key === Qt.Key_Right) {
      if (table) {
        root.moveTableColumn(1)
      } else if (list) {
        root.openTable(root.tableSelection)
      }
    } else if (key === Qt.Key_Return || key === Qt.Key_Enter) {
      if (list) {
        root.openTable(root.tableSelection)
      }
    } else if (table && text === "s") {
      root.sortTable(root.tableColumn)
    } else if (table && text === "[") {
      if (root.tablePage > 0) {
        root.goTablePage(root.tablePage - 1)
      }
    } else if (table && text === "]") {
      if (root.tableHasMore) {
        root.goTablePage(root.tablePage + 1)
      }
    } else if (table && text === "/") {
      root.tableFilterInputRef.forceActiveFocus()
    } else if (text === "q") {
      Panels.close()
    } else {
      return false
    }
    return true
  }

  function goParent() {
    if (root.closeTable()) {
      return true
    }
    if (root.currentPath === "/" || root.currentPath.length === 0) {
      return false
    }
    const name = root.baseName(root.currentPath)
    root.navigateTo(root.parentOf(root.currentPath), name)
    return true
  }

  function hasUpper(text) {
    for (let i = 0; i < text.length; i++) {
      if (text.charAt(i) !== text.charAt(i).toLowerCase()) {
        return true
      }
    }
    return false
  }

  function computeMatches(query) {
    const out = []
    if (query.length === 0) {
      return out
    }
    const sensitive = root.hasUpper(query)
    const needle = sensitive ? query : query.toLowerCase()
    for (let i = 0; i < root.currentEntries.length; i++) {
      const name = root.currentEntries[i].name
      if ((sensitive ? name : name.toLowerCase()).indexOf(needle) >= 0) {
        out.push(i)
      }
    }
    return out
  }

  function applySearchMatch(position) {
    root.searchIndex = position
    root.selected = root.searchMatches[position]
    root.currentColumnRef.reveal(root.selected)
  }

  function restoreSearchOrigin() {
    root.searchIndex = -1
    root.selected = root.searchOriginIndex
    root.currentColumnRef.scrollTo(root.searchOriginY)
  }

  function updateSearch() {
    root.searchMatches = root.computeMatches(root.searchDraft)
    if (root.searchDraft.length === 0 || root.searchMatches.length === 0) {
      root.restoreSearchOrigin()
      return
    }
    let position = 0
    for (let i = 0; i < root.searchMatches.length; i++) {
      if (root.searchMatches[i] >= root.searchOriginIndex) {
        position = i
        break
      }
    }
    root.applySearchMatch(position)
  }

  function refreshSearch() {
    root.searchMatches = root.computeMatches(root.searchCommitted)
    root.searchIndex = root.searchMatches.indexOf(root.selected)
  }

  function setSearchDraft(text) {
    if (!root.searchOpen) {
      return
    }
    root.searchDraft = text
    root.updateSearch()
  }

  function beginSearch() {
    if (root.searchOpen) {
      return true
    }
    root.searchOriginIndex = root.selected
    root.searchOriginY = root.currentColumnRef.contentY
    root.searchDraft = ""
    root.searchMatches = []
    root.searchIndex = -1
    root.openerHeld = true
    root.searchOpen = true
    root.searchInputRef.text = ""
    Qt.callLater(() => root.searchInputRef.forceActiveFocus())
    return true
  }

  function commitSearch() {
    if (!root.searchOpen) {
      return false
    }
    const query = root.searchDraft
    root.searchOpen = false
    root.searchDraft = ""
    if (query.length > 0) {
      root.searchCommitted = query
    }
    root.refreshSearch()
    root.focusKeyCatcher()
    root.disarmExitClose()
    return true
  }

  function cancelSearch() {
    if (!root.searchOpen) {
      return false
    }
    root.searchOpen = false
    root.searchDraft = ""
    root.restoreSearchOrigin()
    root.refreshSearch()
    root.focusKeyCatcher()
    root.disarmExitClose()
    return true
  }

  function stepSearch(direction) {
    if (root.searchOpen || root.searchCommitted.length === 0) {
      return false
    }
    const matches = root.computeMatches(root.searchCommitted)
    root.searchMatches = matches
    if (matches.length === 0) {
      root.searchIndex = -1
      return false
    }
    const count = matches.length
    let position = matches.indexOf(root.selected)
    if (position >= 0) {
      position = (position + direction + count) % count
    } else if (direction > 0) {
      position = 0
      for (let i = 0; i < count; i++) {
        if (matches[i] > root.selected) {
          position = i
          break
        }
      }
    } else {
      position = count - 1
      for (let i = count - 1; i >= 0; i--) {
        if (matches[i] < root.selected) {
          position = i
          break
        }
      }
    }
    root.applySearchMatch(position)
    return true
  }

  function clearSearch() {
    if (root.searchOpen) {
      root.focusKeyCatcher()
      root.disarmExitClose()
    }
    root.searchOpen = false
    root.searchDraft = ""
    root.searchCommitted = ""
    root.searchMatches = []
    root.searchIndex = -1
    root.searchOriginIndex = -1
    root.searchOriginY = 0
  }

  function runsOnce(key) {
    return key === Qt.Key_Return || key === Qt.Key_Enter || (key >= Qt.Key_F1 && key <= Qt.Key_F12)
  }
}
