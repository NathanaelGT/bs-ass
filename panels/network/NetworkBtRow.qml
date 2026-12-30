import QtQuick
import Quickshell.Bluetooth
import "../../theme"
import "../../components"
import "../../bar/widgets"

Item {
  property var btPanel: null
  property var sectionList: null
  id: root

  objectName: "btRow"

  required property string key
  required property string kind
  required property string section
  required property string label
  required property string itemKey
  required property bool active

  readonly property var device: root.isLabel || !btPanel ? null :
    btPanel.findDevice(root.itemKey)
  readonly property bool isLabel: root.kind === "label"
  readonly property bool isConnected: root.device ? root.device.connected : root.active
  readonly property bool isPaired: root.device && btPanel ?
    btPanel.pairedOrBonded(root.device) : true
  readonly property bool pairing: root.device ? root.device.pairing : false
  readonly property bool changing: root.device && btPanel ?
    btPanel.busy(root.device) && !root.device.pairing : false
  readonly property bool busy: root.device && btPanel ?
    btPanel.busy(root.device) ||
    (btPanel.activating !== "" && btPanel.activating === root.itemKey) : false
  readonly property bool confirmOpen: !root.isLabel && !!btPanel &&
    btPanel.confirmRemove === root.itemKey
  readonly property bool actionsOpen: !root.isLabel && root.isPaired &&
    !root.confirmOpen && !!btPanel && btPanel.expanded === root.itemKey
  readonly property bool highlighted: root.isConnected ||
    headerMouse.containsMouse || cardHover.containsMouse ||
    confirmCancelBtn.hovered || confirmCheckBtn.hovered ||
    actionsFlow.hovered || cancelPairBtn.hovered || pairBtn.hovered
  readonly property bool shown: root.isLabel ? true :
    (sectionList ? sectionList.isExpanded(root.section) : false)
  readonly property int extraHeight: root.confirmOpen || root.actionsOpen ?
    Math.round(34 * Theme.scale) : 0
  readonly property color cardColor: root.highlighted ? Theme.surfaceHigh : Theme.surface
  readonly property color hoverSurface: Theme.surfaceHigher
  readonly property color strongText: root.isConnected ? Theme.primary : Theme.text
  readonly property color mutedText: Theme.subtext
  readonly property color hoverText: Theme.text
  readonly property bool failed: !root.isLabel && !!btPanel &&
    btPanel.failed === root.itemKey
  property bool sawBusy: false
  property bool pairCancelled: false

  function revealRow() {
    if (!btPanel || !sectionList) {
      return
    }
    btPanel.ensureVisible(sectionList.y + root.y, Math.round(44 * Theme.scale) + root.extraHeight)
  }

  onChangingChanged: {
    if (root.isLabel) {
      return
    }
    if (root.changing) {
      root.sawBusy = true
      return
    }
    if (!root.sawBusy || btPanel.activating !== root.itemKey) {
      return
    }
    root.sawBusy = false
    btPanel.activating = ""
    if (root.device && root.device.connected !== btPanel.activatingIsConnect) {
      btPanel.failDevice(root.itemKey)
    }
  }

  onPairingChanged: {
    if (root.isLabel || root.pairing) {
      return
    }
    if (root.pairCancelled) {
      root.pairCancelled = false
      return
    }
    pairFailCheck.restart()
  }

  Timer {
    id: pairFailCheck

    interval: 500
    onTriggered: if (root.device && !root.device.pairing && !btPanel.pairedOrBonded(root.device)) {
      btPanel.failDevice(root.itemKey)
    }
  }

  Timer {
    id: revealTimer

    interval: 240
    onTriggered: root.revealRow()
  }

  onActionsOpenChanged: if (root.actionsOpen) {
    Qt.callLater(root.revealRow)
    revealTimer.restart()
  }

  onConfirmOpenChanged: if (root.confirmOpen) {
    Qt.callLater(root.revealRow)
    revealTimer.restart()
  }

  width: sectionList ? sectionList.width : 0
  height: root.shown ?
    (root.isLabel ? Math.round(20 * Theme.scale) :
      Math.round(44 * Theme.scale) + root.extraHeight) : 0
  opacity: root.shown ? 1 : 0
  clip: true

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

  SectionHeaderRow {
    visible: root.isLabel
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    label: root.label
    section: root.section
    expanded: sectionList ? sectionList.isExpanded(root.section) : true
    onToggleRequested: sectionList.toggleSection(root.section)
  }

  Rectangle {
    visible: !root.isLabel
    width: parent.width
    height: parent.height
    radius: Theme.rowRadius
    color: root.cardColor
    antialiasing: true
    clip: true

    Behavior on color {
      ColorAnimation {
        duration: 220
        easing.type: Easing.OutCubic
      }
    }

    MouseArea {
      id: cardHover

      anchors.fill: parent
      hoverEnabled: true
      acceptedButtons: Qt.NoButton
    }

    MouseArea {
      id: headerMouse

      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      height: Math.round(44 * Theme.scale)
      hoverEnabled: true
      cursorShape: root.isPaired ? Qt.PointingHandCursor : Qt.ArrowCursor
      onClicked: if (root.device) {
        btPanel.activate(root.device)
      }
    }

    Item {
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      height: Math.round(44 * Theme.scale)

      Item {
        id: leadingHost

        anchors.left: parent.left
        anchors.leftMargin: Math.round(12 * Theme.scale)
        anchors.verticalCenter: parent.verticalCenter
        width: children.length > 0 ? children[0].width : 0
        height: children.length > 0 ? children[0].height : 0

        Icon {
          anchors.verticalCenter: parent.verticalCenter
          name: root.device && btPanel ? btPanel.glyphFor(root.device) : "bluetooth"
          color: root.strongText
          font.pixelSize: Theme.iconSizeLarge

          Behavior on color {
            ColorAnimation {
              duration: 220
              easing.type: Easing.OutCubic
            }
          }
        }
      }

      Text {
        anchors.left: leadingHost.right
        anchors.leftMargin: Math.round(10 * Theme.scale)
        anchors.right: actionsRow.left
        anchors.rightMargin: Math.round(8 * Theme.scale)
        anchors.verticalCenter: parent.verticalCenter
        text: root.device && btPanel ? btPanel.nameOf(root.device) : root.itemKey
        color: root.strongText
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.bold: root.isConnected
        elide: Text.ElideRight

        Behavior on color {
          ColorAnimation {
            duration: 220
            easing.type: Easing.OutCubic
          }
        }
      }

      Row {
        id: actionsRow

        anchors.right: parent.right
        anchors.rightMargin: Math.round(8 * Theme.scale)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Math.round(6 * Theme.scale)
        z: 1

        Icon {
          anchors.verticalCenter: parent.verticalCenter
          visible: root.device ? root.device.batteryAvailable : false
          name: root.device && btPanel ? btPanel.batteryGlyph(root.device) : ""
          color: root.mutedText
          font.pixelSize: Theme.fontSize
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: root.device && root.device.batteryAvailable && btPanel ?
            btPanel.batteryPct(root.device) + "%" : ""
          color: root.mutedText
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSizeSmall
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          visible: root.failed
          text: "Failed"
          color: Theme.red
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSizeSmall
          font.bold: true
        }

        Spinner {
          anchors.verticalCenter: parent.verticalCenter
          visible: root.busy && !root.actionsOpen
          running: visible
          color: root.strongText
        }

        IconButton {
          id: pairBtn

          visible: root.device ? !root.isPaired && !root.pairing : false
          anchors.verticalCenter: parent.verticalCenter
          size: Math.round(24 * Theme.scale)
          glyphSize: Math.round(14 * Theme.scale)
          name: "bluetooth-connected"
          iconColor: pairBtn.hovered ? Theme.text : Theme.overlay
          hoverColor: Theme.surfaceHigher
          onClicked: btPanel.requestPair(root.device)
        }

        IconButton {
          id: cancelPairBtn

          visible: root.pairing
          anchors.verticalCenter: parent.verticalCenter
          size: Math.round(24 * Theme.scale)
          glyphSize: Math.round(14 * Theme.scale)
          name: "x"
          iconColor: cancelPairBtn.hovered ? Theme.text : Theme.overlay
          hoverColor: Theme.surfaceHigher
          onClicked: if (root.device) {
            root.pairCancelled = true
            root.device.cancelPair()
          }
        }
      }
    }

    Item {
      visible: root.confirmOpen
      width: parent.width
      anchors.top: parent.top
      anchors.topMargin: Math.round(44 * Theme.scale)
      height: visible ? Math.round(34 * Theme.scale) : 0
      clip: true

      Row {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: Math.round(4 * Theme.scale)
        anchors.leftMargin: Math.round(12 * Theme.scale)
        anchors.rightMargin: Math.round(6 * Theme.scale)
        height: Math.round(20 * Theme.scale)
        spacing: Math.round(4 * Theme.scale)

        Text {
          width: parent.width - Math.round(48 * Theme.scale)
          anchors.verticalCenter: parent.verticalCenter
          text: "Remove " +
            (root.device && btPanel ? btPanel.nameOf(root.device) : root.itemKey) + "?"
          color: Theme.text
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSize
          elide: Text.ElideRight
        }

        IconButton {
          id: confirmCancelBtn

          size: Math.round(20 * Theme.scale)
          glyphSize: Math.round(13 * Theme.scale)
          anchors.verticalCenter: parent.verticalCenter
          name: "x"
          iconColor: confirmCancelBtn.hovered ? Theme.text : Theme.overlay
          hoverColor: Theme.surfaceHigher
          onClicked: if (Date.now() - btPanel.confirmAt >= 300) {
            btPanel.confirmRemove = ""
          }
        }

        IconButton {
          id: confirmCheckBtn

          size: Math.round(20 * Theme.scale)
          glyphSize: Math.round(13 * Theme.scale)
          anchors.verticalCenter: parent.verticalCenter
          name: "check"
          iconColor: Theme.red
          hoverColor: Theme.surfaceHigher
          onClicked: {
            if (Date.now() - btPanel.confirmAt < 300) {
              return
            }
            const device = btPanel.findDevice(btPanel.confirmRemove)
            btPanel.confirmRemove = ""
            if (device) {
              device.forget()
            }
          }
        }
      }
    }

    NetworkBtRowActions {
      id: actionsFlow
      row: root
      btPanel: root.btPanel
    }
  }
}
