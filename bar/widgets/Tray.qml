import QtQuick
import Quickshell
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
      if (all[i].id === Panels.trayItem.id) {
        return i
      }
    }
    return -1
  }
  readonly property var stemLocal: root.sectionActive && root.openIndex >= 0 ? root.sectionRect(root.openIndex) : null
  readonly property var drain: Panels.pillDrain(root.screen ? root.screen.name : "", "tray")
  readonly property bool drainShown: root.stemLocal !== null && root.drain.level > 0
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

  function drainShade(position) {
    const feather = Theme.panelDrainFeather
    const alpha = Math.max(1 - root.drain.alpha, Math.min(1, (root.drain.level - position) / feather))
    return Qt.rgba(Theme.panelWell.r, Theme.panelWell.g, Theme.panelWell.b, alpha)
  }

  function openMenu(item) {
    Panels.openTray(item, root.screen.name)
  }

  Item {
    id: sectionDrain

    x: root.stemLocal ? root.stemLocal.x : 0
    y: 0
    width: root.stemLocal ? root.stemLocal.width : 0
    height: (Theme.barThickness + Theme.capsuleThickness) / 2 + 1
    visible: root.drainShown

    Rectangle {
      id: drainFill

      readonly property real feather: Theme.panelDrainFeather
      readonly property real level: root.drain.level
      readonly property real edgePos: Math.max(0.001, Math.min(0.998, level - feather))
      readonly property real levelPos: Math.max(edgePos + 0.001, Math.min(0.999, level))

      width: parent.width
      height: root.height
      topLeftRadius: root.touchesLeft ? Theme.capsuleRadius : 0
      topRightRadius: root.touchesRight ? Theme.capsuleRadius : 0
      bottomLeftRadius: root.touchesLeft ? Theme.capsuleRadius * (1 - root.drain.square) : 0
      bottomRightRadius: root.touchesRight ? Theme.capsuleRadius * (1 - root.drain.square) : 0
      antialiasing: true
      gradient: Gradient {
        GradientStop {
          position: 0
          color: root.drainShade(0)
        }
        GradientStop {
          position: drainFill.edgePos
          color: root.drainShade(drainFill.edgePos)
        }
        GradientStop {
          position: drainFill.levelPos
          color: root.drainShade(drainFill.levelPos)
        }
        GradientStop {
          position: 1
          color: root.drainShade(1)
        }
      }
    }

    Item {
      id: drainBlobClip

      width: parent.width
      height: parent.height
      clip: true

      Rectangle {
        readonly property real capRadius: Math.min(Theme.capsuleRadius, root.height / 2)
        readonly property real topRadius: Math.max(0, Math.min(capRadius, capRadius - y))

        y: root.drain.level * root.height
        width: parent.width
        height: root.height
        color: Qt.tint(Theme.panelWell, Qt.rgba(root.restColor.r, root.restColor.g, root.restColor.b, root.drain.alpha))
        topLeftRadius: root.touchesLeft ? topRadius : 0
        topRightRadius: root.touchesRight ? topRadius : 0
        bottomLeftRadius: root.touchesLeft ? capRadius * (1 - root.drain.square) : 0
        bottomRightRadius: root.touchesRight ? capRadius * (1 - root.drain.square) : 0
        antialiasing: true
      }
    }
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

          Image {
            id: trayIcon

            anchors.fill: parent
            sourceSize: Qt.size(width, height)
            source: trayItem.modelData.icon
            onStatusChanged: {
              if (status === Image.Error) {
                source = Quickshell.iconPath("application-x-executable", "")
              }
            }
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
                  root.openMenu(trayItem.modelData)
                } else {
                  trayItem.modelData.activate()
                }
              } else if (event.button === Qt.MiddleButton) {
                trayItem.modelData.secondaryActivate()
              } else if (trayItem.modelData.onlyMenu && trayItem.modelData.hasMenu) {
                root.openMenu(trayItem.modelData)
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
