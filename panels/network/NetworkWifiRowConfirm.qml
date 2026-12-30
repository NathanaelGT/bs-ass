import QtQuick
import "../../theme"
import "../../components"

Item {
  id: root

  property var row: null
  property var wifiPanel: null

  readonly property bool hovered: forgetCancelBtn.hovered || forgetCheckBtn.hovered

  visible: row ? row.confirmOpen : false
  width: parent.width
  anchors.top: parent.top
  anchors.topMargin: Math.round(44 * Theme.scale)
  height: visible ? Math.round(34 * Theme.scale) : 0
  clip: true
  Row {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.topMargin: Math.round(4 * Theme.scale)
    anchors.leftMargin: Math.round(12 * Theme.scale)
    anchors.rightMargin: Math.round(6 * Theme.scale)
    height: Math.round(20 * Theme.scale)
    spacing: Math.round(4 * Theme.scale)
    Text {
      width: parent.width - Math.round(48 * Theme.scale)
      anchors.verticalCenter: parent.verticalCenter
      text: "Forget " + (row ? row.itemKey : "") + "?"
      color: Theme.text
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSize
      elide: Text.ElideRight
    }
    IconButton {
      id: forgetCancelBtn
      size: Math.round(20 * Theme.scale)
      glyphSize: Math.round(13 * Theme.scale)
      anchors.verticalCenter: parent.verticalCenter
      name: "x"
      iconColor: forgetCancelBtn.hovered ? Theme.text : Theme.overlay
      hoverColor: Theme.surfaceHigher
      onClicked: if (Date.now() - wifiPanel.confirmArmedAt >= 250) {
        wifiPanel.confirmForget = ""
      }
    }
    IconButton {
      id: forgetCheckBtn
      size: Math.round(20 * Theme.scale)
      glyphSize: Math.round(13 * Theme.scale)
      anchors.verticalCenter: parent.verticalCenter
      name: "check"
      iconColor: Theme.red
      hoverColor: Theme.surfaceHigher
      onClicked: if (Date.now() - wifiPanel.confirmArmedAt >= 250) {
        const network = wifiPanel.findNetwork(wifiPanel.confirmForget)
        if (network) {
          network.forget()
          wifiPanel.dropPsk(network.name)
        }
        wifiPanel.confirmForget = ""
      }
    }
  }
}
