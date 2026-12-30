import QtQuick
import "../../theme"

Row {
  id: metaRow

  property string label: ""
  property string value: ""

  width: parent ? parent.width : 0
  height: Math.max(labelText.implicitHeight, valueText.implicitHeight)
  spacing: Theme.gap

  Text {
    id: labelText

    width: Math.round(84 * Theme.scale)
    text: metaRow.label
    color: Theme.overlay
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize
  }

  Text {
    id: valueText

    width: metaRow.width - Math.round(84 * Theme.scale) - metaRow.spacing
    text: metaRow.value
    color: Theme.text
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize
    wrapMode: Text.Wrap
  }
}
