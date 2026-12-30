import QtQuick
import "../../services"
import "../../services/notifications"

Item {
  id: root

  width: 0
  height: 0
  property var host

  property alias replace: replaceAnim
  property alias split: splitAnim
  property alias close: closeAnim
  property alias lobeShow: lobeShowAnim
  property alias iconShow: iconShowAnim
  property alias iconHide: iconHideAnim
  property alias iconRetreatFade: iconRetreatFadeAnim
  property alias dockIn: dockInAnim
  property alias dockOut: dockOutAnim
  property alias lobeHide: lobeHideAnim

  SequentialAnimation {
    id: replaceAnim

    onFinished: {
      host.syncSelected()
    }

    NumberAnimation {
      target: host
      property: "swapOpacity"
      to: 0
      duration: 90
      easing.type: Easing.OutCubic
    }

    ScriptAction {
      script: {
        if (Notifs.bannerSelected !== null) {
          host.displayed = host.snapshot(Notifs.bannerSelected)
        }
      }
    }

    NumberAnimation {
      target: host
      property: "swapOpacity"
      to: 1
      duration: 140
      easing.type: Easing.OutCubic
    }
  }

  NumberAnimation {
    id: splitAnim

    target: host
    property: "separation"
    to: 1
    duration: 240
    easing.type: Easing.OutCubic
  }

  NumberAnimation {
    id: closeAnim

    target: host
    property: "separation"
    to: 0
    duration: 140
    easing.type: Easing.OutCubic
  }

  NumberAnimation {
    id: lobeShowAnim

    target: host
    property: "lobeOpacity"
    to: 1
    duration: 120
    easing.type: Easing.OutCubic
  }

  NumberAnimation {
    id: iconShowAnim

    target: host
    property: "iconOpacity"
    to: 1
    duration: 140
    easing.type: Easing.OutCubic
  }

  NumberAnimation {
    id: iconHideAnim

    target: host
    property: "iconOpacity"
    to: 0
    duration: 280
    easing.type: Easing.InOutSine
  }

  NumberAnimation {
    id: iconRetreatFadeAnim

    target: host
    property: "iconOpacity"
    to: 0
    duration: 120
    easing.type: Easing.OutCubic
  }

  NumberAnimation {
    id: dockInAnim

    target: host
    property: "iconDock"
    to: 1
    duration: 140
    easing.type: Easing.OutCubic
  }

  NumberAnimation {
    id: dockOutAnim

    target: host
    property: "iconDock"
    to: 0
    duration: 320
    easing.type: Easing.OutCubic
  }

  SequentialAnimation {
    id: lobeHideAnim

    PauseAnimation {
      duration: 300
    }

    NumberAnimation {
      target: host
      property: "lobeOpacity"
      to: 0
      duration: 100
      easing.type: Easing.OutCubic
    }
  }
}
