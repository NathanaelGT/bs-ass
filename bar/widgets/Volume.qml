import QtQuick
import Quickshell
import "../../theme"
import "../../components"
import "../../services"
import "../../services/audio"

BarSection {
  id: root

  property var screen
  panelKey: "volume"
  drainScreen: root.screen.name

  onClicked: Panels.toggle("volume", root.screen.name)

  onRightClicked: {
    Audio.toggleMute()
    Osd.show(Audio.muted ? "volume-off" : "volume-3",
      Math.round(Audio.volume * 100) + "%",
      Audio.muted ? 0 : Audio.volume, true)
  }

  onMiddleClicked: Quickshell.execDetached(["bash", "-lc", "systemctl --user restart wireplumber"])

  onWheeled: delta => {
    Audio.changeVolume(delta > 0 ? 0.05 : -0.05)
    Osd.show(Audio.muted ? "volume-off" : "volume-3",
      Math.round(Audio.volume * 100) + "%",
      Audio.muted ? 0 : Audio.volume, true)
  }

  Item {
    id: content

    anchors.centerIn: parent
    width: Theme.iconSizeLarge
    height: Theme.iconSizeLarge

    HoverPill {
      hovered: root.hovered && !root.opened
    }

    VolumeIcon {
      visible: !Audio.muted
      anchors.fill: parent
      level: Audio.volume
      color: Theme.text
    }

    Icon {
      visible: Audio.muted
      anchors.fill: parent
      name: "volume-off"
      color: Theme.overlay
      font.pixelSize: Theme.iconSizeLarge
    }
  }
}
