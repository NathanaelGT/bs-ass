import QtQuick
import "../../theme"
import "../../components"

Column {
  id: root

  property var card: null
  property var devicesPanel: null

  anchors.left: parent.left
  anchors.leftMargin: Math.round(10 * Theme.scale)
  anchors.right: parent.right
  anchors.rightMargin: Math.round(10 * Theme.scale)
  y: card ? card.headerHeight : 0
  spacing: card ? card.chipGap : 0

  Repeater {
    model: card ? card.groups : []

    delegate: Item {
      id: group

      required property var modelData

      width: parent.width
      height: card ? card.chipHeight : 0

      Text {
        id: groupLabel

        visible: group.modelData.label !== ""
        width: visible ? Math.round(52 * Theme.scale) : 0
        anchors.verticalCenter: parent.verticalCenter
        text: group.modelData.label
        color: Theme.subtext
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        elide: Text.ElideRight
      }

      Row {
        anchors.left: groupLabel.right
        anchors.right: parent.right
        height: parent.height
        spacing: card ? card.chipGap : 0

        Repeater {
          model: group.modelData.actions

          delegate: Rectangle {
            id: chip

            required property var modelData

            readonly property bool anyBusy: card && card.driver ?
              card.driver.busy : false
            readonly property bool editable: chip.modelData.editValue !== undefined

            width: (parent.width - parent.spacing * (group.modelData.actions.length - 1)) /
              group.modelData.actions.length
            height: parent.height
            radius: height / 2
            color: chip.modelData.active ? Theme.primary :
              chipMouse.containsMouse && !chip.anyBusy ? Theme.surfaceHigher :
              Theme.surfaceHigh
            antialiasing: true

            Behavior on color {
              ColorAnimation {
                duration: 160
                easing.type: Easing.OutCubic
              }
            }

            Row {
              anchors.centerIn: parent
              visible: !chipEditor.editing
              spacing: Math.round(6 * Theme.scale)

              Spinner {
                anchors.verticalCenter: parent.verticalCenter
                visible: chip.modelData.busy
                running: visible
                color: chip.modelData.active ? Theme.onAccent : Theme.text
              }

              Icon {
                anchors.verticalCenter: parent.verticalCenter
                visible: !chip.modelData.busy && chip.modelData.glyph !== ""
                name: chip.modelData.glyph
                color: chip.modelData.active ? Theme.onAccent : Theme.text
                font.pixelSize: Theme.iconSize
              }

              Text {
                anchors.verticalCenter: parent.verticalCenter
                text: chip.modelData.label
                color: chip.modelData.active ? Theme.onAccent : Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.bold: chip.modelData.active
              }
            }

            MouseArea {
              id: chipMouse

              anchors.fill: parent
              enabled: !chipEditor.editing
              hoverEnabled: true
              acceptedButtons: chip.editable ? Qt.LeftButton | Qt.RightButton : Qt.LeftButton
              cursorShape: chip.anyBusy ? Qt.ArrowCursor : Qt.PointingHandCursor
              onClicked: mouse => {
                if (chip.anyBusy) {
                  return
                }
                if (mouse.button === Qt.RightButton) {
                  chipEditor.text = chip.modelData.editValue
                  chipEditor.begin()
                } else {
                  devicesPanel.runAction(card.modelData, chip.modelData.key)
                }
              }
            }

            EditableLabel {
              id: chipEditor

              anchors.fill: parent
              anchors.leftMargin: Math.round(10 * Theme.scale)
              anchors.rightMargin: Math.round(10 * Theme.scale)
              visible: chipEditor.editing
              color: chip.modelData.active ? Theme.onAccent : Theme.text
              onEdited: value => devicesPanel.editAction(card.modelData, chip.modelData.key, value)
              onEditingChanged: {
                if (editing) {
                  devicesPanel.activeEditor = chipEditor
                } else if (devicesPanel.activeEditor === chipEditor) {
                  devicesPanel.activeEditor = null
                }
              }
              Component.onDestruction: if (devicesPanel &&
                devicesPanel.activeEditor === chipEditor) {
                devicesPanel.activeEditor = null
              }
            }
          }
        }
      }
    }
  }
}
