import QtQuick
import Quickshell

Image {
  id: root

  property string iconSource: ""
  property bool failed: false
  readonly property string fallbackSource: Quickshell.iconPath("application-x-executable", "")

  source: root.failed ? root.fallbackSource : root.iconSource
  onIconSourceChanged: root.failed = false
  onStatusChanged: {
    if (status === Image.Error && !root.failed) {
      root.failed = true
    }
  }
}
