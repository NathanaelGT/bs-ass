import QtQuick
import Quickshell
import Quickshell.Io
import QtQml.WorkerScript
import "../../theme"
import "../../components"
import "../../services"
import "../../drivers"

ExplorerTest {
  id: root

  onOpened: {
    root.reset()
    if (!root.takeReveal()) {
      root.openAt(root.startDir)
    }
    root.activeScroll = root.currentColumnRef.scrollDriver
    Bookmarks.refreshExistence()
  }

  onOpenChanged: {
    if (!root.open) {
      root.snapScrollAll()
      root.activeScroll = null
      root.abandonSorts()
      root.clearDrag()
      root.invalidatePreview()
      root.stopImageConvert()
      root.releaseCaches()
    }
  }

  onSelectedChanged: {
    if (root.selected !== root.lastSelected) {
      root.selectionDirection = root.selected >= root.lastSelected ? 1 : -1
      root.lastSelected = root.selected
    }
    const now = Date.now()
    root.fastScroll = now - root.lastMoveAt < root.fastScrollGapMs
    root.lastMoveAt = now
    const entry = root.selectedEntry()
    if (!entry || !root.previewMatches(entry)) {
      root.schedulePreview()
    }
    root.preloadSettleTimerRef.restart()
    if (root.fastScroll && !root.preloadTimerRef.running) {
      root.preloadTimerRef.start()
    }
  }

  Connections {
    target: root.currentColumnRef

    function onFirstVisibleChanged() {
      root.requestVisibleCounts()
    }

    function onVisibleCountChanged() {
      root.requestVisibleCounts()
    }
  }

  onKeyPressed: event => {
    if (event.isAutoRepeat && root.runsOnce(event.key)) {
      event.accepted = true
      return
    }
    const ctrl = (event.modifiers & Qt.ControlModifier) !== 0
    const shift = (event.modifiers & Qt.ShiftModifier) !== 0
    if (root.handleKey(event.text, ctrl, event.key, shift)) {
      event.accepted = true
    }
  }
}
