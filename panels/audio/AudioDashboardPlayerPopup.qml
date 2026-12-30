import QtQuick
import QtQuick.Controls
import "../../theme"
import "../../components"
import "../../services"

Popup {
  id: root

  property var players: []
  property var target: null
  property var scaleFn: null

  signal playerPicked(var player)

  popupType: Popup.Item
  modal: false
  padding: root.scaleFn(3)
  width: root.scaleFn(176)
  height: playerColumn.implicitHeight + root.scaleFn(6)
  closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

  background: Rectangle {
    color: Theme.surfaceHigh
    radius: Theme.rowRadius
    border.width: 1
    border.color: Theme.surfaceHigher
    antialiasing: true
  }

  contentItem: Column {
    id: playerColumn

    spacing: root.scaleFn(1)

    Repeater {
      model: root.players

      delegate: Item {
        id: playerOption

        required property var modelData

        readonly property bool current: root.target === modelData

        width: playerColumn.width
        height: root.scaleFn(22)

        Rectangle {
          anchors.fill: parent
          radius: root.scaleFn(6)
          color: playerMouse.containsMouse ? Theme.surfaceHigher : "transparent"
          antialiasing: true
        }

        Item {
          id: playerCheck

          anchors.left: parent.left
          anchors.leftMargin: root.scaleFn(6)
          anchors.verticalCenter: parent.verticalCenter
          width: root.scaleFn(16)
          height: width

          Icon {
            anchors.centerIn: parent
            visible: playerOption.current
            name: "check"
            color: Theme.primary
            font.pixelSize: root.scaleFn(9)
          }
        }

        Text {
          anchors.left: playerCheck.right
          anchors.leftMargin: root.scaleFn(4)
          anchors.right: parent.right
          anchors.rightMargin: root.scaleFn(6)
          anchors.verticalCenter: parent.verticalCenter
          text: playerOption.modelData.identity || "Unknown player"
          color: playerOption.current ? Theme.text : Theme.subtext
          font.family: "monospace"
          font.pixelSize: root.scaleFn(10)
          elide: Text.ElideRight
        }

        MouseArea {
          id: playerMouse

          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            root.playerPicked(playerOption.modelData)
          }
        }
      }
    }
  }
}
