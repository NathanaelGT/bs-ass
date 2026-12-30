import QtQuick
import QtQuick.Shapes
import "../../theme"
import "../../components"

Item {
  id: root

  property var launcher: null
  property int swapSize: 0
  property int edgePad: 0
  property int selectorHeight: 0
  property int panePad: 0
  property bool canSwap: false
  property var fromState: null
  property var toState: null
  property string fromLabel: ""
  property string toLabel: ""
  property var shortcutHandler: function (key, modifiers) {
    return false
  }
  property var copyShortcutHandler: function (key, modifiers, hasSelection) {
    return false
  }
  property var pathBuilder: function (size) {
    return ""
  }

  readonly property real selectorWidth: Math.max(1, (width - root.swapSize - Theme.gap * 2) / 2)

  signal swapRequested()

  function fromChip() {
    return fromSelector
  }

  function toChip() {
    return toSelector
  }

  TranslateLangSelector {
    id: fromSelector

    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    width: root.selectorWidth
    paramKey: "from"
    valueState: root.fromState
    displayLabel: root.fromLabel
    selectorHeight: root.selectorHeight
    panePad: root.panePad
    launcher: root.launcher
    shortcutHandler: root.shortcutHandler
    copyShortcutHandler: root.copyShortcutHandler
  }

  Item {
    id: swapButton

    anchors.verticalCenter: parent.verticalCenter
    x: root.launcher
      ? root.launcher.width / 2 + root.launcher.horizontalOffset
        - root.launcher.cardX - root.launcher.contentOuterPad
        - root.launcher.contentInset - root.edgePad - root.swapSize / 2
      : (root.width - root.swapSize) / 2
    width: root.swapSize
    height: root.swapSize
    opacity: root.canSwap ? 1 : 0.45

    Shape {
      anchors.fill: parent
      preferredRendererType: Shape.CurveRenderer

      ShapePath {
        fillColor: root.canSwap && swapMouse.containsMouse
          ? Theme.surfaceHigh
          : Theme.surface
        strokeColor: "transparent"

        PathSvg {
          path: root.pathBuilder(root.swapSize)
        }
      }
    }

    Icon {
      anchors.centerIn: parent
      name: "arrows-exchange"
      color: root.canSwap ? Theme.text : Theme.overlay
      font.pixelSize: Theme.iconSize
    }

    MouseArea {
      id: swapMouse

      anchors.fill: parent
      hoverEnabled: true
      enabled: root.canSwap
      cursorShape: root.canSwap ? Qt.PointingHandCursor : Qt.ArrowCursor
      onClicked: root.swapRequested()
    }
  }

  TranslateLangSelector {
    id: toSelector

    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    width: root.selectorWidth
    paramKey: "to"
    valueState: root.toState
    displayLabel: root.toLabel
    selectorHeight: root.selectorHeight
    panePad: root.panePad
    launcher: root.launcher
    shortcutHandler: root.shortcutHandler
    copyShortcutHandler: root.copyShortcutHandler
  }
}
