import QtQuick
import "../../theme"

Item {
  id: root

  required property var panel
  required property var pos
  required property var input

  readonly property bool animating: (
    stepAnimObj.running || glideAnimObj.running || jumpAnimObj.running
    || jumpFracAnimObj.running || reboundAnimObj.running
  )
  readonly property NumberAnimation stepAnim: stepAnimObj
  readonly property NumberAnimation glideAnim: glideAnimObj
  readonly property NumberAnimation jumpAnim: jumpAnimObj
  readonly property NumberAnimation jumpFracAnim: jumpFracAnimObj
  readonly property NumberAnimation reboundAnim: reboundAnimObj
  readonly property Timer endSeek: endSeekObj
  readonly property Timer glideArm: glideArmObj
  readonly property Timer fadeTimer: fadeTimerObj

  NumberAnimation {
    id: stepAnimObj

    target: panel.rowsKnown ? panel : panel.target
    property: panel.rowsKnown ? "rowPosition" : "contentY"
    duration: 220
    easing.type: Easing.OutCubic
    onStopped: pos.chainStopped()
  }

  NumberAnimation {
    id: glideAnimObj

    target: panel.rowsKnown ? panel : panel.target
    property: panel.rowsKnown ? "rowPosition" : "contentY"
    duration: Theme.scrollGlideDurationMs
    easing.type: Easing.OutCubic
    onStopped: pos.chainStopped()
  }

  NumberAnimation {
    id: jumpAnimObj

    target: panel.rowsKnown ? panel : panel.target
    property: panel.rowsKnown ? "rowPosition" : "contentY"
    duration: 220
    easing.type: Easing.OutCubic
  }

  NumberAnimation {
    id: jumpFracAnimObj

    target: panel
    property: "jumpFraction"
    duration: 220
    easing.type: Easing.OutCubic
    onStopped: if (panel.jumpArmed) {
      panel.jumpArmed = false
      input.applyFraction(panel.jumpFraction)
    }
  }

  Timer {
    id: endSeekObj

    interval: 50
    onTriggered: {
      const t = panel.target
      if (!t || panel.lastFraction < 1 || t.positionViewAtIndex === undefined
        || t.count <= 0) {
        return
      }
      const last = t.itemAtIndex(t.count - 1)
      if (last) {
        t.contentY = Math.max(
          0, Math.min(panel.maxScroll, last.y + last.height - t.height)
        )
      }
    }
  }

  NumberAnimation {
    id: reboundAnimObj

    target: panel.rowsKnown ? panel : panel.target
    property: panel.rowsKnown ? "rowPosition" : "contentY"
    duration: Theme.scrollOvershootMs
    easing.type: Easing.OutCubic
    onStopped: pos.healBounds()
  }

  Timer {
    id: glideArmObj

    interval: Theme.scrollGlideIdleMs
    running: false
    onTriggered: input.startGlide()
  }

  Timer {
    id: fadeTimerObj

    interval: panel.hideDelay
    running: false
    onTriggered: panel.hintOpacity = 0
  }
}
