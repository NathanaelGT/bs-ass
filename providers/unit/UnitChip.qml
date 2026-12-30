import QtQuick
import "../../theme"

Rectangle {
  id: root

  property string symbol: ""
  property string unitLabel: ""

  signal clicked

  readonly property bool hovered: chipMouse.containsMouse

  width: content.implicitWidth + Theme.chipPadX * 2
  height: Theme.chipHeight
  radius: Theme.chipRadius
  color: root.hovered ? Theme.surfaceHigher : Theme.surfaceHigh
  antialiasing: true

  Row {
    id: content

    anchors.centerIn: parent
    spacing: Math.round(4 * Theme.scale)

    Text {
      anchors.verticalCenter: parent.verticalCenter
      text: root.symbol
      color: Theme.text
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSizeSmall
      font.weight: Font.Medium
    }

    Text {
      anchors.verticalCenter: parent.verticalCenter
      visible: text.length > 0
      text: root.unitLabel
      color: Theme.subtext
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSizeSmall
    }
  }

  MouseArea {
    id: chipMouse

    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
