import QtQuick
import "../../theme"

Column {
  id: root

  property var bar: null
  property color accent: "transparent"
  property var cpuCores: []
  property bool primed: false
  property int animMs: 500
  property int bodyPad: 0

  x: root.bodyPad
  width: parent.width - root.bodyPad * 2
  spacing: Math.round(4 * Theme.scale)
  visible: root.bar.label !== ""

  Item {
    width: parent.width
    height: visible ? labelTxt.implicitHeight : 0
    visible: root.bar.label !== ""

    Text {
      id: labelTxt

      anchors.left: parent.left
      text: root.bar.label
      color: Theme.overlay
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSizeSmall
    }

    Text {
      anchors.right: parent.right
      anchors.verticalCenter: labelTxt.verticalCenter
      visible: root.bar.value !== ""
      text: root.bar.value
      color: Theme.subtext
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSizeSmall
    }
  }

  Row {
    width: parent.width
    spacing: Math.round(3 * Theme.scale)
    visible: root.bar.segments.length > 0

    Repeater {
      model: root.bar.segments.length

      delegate: Rectangle {
        id: seg

        required property int index

        width: (parent.width - parent.spacing
        * (root.bar.segments.length - 1)) / root.bar.segments.length
        height: Math.round(6 * Theme.scale)
        radius: height / 2
        color: Theme.surfaceHigh

        Item {
          id: segFill

          readonly property real load: Math.max(0, Math.min(100, root.cpuCores[seg.index] ?? 0))
          readonly property real rawWidth: load / 100 * seg.width

          width: Math.max(seg.height, rawWidth)
          height: parent.height
          clip: true
          opacity: load > 0 ? Math.min(1, rawWidth / seg.height) : 0

          Behavior on width {
            enabled: root.primed

            NumberAnimation {
              duration: root.animMs
            }
          }

          Behavior on opacity {
            enabled: root.primed

            NumberAnimation {
              duration: root.animMs
            }
          }

          Rectangle {
            width: parent.height
            height: parent.height
            radius: height / 2
            color: root.accent
          }

          Rectangle {
            x: parent.height / 2
            width: Math.max(0, parent.width - parent.height)
            height: parent.height
            color: root.accent
          }

          Rectangle {
            x: parent.width - parent.height
            width: parent.height
            height: parent.height
            radius: height / 2
            color: root.accent
          }
        }
      }
    }
  }

  Rectangle {
    id: barTrack

    readonly property real seg1: Math.max(0, Math.min(1, root.bar.ratio)) * width
    readonly property real seg2: seg1 + Math.max(0, Math.min(1, root.bar.mark)) * width
    readonly property real seg3: seg2 + Math.max(0, Math.min(1, root.bar.mark2)) * width
    readonly property real segEnd: seg3 + Math.max(0, Math.min(1, root.bar.mark3)) * width
    readonly property color zswapColor: Qt.rgba(
    root.accent.r * 0.75 + color.r * 0.15,
    root.accent.g * 0.75 + color.g * 0.15,
    root.accent.b * 0.75 + color.b * 0.15, 1)
    readonly property color zramColor: Qt.rgba(
    root.accent.r * 0.5 + color.r * 0.3,
    root.accent.g * 0.5 + color.g * 0.3,
    root.accent.b * 0.5 + color.b * 0.3, 1)
    readonly property color tmpfsColor: Qt.rgba(
    root.accent.r * 0.3 + color.r * 0.5,
    root.accent.g * 0.3 + color.g * 0.5,
    root.accent.b * 0.3 + color.b * 0.5, 1)

    width: parent.width
    height: Math.round(6 * Theme.scale)
    radius: height / 2
    visible: root.bar.segments.length === 0
    color: Theme.surfaceHigh
    clip: true

    Rectangle {
      visible: root.bar.ratio > 0
      width: Math.min(barTrack.seg1 + parent.height / 2, barTrack.segEnd)
      height: parent.height
      radius: parent.radius
      color: root.accent

      Behavior on width {
        enabled: root.primed

        NumberAnimation {
          duration: root.animMs
        }
      }
    }

    Rectangle {
      visible: root.bar.mark > 0
      x: barTrack.seg1
      width: Math.max(0, Math.min(barTrack.seg2 + parent.height / 2,
        barTrack.segEnd) - barTrack.seg1)
      height: parent.height
      color: barTrack.zswapColor

      Behavior on x {
        enabled: root.primed

        NumberAnimation {
          duration: root.animMs
        }
      }

      Behavior on width {
        enabled: root.primed

        NumberAnimation {
          duration: root.animMs
        }
      }
    }

    Rectangle {
      visible: root.bar.mark2 > 0
      x: barTrack.seg2
      width: Math.max(0, Math.min(barTrack.seg3 + parent.height / 2,
        barTrack.segEnd) - barTrack.seg2)
      height: parent.height
      color: barTrack.zramColor

      Behavior on x {
        enabled: root.primed

        NumberAnimation {
          duration: root.animMs
        }
      }

      Behavior on width {
        enabled: root.primed

        NumberAnimation {
          duration: root.animMs
        }
      }
    }

    Rectangle {
      visible: root.bar.mark3 > 0
      x: barTrack.seg3
      width: Math.max(0, barTrack.segEnd - parent.height / 2 - barTrack.seg3)
      height: parent.height
      color: barTrack.tmpfsColor

      Behavior on x {
        enabled: root.primed

        NumberAnimation {
          duration: root.animMs
        }
      }

      Behavior on width {
        enabled: root.primed

        NumberAnimation {
          duration: root.animMs
        }
      }
    }

    Rectangle {
      visible: barTrack.segEnd > 0
      x: barTrack.segEnd - parent.height
      width: parent.height
      height: parent.height
      radius: height / 2
      color: root.bar.mark3 > 0
      ? barTrack.tmpfsColor
      : root.bar.mark2 > 0
        ? barTrack.zramColor
        : root.bar.mark > 0
          ? barTrack.zswapColor
          : root.accent

      Behavior on x {
        enabled: root.primed

        NumberAnimation {
          duration: root.animMs
        }
      }
    }
  }
}
