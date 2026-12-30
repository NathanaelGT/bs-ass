import QtQuick
import "../../theme"
import "../../services"
import "../../services/music"

Item {
  id: root

  property var panel

  width: parent.width
  height: s(10) + seekTrack.height + s(4) + elapsedText.implicitHeight
  implicitHeight: visible ? height : 0
  visible: Mpd.connected && Mpd.song !== null

  function s(n) {
    return Math.round(n * Theme.scale)
  }

  Text {
    id: elapsedText

    anchors.left: parent.left
    anchors.top: seekTrack.bottom
    anchors.topMargin: s(4)
    text: root.panel.fmtTime(
      root.panel.seeking ? root.panel.seekPreview * Mpd.duration : Mpd.elapsed
    )
    color: Theme.subtext
    font.family: "monospace"
    font.pixelSize: s(10)
  }

  Text {
    anchors.right: parent.right
    anchors.top: seekTrack.bottom
    anchors.topMargin: s(4)
    text: root.panel.fmtTime(Mpd.duration)
    color: Theme.subtext
    font.family: "monospace"
    font.pixelSize: s(10)
  }

  Rectangle {
    id: seekTrack

    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.topMargin: s(10)
    height: s(5)
    radius: height / 2
    color: Theme.surface

    Rectangle {
      width: Math.round(
        (seekTrack.width - seekKnob.width)
          * (root.panel.seeking ? root.panel.seekPreview : root.panel.seekFraction)
          + seekKnob.width / 2
      )
      height: parent.height
      radius: parent.radius
      color: Theme.mauve

      Behavior on width {
        enabled: !root.panel.seeking
        NumberAnimation {
          duration: 300
          easing.type: Easing.OutCubic
        }
      }
    }

    Rectangle {
      id: seekKnob

      x: Math.round(
        (seekTrack.width - width)
          * (root.panel.seeking ? root.panel.seekPreview : root.panel.seekFraction)
      )
      y: Math.round((seekTrack.height - height) / 2)
      width: s(11)
      height: s(11)
      radius: width / 2
      color: Theme.text

      Behavior on x {
        enabled: !root.panel.seeking
        NumberAnimation {
          duration: 300
          easing.type: Easing.OutCubic
        }
      }
    }

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.PointingHandCursor
      onPositionChanged: mouse => {
        if (pressed) {
          root.panel.previewSeek(mouse.x / seekTrack.width)
        }
      }
      onPressed: mouse => {
        root.panel.previewSeek(mouse.x / seekTrack.width)
      }
      onReleased: root.panel.commitSeek()
    }
  }
}
