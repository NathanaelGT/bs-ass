import QtQuick
import Quickshell.Services.SystemTray
import "../../theme"
import "../../components"
import "../../services"

Item {
  id: root

  property var screen

  readonly property int iconSize: Math.round(18 * Theme.scale)
  readonly property int itemGap: Math.round(13 * Theme.scale)
  readonly property int hairlineInset: Math.round(6 * Theme.scale)
  readonly property int hairlineWidth: Math.round(1 * Theme.scale)
  readonly property int drainInset: Math.round(1 * Theme.scale)
  readonly property bool sectionActive: root.screen !== undefined
    && root.screen !== null && Panels.trayScreen === root.screen.name
    && (Panels.openOn("tray", root.screen.name)
      || Panels.isClosing(root.screen.name))
  readonly property color restColor: Theme.capsuleFill

  implicitWidth: content.implicitWidth + Theme.capsuleThickness - root.iconSize
  implicitHeight: Theme.capsuleThickness
  height: implicitHeight
  width: root.visible ? implicitWidth : 0
  visible: content.implicitWidth > 0

  function indexOf(item) {
    if (!item) {
      return -1
    }
    const all = root.items
    for (let i = 0; i < all.length; i++) {
      if (all[i] === item) {
        return i
      }
    }
    return -1
  }

  function requestPrewarm() {
    Panels.prewarm("tray")
  }

  function sectionRect(index) {
    if (index < 0 || index >= root.items.length) {
      return null
    }
    const step = root.iconSize + root.itemGap
    const center = content.x + index * step + root.iconSize / 2
    const width = Theme.capsuleThickness
    return {
      x: center - width / 2,
      y: 0,
      width: width,
      height: root.height
    }
  }

  readonly property int openIndex: root.indexOf(Panels.trayItem)
  readonly property int prevIndex: root.indexOf(Panels.trayPrevItem)
  readonly property int shownIndex: Panels.traySwitching
    && Panels.traySwitchT < Panels.traySwitchClose ? root.prevIndex : root.openIndex
  readonly property var stemLocal: root.sectionActive && root.shownIndex >= 0
    ? root.sectionRect(root.shownIndex) : null
  readonly property var drain: Panels.pillDrain(root.screen ? root.screen.name : "", "tray")
  readonly property bool opened: root.stemLocal !== null
    && root.shownIndex === root.items.length - 1
  readonly property bool drainShown: root.stemLocal !== null && root.drain.level > 0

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

  HoverHandler {
    id: trayHover

    onHoveredChanged: if (trayHover.hovered) {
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

  Repeater {
    model: Math.max(0, root.items.length - 1)

    delegate: Rectangle {
      required property int index

      x: content.x + index * (root.iconSize + root.itemGap) + root.iconSize + root.hairlineInset
      anchors.verticalCenter: parent.verticalCenter
      width: root.hairlineWidth
      height: Math.round(14 * Theme.scale)
      radius: width / 2
      color: Theme.surfaceHigher
    }
  }

  DrainFill {
    readonly property real inset: root.drainInset

    x: root.stemLocal ? root.stemLocal.x : 0
    y: root.stemLocal ? inset : 0
    width: root.stemLocal ? root.stemLocal.width : 0
    visible: root.drainShown
    level: root.drain.level
    alpha: root.drain.alpha
    square: root.drain.square
    capsuleHeight: root.height - inset
    capsuleRadius: Math.max(0, Theme.capsuleRadius - inset)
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
        readonly property bool opened: root.sectionActive
          && (trayItem.index === root.shownIndex
            || trayItem.index === root.openIndex)

        width: icon.width + (trayItem.last ? 0 : root.itemGap)
        height: Theme.capsuleThickness

        Item {
          id: icon

          anchors.verticalCenter: parent.verticalCenter
          width: root.iconSize
          height: width

          HoverPill {
            id: iconPill

            hovered: trayArea.containsMouse && !trayItem.opened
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
              if (event.button === Qt.LeftButton) {
                if (trayItem.modelData.hasMenu) {
                  Panels.openTray(trayItem.modelData, root.screen.name)
                } else {
                  trayItem.modelData.activate()
                }
              } else if (event.button === Qt.MiddleButton) {
                trayItem.modelData.secondaryActivate()
              } else {
                TrayActions.activate(trayItem.modelData)
              }
            }
            onWheel: event => trayItem.modelData.scroll(event.angleDelta.y, false)
          }
        }
      }
    }
  }
}
