import QtQuick
import "../../theme"
import "../../components"
import "../../services"
import "../../services/music"

Item {
  id: root

  property var panel
  property var dragger
  property real listWidth: 0
  property int qid: 0
  property int pos: 0
  property string file: ""
  property string title: ""
  property string artist: ""
  property real duration: 0

  objectName: "queueRow"
  readonly property string dragKey: qid
  readonly property alias rowCard: queueRow
  width: root.listWidth
  height: root.panel.matchesSearch(title, artist) ? (queueRow.height + s(4)) : 0
  visible: root.panel.matchesSearch(title, artist)
  z: queueRow.dragging || queueRow.settling ? 2 : 0

  function s(n) {
    return Math.round(n * Theme.scale)
  }

  Behavior on height {
    NumberAnimation {
      duration: 150
      easing.type: Easing.OutCubic
    }
  }
  Behavior on opacity {
    NumberAnimation {
      duration: 150
      easing.type: Easing.OutCubic
    }
  }

  Rectangle {
    id: deleteReveal

    readonly property real openAmount: Math.max(0, -queueRow.swipeX)

    x: parent.width - width
    width: queueRow.height + s(12)
    height: queueRow.height
    radius: s(8)
    color: Theme.red
    visible: deleteReveal.openAmount > 0.5
    antialiasing: true

    Rectangle {
      id: deleteButton

      width: s(28)
      height: s(28)
      radius: width / 2
      color: Theme.base
      anchors.right: parent.right
      anchors.rightMargin: (parent.height - width) / 2
      anchors.verticalCenter: parent.verticalCenter
      opacity: Math.max(0, Math.min(1, (deleteReveal.openAmount - s(8)) / s(16)))
      visible: opacity > 0
      antialiasing: true

      Behavior on opacity {
        NumberAnimation {
          duration: 150
          easing.type: Easing.OutCubic
        }
      }

      Text {
        anchors.centerIn: parent
        text: Icons.get("trash")
        font.family: Theme.iconFamily
        font.pixelSize: s(13)
        color: Theme.red
      }

      MouseArea {
        id: removeMouse

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: Mpd.deleteQueueId(root.qid)
      }
    }
  }

  Rectangle {
    id: queueRow

    property bool dragging: root.dragger.dragging && root.dragger.dragKey === root.dragKey
    property bool settling: root.dragger.settling && root.dragger.settleKey === root.dragKey
    property real dragDelta: root.dragger.dragDelta
    property real dropShift: root.dragger.dropShift
    property real previewShift: root.dragger.previewForKey(root.dragKey)
    property bool snapPreview: root.dragger.snapPreview
    readonly property bool rowHover: qHover.containsMouse || gripMouse.containsMouse
    property bool revealed: false
    property bool gestureActive: false
    property bool wasGesture: false
    property real revealWidth: height
    property real swipeX: revealed ? -revealWidth : 0
    property real gesturePressX: 0
    property real gestureLastX: 0
    property real gesturePrevX: 0
    property real gestureLastT: 0
    property real gesturePrevT: 0

    function gesturePress(x) {
      gestureActive = false
      wasGesture = false
      gesturePressX = gestureLastX = gesturePrevX = x
      gestureLastT = gesturePrevT = Date.now()
    }

    function gestureMove(x) {
      const now = Date.now()
      gesturePrevX = gestureLastX
      gesturePrevT = gestureLastT
      gestureLastX = x
      gestureLastT = now
      const dx = x - gesturePressX
      if (!gestureActive && Math.abs(dx) > s(6)) {
        gestureActive = true
        wasGesture = true
      }
      if (gestureActive) {
        swipeX = Math.max(-revealWidth, Math.min(0, (revealed ? -revealWidth : 0) + dx))
      }
    }

    function gestureRelease() {
      if (!gestureActive) {
        return
      }
      const still = Date.now() - gestureLastT > 80
      const dt = Math.max(1, gestureLastT - gesturePrevT)
      const velocity = (gestureLastX - gesturePrevX) / dt
      const open = !still && velocity < 0
      gestureActive = false
      revealed = open
      swipeX = open ? -revealWidth : 0
    }

    function gestureCancel() {
      gestureActive = false
      wasGesture = false
      swipeX = revealed ? -revealWidth : 0
    }

    Behavior on swipeX {
      enabled: !queueRow.gestureActive
      NumberAnimation {
        duration: 200
        easing.type: Easing.OutCubic
      }
    }

    width: parent.width
    height: s(44)
    radius: s(8)
    color: (Mpd.song && Mpd.song.id === root.qid) || rowHover
      ? Theme.surfaceHigh
      : Theme.surface
    opacity: queueRow.dragging || queueRow.settling ? 0.5 : 1
    layer.enabled: queueRow.dragging || queueRow.settling
    antialiasing: true
    clip: true

    transform: [
      Translate {
        y: queueRow.settling
          ? queueRow.dropShift
          : (queueRow.dragging ? queueRow.dragDelta : 0)
      },
      Translate {
        y: queueRow.dragging ? 0 : queueRow.previewShift

        Behavior on y {
          enabled: !queueRow.snapPreview
          NumberAnimation {
            duration: 180
            easing.type: Easing.OutCubic
          }
        }
      },
      Translate {
        x: queueRow.swipeX
      }
    ]

    MouseArea {
      id: qHover

      anchors.fill: parent
      hoverEnabled: true
      onPressed: mouse => queueRow.gesturePress(
        qHover.mapToItem(null, mouse.x, mouse.y).x
      )
      onPositionChanged: mouse => {
        if (pressed) {
          queueRow.gestureMove(qHover.mapToItem(null, mouse.x, mouse.y).x)
        }
      }
      onReleased: queueRow.gestureRelease()
      onCanceled: queueRow.gestureCancel()
      onDoubleClicked: {
        if (queueRow.wasGesture || queueRow.revealed) {
          return
        }
        Mpd.playQueueId(root.qid, root.panel.screenId)
      }
    }

    Row {
      anchors.fill: parent
      anchors.leftMargin: s(8)
      anchors.rightMargin: s(3)
      spacing: s(8)

      Row {
        id: numGroup

        spacing: s(4)
        anchors.verticalCenter: parent.verticalCenter

        Text {
          text: Mpd.song && Mpd.song.id === root.qid
            ? Icons.get("player-play")
            : String(root.pos + 1)
          font.family: Mpd.song && Mpd.song.id === root.qid
            ? Theme.iconFamily
            : "monospace"
          font.pixelSize: s(10)
          color: Mpd.song && Mpd.song.id === root.qid ? Theme.mauve : Theme.subtext
          width: s(18)
          horizontalAlignment: Text.AlignHCenter
          anchors.verticalCenter: parent.verticalCenter
        }

        TrackThumb {
          file: root.file
          anchors.verticalCenter: parent.verticalCenter
        }
      }

      Column {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - numGroup.width - trailing.width - s(19)

        Text {
          width: parent.width
          text: root.title
          color: Mpd.song && Mpd.song.id === root.qid ? Theme.mauve : Theme.text
          font.family: Theme.fontFamily
          font.pixelSize: s(10)
          font.bold: Mpd.song && Mpd.song.id === root.qid
          elide: Text.ElideRight
        }

        Text {
          width: parent.width
          text: root.artist.length > 0 ? root.artist : "Unknown artist"
          color: Theme.subtext
          font.family: Theme.fontFamily
          font.pixelSize: s(9)
          elide: Text.ElideRight
        }
      }

      Item {
        id: trailing

        width: timeText.width + s(4) + grip.width
        height: s(24)
        anchors.verticalCenter: parent.verticalCenter

        Text {
          id: timeText

          anchors.right: grip.left
          anchors.rightMargin: s(4)
          anchors.verticalCenter: parent.verticalCenter
          text: Mpd.fmtTime(root.duration)
          font.family: "monospace"
          font.pixelSize: s(9)
          color: Theme.subtext
        }

        Rectangle {
          id: grip

          objectName: "queueGrip"

          width: s(24)
          height: s(24)
          radius: width / 2
          color: gripMouse.containsMouse ? Theme.surfaceHigher : "transparent"
          antialiasing: true
          anchors.right: parent.right
          anchors.rightMargin: 0
          anchors.verticalCenter: parent.verticalCenter

          Icon {
            anchors.centerIn: parent
            name: "grip-vertical"
            color: queueRow.dragging ? Theme.primary : Theme.subtext
            font.pixelSize: s(13)
          }

          MouseArea {
            id: gripMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.DragMoveCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            preventStealing: true
            onPressed: mouse => {
              if (mouse.button === Qt.RightButton) {
                root.dragger.cancel()
                return
              }
              root.dragger.begin(
                root.qid,
                gripMouse.mapToItem(null, mouse.x, mouse.y).y
              )
            }
            onPositionChanged: mouse => root.dragger.update(
              gripMouse.mapToItem(null, mouse.x, mouse.y).y
            )
            onReleased: mouse => {
              if (mouse.button === Qt.LeftButton) {
                root.dragger.end()
              }
            }
            onCanceled: root.dragger.cancel()
          }
        }
      }
    }
  }
}
