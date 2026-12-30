import QtQuick
import Quickshell
import Quickshell.Networking
import "../../theme"
import "../../components"
import "../../services"

Item {
  property var wifiPanel: null
  property var sectionList: null
  id: root
  objectName: "wifiRow"
  required property string key
  required property string kind
  required property string section
  required property string label
  required property string itemKey
  required property bool active
  readonly property var net: root.isLabel || !wifiPanel ? null :
    wifiPanel.findNetwork(root.itemKey)
  readonly property bool isLabel: root.kind === "label"
  readonly property bool isConnected: root.net ? root.net.connected : root.active
  readonly property bool pwOpen: !root.isLabel && !!wifiPanel &&
    wifiPanel.pending !== "" && wifiPanel.pending === root.itemKey
  readonly property bool confirmOpen: !root.isLabel && !!wifiPanel &&
    wifiPanel.confirmForget !== "" && wifiPanel.confirmForget === root.itemKey
  readonly property bool actionsOpen: !root.isLabel && !!wifiPanel &&
    wifiPanel.expanded !== "" && wifiPanel.expanded === root.itemKey &&
    !root.pwOpen && !root.confirmOpen
  readonly property bool changing: root.net ? root.net.stateChanging : false
  readonly property bool busy: root.changing ||
    (!root.isLabel && !!wifiPanel && wifiPanel.activating !== "" &&
      wifiPanel.activating === root.itemKey)
  onChangingChanged: {
    if (root.changing && !root.isLabel && wifiPanel.activating === root.itemKey) {
      wifiPanel.activating = ""
    }
    if (!root.changing && !wifiPanel.interacting) {
      wifiPanel.rebuildSortStrength()
    }
  }
  Connections {
    target: root.net
    function onConnectionFailed(reason) {
      if (wifiPanel.pskAttempt !== root.itemKey && wifiPanel.activating !== root.itemKey) {
        return
      }
      wifiPanel.pskAttempt = ""
      wifiPanel.activating = ""
      wifiPanel.workers.activatingTimer.stop()
      Quickshell.execDetached([
        "notify-send", "-a", "opencode", "-u", "normal", "opencode",
        "Wi-Fi: connection to " + root.itemKey + " failed (" +
          ConnectionFailReason.toString(reason) + ")"
      ])
    }
  }
  readonly property var passwordEditor: passwordFlow.editor
  readonly property bool highlighted: root.isConnected ||
    headerMouse.containsMouse || cardHover.containsMouse ||
    passwordFlow.hovered || confirmFlow.hovered || actionsFlow.hovered
  readonly property bool shown: root.isLabel ? true :
    (sectionList ? sectionList.isExpanded(root.section) : false)
  readonly property int qrSize: Math.round(root.width * 0.5)
  readonly property bool qrOpen: !root.isLabel && root.actionsOpen &&
    !!wifiPanel && wifiPanel.sharing === root.itemKey
  readonly property string qrPayload: root.isLabel || !wifiPanel ? "" :
    wifiPanel.qrPayload(root.itemKey)
  readonly property bool qrLoading: root.qrOpen && root.net && !!wifiPanel ?
    (wifiPanel.qrHasPassword(root.net) && !wifiPanel.pskLoaded(root.itemKey)) : false
  readonly property bool qrMissing: root.qrOpen && !root.qrLoading && root.qrPayload === ""
  readonly property bool speedActive: Speedtest.running && Speedtest.target === root.itemKey
  readonly property bool speedFailed: Speedtest.error !== "" && Speedtest.target === root.itemKey
  readonly property int qrFadeMs: 220
  property bool qrExpanded: false
  onQrOpenChanged: {
    if (root.qrOpen) {
      qrCollapseTimer.stop()
      root.qrExpanded = true
    } else {
      qrCollapseTimer.restart()
    }
  }
  Component.onCompleted: if (root.qrOpen) {
    root.qrExpanded = true
  }
  readonly property int actionsHeight: root.qrExpanded ?
    root.qrSize + Math.round(24 * Theme.scale) : Math.round(34 * Theme.scale)
  readonly property int extraHeight: (root.pwOpen || root.confirmOpen) ?
    Math.round(34 * Theme.scale) : (root.actionsOpen ? root.actionsHeight : 0)
  function revealRow() {
    if (!wifiPanel || !sectionList) {
      return
    }
    wifiPanel.ensureVisible(sectionList.y + root.y, Math.round(44 * Theme.scale) + root.extraHeight)
  }
  onPwOpenChanged: if (root.pwOpen) {
    Qt.callLater(root.revealRow)
    revealTimer.restart()
  }
  onConfirmOpenChanged: if (root.confirmOpen) {
    Qt.callLater(root.revealRow)
    revealTimer.restart()
  }
  onActionsOpenChanged: if (root.actionsOpen) {
    Qt.callLater(root.revealRow)
    revealTimer.restart()
  }
  Timer {
    id: revealTimer
    interval: 240
    onTriggered: root.revealRow()
  }
  readonly property color cardColor: root.qrOpen ? Theme.qrSurface :
    (root.highlighted ? Theme.surfaceHigh : Theme.surface)
  readonly property color hoverSurface: root.qrOpen ? Theme.qrHover : Theme.surfaceHigher
  readonly property color strongText: root.qrOpen ? Theme.crust :
    (root.isConnected ? Theme.primary : Theme.text)
  readonly property color mutedText: root.qrOpen ? Theme.overlay : Theme.subtext
  readonly property color accentText: root.qrOpen ? Theme.crust : Theme.primary
  readonly property color hoverText: root.qrOpen ? Theme.crust : Theme.text
  width: sectionList ? sectionList.width : 0
  height: root.shown ?
    (root.isLabel ? Math.round(20 * Theme.scale) :
      Math.round(44 * Theme.scale) + root.extraHeight) : 0
  opacity: root.shown ? 1 : 0
  clip: true
  Behavior on height {
    enabled: wifiPanel.geometrySettled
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
  Timer {
    id: qrCollapseTimer
    interval: root.qrFadeMs
    onTriggered: root.qrExpanded = false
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
      cursorShape: Qt.PointingHandCursor
      onClicked: if (root.net) {
        wifiPanel.activate(root.net)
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
          name: root.net && wifiPanel ? wifiPanel.glyphFor(root.net) : "wifi"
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
        text: root.net ? root.net.name : root.itemKey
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
          visible: root.net && wifiPanel ? wifiPanel.secured(root.net) : false
          name: "lock"
          color: Theme.overlay
          font.pixelSize: Theme.fontSize
        }
        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: root.net && wifiPanel ? wifiPanel.signalPct(root.net) + "%" : ""
          color: root.mutedText
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSizeSmall
          Behavior on color {
            ColorAnimation {
              duration: 220
              easing.type: Easing.OutCubic
            }
          }
        }
        Spinner {
          anchors.verticalCenter: parent.verticalCenter
          visible: root.busy && !root.actionsOpen
          running: visible
          color: root.accentText
        }
      }
    }
    NetworkWifiRowPassword {
      id: passwordFlow
      row: root
      wifiPanel: root.wifiPanel
    }
    NetworkWifiRowConfirm {
      id: confirmFlow
      row: root
      wifiPanel: root.wifiPanel
    }
    NetworkWifiRowActions {
      id: actionsFlow
      row: root
      wifiPanel: root.wifiPanel
    }
  }
}
