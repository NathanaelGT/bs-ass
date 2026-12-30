import QtQuick
import "../../theme"
import "../../components"
import "../../services"
import "../../bar/widgets"
import "../../services/notifications"

PanelHeader {
  id: root

  property var panel

  title: "Notifications"

  function restartUndo() {
    undoTimer.restart()
  }

  function stopUndo() {
    undoTimer.stop()
  }

  function scheduleClear(interval) {
    clearTimer.interval = interval
    clearTimer.restart()
  }

  Text {
    anchors.verticalCenter: parent.verticalCenter
    text: "DND"
    color: Notifs.dnd ? Theme.yellow : Theme.subtext
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSizeSmall
    font.bold: Notifs.dnd
  }

  Switch {
    anchors.verticalCenter: parent.verticalCenter
    checked: Notifs.dnd
    track: Theme.surface
    onToggled: Notifs.dnd = !Notifs.dnd
  }

  Timer {
    id: undoTimer

    interval: 10000
    onTriggered: root.panel.undoArmed = false
  }

  Timer {
    id: clearTimer

    interval: 0
    onTriggered: root.panel.finalizeClear()
  }

  IconButton {
    size: Math.round(28 * Theme.scale)
    glyphSize: Theme.fontSize
    name: root.panel.undoArmed ? "arrow-back-up" : "trash"
    iconColor: Theme.overlay
    bgColor: Theme.surface
    visible: root.panel.displayItems.length > 0 || root.panel.undoArmed
    onClicked: {
      if (root.panel.undoArmed && !root.panel.restoring) {
        root.panel.undoClear()
      } else if (!root.panel.undoArmed) {
        root.panel.clearAll()
      }
    }
  }
}
