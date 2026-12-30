import QtQuick
import "../../theme"

Item {
  id: root

  property var target: null
  property bool seeking: false
  property real seekPreview: 0
  property real seekFraction: 0
  property real localPosition: 0
  property var scaleFn: null
  property var fmtTime: null

  signal seekPressed(real fraction)
  signal seekReleased
  signal seekClicked(real fraction)
  signal seekDragged(real fraction)
  signal seekWheeled(real angleDelta)

  width: parent.width
  height: seekTrack.height + root.scaleFn(4) + elapsedText.implicitHeight
  visible: root.target && root.target.positionSupported
    && root.target.lengthSupported && root.target.length > 0
  implicitHeight: visible ? height : 0

  Text {
    id: elapsedText

    anchors.left: parent.left
    anchors.top: seekTrack.bottom
    anchors.topMargin: root.scaleFn(4)
    text: root.target
      ? root.fmtTime(root.seeking
        ? root.seekPreview * root.target.length
        : root.localPosition)
      : ""
    color: Theme.subtext
    font.family: "monospace"
    font.pixelSize: root.scaleFn(10)
  }

  Text {
    anchors.right: parent.right
    anchors.top: seekTrack.bottom
    anchors.topMargin: root.scaleFn(4)
    text: root.target ? root.fmtTime(root.target.length) : ""
    color: Theme.subtext
    font.family: "monospace"
    font.pixelSize: root.scaleFn(10)
  }

  Rectangle {
    id: seekTrack

    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    height: root.scaleFn(5)
    radius: height / 2
    color: Theme.surfaceHigh

    Rectangle {
      width: Math.round((seekTrack.width - seekKnob.width) *
        (root.seeking ? root.seekPreview : root.seekFraction) +
        seekKnob.width / 2)
      height: parent.height
      radius: parent.radius
      color: Theme.mauve

      Behavior on width {
        enabled: !root.seeking
        NumberAnimation {
          duration: 300
          easing.type: Easing.OutCubic
        }
      }
    }

    Rectangle {
      id: seekKnob

      x: Math.round((seekTrack.width - width) *
        (root.seeking ? root.seekPreview : root.seekFraction))
      y: Math.round((seekTrack.height - height) / 2)
      width: root.scaleFn(11)
      height: root.scaleFn(11)
      radius: width / 2
      color: Theme.text

      Behavior on x {
        enabled: !root.seeking
        NumberAnimation {
          duration: 300
          easing.type: Easing.OutCubic
        }
      }
    }

    MouseArea {
      anchors.fill: parent
      enabled: root.target && root.target.canSeek
      cursorShape: Qt.PointingHandCursor
      onClicked: mouse => {
        root.seekClicked(mouse.x / seekTrack.width)
      }
      onPositionChanged: mouse => {
        if (pressed) {
          root.seekDragged(mouse.x / seekTrack.width)
        }
      }
      onPressed: mouse => {
        root.seekPressed(mouse.x / seekTrack.width)
      }
      onReleased: {
        root.seekReleased()
      }
      onWheel: e => {
        root.seekWheeled(e.angleDelta.y)
        e.accepted = true
      }
    }
  }
}
