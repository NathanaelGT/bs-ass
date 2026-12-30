import QtQuick
import "../../theme"

Rectangle {
  id: root

  property var screen

  readonly property int borderWidth: Math.round(1 * Theme.scale)
  readonly property int hairlineHeight: Math.round(14 * Theme.scale)
  readonly property int hairlineWidth: Math.round(1 * Theme.scale)
  readonly property int drainInset: Math.round(1 * Theme.scale)
  readonly property var sections: [trayWidget, devicesWidget, networkWidget,
    bluetoothWidget, volumeWidget, batteryWidget]
  readonly property var pillRects: ({
      devices: sectionPill(devicesWidget),
      network: sectionPill(networkWidget),
      bluetooth: sectionPill(bluetoothWidget),
      volume: sectionPill(volumeWidget),
      battery: sectionPill(batteryWidget),
      tray: trayPill()
    })
  readonly property var separators: {
    const result = []
    let total = 0
    let previous = null
    for (const section of root.sections) {
      if (!section.visible) {
        continue
      }
      if (previous !== null) {
        result.push({
          x: total,
          left: previous,
          right: section
        })
      }
      previous = section
      total += section.width
    }
    return result
  }

  width: statusRow.implicitWidth
  height: Theme.capsuleThickness
  radius: Theme.capsuleRadius
  color: Theme.capsuleFill
  border.color: Theme.capsuleBorder
  border.width: root.borderWidth
  antialiasing: true

  function sectionPill(widget) {
    return {
      x: statusRow.x + widget.x,
      y: statusRow.y + widget.y,
      width: widget.width,
      height: widget.height,
      color: widget.restColor
    }
  }

  function trayPill() {
    const stem = trayWidget.stemLocal
    if (!stem) {
      return null
    }
    return {
      x: statusRow.x + trayWidget.x + stem.x,
      y: statusRow.y + trayWidget.y + stem.y,
      width: stem.width,
      height: stem.height,
      color: trayWidget.restColor
    }
  }

  Repeater {
    model: root.separators

    delegate: Rectangle {
      required property var modelData
      readonly property bool leftOpened: modelData.left.opened
      readonly property bool rightOpened: modelData.right.opened
      readonly property real leftLevel: leftOpened ? modelData.left.drain.level : 0
      readonly property real rightLevel: rightOpened ? modelData.right.drain.level : 0
      readonly property real liquidY: root.drainInset
        + Math.max(0, Math.min(1, Math.max(leftLevel, rightLevel)))
        * (root.height - root.drainInset)
      readonly property real fullTop: (root.height - root.hairlineHeight) / 2
      readonly property real fullBottom: fullTop + root.hairlineHeight

      x: modelData.x - root.hairlineWidth / 2
      y: Math.max(fullTop, liquidY)
      width: root.hairlineWidth
      height: Math.max(0, fullBottom - y)
      radius: width / 2
      color: Theme.surfaceHigher
    }
  }

  Row {
    id: statusRow

    x: 0
    y: 0
    spacing: 0

    Tray {
      id: trayWidget

      screen: root.screen
    }
    Devices {
      id: devicesWidget

      screen: root.screen
    }
    Network {
      id: networkWidget

      screen: root.screen
    }
    Bluetooth {
      id: bluetoothWidget

      screen: root.screen
    }
    Volume {
      id: volumeWidget

      screen: root.screen
    }
    Battery {
      id: batteryWidget

      screen: root.screen
    }
  }
}
