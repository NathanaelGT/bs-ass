import QtQuick
import "../../theme"
import "../../components"

Item {
  id: root

  property var row: null
  property var btPanel: null

  readonly property bool hovered: toggleActionBtn.hovered ||
    trashActionBtn.hovered || trustHover.containsMouse

  visible: row ? row.actionsOpen : false
  width: parent.width
  anchors.top: parent.top
  anchors.topMargin: Math.round(44 * Theme.scale)
  height: visible ? Math.round(34 * Theme.scale) : 0
  clip: true

  Item {
    x: Math.round(12 * Theme.scale)
    width: parent.width - Math.round(12 * Theme.scale) - Math.round(6 * Theme.scale)
    height: Math.round(20 * Theme.scale)
    y: Math.round(4 * Theme.scale)

    Text {
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      text: row && row.device ? row.device.address : ""
      color: row ? row.mutedText : Theme.subtext
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSizeSmall
    }

    IconButton {
      id: toggleActionBtn

      visible: row ? !row.busy : false
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      size: Math.round(20 * Theme.scale)
      glyphSize: Math.round(13 * Theme.scale)
      name: row && row.isConnected ? "plug" : "plug-connected"
      iconColor: toggleActionBtn.hovered ?
        (row ? row.hoverText : Theme.text) : Theme.overlay
      hoverColor: row ? row.hoverSurface : Theme.surfaceHigher
      onClicked: btPanel.toggleConnected(row.device)
    }

    Spinner {
      anchors.right: parent.right
      anchors.rightMargin: Math.round(2 * Theme.scale)
      anchors.verticalCenter: parent.verticalCenter
      visible: row ? row.busy : false
      running: visible
      color: Theme.primary
    }

    IconButton {
      id: trashActionBtn

      anchors.right: toggleActionBtn.left
      anchors.rightMargin: Math.round(4 * Theme.scale)
      anchors.verticalCenter: parent.verticalCenter
      size: Math.round(20 * Theme.scale)
      glyphSize: Math.round(13 * Theme.scale)
      name: "trash"
      iconColor: trashActionBtn.hovered ?
        (row ? row.hoverText : Theme.text) : Theme.overlay
      hoverColor: row ? row.hoverSurface : Theme.surfaceHigher
      onClicked: btPanel.requestRemove(row.device)
    }

    Rectangle {
      id: trustBtn

      anchors.right: trashActionBtn.left
      anchors.rightMargin: Math.round(4 * Theme.scale)
      anchors.verticalCenter: parent.verticalCenter
      width: trustLabel.implicitWidth + Math.round(16 * Theme.scale)
      height: Math.round(20 * Theme.scale)
      radius: height / 2
      color: trustHover.containsMouse ?
        (row ? row.hoverSurface : Theme.surfaceHigher) : "transparent"
      antialiasing: true

      Text {
        id: trustLabel

        anchors.centerIn: parent
        text: "TRUSTED"
        color: row && row.device && row.device.trusted ? Theme.primary : Theme.overlay
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        font.bold: row && row.device ? row.device.trusted : false

        Behavior on color {
          ColorAnimation {
            duration: 220
            easing.type: Easing.OutCubic
          }
        }
      }

      MouseArea {
        id: trustHover

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: btPanel.toggleTrusted(row.device)
      }
    }
  }
}
