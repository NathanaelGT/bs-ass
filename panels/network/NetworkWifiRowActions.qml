import QtQuick
import "../../theme"
import "../../components"
import "../../services"

Item {
  id: root

  property var row: null
  property var wifiPanel: null

  readonly property bool hovered: toggleActionBtn.hovered ||
    trashActionBtn.hovered || qrActionBtn.hovered ||
    speedActionBtn.hovered || badgeHover.containsMouse

  visible: row ? row.actionsOpen : false
  width: parent.width
  anchors.top: parent.top
  anchors.topMargin: Math.round(44 * Theme.scale)
  height: visible ? row.actionsHeight : 0
  clip: true
  QrCode {
    id: qrView
    x: Math.round(12 * Theme.scale)
    y: Math.round(12 * Theme.scale)
    width: row ? row.qrSize : 0
    height: row ? row.qrSize : 0
    text: row ? row.qrPayload : ""
    opacity: row && row.qrOpen && row.qrPayload !== "" ? 1 : 0
    Behavior on opacity {
      NumberAnimation {
        duration: row ? row.qrFadeMs : 220
        easing.type: Easing.OutCubic
      }
    }
  }
  Text {
    visible: row ? row.qrMissing : false
    anchors.left: parent.left
    anchors.leftMargin: Math.round(12 * Theme.scale)
    anchors.top: parent.top
    anchors.topMargin: Math.round(12 * Theme.scale)
    width: row ? row.qrSize : 0
    text: "No key"
    color: Theme.overlay
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSizeSmall
    horizontalAlignment: Text.AlignHCenter
    wrapMode: Text.WordWrap
  }
  Item {
    x: Math.round(12 * Theme.scale)
    width: parent.width - Math.round(12 * Theme.scale) - Math.round(6 * Theme.scale)
    height: Math.round(20 * Theme.scale)
    y: Math.round(4 * Theme.scale)
    Row {
      visible: row && row.isConnected && Speedtest.visibleFor(row.itemKey)
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      spacing: Math.round(4 * Theme.scale)
      Icon {
        visible: Speedtest.down >= 0 || (row && row.speedFailed)
        anchors.verticalCenter: parent.verticalCenter
        name: "download"
        color: row ? row.mutedText : Theme.subtext
        font.pixelSize: Theme.fontSizeSmall
      }
      Text {
        anchors.verticalCenter: parent.verticalCenter
        text: row && row.speedFailed ? Speedtest.error :
          (Speedtest.down >= 0 ? Speedtest.text(Speedtest.down) :
            (Speedtest.running ? Speedtest.statusText() : "--"))
        color: row && row.speedFailed ? Theme.red :
          (row ? row.strongText : Theme.text)
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
      }
      Item {
        visible: Speedtest.up >= 0 && row && Speedtest.target === row.itemKey
        anchors.verticalCenter: parent.verticalCenter
        width: Math.round(8 * Theme.scale)
        height: Math.round(8 * Theme.scale)
      }
      Icon {
        visible: Speedtest.up >= 0 && row && Speedtest.target === row.itemKey
        anchors.verticalCenter: parent.verticalCenter
        name: "upload"
        color: row ? row.mutedText : Theme.subtext
        font.pixelSize: Theme.fontSizeSmall
      }
      Text {
        visible: Speedtest.up >= 0 && row && Speedtest.target === row.itemKey
        anchors.verticalCenter: parent.verticalCenter
        text: Speedtest.text(Speedtest.up)
        color: row ? row.strongText : Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
      }
    }
    IconButton {
      id: toggleActionBtn
      visible: row ? !row.busy : false
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      size: Math.round(20 * Theme.scale)
      glyphSize: Math.round(13 * Theme.scale)
      name: row && row.isConnected ? "plug" : "plug-connected"
      iconColor: toggleActionBtn.hovered ?
        (row ? row.hoverText : Theme.text) : Theme.overlay
      hoverColor: row ? row.hoverSurface : Theme.surfaceHigher
      onClicked: {
        if (!row.net) {
          return
        }
        wifiPanel.activating = row.net.name
        wifiPanel.workers.activatingTimer.restart()
        if (row.isConnected) {
          row.net.disconnect()
        } else {
          row.net.connect()
        }
      }
    }
    Spinner {
      anchors.right: parent.right
      anchors.rightMargin: Math.round(2 * Theme.scale)
      anchors.verticalCenter: parent.verticalCenter
      visible: row ? row.busy : false
      running: visible
      color: row ? row.accentText : Theme.primary
    }
    IconButton {
      id: trashActionBtn
      visible: row && row.net ? row.net.known : false
      anchors.right: toggleActionBtn.left
      anchors.rightMargin: Math.round(4 * Theme.scale)
      anchors.verticalCenter: parent.verticalCenter
      size: Math.round(20 * Theme.scale)
      glyphSize: Math.round(13 * Theme.scale)
      name: "trash"
      iconColor: trashActionBtn.hovered ?
        (row ? row.hoverText : Theme.text) : Theme.overlay
      hoverColor: row ? row.hoverSurface : Theme.surfaceHigher
      onClicked: if (row.net) {
        wifiPanel.requestForget(row.net)
      }
    }
    IconButton {
      id: qrActionBtn
      visible: row && row.net ? row.net.known : false
      anchors.right: trashActionBtn.left
      anchors.rightMargin: Math.round(4 * Theme.scale)
      anchors.verticalCenter: parent.verticalCenter
      size: Math.round(20 * Theme.scale)
      glyphSize: Math.round(13 * Theme.scale)
      name: "qrcode"
      iconColor: row && row.qrOpen ? row.accentText :
        (qrActionBtn.hovered ?
          (row ? row.hoverText : Theme.text) : Theme.overlay)
      hoverColor: row ? row.hoverSurface : Theme.surfaceHigher
      onClicked: if (row.net) {
        wifiPanel.toggleSharing(row.net)
      }
      Behavior on iconColor {
        ColorAnimation {
          duration: 220
          easing.type: Easing.OutCubic
        }
      }
    }
    Rectangle {
      id: autoToggleBtn
      visible: row && row.net ? row.net.known : false
      anchors.right: qrActionBtn.left
      anchors.rightMargin: Math.round(4 * Theme.scale)
      anchors.verticalCenter: parent.verticalCenter
      width: Math.round(44 * Theme.scale)
      height: Math.round(20 * Theme.scale)
      radius: height / 2
      color: badgeHover.containsMouse ?
        (row ? row.hoverSurface : Theme.surfaceHigher) : "transparent"
      antialiasing: true
      Text {
        anchors.centerIn: parent
        text: "AUTO"
        color: row && wifiPanel && wifiPanel.autoEnabled(row.itemKey) ?
          row.accentText : Theme.overlay
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        font.bold: row && wifiPanel ? wifiPanel.autoEnabled(row.itemKey) : false
        Behavior on color {
          ColorAnimation {
            duration: 220
            easing.type: Easing.OutCubic
          }
        }
      }
      MouseArea {
        id: badgeHover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: if (row.net) {
          wifiPanel.setAutoConnect(row.itemKey, !wifiPanel.autoEnabled(row.itemKey))
        }
      }
    }
    IconButton {
      id: speedActionBtn
      visible: row ? row.isConnected : false
      anchors.right: autoToggleBtn.left
      anchors.rightMargin: Math.round(4 * Theme.scale)
      anchors.verticalCenter: parent.verticalCenter
      size: Math.round(20 * Theme.scale)
      glyphSize: Math.round(13 * Theme.scale)
      name: "gauge"
      spinning: row ? row.speedActive : false
      iconColor: speedActionBtn.hovered ?
        (row ? row.hoverText : Theme.text) : Theme.overlay
      hoverColor: row ? row.hoverSurface : Theme.surfaceHigher
      onClicked: if (row.net) {
        Speedtest.toggle(row.net.name, wifiPanel.wifiIface())
      }
      onHoveredChanged: if (speedActionBtn.hovered) {
        Speedtest.preload()
      }
    }
  }
}
