import QtQuick
import QtQuick.Controls
import "../../theme"
import "../../components"

Popup {
  id: root

  property var routeStream: null
  property var rows: []
  property var streamTarget: null
  property var streamRouteTarget: null
  property var targetName: null

  signal routeTo(var node)

  popupType: Popup.Item
  modal: false
  padding: Math.round(3 * Theme.scale)
  width: Math.round(176 * Theme.scale)
  height: routeColumn.implicitHeight + Math.round(6 * Theme.scale)
  closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

  background: Rectangle {
    color: Theme.surfaceHigh
    radius: Theme.rowRadius
    border.width: 1
    border.color: Theme.surfaceHigher
    antialiasing: true
  }

  contentItem: Column {
    id: routeColumn

    spacing: Math.round(1 * Theme.scale)

    Repeater {
      model: root.rows

      delegate: Item {
        id: routeOption

        required property var modelData

        readonly property bool separator: modelData.separator === true
        readonly property var optionNode: modelData.node

        width: routeColumn.width
        height: separator ? Math.round(1 * Theme.scale) : Math.round(22 * Theme.scale)

        Rectangle {
          anchors.fill: parent
          visible: !routeOption.separator
          radius: Math.round(6 * Theme.scale)
          color: optionMouse.containsMouse ? Theme.surfaceHigher : "transparent"
          antialiasing: true
        }

        Rectangle {
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          height: Math.round(1 * Theme.scale)
          visible: routeOption.separator
          color: Theme.surfaceHigher
        }

        Item {
          id: optionCheck

          anchors.left: parent.left
          anchors.leftMargin: Math.round(6 * Theme.scale)
          anchors.verticalCenter: parent.verticalCenter
          width: Math.round(16 * Theme.scale)
          height: width

          Icon {
            anchors.centerIn: parent
            visible: !routeOption.separator && (routeOption.optionNode
              ? root.streamTarget(root.routeStream) === routeOption.optionNode
              : root.streamRouteTarget(root.routeStream) === "")
            name: "check"
            color: Theme.primary
            font.pixelSize: Math.round(9 * Theme.scale)
          }
        }

        Text {
          anchors.left: optionCheck.right
          anchors.leftMargin: Math.round(4 * Theme.scale)
          anchors.right: parent.right
          anchors.rightMargin: Math.round(8 * Theme.scale)
          anchors.verticalCenter: parent.verticalCenter
          visible: !routeOption.separator
          text: root.targetName(routeOption.optionNode)
          color: Theme.text
          font.family: Theme.fontFamily
          font.pixelSize: Math.round(9 * Theme.scale)
          elide: Text.ElideRight
        }

        MouseArea {
          id: optionMouse

          anchors.fill: parent
          enabled: !routeOption.separator
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.routeTo(routeOption.optionNode)
        }
      }
    }
  }
}
