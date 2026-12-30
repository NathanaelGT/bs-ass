import QtQuick
import Quickshell
import Quickshell.Networking
import "../../theme"
import "../../components"
import "../../services"

BarSection {
  id: root

  property var screen
  panelKey: "network"
  drainScreen: root.screen.name

  onClicked: Panels.toggle("network", root.screen.name)
  onRightClicked: Networking.wifiEnabled = !Networking.wifiEnabled
  onMiddleClicked: Quickshell.execDetached(["bash", "-lc",
    "nmcli networking off; sleep 0.5; nmcli networking on"])

  readonly property bool enabled: Networking.wifiEnabled
  readonly property int connectivity: Networking.connectivity

  readonly property string glyph: {
    if (!enabled) {
      return "wifi-off"
    }
    if (connectivity === NetworkConnectivity.Full) {
      return "wifi-2"
    }
    if (connectivity === NetworkConnectivity.Portal) {
      return "wifi-1"
    }
    return "wifi-0"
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
      name: root.glyph
      color: root.enabled ? Theme.text : Theme.overlay
      font.pixelSize: Theme.iconSizeLarge
    }
  }
}
