import QtQuick
import "../theme"
import "../services"

Rectangle {
  id: root

  signal clicked
  signal rightClicked
  signal middleClicked
  signal wheeled(int delta)

  property bool capsule: true
  property bool active: false
  property string panelKey: ""
  property color fill: capsule ? Theme.capsuleFill : "transparent"
  property color hoverFill: capsule ? Theme.capsuleHover : Theme.surface
  property string drainScreen: ""
  readonly property var drain: Panels.pillDrain(drainScreen, panelKey)
  property bool activeDrain: drainScreen !== ""
  property color activeFill: activeDrain ? Theme.panelWell : hoverFill
  property real activeShown: active ? 1 : 0
  property real activeMix: activeDrain ? drain.level : activeShown
  property real drainAlpha: activeDrain ? drain.alpha : 1
  property real drainSquare: activeDrain ? drain.square : 0
  property color restColor: hovered ? hoverFill : fill
  property color borderColor: "transparent"
  property int borderWidth: 0

  readonly property bool hovered: hoverHandler.hovered || mouse.containsMouse

  implicitHeight: capsule ? Theme.capsuleThickness
    : Theme.barThickness - Math.round(6 * Theme.scale)
  implicitWidth: implicitHeight
  height: implicitHeight
  width: implicitWidth
  radius: Theme.capsuleRadius
  bottomLeftRadius: activeDrain ? radius * (1 - drainSquare) : radius
  bottomRightRadius: bottomLeftRadius
  color: activeDrain ? restColor : Qt.tint(restColor, Qt.rgba(
    activeFill.r, activeFill.g, activeFill.b, activeFill.a * activeMix))
  border.color: borderColor
  border.width: borderWidth
  antialiasing: true

  function takeNotches(delta) {
    return notch.take(delta)
  }

  function requestPrewarm() {
    if (root.panelKey.length > 0) {
      Panels.prewarm(root.panelKey)
    }
  }

  NotchAccumulator {
    id: notch
  }

  Behavior on restColor {
    ColorAnimation {
      duration: 120
    }
  }

  Behavior on activeShown {
    NumberAnimation {
      duration: 120
    }
  }

  DrainFill {
    visible: root.activeDrain && root.activeMix > 0
    width: root.width
    level: root.activeMix
    alpha: root.drainAlpha
    square: root.drainSquare
    capsuleHeight: root.height
    capsuleRadius: root.radius
    fillColor: root.activeFill
    tintColor: root.restColor
  }

  HoverHandler {
    id: hoverHandler

    onHoveredChanged: if (hovered) {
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
