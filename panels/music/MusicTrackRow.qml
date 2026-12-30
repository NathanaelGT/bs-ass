import QtQuick
import "../../theme"
import "../../components"
import "../../services"
import "../../services/music"

Rectangle {
  id: root

  property var panel
  property real listWidth: 0
  property int num: 0
  property string path: ""

  readonly property var entry: root.panel.trackEntry(root.path) || ({
      path: root.path,
      name: "",
      title: "",
      artist: "",
      duration: 0
    })
  readonly property bool isCurrent: Mpd.song ? Mpd.song.file === root.entry.path : false
  readonly property bool rowHovered: trackHover.containsMouse
    || trackFavHover.containsMouse
    || trackPinHover.containsMouse
    || trackAddHover.containsMouse

  width: root.listWidth
  height: s(44)
  radius: s(8)
  color: root.isCurrent || root.rowHovered ? Theme.surfaceHigh : Theme.surface

  function s(n) {
    return Math.round(n * Theme.scale)
  }

  MouseArea {
    id: trackHover

    anchors.fill: parent
    hoverEnabled: true
    onDoubleClicked: {
      if (root.panel.searching) {
        root.panel.playSearchFrom(root.entry)
      } else if (root.panel.inCollection) {
        if (root.panel.browsePath === "pinned") {
          Mpd.playPinned(root.entry.path, root.panel.screenId)
        } else {
          Mpd.playFavorites(root.entry.path, root.panel.screenId)
        }
      } else {
        Mpd.playFolderTrack(
          root.panel.browsePath === "" ? Mpd.musicDir : root.panel.browsePath,
          root.entry.path,
          root.panel.screenId
        )
      }
    }
  }

  Row {
    id: trackLead

    x: s(8)
    anchors.verticalCenter: parent.verticalCenter
    spacing: s(4)

    Text {
      text: root.isCurrent ? Icons.get("player-play") : String(root.num)
      font.family: root.isCurrent ? Theme.iconFamily : "monospace"
      font.pixelSize: s(10)
      color: root.isCurrent ? Theme.mauve : Theme.subtext
      width: s(18)
      horizontalAlignment: Text.AlignHCenter
      anchors.verticalCenter: parent.verticalCenter
    }

    TrackThumb {
      file: root.entry.path
      anchors.verticalCenter: parent.verticalCenter
    }
  }

  Column {
    anchors.left: trackLead.right
    anchors.leftMargin: s(8)
    anchors.right: trackTrail.left
    anchors.rightMargin: s(8)
    anchors.verticalCenter: parent.verticalCenter

    Text {
      width: parent.width
      text: root.entry.title || root.entry.name
      color: root.isCurrent ? Theme.mauve : Theme.text
      font.family: Theme.fontFamily
      font.pixelSize: s(10)
      font.bold: root.isCurrent
      elide: Text.ElideRight
    }

    Text {
      width: parent.width
      text: root.entry.artist.length > 0 ? root.entry.artist : "Unknown artist"
      color: Theme.subtext
      font.family: Theme.fontFamily
      font.pixelSize: s(9)
      elide: Text.ElideRight
    }
  }

  Row {
    id: trackTrail

    anchors.right: parent.right
    anchors.rightMargin: s(6)
    anchors.verticalCenter: parent.verticalCenter
    spacing: s(2)

    Rectangle {
      width: s(24)
      height: s(24)
      radius: width / 2
      anchors.verticalCenter: parent.verticalCenter
      opacity: root.rowHovered ? 1 : 0
      color: trackFavHover.containsMouse ? Theme.surfaceHigher : "transparent"

      Text {
        anchors.centerIn: parent
        text: Icons.get(Mpd.isFavorite(root.entry.path) ? "heart-filled" : "heart")
        font.family: Theme.iconFamily
        font.pixelSize: s(12)
        color: Mpd.isFavorite(root.entry.path) ? Theme.red : Theme.text
      }

      MouseArea {
        id: trackFavHover

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Mpd.setFavorite(root.entry.path, !Mpd.isFavorite(root.entry.path))
      }
    }

    Rectangle {
      width: s(24)
      height: s(24)
      radius: width / 2
      anchors.verticalCenter: parent.verticalCenter
      opacity: root.rowHovered ? 1 : 0
      color: trackPinHover.containsMouse ? Theme.surfaceHigher : "transparent"

      Text {
        anchors.centerIn: parent
        text: Icons.get(Mpd.isPinned(root.entry.path) ? "pin-filled" : "pin")
        font.family: Theme.iconFamily
        font.pixelSize: s(12)
        color: Mpd.isPinned(root.entry.path) ? Theme.mauve : Theme.text
      }

      MouseArea {
        id: trackPinHover

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Mpd.setPinned(root.entry.path, !Mpd.isPinned(root.entry.path))
      }
    }

    Text {
      anchors.verticalCenter: parent.verticalCenter
      text: Mpd.fmtTime(root.entry.duration)
      font.family: "monospace"
      font.pixelSize: s(9)
      color: Theme.subtext
      leftPadding: s(6)
      rightPadding: s(2)
    }

    Rectangle {
      width: s(24)
      height: s(24)
      radius: width / 2
      anchors.verticalCenter: parent.verticalCenter
      color: trackAddHover.containsMouse ? Theme.surfaceHigher : "transparent"

      Text {
        anchors.centerIn: parent
        text: Icons.get("plus")
        font.family: Theme.iconFamily
        font.pixelSize: s(13)
        color: Theme.subtext
      }

      MouseArea {
        id: trackAddHover

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Mpd.addTrack(root.entry.path)
      }
    }
  }
}
