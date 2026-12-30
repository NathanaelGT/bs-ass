import QtQuick
import "../../theme"
import "../../components"
import "../../services"
import "../../services/audio"

Item {
  id: root

  required property string key
  required property bool present
  required property bool current
  required property bool pinned
  required property bool sticky
  required property bool dormant
  required property bool monitored

  property var card: null
  property var drag: null
  property real listWidth: 0

  objectName: "deviceRow"

  readonly property var node: root.card ? root.card.nodeFor(root.key) : null
  readonly property bool shown: current || ((pinned || sticky) && present)
    || (root.card ? root.card.showAll : false)
  readonly property string dragKey: root.key
  readonly property bool dragging: root.drag !== null
    && root.drag.dragging && root.drag.dragKey === root.key
  readonly property bool settling: root.drag !== null
    && root.drag.settling && root.drag.settleKey === root.key
  readonly property string label: root.node
    ? Aliases.displayName(root.node)
    : (Aliases.aliasFor(root.key) || root.key)
  readonly property var audio: root.node ? root.node.audio : null

  width: root.listWidth
  height: shown ? entryColumn.implicitHeight + Math.round(6 * Theme.scale) : 0
  opacity: shown ? 1 : 0
  z: root.dragging || root.settling ? 2 : 0

  Behavior on height {
    NumberAnimation {
      duration: 220
      easing.type: Easing.OutCubic
    }
  }
  Behavior on opacity {
    NumberAnimation {
      duration: 160
      easing.type: Easing.OutCubic
    }
  }

  Item {
    anchors.fill: parent
    anchors.leftMargin: -Math.round(8 * Theme.scale)
    anchors.rightMargin: -Math.round(8 * Theme.scale)
    clip: true
    opacity: root.present && !root.dormant && !root.dragging && !root.settling ? 1 : 0.5
    layer.enabled: !root.present || root.dormant || root.dragging || root.settling
    transform: [
      Translate {
        y: root.settling ? root.drag.dropShift : (root.dragging ? root.drag.dragDelta : 0)
      },
      Translate {
        y: root.dragging ? 0 : (root.drag ? root.drag.previewForKey(root.key) : 0)
        Behavior on y {
          enabled: !root.drag || !root.drag.snapPreview
          NumberAnimation {
            duration: 180
            easing.type: Easing.OutCubic
          }
        }
      }
    ]

    Behavior on opacity {
      NumberAnimation {
        duration: 160
        easing.type: Easing.OutCubic
      }
    }

    Column {
      id: entryColumn

      anchors.left: parent.left
      anchors.leftMargin: Math.round(8 * Theme.scale)
      anchors.right: parent.right
      anchors.rightMargin: Math.round(8 * Theme.scale)
      anchors.verticalCenter: parent.verticalCenter
      spacing: Math.round(2 * Theme.scale)

      Item {
        width: parent.width
        height: Math.round(20 * Theme.scale)

        Rectangle {
          id: grip

          anchors.right: pinButton.left
          anchors.verticalCenter: parent.verticalCenter
          width: Math.round(20 * Theme.scale)
          height: parent.height
          radius: width / 2
          color: gripMouse.containsMouse ? Theme.surfaceHigh : "transparent"
          antialiasing: true
          opacity: root.card && root.card.showAll ? 1 : 0

          Behavior on opacity {
            NumberAnimation {
              duration: 160
              easing.type: Easing.OutCubic
            }
          }

          Icon {
            id: gripIcon

            anchors.centerIn: parent
            name: "grip-vertical"
            color: root.dragging ? Theme.primary : Theme.overlay
            font.pixelSize: Theme.iconSize
          }

          MouseArea {
            id: gripMouse

            anchors.fill: parent
            enabled: root.card ? root.card.showAll : false
            hoverEnabled: true
            cursorShape: Qt.OpenHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            preventStealing: true
            onPressed: mouse => {
              if (mouse.button === Qt.RightButton) {
                if (root.drag.dragging) {
                  root.drag.cancel()
                }
                return
              }
              root.drag.begin(root.key, gripMouse.mapToItem(null, mouse.x, mouse.y).y)
            }
            onPositionChanged: mouse => root.drag.update(
              gripMouse.mapToItem(null, mouse.x, mouse.y).y)
            onReleased: mouse => {
              if (mouse.button === Qt.LeftButton) {
                root.drag.end()
              }
            }
            onCanceled: root.drag.cancel()
          }
        }

        EditableLabel {
          id: nameEditor

          anchors.left: parent.left
          anchors.right: grip.left
          anchors.rightMargin: Math.round(22 * Theme.scale)
          anchors.verticalCenter: parent.verticalCenter
          text: root.label
          color: root.dormant ? Theme.overlay : root.current ? Theme.primary : Theme.text
          bold: true
          onEdited: value => Aliases.setAlias(root.key, value)
          onEditingChanged: {
            if (editing) {
              root.card.activeEditor = nameEditor
            } else if (root.card.activeEditor === nameEditor) {
              root.card.activeEditor = null
            }
          }
          Component.onDestruction: {
            if (!root.card) {
              return
            }
            if (root.card.activeEditor === nameEditor) {
              root.card.activeEditor = null
            }
            root.card.unregisterEditor(nameEditor)
          }
          Component.onCompleted: {
            if (root.card) {
              root.card.registerEditor(nameEditor, root.key)
            }
          }
        }

        IconButton {
          id: pinButton

          anchors.right: defaultButton.left
          anchors.rightMargin: Math.round(2 * Theme.scale)
          anchors.verticalCenter: parent.verticalCenter
          size: Math.round(20 * Theme.scale)
          visible: (root.card ? root.card.showAll : false) || pinButton.opacity > 0
          opacity: root.card && root.card.showAll ? 1 : 0
          name: root.pinned ? "pin-filled" : "pin"
          iconColor: root.pinned ? Theme.primary : Theme.overlay
          onClicked: root.card.togglePin(root.key)

          Behavior on opacity {
            NumberAnimation {
              duration: 160
              easing.type: Easing.OutCubic
            }
          }
        }

        IconButton {
          id: defaultButton

          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          size: Math.round(20 * Theme.scale)
          visible: root.present
          name: root.current ? "check" : "circle"
          iconColor: root.current ? Theme.primary : Theme.overlay
          onClicked: root.card.setDefault(root.node)
        }
      }

      Row {
        width: parent.width
        visible: root.present
        spacing: Math.round(6 * Theme.scale)

        Slider {
          width: parent.width - Math.round(64 * Theme.scale)
          anchors.verticalCenter: parent.verticalCenter
          node: root.monitored ? root.node : null
          waveActive: root.card ? root.card.waveActive && root.shown : false
          value: root.audio && root.card ? root.audio.volume / root.card.maxVolume : 0
          fullMark: root.card ? 1 / root.card.maxVolume : 0
          onMoved: v => {
            if (root.audio) {
              root.audio.volume = v * root.card.maxVolume
            }
            if (root.card.kind === "output" && root.audio && !root.audio.muted) {
              Audio.playVolumeFeedback(root.audio.volume)
            }
          }
          onWheeled: angleDelta => {
            root.card.wheeled(root.node, angleDelta)
            if (root.card.kind === "output" && root.audio && !root.audio.muted) {
              Audio.playVolumeFeedback(root.audio.volume)
            }
          }
        }

        EditablePercent {
          id: percentEditor

          anchors.verticalCenter: parent.verticalCenter
          percent: root.audio ? root.audio.volume * 100 : 0
          maximum: root.card ? root.card.maxVolume * 100 : 150
          onEdited: value => {
            if (root.audio) {
              root.audio.volume = value / 100
            }
            if (root.card.kind === "output" && root.audio && !root.audio.muted) {
              Audio.playVolumeFeedback(root.audio.volume)
            }
          }
          onWheeled: angleDelta => root.card.wheeled(root.node, angleDelta)
          onEditingChanged: {
            if (editing) {
              root.card.activePercentEditor = percentEditor
            } else if (root.card.activePercentEditor === percentEditor) {
              root.card.activePercentEditor = null
            }
          }
          Component.onDestruction: {
            if (!root.card) {
              return
            }
            if (root.card.activePercentEditor === percentEditor) {
              root.card.activePercentEditor = null
            }
            root.card.unregisterPercentEditor(percentEditor)
          }
          Component.onCompleted: {
            if (root.card) {
              root.card.registerPercentEditor(percentEditor, root.key)
            }
          }
        }

        MuteButton {
          anchors.verticalCenter: parent.verticalCenter
          kind: root.card ? root.card.kind : ""
          muted: root.audio ? root.audio.muted : false
          dormant: root.dormant
          level: root.audio ? root.audio.volume : 0
          maxLevel: root.card ? root.card.maxVolume : 1
          onClicked: {
            if (root.audio) {
              root.audio.muted = !root.audio.muted
            }
            if (root.card.kind === "output" && root.audio && !root.audio.muted) {
              Audio.playVolumeFeedback(root.audio.volume)
            }
          }
          onWheeled: angleDelta => {
            root.card.wheeled(root.node, angleDelta)
            if (root.card.kind === "output" && root.audio && !root.audio.muted) {
              Audio.playVolumeFeedback(root.audio.volume)
            }
          }
        }
      }
    }
  }
}
