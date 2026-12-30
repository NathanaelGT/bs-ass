import QtQuick
import "../../theme"
import "../../components"

Column {
  id: root

  property string kind: "output"
  property string label: ""
  property bool expanded: false
  property var devices: []
  property bool waveActive: true
  property var flickable: null
  property real maxVolume: 1.5

  readonly property alias card: deviceCard

  signal toggleRequested
  signal setDefault(var node)
  signal togglePin(string name)
  signal wheeled(var node, real angleDelta)
  signal reordered(string name, int target)

  width: parent ? parent.width : 0
  spacing: Theme.gap

  SectionHeaderRow {
    label: root.label
    expanded: root.expanded
    onToggleRequested: root.toggleRequested()
  }

  AudioDeviceCard {
    id: deviceCard

    width: parent.width
    kind: root.kind
    devices: root.devices
    showAll: root.expanded
    waveActive: root.waveActive
    flickable: root.flickable
    maxVolume: root.maxVolume
    onSetDefault: node => root.setDefault(node)
    onTogglePin: name => root.togglePin(name)
    onWheeled: (node, angleDelta) => root.wheeled(node, angleDelta)
    onReordered: (name, target) => root.reordered(name, target)
  }
}
