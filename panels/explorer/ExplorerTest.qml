import QtQuick
import Quickshell
import Quickshell.Io
import QtQml.WorkerScript
import "../../theme"
import "../../components"
import "../../services"
import "../../drivers"

ExplorerInput {
  id: root

  function testMotion(name) {
    root.clearMotion()
    return root.runMotion(name)
  }

  function testHome() {
    return root.goHome()
  }

  function testBack() {
    return root.goPrevious()
  }

  function testHidden(value) {
    root.setShowHidden(value)
    return root.showHidden
  }

  function testSort(key) {
    return root.setSortKey(key)
  }

  function testLinemode(key) {
    return root.setLinemodeKey(key)
  }

  function testBookmark() {
    return root.toggleBookmark()
  }

  function testBookmarkOverlay(value) {
    return root.setBookmarkOverlay(value)
  }

  function testBookmarkMove(delta) {
    return root.moveBookmarkSelection(delta)
  }

  function testBookmarkReorder(delta) {
    return root.reorderBookmark(delta)
  }

  function testBookmarkDelete() {
    return root.deleteBookmark()
  }

  function testBookmarkJump(number) {
    return root.jumpToBookmark(number)
  }

  function testActionOpen() {
    return root.openActionOverlay(false)
  }

  function testActionOpenCurrent() {
    return root.openActionOverlay(true)
  }

  function testActionMove(delta) {
    return root.moveActionSelection(delta)
  }

  function testActionRun(letter) {
    return root.runAction(letter)
  }

  function testActionClose() {
    return root.closeActionOverlay()
  }

  function testPhoneSend(index) {
    return root.sendToPhone(index)
  }

  function testZoxide(query) {
    if (!root.zoxideOpen && !root.openZoxideOverlay()) {
      return false
    }
    root.zoxideCardRef.inputText = query
    return true
  }

  function testZoxideMove(delta) {
    return root.moveZoxideSelection(delta)
  }

  function testZoxideAccept() {
    return root.acceptZoxide()
  }

  function testZoxidePick(index) {
    return root.pickZoxide(index)
  }

  function testZoxideClose() {
    return root.closeZoxideOverlay()
  }

  function testKey(text) {
    return root.handleKey(text, false, 0, false)
  }

  function testRow(index, column) {
    const target = column ? column : "current"
    let entries = root.currentEntries
    let basePath = root.currentPath
    if (target === "parent") {
      entries = root.parentEntries
      basePath = root.parentOf(root.currentPath)
    } else if (target === "preview") {
      entries = root.previewEntries
      basePath = root.previewPath
    }
    const entry = entries[index]
    if (!entry) {
      return null
    }
    return {
      column: target,
      index: index,
      name: entry.name,
      kind: entry.isDir ? "dir" : "file",
      isLink: entry.isLink,
      linemode: target === "current" ? root.linemodeText(entry, basePath, root.linemode) : "",
      size: entry.size,
      mtime: entry.mtime,
      mode: root.permissionText(entry),
      owner: entry.owner + ":" + entry.group
    }
  }

  function testSearch(query) {
    if (!root.searchOpen) {
      root.beginSearch()
    }
    root.searchInputRef.text = query
    return true
  }

  function testSearchCommit() {
    return root.commitSearch()
  }

  function testSearchCancel() {
    return root.cancelSearch()
  }

  function testSearchStep(direction) {
    if (direction !== "n" && direction !== "N") {
      return false
    }
    return root.stepSearch(direction === "N" ? -1 : 1)
  }
}
