import QtQuick
import QtQuick.Effects
import "../../theme"
import "../../components"
import "../../services"
import "../../components/scroll"
import "../../services/music"

Item {
  id: root

  property var panel
  property var listModel

  readonly property ListView listView: queueList
  readonly property SmoothScroll scrollControl: queueScroll
  readonly property DragReorder dragControl: queueDragger

  width: parent.width
  height: parent.height
  x: (1 - root.panel.currentTab) * width

  function s(n) {
    return Math.round(n * Theme.scale)
  }

  Behavior on x {
    NumberAnimation {
      duration: 200
      easing.type: Easing.OutCubic
    }
  }

  DragReorder {
    id: queueDragger

    listView: queueList
    model: root.listModel
    keyRole: "qid"
    rowObjectName: "queueRow"
    rowHeightAt: root.panel.queueRowHeight
    flickable: queueList
    edgeZone: s(48)
    scrollSpeed: s(12)
    onMoved: (qid, target) => Mpd.moveQueueId(qid, target)
  }

  ListView {
    id: queueList

    anchors.fill: parent
    interactive: true
    focus: false
    clip: true
    layer.enabled: true
    layer.effect: MultiEffect {
      maskEnabled: true
      maskSource: queueMask
      maskSpreadAtMin: 1.0
      maskThresholdMin: 0.5
    }
    model: root.listModel
    spacing: 0
    cacheBuffer: s(48)
    boundsBehavior: Flickable.StopAtBounds
    move: Transition {
      enabled: !queueDragger.suppressMove && !root.panel.bulkQueueSync
      NumberAnimation {
        property: "y"
        duration: 220
        easing.type: Easing.OutCubic
      }
    }
    displaced: Transition {
      enabled: !queueDragger.suppressMove && !root.panel.bulkQueueSync
      NumberAnimation {
        property: "y"
        duration: 220
        easing.type: Easing.OutCubic
      }
    }

    delegate: MusicQueueRow {
      panel: root.panel
      dragger: queueDragger
      listWidth: queueList.width
      qid: model.qid
      pos: model.pos
      file: model.file
      title: model.title
      artist: model.artist
      duration: model.duration
    }
  }

  MouseArea {
    anchors.fill: parent
    visible: queueDragger.dragging
    enabled: queueDragger.dragging
    acceptedButtons: Qt.RightButton
    cursorShape: Qt.DragMoveCursor
    z: 10
    onPressed: mouse => {
      if (mouse.button === Qt.RightButton) {
        queueDragger.cancel()
      }
    }
  }

  Text {
    visible: Mpd.queue.length === 0 || root.panel.queueMatchCount === 0
    text: Mpd.queue.length === 0 ? "Queue is empty" : "No matches"
    color: Theme.subtext
    font.family: Theme.fontFamily
    font.pixelSize: s(10)
    anchors.top: parent.top
    anchors.topMargin: s(4)
    anchors.horizontalCenter: parent.horizontalCenter
  }

  Rectangle {
    id: queueMask

    anchors.fill: queueList
    visible: false
    radius: s(8)
    color: "white"
    antialiasing: true
    layer.enabled: true
  }

  SmoothScroll {
    id: queueScroll

    target: queueList
    snapStops: root.panel.queueStops
    snapSlack: s(4)
    anchors.fill: queueList
  }

  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.NoButton
    onWheel: event => {
      if (!queueDragger.dragging) {
        queueScroll.wheel(event)
      }
      event.accepted = true
    }
  }
}
