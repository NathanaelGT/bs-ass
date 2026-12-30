import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Notifications
import "../../theme"
import "../../components"
import "../../services"
import "../../services/notifications"

Item {
  id: root

  anchors.fill: parent
  property var host

  readonly property real rightLobeOpacity: rightLobe.opacity

  function shakeIcon() {
    iconShakeAnim.restart()
  }

  Item {
    id: rightLobe

    x: host.bellWidth + host.centerGap - Theme.shadowPad
    y: host.pillY - Theme.shadowPad
    width: Math.max(0, host.blobWidth - host.bellWidth - host.centerGap) + Theme.shadowPad * 2
    height: Theme.capsuleThickness + host.expand + Theme.shadowPad * 2
    opacity: host.lobeOpacity
    visible: opacity > 0
    layer.enabled: true
    layer.effect: MultiEffect {
      maskEnabled: true
      maskSource: rightLobeMask
      maskSpreadAtMin: 1.0
      maskThresholdMin: 0.5
    }

    Rectangle {
      id: rightLobeSurface

      x: Theme.shadowPad
      y: Theme.shadowPad
      width: Math.max(0, host.blobWidth - host.bellWidth - host.centerGap)
      height: Theme.capsuleThickness + host.expand
      radius: Theme.capsuleRadius
      topLeftRadius: host.innerRadius
      bottomLeftRadius: host.innerRadius
      color: host.hovered ? Theme.capsuleHover : Theme.capsuleFill
      antialiasing: true
      visible: false

      Behavior on color {
        ColorAnimation {
          duration: 120
        }
      }
    }

    PanelShadow {
      shadowSource: rightLobeSurface
      shadowOpacity: Theme.shadowOpacity * (1 - host.separation)
    }

    Item {
      id: rightLobeMask

      anchors.fill: parent
      visible: false
      layer.enabled: true

      Rectangle {
        x: 0
        y: 0
        width: parent.width
        height: Theme.shadowPad
        color: "white"
      }

      Rectangle {
        x: 0
        y: Theme.shadowPad + rightLobeSurface.height
        width: parent.width
        height: Theme.shadowPad
        color: "white"
      }

      Rectangle {
        x: Theme.shadowPad
        y: Theme.shadowPad
        width: parent.width - Theme.shadowPad
        height: rightLobeSurface.height
        color: "white"
      }
    }
  }

  ClockFace {
    id: retreatClock

    x: host.bellWidth + host.centerGap
    y: host.pillY
    width: host.clockWidth
    height: Theme.capsuleThickness
    visible: Notifs.bannerPhase === "retreating"
    opacity: host.separation
  }

  Image {
    id: dockIcon

    x: host.iconRestLeft + (host.pad - host.iconRestLeft) * host.iconDock
    y: host.pillY + (Theme.capsuleThickness - Theme.bannerIconSize) / 2 + host.headerDrop
    width: Theme.bannerIconSize
    height: width
    opacity: host.iconOpacity
    visible: opacity > 0
    sourceSize: Qt.size(width, height)
    source: host.appIconSource !== "" ? host.appIconSource : host.lastIcon

    Behavior on y {
      NumberAnimation {
        duration: 320
        easing.type: Easing.OutCubic
      }
    }
  }

  Rectangle {
    id: criticalBorder

    x: 0
    y: host.pillY
    width: host.blobWidth
    height: Theme.capsuleThickness + host.expand
    radius: Theme.capsuleRadius
    color: "transparent"
    border.width: host.critical ? 1 : 0
    border.color: Theme.red
    opacity: host.open && host.critical ? 1 - host.separation : 0
    antialiasing: true
  }

  MouseArea {
    id: detailMouse

    x: 0
    y: host.pillY + Theme.capsuleThickness
    width: host.blobWidth
    height: Math.max(0, host.expand)
    enabled: host.open && host.detailOpen
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    onClicked: e => e.button === Qt.LeftButton ? host.openNotifications()
      : e.button === Qt.RightButton ? Notifs.dismissBannerSelected()
      : Notifs.dismissAll()
  }

  Item {
    id: compactArea

    x: host.compactLeft
    y: host.pillY + host.headerDrop
    width: host.compactWidth
    height: Theme.capsuleThickness
    opacity: (Notifs.bannerPhase === "compact"
      || Notifs.bannerPhase === "expanded") ? host.swapOpacity : 0

    Behavior on opacity {
      NumberAnimation {
        duration: 140
        easing.type: Easing.OutCubic
      }
    }

    Behavior on y {
      NumberAnimation {
        duration: 320
        easing.type: Easing.OutCubic
      }
    }

    Item {
      width: parent.width
      height: Math.max(summaryLabel.implicitHeight, appTag.implicitHeight)
      anchors.verticalCenter: parent.verticalCenter

      Text {
        id: summaryLabel

        anchors.left: parent.left
        anchors.right: appTag.left
        anchors.rightMargin: Math.round(8 * Theme.scale)
        anchors.verticalCenter: parent.verticalCenter
        text: host.displayed !== null ? host.displayed.summary : ""
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.bold: true
        elide: Text.ElideRight
      }

      Text {
        id: appTag

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, Math.round(parent.width * 0.4))
        text: host.displayed !== null ? (host.count > 1
          ? host.count + " new" : host.displayed.appName) : ""
        color: host.displayed !== null
        && host.displayed.urgency === NotificationUrgency.Critical
        ? Theme.red : Theme.primary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        elide: Text.ElideRight
      }
    }

    MouseArea {
      anchors.fill: parent
      enabled: host.open && (Notifs.bannerPhase === "compact" || Notifs.bannerPhase === "expanded")
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
      onClicked: e => e.button === Qt.LeftButton
        ? (Notifs.bannerPhase === "compact"
          ? Notifs.expandBannerNow() : host.openNotifications())
        : e.button === Qt.RightButton ? Notifs.dismissBannerSelected()
        : Notifs.dismissAll()
    }
  }

  SequentialAnimation {
    id: iconShakeAnim

    NumberAnimation {
      target: dockIcon
      property: "rotation"
      to: -13
      duration: 60
      easing.type: Easing.OutCubic
    }

    NumberAnimation {
      target: dockIcon
      property: "rotation"
      to: 11
      duration: 90
      easing.type: Easing.InOutSine
    }

    NumberAnimation {
      target: dockIcon
      property: "rotation"
      to: -8
      duration: 90
      easing.type: Easing.InOutSine
    }

    NumberAnimation {
      target: dockIcon
      property: "rotation"
      to: 5
      duration: 85
      easing.type: Easing.InOutSine
    }

    NumberAnimation {
      target: dockIcon
      property: "rotation"
      to: -2
      duration: 75
      easing.type: Easing.InOutSine
    }

    NumberAnimation {
      target: dockIcon
      property: "rotation"
      to: 0
      duration: 60
      easing.type: Easing.OutCubic
    }
  }
}
