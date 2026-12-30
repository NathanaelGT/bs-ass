import QtQuick
import Quickshell
import Quickshell.Io
import QtQml.WorkerScript
import "../../theme"
import "../../components"
import "../../services"
import "../../drivers"
import "../../services/explorer"

ExplorerMedia {
  id: root

  function setBookmarkOverlay(value) {
    if (root.bookmarkOpen === value) {
      return false
    }
    if (value) {
      root.openBookmarkOverlay()
    } else {
      root.closeBookmarkOverlay()
    }
    return root.bookmarkOpen === value
  }

  function moveBookmarkSelection(delta) {
    if (!root.bookmarkOpen) {
      return false
    }
    const next = Math.max(0, Math.min(Bookmarks.slotCount - 1, root.bookmarkSelection + delta))
    if (next === root.bookmarkSelection) {
      return false
    }
    root.bookmarkSelection = next
    return true
  }

  function reorderBookmark(delta) {
    if (!root.bookmarkOpen) {
      return false
    }
    const moved = Bookmarks.moveAt(root.bookmarkSelection, delta)
    if (moved < 0) {
      return false
    }
    root.bookmarkSelection = moved
    return true
  }

  function deleteBookmark() {
    if (!root.bookmarkOpen) {
      return false
    }
    return Bookmarks.removeAt(root.bookmarkSelection)
  }

  function actionTarget() {
    if (root.actionOnCurrent) {
      return root.currentPath
    }
    const entry = root.selectedEntry()
    return entry ? root.childPath(root.currentPath, entry.name) : ""
  }

  function actionIsDir() {
    if (root.actionOnCurrent) {
      return true
    }
    const entry = root.selectedEntry()
    return !!entry && entry.isDir && !entry.broken
  }

  function openActionOverlay(onCurrent) {
    if (root.bookmarkOpen || root.zoxideOpen || ExplorerArchive.contains(root.currentPath)) {
      return false
    }
    const useCurrent = onCurrent || (root.currentEntries.length === 0 && !root.loadingCurrent)
    const entry = root.selectedEntry()
    if (!useCurrent && (!entry || (!entry.isDir && root.opensAsDir(entry)))) {
      return false
    }
    root.actionOnCurrent = useCurrent
    root.actionOpen = true
    root.actionSelection = 0
    root.phoneMenu = false
    return true
  }

  function closeActionOverlay() {
    if (!root.actionOpen) {
      return false
    }
    root.actionOpen = false
    root.actionOnCurrent = false
    root.phoneMenu = false
    root.disarmExitClose()
    return true
  }

  function moveActionSelection(delta) {
    if (!root.actionOpen) {
      return false
    }
    const count = root.phoneMenu ? ConnectedDevices.phones.length : root.pathActions.length
    const next = Math.max(0, Math.min(count - 1, root.actionSelection + delta))
    if (next === root.actionSelection) {
      return false
    }
    root.actionSelection = next
    return true
  }

  function actionFor(letter) {
    for (let i = 0; i < root.pathActions.length; i++) {
      if (root.pathActions[i].letter === letter) {
        return root.pathActions[i]
      }
    }
    return null
  }

  function actionArgv(letter) {
    const path = root.actionTarget()
    const action = root.actionFor(letter)
    if (path.length === 0 || !action || !action.argv) {
      return null
    }
    const dir = root.actionIsDir() ? path : root.parentOf(path)
    return action.argv(path, dir)
  }

  function runAction(letter) {
    const action = root.actionFor(letter)
    if (action && action.phones) {
      return root.openPhoneMenu()
    }
    const argv = root.actionArgv(letter)
    if (!argv) {
      return false
    }
    root.actionOpen = false
    Hypr.launch(argv, "")
    Panels.close()
    return true
  }

  function openPhoneMenu() {
    if (!root.actionOpen || root.phoneMenu) {
      return false
    }
    root.phoneMenu = true
    root.actionSelection = 0
    ConnectedDevices.refresh()
    return true
  }

  function sendToPhone(index) {
    const phone = ConnectedDevices.phones[index]
    if (
      !root.phoneMenu
      || !phone
      || !phone.reachable
      || !KdeConnectPhone.share(phone, root.actionTarget())
    ) {
      return false
    }
    root.closeActionOverlay()
    root.flashText = "Sending to " + phone.name
    root.flashTimerRef.restart()
    return true
  }

  function handlePhoneKey(text, key) {
    if (key >= Qt.Key_F1 && key <= Qt.Key_F12) {
      root.sendToPhone(key - Qt.Key_F1)
    } else if (key === Qt.Key_Return || key === Qt.Key_Enter) {
      root.sendToPhone(root.actionSelection)
    } else if (text === "j" || key === Qt.Key_Down) {
      root.moveActionSelection(1)
    } else if (text === "k" || key === Qt.Key_Up) {
      root.moveActionSelection(-1)
    } else if (key === Qt.Key_Escape) {
      root.closeActionOverlay()
    }
    return true
  }

  function handleActionKey(text, key) {
    if (root.phoneMenu) {
      return root.handlePhoneKey(text, key)
    }
    if (key === Qt.Key_Return || key === Qt.Key_Enter) {
      const current = root.pathActions[root.actionSelection]
      if (current) {
        root.runAction(current.letter)
      }
    } else if (text === "j" || key === Qt.Key_Down) {
      root.moveActionSelection(1)
    } else if (text === "k" || key === Qt.Key_Up) {
      root.moveActionSelection(-1)
    } else if (key === Qt.Key_Escape) {
      root.closeActionOverlay()
    } else if (text.length === 1 && root.actionFor(text)) {
      root.runAction(text)
    }
    return true
  }

  function openZoxideOverlay() {
    if (root.zoxideOpen || root.bookmarkOpen || root.actionOpen || root.searchOpen) {
      return false
    }
    root.zoxideDraft = ""
    root.zoxideResults = []
    root.zoxideSelection = 0
    root.zoxideStatus = ""
    root.zoxideAcceptPending = false
    root.zoxideCardRef.inputText = ""
    root.openerHeld = true
    root.zoxideOpen = true
    root.queryZoxide()
    Qt.callLater(() => root.zoxideCardRef.focusInput())
    return true
  }

  function closeZoxideOverlay() {
    if (!root.zoxideOpen) {
      return false
    }
    root.zoxideOpen = false
    root.focusKeyCatcher()
    root.disarmExitClose()
    return true
  }

  function setZoxideDraft(text) {
    if (!root.zoxideOpen) {
      return
    }
    root.zoxideDraft = text
    root.zoxideAcceptPending = false
    root.queryZoxide()
  }

  function queryZoxide() {
    if (root.zoxideProcRef.running) {
      return
    }
    const words = root.zoxideDraft.split(/\s+/).filter(word => word.length > 0)
    root.zoxideProcRef.job = root.zoxideDraft
    root.zoxideProcRef.command = [
      "zoxide", "query", "--list", "--exclude", root.currentPath, "--"
    ].concat(words)
    root.zoxideProcRef.exitCode = -1
    root.zoxideProcRef.running = true
  }

  function finishZoxideQuery(code, text) {
    if (!root.zoxideOpen) {
      return
    }
    if (root.zoxideProcRef.job !== root.zoxideDraft) {
      root.queryZoxide()
      return
    }
    root.zoxideResults = (
      code === 0
        ? text.split("\n")
          .filter(path => path.length > 0)
          .slice(0, root.zoxideLimit)
        : []
    )
    root.zoxideSelection = 0
    root.zoxideStatus = code === 0 ? "No matches" : "zoxide could not run"
    if (root.zoxideAcceptPending) {
      root.zoxideAcceptPending = false
      root.pickZoxide(0)
    }
  }

  function moveZoxideSelection(delta) {
    const next = Math.max(0, Math.min(root.zoxideResults.length - 1, root.zoxideSelection + delta))
    if (!root.zoxideOpen || next === root.zoxideSelection) {
      return false
    }
    root.zoxideSelection = next
    return true
  }

  function pickZoxide(index) {
    const path = root.zoxideResults[index]
    if (!root.zoxideOpen || !path) {
      return false
    }
    root.closeZoxideOverlay()
    Quickshell.execDetached(["zoxide", "add", "--", path])
    root.navigateTo(path, "")
    return true
  }

  function acceptZoxide() {
    if (root.zoxideOpen && root.zoxideProcRef.running) {
      root.zoxideAcceptPending = true
      return true
    }
    return root.pickZoxide(root.zoxideSelection)
  }

  function handleZoxideKey(key) {
    if (key === Qt.Key_Escape) {
      root.closeZoxideOverlay()
    } else if (key === Qt.Key_Return || key === Qt.Key_Enter) {
      root.acceptZoxide()
    } else if (key === Qt.Key_Down) {
      root.moveZoxideSelection(1)
    } else if (key === Qt.Key_Up) {
      root.moveZoxideSelection(-1)
    } else if (key >= Qt.Key_F1 && key <= Qt.Key_F12) {
      root.pickZoxide(key - Qt.Key_F1)
    } else {
      return false
    }
    return true
  }

  function showBookmarkMissing(path) {
    root.invalidatePreview()
    root.previewKind = "bookmark-missing"
    root.previewTarget = path
  }

  function jumpToBookmark(number) {
    const path = Bookmarks.pathAt(number)
    if (path.length === 0 || root.jumpProcRef.running) {
      return false
    }
    root.jumpProcRef.job = path
    root.jumpProcRef.command = ["sh", "-c", "test -d \"$1\"", "sh", path]
    root.jumpProcRef.running = true
    return true
  }
}
