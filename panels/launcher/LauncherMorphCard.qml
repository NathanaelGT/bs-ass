import QtQuick
import "../../theme"
import "../../components"

Rectangle {
  id: root

  property var launcher: null
  property alias emptyItem: emptyContent
  property alias commandItem: commandContent
  property alias providerItem: providerContent
  property string mode: launcher.rowCount === 0
    ? (launcher.providerCard.length > 0 ? "provider" : "empty") : "command"
  readonly property int emptyHeight: 2 * launcher.rowHeight + Theme.gap

  function snapHeight() {
    if (!root.visible) {
      return
    }
    morphHeightBehavior.enabled = false
    morphHeightAnim.stop()
    root.height = Qt.binding(function () {
      return root.mode === "command" ? launcher.rowHeight : root.emptyHeight
    })
    morphHeightBehavior.enabled = true
  }

  anchors.left: parent.left
  anchors.right: parent.right
  anchors.top: parent.top
  height: root.mode === "command" ? launcher.rowHeight : root.emptyHeight
  visible: !launcher.customViewActive && (launcher.xfadeHold
    || launcher.rowCount === 0
    || (launcher.commandMode && launcher.commandText.length > 0))
  z: 1
  radius: Theme.rowRadius
  color: Theme.surface
  antialiasing: true
  clip: true
  state: root.mode

  onVisibleChanged: {
    if (visible) {
      Qt.callLater(function () {
        root.snapHeight()
      })
      if (root.mode === "empty") {
        emptyContent.opacity = 1
        commandContent.opacity = 0
        providerContent.opacity = 0
      } else if (root.mode === "provider") {
        emptyContent.opacity = 0
        commandContent.opacity = 0
        providerContent.opacity = 1
      } else {
        emptyContent.opacity = 0
        commandContent.opacity = 1
        providerContent.opacity = 0
      }
    }
  }

  states: [
    State {
      name: "empty"
      PropertyChanges {
        target: emptyContent
        opacity: 1
      }
      PropertyChanges {
        target: commandContent
        opacity: 0
      }
      PropertyChanges {
        target: providerContent
        opacity: 0
      }
    },
    State {
      name: "command"
      PropertyChanges {
        target: emptyContent
        opacity: 0
      }
      PropertyChanges {
        target: commandContent
        opacity: 1
      }
      PropertyChanges {
        target: providerContent
        opacity: 0
      }
    },
    State {
      name: "provider"
      PropertyChanges {
        target: emptyContent
        opacity: 0
      }
      PropertyChanges {
        target: commandContent
        opacity: 0
      }
      PropertyChanges {
        target: providerContent
        opacity: 1
      }
    }
  ]

  transitions: [
    Transition {
      from: "empty"
      to: "command"
      SequentialAnimation {
        NumberAnimation {
          target: emptyContent
          property: "opacity"
          to: 0
          duration: 110
          easing.type: Easing.OutCubic
        }
        NumberAnimation {
          target: commandContent
          property: "opacity"
          to: 1
          duration: 110
          easing.type: Easing.OutCubic
        }
      }
    },
    Transition {
      from: "command"
      to: "empty"
      SequentialAnimation {
        NumberAnimation {
          target: commandContent
          property: "opacity"
          to: 0
          duration: 110
          easing.type: Easing.OutCubic
        }
        NumberAnimation {
          target: emptyContent
          property: "opacity"
          to: 1
          duration: 110
          easing.type: Easing.OutCubic
        }
      }
    },
    Transition {
      from: "empty"
      to: "provider"
      SequentialAnimation {
        NumberAnimation {
          target: emptyContent
          property: "opacity"
          to: 0
          duration: 110
          easing.type: Easing.OutCubic
        }
        NumberAnimation {
          target: providerContent
          property: "opacity"
          to: 1
          duration: 110
          easing.type: Easing.OutCubic
        }
      }
    },
    Transition {
      from: "provider"
      to: "empty"
      SequentialAnimation {
        NumberAnimation {
          target: providerContent
          property: "opacity"
          to: 0
          duration: 110
          easing.type: Easing.OutCubic
        }
        NumberAnimation {
          target: emptyContent
          property: "opacity"
          to: 1
          duration: 110
          easing.type: Easing.OutCubic
        }
      }
    }
  ]

  Behavior on height {
    id: morphHeightBehavior

    NumberAnimation {
      id: morphHeightAnim

      duration: 220
      easing.type: Easing.OutCubic
    }
  }

  Column {
    id: emptyContent

    anchors.centerIn: parent
    spacing: Math.round(8 * Theme.scale)

    Icon {
      anchors.horizontalCenter: parent.horizontalCenter
      name: "search"
      color: Theme.overlay
      font.pixelSize: Math.round(22 * Theme.scale)
    }

    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      text: "No results"
      color: Theme.subtext
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSizeSmall
    }
  }

  Column {
    id: providerContent

    anchors.centerIn: parent
    spacing: Math.round(4 * Theme.scale)
    opacity: 0

    Image {
      anchors.horizontalCenter: parent.horizontalCenter
      width: Math.round(28 * Theme.scale)
      height: width
      source: launcher.currentProvider ? launcher.currentProvider.logo : ""
      fillMode: Image.PreserveAspectFit
    }

    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      text: launcher.providerCardTitle()
      color: Theme.text
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSize
    }

    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      text: launcher.providerCardHint()
      color: launcher.paramError.length > 0 ? Theme.red : Theme.subtext
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSizeSmall
    }
  }

  Item {
    id: commandContent

    anchors.fill: parent
    opacity: 0

    Item {
      anchors.left: parent.left
      anchors.leftMargin: launcher.iconInset
      anchors.verticalCenter: parent.verticalCenter
      width: launcher.iconSlotSize
      height: width

      Icon {
        anchors.centerIn: parent
        name: "terminal"
        font.pixelSize: Math.round(20 * Theme.scale)
      }
    }

    Text {
      anchors.left: parent.left
      anchors.leftMargin: launcher.iconInset + launcher.iconSlotSize + launcher.textGap
      anchors.right: parent.right
      anchors.rightMargin: launcher.iconInset
      anchors.verticalCenter: parent.verticalCenter
      text: launcher.commandText
      color: Theme.text
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSize
      elide: Text.ElideRight
      maximumLineCount: 1
    }

    MouseArea {
      anchors.fill: parent
      visible: root.mode === "command"
      cursorShape: Qt.PointingHandCursor
      onClicked: launcher.activateIndex(0)
    }

    MouseArea {
      anchors.fill: parent
      visible: launcher.xfadeActive
      hoverEnabled: true
    }
  }

  MouseArea {
    anchors.fill: parent
    visible: root.mode === "provider" && launcher.providerCard === "search"
    cursorShape: Qt.PointingHandCursor
    onClicked: launcher.runProviderSearch()
  }
}
