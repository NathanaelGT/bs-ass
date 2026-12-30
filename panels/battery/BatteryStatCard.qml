import QtQuick
import "../../theme"
import "../../components"

Rectangle {
  id: root

  property string statKey: ""
  property string title: ""
  property string iconName: ""
  property color accent: "transparent"
  property string subtitle: ""
  property string pctNumText: ""
  property var stats: []
  property var bar: ({
    label: "",
    value: "",
    ratio: 0,
    segments: [],
    mark: 0,
    mark2: 0,
    mark3: 0
  })
  property var cpuCores: []
  property int memPage: 0
  property bool primed: false
  property int animMs: 500
  property real contentWidth: 0

  readonly property bool hasBar: bar.label !== ""
  readonly property real bodyPad: Math.round(6 * Theme.scale)

  signal memPageRequested(int page)

  width: (root.contentWidth - Theme.gap) / 2
  radius: Theme.cardRadius
  color: Theme.surface
  antialiasing: true
  implicitHeight: cardCol.implicitHeight + Theme.gap * 2
    + (hasBar ? Math.round(4 * Theme.scale) : 0)

  MouseArea {
    anchors.fill: parent
    enabled: root.statKey === "mem"
    acceptedButtons: Qt.RightButton
    onClicked: root.memPageRequested(1 - root.memPage)
  }

  Item {
    id: pageDots

    readonly property real dotSize: Math.round(5 * Theme.scale)
    readonly property real dotStep: dotSize + Math.round(4 * Theme.scale)

    anchors.top: parent.top
    anchors.topMargin: Theme.gap
    anchors.horizontalCenter: parent.horizontalCenter
    width: dotStep + dotSize
    height: dotSize
    visible: root.statKey === "mem"

    Repeater {
      model: 2

      delegate: Rectangle {
        required property int index

        x: index * pageDots.dotStep
        width: pageDots.dotSize
        height: width
        radius: width / 2
        color: Theme.surfaceHigher

        MouseArea {
          anchors.centerIn: parent
          width: Math.round(16 * Theme.scale)
          height: width
          enabled: parent.index !== root.memPage
          cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
          onClicked: root.memPageRequested(parent.index)
        }
      }
    }

    Rectangle {
      x: root.memPage * pageDots.dotStep
      width: pageDots.dotSize
      height: width
      radius: width / 2
      color: root.accent

      Behavior on x {
        enabled: root.primed

        NumberAnimation {
          duration: 250
          easing.type: Easing.OutBack
          easing.overshoot: 3
        }
      }
    }
  }

  Column {
    id: cardCol

    anchors.fill: parent
    anchors.margins: Theme.gap
    spacing: Theme.gap

    Row {
      width: parent.width
      spacing: Math.round(10 * Theme.scale)

      Rectangle {
        width: Math.round(38 * Theme.scale)
        height: width
        radius: Theme.rowRadius
        color: Qt.rgba(root.accent.r, root.accent.g,
          root.accent.b, 0.16)
        antialiasing: true

        Icon {
          anchors.centerIn: parent
          name: root.iconName
          color: root.accent
          font.pixelSize: Theme.iconSizeLarge
        }
      }

      Column {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - Math.round(38 * Theme.scale) - pctText.width - parent.spacing * 2

        Text {
          width: parent.width
          text: root.title
          color: Theme.text
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSizeLarge
          font.bold: true
          elide: Text.ElideRight
        }

        Text {
          width: parent.width
          text: root.subtitle
          color: Theme.overlay
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSizeSmall
          elide: Text.ElideRight
        }
      }

      Row {
        id: pctText

        anchors.verticalCenter: parent.verticalCenter
        spacing: Math.round(3 * Theme.scale)

        Text {
          id: pctNum

          text: root.pctNumText
          color: root.accent
          font.family: Theme.fontFamily
          font.pixelSize: Math.round(24 * Theme.scale)
          font.bold: true
        }

        Text {
          anchors.baseline: pctNum.baseline
          text: "%"
          color: root.accent
          font.family: Theme.fontFamily
          font.pixelSize: Math.round(13 * Theme.scale)
          font.bold: true
        }
      }
    }


    BatteryStatBar {
      bar: root.bar
      accent: root.accent
      cpuCores: root.cpuCores
      primed: root.primed
      animMs: root.animMs
      bodyPad: root.bodyPad
    }

    Rectangle {
      x: root.bodyPad
      width: parent.width - root.bodyPad * 2
      height: 1
      color: Theme.surfaceHigher
      opacity: 0.4
      visible: root.bar.label !== ""
    }

    Row {
      x: root.bodyPad
      width: parent.width - root.bodyPad * 2
      spacing: Theme.gap
      visible: root.stats.length > 0

      Repeater {
        id: statRep

        model: root.stats

        delegate: Column {
          required property var modelData

          width: (parent.width - Theme.gap * (statRep.count - 1)) / statRep.count
          spacing: Math.round(3 * Theme.scale)

          Text {
            width: parent.width
            text: modelData.label
            color: Theme.overlay
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            elide: Text.ElideRight
          }

          Row {
            spacing: Math.round(4 * Theme.scale)

            Text {
              id: statVal

              text: modelData.value
              color: Theme.text
              font.family: Theme.fontFamily
              font.pixelSize: Theme.fontSize
              font.bold: true
            }

            Text {
              visible: modelData.unit !== undefined
              anchors.verticalCenter: statVal.verticalCenter
              text: modelData.unit ?? ""
              color: Theme.subtext
              font.family: Theme.fontFamily
              font.pixelSize: Math.round(9 * Theme.scale)
            }
          }
        }
      }
    }
  }
}
