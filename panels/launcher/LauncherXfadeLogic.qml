import QtQuick

QtObject {
  id: root

  function startXfade(launcher, dir) {
    launcher.xfadeActive = true
    launcher.xfadeDir = dir
    if (dir === "out") {
      launcher.shownEntries = launcher.entries.slice()
      launcher.xfadeHold = true
    } else {
      launcher.morphCard.opacity = 0
    }
    launcher.xfadeAnimItem.to = dir === "in" ? 1 : 0
    launcher.xfadeAnimItem.restart()
    launcher.xfadeTimerItem.restart()
  }

  function finishXfade(launcher) {
    launcher.xfadeTimerItem.stop()
    if (launcher.xfadeDir === "in") {
      launcher.shownEntries = launcher.entries.slice()
    } else {
      launcher.xfadeHold = false
    }
    launcher.xfadeActive = false
    launcher.xfadeDir = ""
    launcher.morphCard.opacity = 1
  }

  function abortXfade(launcher) {
    launcher.xfadeTimerItem.stop()
    launcher.xfadeAnimItem.stop()
    launcher.xfadeActive = false
    launcher.xfadeDir = ""
    launcher.xfadeHold = false
    launcher.morphCard.opacity = 1
  }

  function handleEntriesChanged(launcher) {
    const n = launcher.entries.length
    const p = launcher.prevCount
    if (launcher.xfadeActive) {
      launcher.abortXfade()
    }
    if (n === 0 && p === 2) {
      launcher.startXfade("in")
    } else if (p === 0 && n === 2) {
      launcher.startXfade("out")
    } else {
      launcher.shownEntries = launcher.entries.slice()
    }
    launcher.prevCount = n
  }
}
