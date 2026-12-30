import QtQuick
import "../../theme"
import "../../components"
import "../../services"
import "../../components/scroll"

Item {
  id: root

  property var panel
  property var metrics
  property alias list: notificationList
  property alias scroll: notifScroll

  ListView {
    id: notificationList
    visible: root.panel.displayItems.length > 0
    anchors.fill: parent
    model: root.panel.displayItems
    spacing: Theme.gap
    reuseItems: true
    clip: true
    cacheBuffer: 0
    interactive: contentHeight > height
    boundsBehavior: Flickable.StopAtBounds

    delegate: NotificationRow {
      panel: root.panel
      metrics: root.metrics
      listWidth: notificationList.width
    }
  }

  TopCutCorners {
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    visible: notifScroll.rowPosition > 0
    color: root.panel.contentColor
    z: 100
  }

  SmoothScroll {
    id: notifScroll

    target: notificationList
    rowHeights: root.panel.scrollRowHeights
    anchors.fill: notificationList
  }

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.NoButton
    onWheel: event => {
      notifScroll.wheel(event)
      event.accepted = true
    }
  }
}
