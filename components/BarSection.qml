import QtQuick
import "../theme"
import "../services"

Item {
  id: root

  signal clicked
  signal rightClicked
  signal middleClicked
  signal wheeled(int delta)

  property string panelKey: ""
  property string drainScreen: ""
  readonly property var drain: Panels.pillDrain(drainScreen, panelKey)
  readonly property bool opened: Panels.openOn(panelKey, drainScreen) || root.drain.level > 0
  readonly property bool hovered: hoverHandler.hovered || mouse.containsMouse
  property color restColor: hovered ? Theme.capsuleHover : Theme.capsuleFill

  implicitHeight: Theme.capsuleThickness
  implicitWidth: implicitHeight
  height: implicitHeight
  width: root.visible ? implicitWidth : 0

  function takeNotches(delta) {
    return notch.take(delta)
  }

  function requestPrewarm() {
    if (root.panelKey.length > 0) {
      Panels.prewarm(root.panelKey)
    }
  }

  Behavior on restColor {
    ColorAnimation {
      duration: 120
    }
  }

  NotchAccumulator {
    id: notch
  }

  DrainFill {
    readonly property real inset: Math.round(1 * Theme.scale)

    visible: root.drain.level > 0
    y: inset
    width: root.width
    level: root.drain.level
    alpha: root.drain.alpha
    square: root.drain.square
    capsuleHeight: root.height - inset
    capsuleRadius: Math.max(0, Theme.capsuleRadius - inset)
    tintColor: root.restColor
  }

  HoverHandler {
    id: hoverHandler

    onHoveredChanged: if (root.hovered) {
      prewarmDwell.restart()
    } else {
      prewarmDwell.stop()
    }
  }

  Timer {
    id: prewarmDwell

    interval: 120
    onTriggered: root.requestPrewarm()
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    onPressed: e => {
      if (e.button === Qt.LeftButton) {
        root.requestPrewarm()
      }
    }
    onClicked: e => e.button === Qt.LeftButton
      ? root.clicked()
      : e.button === Qt.RightButton ? root.rightClicked() : root.middleClicked()
    onWheel: e => {
      const notches = root.takeNotches(e.angleDelta.y)
      for (let i = 0; i < Math.abs(notches); i++) {
        root.wheeled(notches > 0 ? 120 : -120)
      }
    }
  }
}
