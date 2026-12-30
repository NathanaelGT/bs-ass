import QtQuick
import "../../theme"

Item {
  id: root

  property int panePad: 0
  property int toolbarHeight: 0
  property bool showList: false
  property string footerHint: ""
  property var footerActions: []
  property string copiedTarget: ""

  signal copyAction(string target)

  anchors.left: parent.left
  anchors.right: parent.right
  anchors.bottom: parent.bottom
  anchors.leftMargin: root.panePad
  anchors.rightMargin: root.panePad
  anchors.bottomMargin: Math.round(6 * Theme.scale)
  height: root.toolbarHeight
  visible: root.showList

  Text {
    anchors.left: parent.left
    anchors.right: footerButtons.left
    anchors.rightMargin: Theme.gap
    anchors.verticalCenter: parent.verticalCenter
    text: root.footerHint
    color: Theme.overlay
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSizeSmall
    elide: Text.ElideRight
    maximumLineCount: 1
  }

  Row {
    id: footerButtons

    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    spacing: Math.round(4 * Theme.scale)
    width: implicitWidth
    height: implicitHeight

    Repeater {
      model: root.footerActions

      delegate: ProviderActionButton {
        required property var modelData

        label: String(modelData.label || "")
        glyph: String(modelData.glyph || "copy")
        highlight: root.copiedTarget === String(modelData.key || "")
        onClicked: root.copyAction(String(modelData.key || ""))
      }
    }
  }
}
