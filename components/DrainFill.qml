import QtQuick
import "../theme"

Item {
  id: root

  property real level: 0
  property real alpha: 1
  property real square: 0
  property real capsuleHeight: Theme.capsuleThickness
  property real capsuleRadius: Theme.capsuleRadius
  property bool roundLeft: true
  property bool roundRight: true
  property color fillColor: Theme.panelWell
  property color tintColor: Theme.base

  height: (Theme.barThickness + Theme.capsuleThickness) / 2 + 1

  Rectangle {
    id: drainFill

    readonly property real feather: Theme.panelDrainFeather
    readonly property real edgePos: Math.max(0.001, Math.min(0.998, root.level - feather))
    readonly property real levelPos: Math.max(edgePos + 0.001, Math.min(0.999, root.level))

    function shade(position) {
      const a = Math.max(1 - root.alpha, Math.min(1, (root.level - position) / feather))
      return Qt.rgba(root.fillColor.r, root.fillColor.g, root.fillColor.b, root.fillColor.a * a)
    }

    width: parent.width
    height: root.capsuleHeight
    topLeftRadius: root.roundLeft ? root.capsuleRadius : 0
    topRightRadius: root.roundRight ? root.capsuleRadius : 0
    bottomLeftRadius: root.roundLeft ? root.capsuleRadius * (1 - root.square) : 0
    bottomRightRadius: root.roundRight ? root.capsuleRadius * (1 - root.square) : 0
    antialiasing: true
    gradient: Gradient {
      GradientStop {
        position: 0
        color: drainFill.shade(0)
      }
      GradientStop {
        position: drainFill.edgePos
        color: drainFill.shade(drainFill.edgePos)
      }
      GradientStop {
        position: drainFill.levelPos
        color: drainFill.shade(drainFill.levelPos)
      }
      GradientStop {
        position: 1
        color: drainFill.shade(1)
      }
    }
  }

  Item {
    id: blobClip

    width: parent.width
    height: parent.height
    clip: true

    Rectangle {
      readonly property real capRadius: Math.min(root.capsuleRadius, root.capsuleHeight / 2)
      readonly property real topRadius: Math.max(0, Math.min(capRadius, capRadius - y))

      y: root.level * root.capsuleHeight
      width: parent.width
      height: root.capsuleHeight
      color: Qt.tint(root.fillColor, Qt.rgba(
        root.tintColor.r, root.tintColor.g, root.tintColor.b, root.alpha))
      topLeftRadius: root.roundLeft ? topRadius : 0
      topRightRadius: root.roundRight ? topRadius : 0
      bottomLeftRadius: root.roundLeft ? capRadius * (1 - root.square) : 0
      bottomRightRadius: root.roundRight ? capRadius * (1 - root.square) : 0
      antialiasing: true
    }
  }
}
