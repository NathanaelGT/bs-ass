import QtQuick
import Quickshell
import "../../theme"
import "../../components"
import "../../services"
import "../../services/notifications"

Column {
  id: root

  property var panel
  property var metrics
  property real listWidth: 0

  required property var modelData
  required property int index

  property bool closing: false
  property bool keepHeader: false
  property real collapse: 1
  property int clearDelay: 0
  property var closeTarget: null
  property bool closeDone: false
  property string itemKey: ""

  readonly property var lead: modelData.members[0]
  readonly property bool active: modelData.active
  readonly property bool thumbVisible: metrics.hasThumb(lead)
  readonly property real fullHeight: panel.cardHeights[index] ?? implicitHeight
  readonly property real headerSpace: dayHeader.visible ? dayHeader.height + spacing : 0

  function runCloseTarget() {
    if (closeDone || !closeTarget) {
      return
    }
    closeDone = true
    const members = closeTarget.members
    for (let i = 0; i < members.length; i++) {
      if (members[i].active) {
        members[i].notification.dismiss?.()
      } else {
        NotifStore.removeEntry(members[i].id)
      }
    }
  }

  function resetRow() {
    closeAnim.stop()
    rowClearAnim.stop()
    root.runCloseTarget()
    if (closing) {
      panel.closingCount -= 1
    }
    closing = false
    closeDone = false
    keepHeader = false
    collapse = 1
    closeTarget = null
    opacity = 1
    rowContent.opacity = 1
    notificationSlide.x = 0
    dayHeader.opacity = 1
    itemKey = modelData.key
    root.syncImage()
  }

  function beginClose(actionIndex) {
    const invoking = actionIndex >= 0 && !closing && !panel.clearing
      && root.lead.active
    const willClose = !closing && panel.closingCount === 0 && !panel.clearing
      && !(invoking && modelData.count > 1)
    if (willClose) {
      panel.freezeModel()
    }
    if (invoking) {
      root.lead.notification.actions[actionIndex].invoke()
    }
    if (!willClose) {
      return
    }
    closing = true
    closeDone = false
    closeTarget = modelData
    keepHeader = modelData.firstInDay && !modelData.lastInDay
    panel.closingCount += 1
    panel.closingHeight = height
    panel.closingIndex = index
    closeAnim.start()
  }

  function beginClear(delay) {
    if (closing) {
      return
    }
    clearDelay = delay
    rowClearAnim.start()
  }

  function syncImage() {
    if (!root.lead.active && root.lead.hasImage) {
      NotifStore.requestImage(root.lead.id)
    }
  }

  Component.onDestruction: {
    if (closing) {
      panel.closingCount -= 1
    }
  }

  ListView.onPooled: {
    if (closing) {
      root.runCloseTarget()
      if (!panel.clearing) {
        Qt.callLater(panel.thawModel)
      }
      closing = false
      panel.closingCount -= 1
    }
  }

  ListView.onReused: {
    root.resetRow()
  }

  Component.onCompleted: {
    root.itemKey = modelData.key
    root.syncImage()
  }

  onModelDataChanged: {
    if (root.itemKey === "" || root.itemKey === root.modelData.key) {
      root.syncImage()
      return
    }
    root.resetRow()
  }
  onHeightChanged: if (closing && panel.closingIndex === index) {
    panel.closingHeight = height
  }

  SequentialAnimation {
    id: rowClearAnim

    PauseAnimation {
      duration: root.clearDelay
    }

    ParallelAnimation {
      NumberAnimation {
        target: notificationSlide
        property: "x"
        to: root.width
        duration: panel.clearSlideMs
        easing.type: Easing.InCubic
      }

      NumberAnimation {
        target: root
        property: "opacity"
        to: 0
        duration: panel.clearSlideMs
        easing.type: Easing.InCubic
      }
    }
  }

  SequentialAnimation {
    id: closeAnim

    ParallelAnimation {
      NumberAnimation {
        target: notificationSlide
        property: "x"
        to: root.width
        duration: 180
        easing.type: Easing.InCubic
      }

      NumberAnimation {
        target: rowContent
        property: "opacity"
        to: 0
        duration: 180
        easing.type: Easing.InCubic
      }

      NumberAnimation {
        target: dayHeader
        property: "opacity"
        to: root.keepHeader ? 1 : 0
        duration: 180
        easing.type: Easing.InCubic
      }
    }

    NumberAnimation {
      target: root
      property: "collapse"
      to: 0
      duration: 200
      easing.type: Easing.OutCubic
    }

    ScriptAction {
      script: {
        root.runCloseTarget()
        if (!panel.clearing) {
          Qt.callLater(panel.thawWhenSettled)
        }
      }
    }
  }

  width: root.listWidth
  height: closing ? (keepHeader
    ? Math.max(0, headerSpace + collapse * (fullHeight - headerSpace + Theme.gap)
      - Theme.gap)
    : Math.max(0, collapse * (fullHeight + Theme.gap) - Theme.gap)) : fullHeight
  spacing: metrics.blockGap

  SectionHeader {
    id: dayHeader

    visible: root.modelData ? root.modelData.firstInDay : false
    label: root.modelData ? root.modelData.day : ""
  }

  Column {
    id: rowContent

    transform: Translate {
      id: notificationSlide
    }

    HoverHandler {
      id: cardHover
    }

    width: parent.width
    spacing: metrics.blockGap

    Item {
      width: parent.width
      height: metrics.titleHeight

      Image {
        id: appIcon

        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: Math.round(16 * Theme.scale)
        height: width
        sourceSize: Qt.size(width, height)
        asynchronous: true
        source: Quickshell.iconPath(AppIcons.forNotification(
          root.lead.appIcon, root.lead.desktopEntry, root.lead.appName),
          "dialog-information")
      }

      IconButton {
        id: closeButton

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        size: Math.round(16 * Theme.scale)
        glyphSize: Theme.fontSizeSmall
        name: "x"
        iconColor: Theme.overlay
        opacity: root.active || cardHover.hovered ? 1 : 0
        onClicked: root.beginClose(-1)
      }

      Rectangle {
        id: countChip

        visible: root.modelData.count > 1
        anchors.right: closeButton.left
        anchors.rightMargin: Math.round(8 * Theme.scale)
        anchors.verticalCenter: parent.verticalCenter
        width: countLabel.implicitWidth + Math.round(10 * Theme.scale)
        height: countLabel.implicitHeight + Math.round(2 * Theme.scale)
        radius: height / 2
        color: Theme.surfaceHigher

        Text {
          id: countLabel

          anchors.centerIn: parent
          text: root.modelData.count
          color: Theme.subtext
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSizeSmall
        }
      }

      Text {
        id: appName

        anchors.left: appIcon.right
        anchors.leftMargin: Math.round(6 * Theme.scale)
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, parent.width * 0.4)
        text: root.lead.appName
        color: Theme.subtext
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        elide: Text.ElideRight
      }

      Text {
        id: threadName

        anchors.left: appName.right
        anchors.leftMargin: Math.round(6 * Theme.scale)
        anchors.right: countChip.visible ? countChip.left : closeButton.left
        anchors.rightMargin: Math.round(6 * Theme.scale)
        anchors.verticalCenter: parent.verticalCenter
        text: root.lead.summary
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        font.bold: true
        elide: Text.ElideRight
      }
    }

    NotificationCard {
      row: root
      metrics: root.metrics
    }
  }
}
