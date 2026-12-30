import QtQuick
import "../../services"

Item {
  id: root

  required property var panel
  required property var geom

  readonly property Timer closeDelay: closeDelayTimer
  readonly property Timer cardResizeGrace: cardResizeGraceTimer

  function tryStartMorphIn() {
    if (!panel.morphingIn || !panel.geometrySettled || !Panels.morphFrom) {
      return
    }
    Panels.morphTo = geom.cardRect
    Panels.morphT = 0
    panel.morphOwning = true
    panel.morphingIn = false
    panel.morphHandoffFrames = 2
    morphAnim.restart()
  }

  function stopMorph() {
    morphAnim.stop()
    panel.morphingOut = false
    panel.morphOwning = false
    panel.morphOutCard = false
  }

  function beginMorphOut() {
    panel.morphedAway = true
    panel.morphOutCard = panel.morphFreeze !== null
    Panels.morphFrom = panel.morphFreeze || geom.cardRect
    panel.morphFreeze = null
    panel.morphingOut = true
    panel.openedFired = false
    panel.open = false
    panel.ownerFocused = false
    panel.closePending = false
    panel.slideUnlocked = true
    if (panel.attached) {
      Panels.setClosing(panel.screenId, true)
    }
    stemSlideDelayTimer.stop()
    if (panel.stemEnabled) {
      stemOutAnim.restart()
    }
    Panels.closeCleared(panel.panelName, panel.screenId)
  }

  function finishClose() {
    if (!panel.closePending || !panel.attached) {
      return
    }
    panel.closePending = false
    Panels.closeCleared(panel.panelName, panel.screenId)
    if (panel.stemEnabled) {
      stemOutAnim.restart()
    }
  }

  function beginOpen() {
    panel.morphedAway = false
    closeDelayTimer.stop()
    root.stopMorph()
    panel.morphingIn = (
      panel.panelName !== "" && Panels.morphState.to === panel.panelName
      && Panels.morphState.screen === panel.screenId
    )
    panel.ownerFocused = Hypr.focusedScreenName === panel.screenId
    panel.slideUnlocked = false
    panel.open = true
    if (Panels.isClosing(panel.screenId) && !panel.morphingIn) {
      Panels.setClosing(panel.screenId, false)
    }
    stemOutAnim.stop()
    stemInAnim.restart()
    panel.geometrySettled = false
    geometrySettleTimer.restart()
    geometryHoldTimer.restart()
    if (panel.stemEnabled) {
      stemSlideDelayTimer.restart()
    }
    if (panel.shown) {
      panel.maybeOpened()
    }
    if (panel.cardWidth === panel.settledSize.width
      && panel.cardHeight === panel.settledSize.height) {
      geometrySettleTimer.stop()
      geometryHoldTimer.stop()
      panel.geometrySettled = true
    }
    root.tryStartMorphIn()
  }

  function tryUnlockSlide() {
    if (!panel.geometrySettled) {
      return
    }
    if (panel.stemEnabled && stemSlideDelayTimer.running) {
      return
    }
    if (panel.attached && !panel.topDocked && !Panels.barReadyFor(panel.screenId)) {
      return
    }
    panel.slideUnlocked = true
  }

  function syncGrow() {
    growAnim.stop()
    if (geom.growAnimates) {
      const opening = geom.growTarget === 1 && panel.growT === 0
      const lead = opening ? geom.growLeadMs / geom.growDuration : 0
      if (opening) {
        panel.growT = lead
      }
      growAnim.to = geom.growTarget
      growAnim.duration = Math.round(geom.growDuration * (1 - lead))
      growAnim.restart()
    } else {
      panel.growT = geom.growTarget
    }
  }

  function publishBarJoin() {
    if (panel.panelName !== "") {
      Panels.setBarJoin(
        panel.panelName, panel.screenId, geom.barGapLeft, geom.barGapRight
      )
    }
  }

  function screenIdChanged() {
    const previous = panel.trackedScreenId
    panel.trackedScreenId = panel.screenId
    panel.surfaceUnmapped = true
    if (panel.panelName === "" || previous === "" || previous === panel.screenId) {
      return
    }
    Panels.closeCleared(panel.panelName, previous)
    if (panel.attached) {
      Panels.setClosing(previous, false)
    }
  }

  function requestedChanged() {
    if (panel.requested) {
      root.beginOpen()
    } else if (panel.panelName !== "" && Panels.morphState.from === panel.panelName
      && Panels.morphState.screen === panel.screenId) {
      root.beginMorphOut()
    } else {
      panel.openedFired = false
      panel.open = false
      panel.ownerFocused = false
      if (panel.attached && panel.panelName !== "") {
        Panels.setClosing(panel.screenId, true)
      }
      closeDelayTimer.restart()
      if (!panel.slideUnlocked) {
        panel.slideUnlocked = true
        stemSlideDelayTimer.stop()
        if (panel.stemEnabled) {
          stemOutAnim.restart()
          panel.closePending = false
          Panels.closeCleared(panel.panelName, panel.screenId)
        }
      }
    }
  }

  function openChanged() {
    panel.dragClosePending = false
    panel.closePending = !panel.open
    if (panel.panelName !== "") {
      if (panel.open) {
        TestDriver.register(panel.panelName, panel.screenId, panel)
      } else {
        TestDriver.unregister(panel.panelName, panel.screenId)
      }
    }
    if (panel.open) {
      panel.windowAtOpen = Hypr.activeWindowAddress
      panel.workspaceAtOpen = Hypr.focusedWorkspaceName
    }
    if (!panel.open) {
      panel.exitCloseArmed = false
      panel.cardHovered = false
      exitTimer.stop()
    }
  }

  function dragActiveChanged() {
    if (!panel.dragActive && panel.dragClosePending) {
      panel.dragClosePending = false
      if (panel.open && panel.dismissOnBackdrop
        && Hypr.focusedWorkspaceName !== panel.workspaceAtOpen) {
        Panels.close()
      }
    }
  }

  function growTChanged() {
    if (geom.growMode && panel.growT <= 0) {
      root.finishClose()
    }
  }

  function exitCloseHoldChanged() {
    if (panel.exitCloseHold) {
      panel.exitCloseArmed = true
    }
  }

  function keepOpenChanged() {
    if (panel.keepOpen) {
      exitTimer.stop()
    } else if (panel.exitCloseArmed && panel.exitCloseActive) {
      exitTimer.restart()
    }
  }

  function disarmExitClose() {
    exitTimer.stop()
    panel.exitCloseArmed = false
  }

  function shownChanged() {
    if (panel.shown) {
      panel.maybeOpened()
    } else if (panel.scrollDriver) {
      panel.scrollDriver.snap()
      panel.scrollDriver.dragActive = false
      panel.scrollDriver.hintOpacity = 0
      panel.scrollDriver.lastFraction = 0
    }
  }

  function cardHeightChanged() {
    cardResizeGraceTimer.restart()
    if (panel.open && !panel.geometrySettled) {
      geometrySettleTimer.restart()
    }
  }

  function cardWidthChanged() {
    if (panel.open && !panel.geometrySettled) {
      geometrySettleTimer.restart()
    }
  }

  function cardRectChanged() {
    if (panel.morphOwning) {
      Panels.morphTo = geom.cardRect
    }
  }

  function geometrySettledChanged() {
    if (panel.geometrySettled) {
      panel.settledSize = Qt.size(panel.cardWidth, panel.cardHeight)
    }
    root.tryUnlockSlide()
    root.tryStartMorphIn()
  }

  function pillDrainChanged() {
    if (panel.pillDrainState) {
      Panels.setPillDrain(panel.screenId, panel.panelName, panel.pillDrainState)
    }
  }

  NumberAnimation {
    id: growAnim

    target: panel
    property: "growT"
    easing.type: Easing.Linear
  }

  NumberAnimation {
    id: stemInAnim

    target: panel
    property: "stemProgress"
    to: 1
    duration: 100 * Panels.animSlowdown
    easing.type: Easing.OutCubic
  }

  NumberAnimation {
    id: stemOutAnim

    target: panel
    property: "stemProgress"
    to: 0
    duration: 100 * Panels.animSlowdown
    easing.type: Easing.OutCubic
  }

  NumberAnimation {
    id: morphAnim

    target: Panels
    property: "morphT"
    from: 0
    to: 1
    duration: geom.morphDuration
    onFinished: {
      panel.morphOwning = false
      if (panel.attached && Panels.isClosing(panel.screenId)) {
        Panels.setClosing(panel.screenId, false)
      }
    }
  }

  Timer {
    id: cardResizeGraceTimer

    interval: 120
  }

  Timer {
    id: exitTimer

    interval: 180
    running: false
    onTriggered: if (panel.exitCloseActive && !panel.keepOpen && !panel.dragActive) {
      Panels.close()
    }
  }

  Timer {
    id: closeDelayTimer

    interval: panel.stemEnabled
      ? geom.growDuration + Math.round(20 * Panels.animSlowdown)
      : Math.round(173 * Panels.animSlowdown)
    running: false
    onTriggered: if (Panels.isClosing(panel.screenId)) {
      Panels.setClosing(panel.screenId, false)
    }
  }

  Timer {
    id: stemSlideDelayTimer

    interval: geom.growMode ? 0 : 70
    running: false
    onTriggered: root.tryUnlockSlide()
  }

  Timer {
    id: geometrySettleTimer

    interval: 16
    running: false
    onTriggered: {
      panel.geometrySettled = true
      root.tryUnlockSlide()
    }
  }

  Timer {
    id: geometryHoldTimer

    interval: 500
    running: false
    onTriggered: {
      panel.geometrySettled = true
      root.tryUnlockSlide()
    }
  }
}
