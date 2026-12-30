import QtQuick
import "../../theme"

Item {
  id: root

  property var target: null
  property var scaleFn: null

  width: parent.width
  height: root.scaleFn(45)

  Rectangle {
    width: root.scaleFn(35)
    height: root.scaleFn(35)
    radius: root.scaleFn(17.5)
    x: parent.width * 3 / 10 - width / 2
    anchors.verticalCenter: parent.verticalCenter
    opacity: root.target && root.target.canGoPrevious ? 1 : 0
    visible: opacity > 0.01

    Behavior on opacity {
      NumberAnimation {
        duration: 200
        easing.type: Easing.OutCubic
      }
    }

    color: prevHover.containsMouse && root.target && root.target.canGoPrevious
      ? Qt.rgba(1, 1, 1, 0.14)
      : Qt.rgba(1, 1, 1, 0.08)

    Text {
      anchors.centerIn: parent
      text: Icons.get("player-track-prev")
      font.family: Theme.iconFamily
      font.pixelSize: root.scaleFn(17)
      color: Theme.text
    }

    MouseArea {
      id: prevHover

      anchors.fill: parent
      hoverEnabled: true
      enabled: root.target && root.target.canGoPrevious
      cursorShape: Qt.PointingHandCursor
      onClicked: if (root.target) {
        root.target.previous()
      }
    }
  }

  Rectangle {
    width: root.scaleFn(44)
    height: root.scaleFn(44)
    radius: root.scaleFn(22)
    x: parent.width / 2 - width / 2
    anchors.verticalCenter: parent.verticalCenter
    color: playHover.containsMouse ? Qt.lighter(Theme.mauve, 1.15) : Theme.mauve

    Text {
      anchors.centerIn: parent
      text: root.target && root.target.isPlaying
        ? Icons.get("player-pause")
        : Icons.get("player-play")
      font.family: Theme.iconFamily
      font.pixelSize: root.scaleFn(17)
      color: Theme.onAccent
    }

    MouseArea {
      id: playHover

      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: if (root.target) {
        root.target.togglePlaying()
      }
    }
  }

  Rectangle {
    width: root.scaleFn(35)
    height: root.scaleFn(35)
    radius: root.scaleFn(17.5)
    x: parent.width * 7 / 10 - width / 2
    anchors.verticalCenter: parent.verticalCenter
    opacity: root.target && root.target.canGoNext ? 1 : 0
    visible: opacity > 0.01

    Behavior on opacity {
      NumberAnimation {
        duration: 200
        easing.type: Easing.OutCubic
      }
    }

    color: nextHover.containsMouse && root.target && root.target.canGoNext
      ? Qt.rgba(1, 1, 1, 0.14)
      : Qt.rgba(1, 1, 1, 0.08)

    Text {
      anchors.centerIn: parent
      text: Icons.get("player-track-next")
      font.family: Theme.iconFamily
      font.pixelSize: root.scaleFn(17)
      color: Theme.text
    }

    MouseArea {
      id: nextHover

      anchors.fill: parent
      hoverEnabled: true
      enabled: root.target && root.target.canGoNext
      cursorShape: Qt.PointingHandCursor
      onClicked: if (root.target) {
        root.target.next()
      }
    }
  }
}
