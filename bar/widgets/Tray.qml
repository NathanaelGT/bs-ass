import QtQuick
import Quickshell.Services.SystemTray
import "../../theme"
import "../../components"
import "../../services"

BarButton {
  id: root

  property var screen

  panelKey: "tray"

  readonly property int iconSize: Math.round(18 * Theme.scale)
  readonly property int itemGap: Math.round(13 * Theme.scale)
  readonly property int hairlineInset: Math.round(6 * Theme.scale)
  readonly property int hairlineWidth: Math.round(1 * Theme.scale)
  readonly property bool sectionActive: root.screen !== undefined && root.screen !== null && Panels.trayScreen === root.screen.name && (Panels.openOn("tray", root.screen.name) || Panels.isClosing(root.screen.name))
  readonly property int openIndex: {
    if (!Panels.trayItem) {
      return -1
    }
    const all = root.items
    for (let i = 0; i < all.length; i++) {
      if (all[i] === Panels.trayItem) {
        return i
      }
    }
    return -1
  }
  readonly property var stemLocal: root.sectionActive && root.openIndex >= 0 ? root.sectionRect(root.openIndex) : null
  readonly property var trayDrain: Panels.pillDrain(root.screen ? root.screen.name : "", "tray")
  readonly property bool drainShown: root.stemLocal !== null && root.trayDrain.level > 0
  readonly property bool touchesLeft: root.openIndex === 0
  readonly property bool touchesRight: root.openIndex === root.items.length - 1

  readonly property var items: {
    const all = SystemTray.items
    const result = []
    if (!all) {
      return result
    }
    const values = all.values
    for (let i = 0; i < values.length; i++) {
      const item = values[i]
      if (item.status !== Status.Passive) {
        result.push(item)
      }
    }
    return result
  }

  implicitWidth: content.implicitWidth + Math.round(18 * Theme.scale)
  borderWidth: Math.round(1 * Theme.scale)
  borderColor: Theme.capsuleBorder
  fill: Theme.capsuleFill
  hoverFill: Theme.capsuleFill
  visible: content.implicitWidth > 0

  function sectionRect(index) {
    if (index < 0 || index >= root.items.length) {
      return null
    }
    const step = root.iconSize + root.itemGap
    const left = index === 0 ? 0 : content.x + (index - 1) * step + root.iconSize + root.hairlineInset + root.hairlineWidth
    const right = index === root.items.length - 1 ? root.width : content.x + index * step + root.iconSize + root.hairlineInset
    return {
      x: left,
      y: 0,
      width: right - left,
      height: root.height
    }
  }

  DrainFill {
    x: root.stemLocal ? root.stemLocal.x : 0
    width: root.stemLocal ? root.stemLocal.width : 0
    visible: root.drainShown
    level: root.trayDrain.level
    alpha: root.trayDrain.alpha
    square: root.trayDrain.square
    capsuleHeight: root.height
    capsuleRadius: Theme.capsuleRadius
    roundLeft: root.touchesLeft
    roundRight: root.touchesRight
    tintColor: root.restColor
  }

  Row {
    id: content

    anchors.centerIn: parent
    spacing: 0

    Repeater {
      model: root.items

      delegate: Item {
        id: trayItem

        required property int index
        required property var modelData

        readonly property bool last: index === root.items.length - 1

        width: icon.width + (trayItem.last ? 0 : root.itemGap)
        height: Theme.capsuleThickness

        Item {
          id: icon

          anchors.verticalCenter: parent.verticalCenter
          width: root.iconSize
          height: width

          HoverPill {
            id: iconPill

            hovered: trayArea.containsMouse
          }

          IconImage {
            id: trayIcon

            anchors.fill: parent
            sourceSize: Qt.size(width, height)
            iconSource: trayItem.modelData.icon
          }

          MouseArea {
            id: trayArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onPressed: root.requestPrewarm()
            onClicked: event => {
              if (event.button === Qt.RightButton) {
                if (trayItem.modelData.hasMenu) {
                  Panels.openTray(trayItem.modelData, root.screen.name)
                } else {
                  trayItem.modelData.activate()
                }
              } else if (event.button === Qt.MiddleButton) {
                trayItem.modelData.secondaryActivate()
              } else if (trayItem.modelData.onlyMenu && trayItem.modelData.hasMenu) {
                Panels.openTray(trayItem.modelData, root.screen.name)
              } else {
                trayItem.modelData.activate()
              }
            }
            onWheel: event => trayItem.modelData.scroll(event.angleDelta.y, false)
          }
        }

        Rectangle {
          visible: !trayItem.last
          x: icon.width + root.hairlineInset
          anchors.verticalCenter: parent.verticalCenter
          width: root.hairlineWidth
          height: Math.round(14 * Theme.scale)
          radius: width / 2
          color: Theme.surfaceHigher
        }
      }
    }
  }
}
