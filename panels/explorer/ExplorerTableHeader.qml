import QtQuick
import "../../theme"
import "../../components"
import "../../services"

Item {
  id: root

  property var host: null
  readonly property alias input: tableFilterInput
  readonly property alias box: tableFilterBox

  IconButton {
    id: tableBack

    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    name: "chevron-left"
    size: Math.round(26 * Theme.scale)
    onClicked: host.closeTable()
  }

  Text {
    anchors.left: tableBack.right
    anchors.leftMargin: Math.round(6 * Theme.scale)
    anchors.right: tableFilterBox.left
    anchors.rightMargin: Math.round(8 * Theme.scale)
    anchors.verticalCenter: parent.verticalCenter
    text: host.tableOpen ? host.tableOpen.name : ""
    color: Theme.text
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize
    elide: Text.ElideRight
  }

  Rectangle {
    id: tableFilterBox

    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    width: Math.round(180 * Theme.scale)
    height: Math.round(26 * Theme.scale)
    radius: height / 2
    color: Theme.surface
    border.width: tableFilterInput.activeFocus ? Math.round(1 * Theme.scale) : 0
    border.color: Theme.primary

    TextInput {
      id: tableFilterInput

      anchors.left: parent.left
      anchors.right: parent.right
      anchors.leftMargin: Math.round(10 * Theme.scale)
      anchors.rightMargin: Math.round(10 * Theme.scale)
      anchors.verticalCenter: parent.verticalCenter
      color: Theme.text
      selectionColor: Theme.primary
      selectedTextColor: Theme.onAccent
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSizeSmall
      clip: true
      verticalAlignment: TextInput.AlignVCenter
      onTextChanged: host.tableFilterTimerRef.restart()
      onAccepted: {
        host.applyTableFilter()
        host.focusKeyCatcher()
        host.disarmExitClose()
      }
      Keys.onEscapePressed: event => {
        if (text.length > 0) {
          text = ""
          host.applyTableFilter()
        } else if (host.previewKeys) {
          host.focusKeyCatcher()
          host.disarmExitClose()
        } else {
          Panels.close()
        }
        event.accepted = true
      }

      cursorDelegate: Rectangle {
        width: Math.max(1, Math.round(Theme.scale))
        visible: tableFilterInput.activeFocus
        color: Theme.primary
      }

      Text {
        anchors.fill: parent
        visible: tableFilterInput.text.length === 0
        text: "Filter"
        color: Theme.overlay
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        verticalAlignment: TextInput.AlignVCenter
      }
    }

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.IBeamCursor
      onClicked: tableFilterInput.forceActiveFocus()
    }
  }
}
