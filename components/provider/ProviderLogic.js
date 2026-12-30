.pragma library

function stopTimers(searchTimer, copyTimer) {
  searchTimer.stop()
  copyTimer.stop()
}

function flashCopied(root, timer, target) {
  root.copiedTarget = target
  timer.restart()
}

function handleCopyShortcut(root, key, modifiers, hasSelection, keyC, ctrl, extras) {
  if (key === keyC && (modifiers & ctrl) && !(modifiers & extras)
    && !hasSelection && root.showResults && root.selectedItem
    && root.shortcutCopyTarget.length > 0) {
    root.requestCopy(root.shortcutCopyTarget)
    return true
  }
  return false
}

function sideRowsChanged(root, leftPane, detailScroll, detailFlick, callLater) {
  leftPane.resetScroll()
  detailScroll.snap()
  detailFlick.contentY = 0
  if (root.sideRows.length > 0) {
    const preferred = root.preferredSelectedIndex ? root.preferredSelectedIndex() : 0
    root.selectedIndex = Math.max(0, Math.min(root.sideRows.length - 1, preferred))
    callLater(function () {
      root.ensureListVisible(root.selectedIndex)
    })
  } else {
    root.selectedIndex = -1
  }
}

function queryChanged(root, searchBar, timer) {
  if (!root.launcher || root.launcher.syncingTerm || !root.launcher.providerMode) {
    return
  }
  const next = root.launcher.providerTerm
  if (searchBar.text.trim() !== next) {
    root.setInputText(next)
    if (root.debouncedSearch) {
      if (next.length > 0) {
        timer.restart()
      } else {
        timer.stop()
      }
    }
  }
}

function goBack(root) {
  if (root.launcher) {
    root.launcher.clearPill()
  }
}

function setInputText(root, searchBar, text) {
  const next = String(text === undefined || text === null ? "" : text)
  if (searchBar.text === next) {
    return
  }
  root.syncingInput = true
  searchBar.setText(next)
  root.syncingInput = false
}

function clearInput(root, timer) {
  timer.stop()
  root.setInputText("")
  if (root.launcher) {
    root.launcher.setProviderTerm("")
  }
  root.focusInput()
}

function triggerSearch(root, timer) {
  timer.stop()
  if (!root.launcher || root.trimmedInput.length === 0 || root.loading) {
    return
  }
  root.launcher.search()
}

function retrySearch(root, timer) {
  timer.stop()
  if (!root.launcher || root.trimmedInput.length === 0 || root.loading) {
    return
  }
  root.launcher.search()
}

function retryIfDirty(root, callLater) {
  if (!root.debouncedSearch || !root.attached || !root.launcher
    || root.trimmedInput.length === 0) {
    return
  }
  if (root.launcher.providerSession.loading || !root.launcher.providerDirty) {
    return
  }
  callLater(function () {
    if (!root.debouncedSearch || !root.launcher
      || root.launcher.providerSession.loading || !root.launcher.providerDirty
      || root.trimmedInput.length === 0) {
      return
    }
    root.triggerSearch()
  })
}

function copyAndClose(root, closePanels, target) {
  if (String(target).length === 0) {
    return
  }
  root.copyRequested(String(target))
  root.focusInput()
  closePanels()
}

function requestCopy(root, target) {
  if (String(target).length === 0) {
    return
  }
  root.copyRequested(String(target))
  root.focusInput()
}

function handleEnter(root, timer) {
  timer.stop()
  if (!root.launcher) {
    return
  }
  if (root.showResults && root.selectedItem && root.enterCopyTarget.length > 0) {
    root.copyAndClose(root.enterCopyTarget)
    return
  }
  if (root.trimmedInput.length > 0 && !root.loading && root.debouncedSearch) {
    root.launcher.search()
  }
}

function selectRelative(root, delta) {
  if (!root.showList) {
    return
  }
  const next = Math.max(0, Math.min(root.sideRows.length - 1, root.selectedIndex + delta))
  if (next === root.selectedIndex) {
    return
  }
  root.setSelected(next)
}

function setSelected(root, index) {
  if (!root.showList || index < 0 || index >= root.sideRows.length) {
    return
  }
  root.selectedIndex = index
  root.resetDetailScroll()
  root.ensureListVisible(index)
  root.itemSelected(index)
}

function leftPlaceholder(root) {
  if (root.trimmedInput.length === 0) {
    return root.listEmptyText
  }
  if (root.searching) {
    return root.listSearchingText
  }
  if (root.hasError) {
    return root.listErrorText
  }
  return root.listNoItemsText
}

function statusName(root) {
  if (root.trimmedInput.length === 0) {
    return root.idleStatus
  }
  if (root.searching) {
    return "searching"
  }
  if (root.hasError) {
    return "error"
  }
  if (root.noResults) {
    return root.emptyStatus
  }
  return "results"
}

function attachLauncher(root, callLater) {
  if (!root.launcher || root.attached) {
    return
  }
  root.attached = true
  callLater(function () {
    if (!root.launcher) {
      return
    }
    root.setInputText(root.launcher.providerTerm)
    root.focusInput()
    if (root.debouncedSearch && root.trimmedInput.length > 0) {
      root.triggerSearch()
    }
  })
}

function testViewState(root, inputText, inputFocused) {
  const state = {
    status: root.statusName(),
    inputText: inputText,
    term: root.trimmedInput,
    inputFocused: inputFocused,
    loading: root.loading,
    dirty: root.dirty,
    searching: root.searching,
    error: root.session.error || "",
    resultCount: root.results.length,
    selectedIndex: root.selectedIndex,
    copied: root.copiedTarget,
    wordScrollY: root.listScrollY,
    detailScrollY: root.detailScrollY
  }
  if (root.extraState) {
    const extra = root.extraState()
    for (const key in extra) {
      state[key] = extra[key]
    }
  }
  return state
}
