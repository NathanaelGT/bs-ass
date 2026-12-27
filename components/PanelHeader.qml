import QtQuick
import "../theme"

Item {
  id: root

  property string title: ""
  default property alias actions: actionsRow.data
  property alias leading: leadingRow.data

  implicitHeight: Math.round(30 * Theme.scale)
  height: implicitHeight
  width: parent ? parent.width : implicitWidth

  Row {
    id: leadingRow

    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    spacing: Math.round(8 * Theme.scale)
  }

  Text {
    anchors.left: leadingRow.right
    anchors.leftMargin: leadingRow.children.length > 0 ? Math.round(8 * Theme.scale) : 0
    anchors.right: actionsRow.left
    anchors.rightMargin: Math.round(8 * Theme.scale)
    anchors.verticalCenter: parent.verticalCenter
    text: root.title
    color: Theme.text
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSizeLarge
    font.bold: true
    elide: Text.ElideRight
  }

  Row {
    id: actionsRow

    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    spacing: Math.round(6 * Theme.scale)
  }
}
