import QtQuick
import Quickshell
import "../../theme"
import "../../components"
import "../../services"

Item {
  id: root

  property var group: null
  property bool expanded: false
  property bool appPinned: false
  property bool sectionVisible: true
  property bool dragging: false
  property string dragKey: ""

  signal toggleExpanded
  signal appPinToggled
  signal dragStarted(string key, real sceneY)
  signal dragMoved(real sceneY)
  signal dragEnded
  signal dragCancelled

  width: parent.width
  height: header.implicitHeight + Math.round(6 * Theme.scale)

  Row {
    id: header

    anchors.left: parent.left
    anchors.right: grip.left
    anchors.rightMargin: Math.round(4 * Theme.scale)
    anchors.verticalCenter: parent.verticalCenter
    spacing: Math.round(6 * Theme.scale)

    Image {
      anchors.verticalCenter: parent.verticalCenter
      width: Math.round(20 * Theme.scale)
      height: width
      sourceSize: Qt.size(width, height)
      source: Quickshell.iconPath(root.group ? root.group.icon : "", "application-x-executable")
    }

    Text {
      anchors.verticalCenter: parent.verticalCenter
      text: root.group ? root.group.name : ""
      color: Theme.text
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSize
      font.bold: true
    }

    Rectangle {
      anchors.verticalCenter: parent.verticalCenter
      width: badge.implicitWidth + Math.round(10 * Theme.scale)
      height: Math.round(16 * Theme.scale)
      radius: height / 2
      color: Theme.surfaceHigh
      antialiasing: true

      Text {
        id: badge

        anchors.centerIn: parent
        text: root.group ? root.group.badge : ""
        color: Theme.subtext
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
      }
    }
  }

  Rectangle {
    id: grip

    anchors.right: pinButton.left
    anchors.rightMargin: Math.round(2 * Theme.scale)
    anchors.verticalCenter: parent.verticalCenter
    width: Math.round(20 * Theme.scale)
    height: width
    radius: width / 2
    color: gripMouse.containsMouse ? Theme.surfaceHigh : "transparent"
    antialiasing: true
    opacity: root.appPinned && root.sectionVisible ? 1 : 0

    Behavior on opacity {
      NumberAnimation {
        duration: 160
        easing.type: Easing.OutCubic
      }
    }

    Icon {
      anchors.centerIn: parent
      name: "grip-vertical"
      color: root.dragging ? Theme.primary : Theme.overlay
      font.pixelSize: Theme.iconSize
    }

    MouseArea {
      id: gripMouse

      anchors.fill: parent
      enabled: root.appPinned && root.sectionVisible
      hoverEnabled: true
      cursorShape: Qt.OpenHandCursor
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      preventStealing: true
      onPressed: mouse => {
        if (mouse.button === Qt.RightButton) {
          root.dragCancelled()
          return
        }
        root.dragStarted(root.dragKey, gripMouse.mapToItem(null, mouse.x, mouse.y).y)
      }
      onPositionChanged: mouse => root.dragMoved(gripMouse.mapToItem(null, mouse.x, mouse.y).y)
      onReleased: mouse => {
        if (mouse.button === Qt.LeftButton) {
          root.dragEnded()
        }
      }
      onCanceled: root.dragCancelled()
    }
  }

  IconButton {
    id: pinButton

    anchors.right: expandButton.left
    anchors.rightMargin: Math.round(2 * Theme.scale)
    anchors.verticalCenter: parent.verticalCenter
    size: Math.round(20 * Theme.scale)
    name: root.appPinned ? "pin-filled" : "pin"
    iconColor: root.appPinned ? Theme.primary : Theme.overlay
    opacity: root.sectionVisible ? 1 : 0
    enabled: root.sectionVisible
    onClicked: root.appPinToggled()

    Behavior on opacity {
      NumberAnimation {
        duration: 160
        easing.type: Easing.OutCubic
      }
    }
  }

  IconButton {
    id: expandButton

    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    size: Math.round(20 * Theme.scale)
    name: root.expanded ? "chevron-up" : "chevron-down"
    iconColor: Theme.overlay
    onClicked: root.toggleExpanded()
  }
}
