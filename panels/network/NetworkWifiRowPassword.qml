import QtQuick
import "../../theme"
import "../../components"

Item {
  id: root

  property var row: null
  property var wifiPanel: null

  readonly property var editor: field
  readonly property bool hovered: pwHover.containsMouse || eyeBtn.hovered || passCheckBtn.hovered

  visible: row ? row.pwOpen : false
  width: parent.width
  anchors.top: parent.top
  anchors.topMargin: Math.round(44 * Theme.scale)
  height: visible ? Math.round(34 * Theme.scale) : 0
  clip: true
  Keys.onPressed: event => {
    if (event.key === Qt.Key_Escape) {
      wifiPanel.pending = ""
      event.accepted = true
    }
  }
  onVisibleChanged: if (visible) {
    field.text = ""
    field.forceActiveFocus()
  } else if (wifiPanel.pending === "") {
    wifiPanel.focusKeyCatcher()
  }
  Row {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.topMargin: Math.round(4 * Theme.scale)
    anchors.leftMargin: Math.round(12 * Theme.scale)
    anchors.rightMargin: Math.round(6 * Theme.scale)
    height: Math.round(20 * Theme.scale)
    spacing: Math.round(4 * Theme.scale)
    TextInput {
      id: field
      width: parent.width - Math.round(48 * Theme.scale)
      anchors.verticalCenter: parent.verticalCenter
      color: Theme.text
      echoMode: wifiPanel && wifiPanel.showPassword ?
        TextInput.Normal : TextInput.Password
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSize
      clip: true
      onAccepted: wifiPanel.submitPsk()
      MouseArea {
        id: pwHover
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
        cursorShape: Qt.IBeamCursor
      }
      Text {
        anchors.verticalCenter: parent.verticalCenter
        visible: field.text.length === 0
        text: "Password"
        color: Theme.overlay
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
      }
    }
    IconButton {
      id: eyeBtn
      size: Math.round(20 * Theme.scale)
      glyphSize: Math.round(13 * Theme.scale)
      anchors.verticalCenter: parent.verticalCenter
      name: wifiPanel && wifiPanel.showPassword ? "eye-off" : "eye"
      iconColor: eyeBtn.hovered ? Theme.text : Theme.overlay
      hoverColor: Theme.surfaceHigher
      onClicked: wifiPanel.showPassword = !wifiPanel.showPassword
    }
    IconButton {
      id: passCheckBtn
      size: Math.round(20 * Theme.scale)
      glyphSize: Math.round(13 * Theme.scale)
      anchors.verticalCenter: parent.verticalCenter
      name: "check"
      iconColor: Theme.primary
      hoverColor: Theme.surfaceHigher
      onClicked: wifiPanel.submitPsk()
    }
  }
}
