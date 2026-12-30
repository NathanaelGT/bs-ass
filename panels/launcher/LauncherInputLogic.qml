import QtQuick
import Quickshell
import "../../theme"
import "../../services"

QtObject {
  id: root

  function moveSelection(launcher, delta) {
    launcher.selectedIndex = Math.max(0,
      Math.min(launcher.rowCount - 1, launcher.selected + delta))
  }

  function selectOnPointerMove(launcher, position) {
    if (launcher.listScroll.animating) {
      return
    }
    const origin = launcher.pointerOrigin
    if (origin && Math.abs(position.x - origin.x) < 1
        && Math.abs(position.y - origin.y) < 1) {
      return
    }
    launcher.pointerOrigin = position
    if (!origin) {
      return
    }
    const point = launcher.list.contentItem.mapFromItem(null, position.x, position.y)
    const index = launcher.list.indexAt(point.x, point.y)
    if (index >= 0) {
      launcher.selectedIndex = index
    }
  }

  function firstVisibleIndex(launcher) {
    const stride = launcher.rowHeight + Theme.gap
    if (stride <= 0 || launcher.rowCount <= 0) {
      return 0
    }
    const top = Math.max(0, launcher.list.contentY)
    return Math.max(0, Math.min(launcher.rowCount - 1, Math.floor(top / stride)))
  }

  function visibleIndexFor(launcher, offset) {
    const index = launcher.firstVisibleIndex() + offset
    if (index < 0 || index >= launcher.rowCount) {
      return -1
    }
    return index
  }

  function activateVisible(launcher, offset) {
    const index = launcher.visibleIndexFor(offset)
    if (index < 0) {
      return false
    }
    return launcher.activateIndex(index)
  }

  function ensureRowVisible(launcher, index) {
    if (index < 0 || index >= launcher.rowCount) {
      return
    }
    launcher.listScroll.snap()
    const top = launcher.rowTop(index)
    const maxY = Math.max(0, launcher.list.contentHeight - launcher.list.height)
    let target = launcher.list.contentY
    if (top < target) {
      target = top
    } else if (top + launcher.rowHeight > target + launcher.list.height) {
      target = top + launcher.rowHeight - launcher.list.height
    }
    launcher.list.contentY = Math.max(0, Math.min(maxY, target))
  }

  function scrollToTop(launcher) {
    launcher.listScroll.snap()
    launcher.list.contentY = 0
  }

  function syncInputToQuery(launcher) {
    if (launcher.syncingInput || launcher.viewOwnsInput) {
      return
    }
    launcher.syncingInput = true
    const key = launcher.providerKeyOfQuery(launcher.query)
    let next = launcher.query
    if (key.length > 0) {
      next = launcher.pillRemainderOf(launcher.query)
    } else if (launcher.atModeQuery()) {
      next = launcher.atTokenText()
    }
    if (launcher.searchInput.text !== next) {
      launcher.searchInput.text = next
    }
    launcher.syncingInput = false
  }

  function exactProviderKey(text) {
    const t = String(text).trim().toLowerCase()
    if (t.charAt(0) !== "@" || t.indexOf(" ") >= 0) {
      return ""
    }
    const token = t.slice(1)
    for (let i = 0; i < Providers.providers.length; i++) {
      if (Providers.providers[i].key === token) {
        return token
      }
    }
    return ""
  }

  function handleSearchText(launcher, text) {
    if (launcher.syncingInput) {
      return
    }
    const key = launcher.providerKeyOfQuery(launcher.query)
    if (key.length > 0) {
      if (text.charAt(0) === "@") {
        if (launcher.query !== text) {
          launcher.query = text
        }
      } else {
        const next = "@" + key + (text.length > 0 ? " " + text : "")
        if (launcher.query !== next) {
          launcher.query = next
        } else {
          launcher.syncInputToQuery()
        }
      }
      return
    }
    if (launcher.atModeQuery()) {
      const next = text.charAt(0) === "@" ? text : "@" + text
      if (launcher.query !== next) {
        launcher.query = next
      } else {
        launcher.syncInputToQuery()
      }
      return
    }
    const exact = launcher.exactProviderKey(text)
    const next = exact.length > 0 ? "@" + exact + " " : text
    if (launcher.query !== next) {
      launcher.query = next
    }
  }

  function atTokenText(launcher) {
    const trimmed = launcher.query.trim()
    if (trimmed.charAt(0) !== "@") {
      return ""
    }
    return trimmed.slice(1).split(/\s+/)[0]
  }

  function providerListIndex(key) {
    for (let i = 0; i < Providers.providers.length; i++) {
      if (Providers.providers[i].key === key) {
        return i
      }
    }
    return -1
  }

  function selectProviderInList(launcher, key) {
    const index = launcher.providerListIndex(key)
    if (index < 0) {
      return false
    }
    launcher.selectedIndex = index
    Qt.callLater(function () {
      if (launcher.atMode && !launcher.providerMode && launcher.atToken.length === 0) {
        launcher.selectedIndex = index
        launcher.ensureRowVisible(index)
      }
    })
    return true
  }

  function handleAtBackspace(launcher) {
    const input = launcher.searchInput
    if (input.text.length > 0 || input.selectionStart !== input.selectionEnd) {
      return false
    }
    if (launcher.pillActive) {
      const providerKey = launcher.activeProviderKey
      launcher.query = "@"
      launcher.selectProviderInList(providerKey)
      return true
    }
    if (launcher.atModeQuery()) {
      launcher.query = ""
      return true
    }
    return false
  }

  function clearPill(launcher) {
    if (!launcher.pillActive) {
      return false
    }
    const providerKey = launcher.activeProviderKey
    const term = launcher.viewOwnsInput ? launcher.providerTerm : launcher.searchInput.text
    launcher.query = term.length > 0 ? term : "@"
    if (term.length === 0) {
      launcher.selectProviderInList(providerKey)
    }
    Qt.callLater(function () {
      if (!launcher.viewOwnsInput) {
        launcher.searchInput.forceActiveFocus()
      }
    })
    return true
  }

  function completeAtProvider(launcher, itemKey) {
    const text = String(itemKey)
    const key = text.indexOf("provider:") === 0 ? text.slice(9) : ""
    const provider = launcher.providerForKey(key)
    if (!provider) {
      return false
    }
    launcher.query = "@" + provider.key + " "
    launcher.syncInputToQuery()
    if (!launcher.viewOwnsInput) {
      launcher.searchInput.forceActiveFocus()
    }
    return true
  }

  function acceptCurrent(launcher) {
    if (launcher.focusInvalidParam()) {
      return true
    }
    if (launcher.selected >= 0) {
      return launcher.activateIndex(launcher.selected)
    }
    if (launcher.providerCard === "search") {
      return launcher.runProviderSearch()
    }
    return false
  }

  function activateIndex(launcher, index) {
    const entry = launcher.entries[index]
    if (!entry) {
      return false
    }
    if (entry.kind === "provider") {
      return launcher.completeAtProvider(entry.itemKey)
    }
    if (entry.kind === "providerRow") {
      const row = launcher.providerRowFor(entry.itemKey)
      if (!row) {
        return false
      }
      if (row.action === "copy") {
        if (!row.copyText || row.copyText.length === 0) {
          return false
        }
        Quickshell.clipboardText = row.copyText
        Panels.close()
        return true
      }
      if (row.action === "search") {
        return launcher.runProviderSearch()
      }
      return false
    }
    if (entry.kind === "calc") {
      if (!launcher.calc || launcher.calc.value === null) {
        return false
      }
      Quickshell.clipboardText = launcher.formatNumber(launcher.calc.value)
    } else if (entry.kind === "command") {
      if (launcher.commandText.length === 0) {
        return false
      }
      Hypr.launch(launcher.kittyArgv(launcher.commandText), "")
    } else if (entry.kind === "app") {
      const app = launcher.appForKey(entry.itemKey)
      if (!app) {
        return false
      }
      Hypr.launch(app.command, app.workingDirectory)
    } else if (entry.kind === "appimage") {
      const image = launcher.imageForKey(entry.itemKey)
      if (!image) {
        return false
      }
      Hypr.launch(["appimage-run", image.path], "")
    } else {
      return false
    }
    Panels.close()
    return true
  }

  function onQueryChanged(launcher) {
    launcher.selectedIndex = 0
    launcher.syncInputToQuery()
    launcher.scrollToTop()
  }

  function onViewOwnsInputChanged(launcher) {
    if (launcher.viewOwnsInput) {
      launcher.syncingInput = true
      launcher.searchInput.text = ""
      launcher.syncingInput = false
      return
    }
    if (launcher.open) {
      launcher.syncInputToQuery()
      Qt.callLater(function () {
        if (!launcher.viewOwnsInput && launcher.open) {
          launcher.searchInput.forceActiveFocus()
        }
      })
    }
  }

  function onOpened(launcher) {
    AppImages.refreshMtimes()
    launcher.abortXfade()
    launcher.shownEntries = launcher.entries.slice()
    launcher.prevCount = launcher.entries.length
    launcher.query = ""
    launcher.syncInputToQuery()
    launcher.initParams()
    launcher.focusTarget = "term"
    launcher.selectedIndex = 0
    launcher.pointerOrigin = null
    launcher.scrollToTop()
    launcher.list.resetLayout()
    launcher.searchInput.forceActiveFocus()
    launcher.iconRefreshTick += 1
    ThemeIcons.rescan()
  }
}
