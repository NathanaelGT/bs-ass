import QtQuick
import "../../theme"
import "../../components"
import "../../services"
import "../../services/music"

Item {
  id: root

  property var panel

  width: parent.width
  height: s(45)
  implicitHeight: visible ? height : 0
  visible: Mpd.connected

  function s(n) {
    return Math.round(n * Theme.scale)
  }

  Rectangle {
    width: s(35)
    height: s(35)
    radius: s(17.5)
    x: 0
    anchors.verticalCenter: parent.verticalCenter
    color: Mpd.weightedRandom
      ? Theme.mauve
      : (shuffleHover.containsMouse ? Theme.surface : "transparent")

    Text {
      anchors.centerIn: parent
      text: Icons.get("arrows-shuffle")
      font.family: Theme.iconFamily
      font.pixelSize: s(17)
      color: Mpd.weightedRandom ? Theme.onAccent : Theme.text
    }

    MouseArea {
      id: shuffleHover

      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: Mpd.setRandomWeighted(!Mpd.weightedRandom)
    }
  }

  Rectangle {
    width: s(35)
    height: s(35)
    radius: s(17.5)
    x: parent.width * 3 / 10 - width / 2
    anchors.verticalCenter: parent.verticalCenter
    color: prevHover.containsMouse ? Theme.surfaceHigher : Theme.surface

    Text {
      anchors.centerIn: parent
      text: Icons.get("player-track-prev")
      font.family: Theme.iconFamily
      font.pixelSize: s(17)
      color: Theme.text
    }

    MouseArea {
      id: prevHover

      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: Mpd.prev(root.panel.screenId)
    }
  }

  Rectangle {
    width: s(44)
    height: s(44)
    radius: s(22)
    x: parent.width / 2 - width / 2
    anchors.verticalCenter: parent.verticalCenter
    color: playHover.containsMouse ? Qt.lighter(Theme.mauve, 1.15) : Theme.mauve

    Text {
      anchors.centerIn: parent
      text: root.panel.playing ? Icons.get("player-pause") : Icons.get("player-play")
      font.family: Theme.iconFamily
      font.pixelSize: s(17)
      color: Theme.onAccent
    }

    MouseArea {
      id: playHover

      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: Mpd.toggle(root.panel.screenId)
    }
  }

  Rectangle {
    width: s(35)
    height: s(35)
    radius: s(17.5)
    x: parent.width * 7 / 10 - width / 2
    anchors.verticalCenter: parent.verticalCenter
    color: nextHover.containsMouse ? Theme.surfaceHigher : Theme.surface

    Text {
      anchors.centerIn: parent
      text: Icons.get("player-track-next")
      font.family: Theme.iconFamily
      font.pixelSize: s(17)
      color: Theme.text
    }

    MouseArea {
      id: nextHover

      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: Mpd.next(root.panel.screenId)
    }
  }

  Rectangle {
    width: s(35)
    height: s(35)
    radius: s(17.5)
    x: parent.width - width
    anchors.verticalCenter: parent.verticalCenter
    color: Mpd.repeat
      ? Theme.mauve
      : (repeatHover.containsMouse ? Theme.surface : "transparent")

    Text {
      anchors.centerIn: parent
      text: Mpd.single ? Icons.get("repeat-once") : Icons.get("repeat")
      font.family: Theme.iconFamily
      font.pixelSize: s(17)
      color: Mpd.repeat ? Theme.onAccent : Theme.text
    }

    MouseArea {
      id: repeatHover

      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: Mpd.setRepeatCycle()
    }
  }
}
