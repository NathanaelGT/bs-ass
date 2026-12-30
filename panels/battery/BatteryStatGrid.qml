import QtQuick
import "../../theme"
import "BatteryStats.js" as BatteryStats

Grid {
  id: root

  property var host: null

  readonly property var statModel: [
    {
      key: "cpu",
      title: "CPU",
      icon: "cpu",
      accent: Theme.primary
    },
    {
      key: "mem",
      title: "Memory",
      icon: "stack-2",
      accent: Theme.yellow
    },
    {
      key: "gpu",
      title: "Discrete GPU",
      icon: "device-desktop-analytics",
      accent: Theme.mauve
    },
    {
      key: "igpu",
      title: "Integrated GPU",
      icon: "device-analytics",
      accent: Theme.teal
    }
  ]

  columns: 2
  spacing: Theme.gap

  Repeater {
    model: root.host ? root.statModel : []

    delegate: BatteryStatCard {
      statKey: modelData.key
      title: modelData.title
      iconName: modelData.icon
      accent: modelData.accent
      subtitle: root.host ? BatteryStats.subtitleFor(root.host, modelData.key) : ""
      stats: root.host ? BatteryStats.statsFor(root.host, modelData.key) : []
      bar: root.host ? BatteryStats.barFor(root.host, modelData.key) : null
      pctNumText: root.host ? BatteryStats.pctNumFor(root.host, modelData.key) : ""
      cpuCores: root.host ? root.host.cpuCores : []
      memPage: root.host ? root.host.memPage : 0
      primed: root.host ? root.host.primed : false
      animMs: root.host ? root.host.animMs : 500
      contentWidth: root.host ? root.host.contentInnerWidth : 0
      onMemPageRequested: page => root.host.memPage = page
    }
  }
}
