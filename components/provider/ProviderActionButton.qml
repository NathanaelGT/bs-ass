import QtQuick
import "../../theme"
import ".."

Rectangle {
  id: root

  property string label: ""
  property string glyph: "copy"
  property bool highlight: false

  signal clicked

  width: contentRow.implicitWidth + Theme.chipPadX * 2
  height: Theme.chipHeight
  radius: Theme.chipRadius
  color: buttonMouse.containsMouse ? Theme.surfaceHigher : Theme.surfaceHigh
  antialiasing: true

  Row {
    id: contentRow

    anchors.centerIn: parent
    spacing: Math.round(4 * Theme.scale)

    Icon {
      anchors.verticalCenter: parent.verticalCenter
      name: root.highlight ? "check" : root.glyph
      color: root.highlight ? Theme.green : Theme.text
      font.pixelSize: Math.round(11 * Theme.scale)
    }

    Text {
      anchors.verticalCenter: parent.verticalCenter
      text: root.label
      color: root.highlight ? Theme.green : Theme.text
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSizeSmall
    }
  }

  MouseArea {
    id: buttonMouse

    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }
}
