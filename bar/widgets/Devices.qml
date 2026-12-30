import QtQuick
import "../../theme"
import "../../components"
import "../../services"

BarSection {
  id: root

  property var screen
  panelKey: "devices"
  drainScreen: root.screen.name

  onClicked: Panels.toggle("devices", root.screen.name)

  DropArea {
    anchors.fill: parent
    onEntered: drag => {
      drag.accepted = drag.hasUrls
      if (drag.hasUrls) {
        Panels.deviceDrag = true
        Panels.open("devices", root.screen.name)
      }
    }
    onExited: Panels.deviceDrag = false
    onDropped: Panels.deviceDrag = false
  }
  onHoveredChanged: if (root.hovered) {
    Drivers.refreshAll(ConnectedDevices.devices)
  }

  Item {
    id: content

    anchors.centerIn: parent
    width: Theme.iconSizeLarge
    height: Theme.iconSizeLarge

    HoverPill {
      hovered: root.hovered && !root.opened
    }

    Icon {
      anchors.fill: parent
      name: "devices"
      color: Theme.text
      font.pixelSize: Theme.iconSizeLarge
    }
  }

  Row {
    anchors.right: parent.right
    anchors.rightMargin: Math.round(6 * Theme.scale)
    anchors.top: parent.top
    anchors.topMargin: Math.round(5 * Theme.scale)
    spacing: Math.round(3 * Theme.scale)

    Rectangle {
      visible: ConnectedDevices.highBattery
      width: Math.round(7 * Theme.scale)
      height: width
      radius: width / 2
      color: Theme.green
    }

    Rectangle {
      visible: ConnectedDevices.lowBattery
      width: Math.round(7 * Theme.scale)
      height: width
      radius: width / 2
      color: Theme.red
    }
  }
}
