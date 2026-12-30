import QtQuick
import "../../theme"

Item {
  id: root

  required property int index
  property int contentPad: 0

  width: parent ? parent.width : 0
  height: Math.round(22 * Theme.scale)

  Rectangle {
    anchors.fill: parent
    anchors.leftMargin: -(Theme.gap + root.contentPad)
    anchors.rightMargin: -(Theme.gap + root.contentPad)
    color: Theme.surfaceHigh
    opacity: root.index % 2 === 1 ? 0.16 : 0
  }
}
