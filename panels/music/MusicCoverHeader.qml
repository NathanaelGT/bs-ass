import QtQuick
import QtQuick.Effects
import "../../theme"
import "../../components"
import "../../services"
import "../../bar/widgets"
import "../../services/music"

Item {
  id: root

  property var panel

  width: parent.width
  height: coverArt.height

  function s(n) {
    return Math.round(n * Theme.scale)
  }

  function hairline() {
    return Math.max(1, Math.round(Theme.scale))
  }

  function parentFolderLabel() {
    if (!Mpd.song) {
      return "—"
    }
    const d = Mpd.parentDir(Mpd.song.file)
    const parts = d.split("/")
    return parts.length > 1 ? parts.slice(-2).join(" / ") : (parts[0] || "Music")
  }

  Rectangle {
    id: coverArt

    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    width: s(92)
    height: width
    radius: s(10)
    color: Theme.surface
    antialiasing: true
    border.width: hairline()
    border.color: Theme.surfaceHigher
    clip: true

    Item {
      anchors.fill: parent
      layer.enabled: true
      layer.effect: MultiEffect {
        maskEnabled: true
        maskSource: coverMask
        maskSpreadAtMin: 1.0
        maskThresholdMin: 0.5
      }

      Rectangle {
        anchors.fill: parent
        visible: Mpd.coverPath.length === 0
        gradient: Gradient {
          GradientStop {
            position: 0.0
            color: Theme.red
          }
          GradientStop {
            position: 1.0
            color: Theme.mauve
          }
        }
      }

      Image {
        anchors.fill: parent
        visible: Mpd.coverPath.length > 0
        source: Mpd.coverPath.length > 0 ? ("file://" + Mpd.coverPath) : ""
        fillMode: Image.PreserveAspectCrop
        smooth: true
        mipmap: true
        onStatusChanged: if (status === Image.Error) {
          Mpd.coverPath = ""
        }
        sourceSize.width: coverArt.width * 2
        sourceSize.height: coverArt.width * 2
      }
    }

    Rectangle {
      id: coverMask

      anchors.fill: parent
      visible: false
      radius: coverArt.radius
      color: "white"
      antialiasing: true
      layer.enabled: true
    }
  }

  Column {
    id: textColumn

    anchors.left: coverArt.right
    anchors.leftMargin: s(15)
    anchors.verticalCenter: parent.verticalCenter
    spacing: s(5)
    width: parent.width - coverArt.width - s(15)

    Item {
      width: parent.width - favPinWrap.width - s(10)
      height: folderRow.implicitHeight

      Row {
        id: folderRow

        spacing: s(5)

        Icon {
          id: folderIcon

          anchors.verticalCenter: parent.verticalCenter
          name: "folder"
          font.pixelSize: s(11)
          lineHeight: s(11)
          lineHeightMode: Text.FixedHeight
          color: Theme.mauve
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          width: folderRow.parent.width - folderIcon.width - folderRow.spacing
          text: Mpd.song ? root.parentFolderLabel() : "—"
          color: Theme.subtext
          font.family: "monospace"
          font.pixelSize: s(9)
          lineHeight: s(11)
          lineHeightMode: Text.FixedHeight
          elide: Text.ElideRight
        }
      }

      MouseArea {
        anchors.fill: parent
        cursorShape: Mpd.song ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
          if (!Mpd.song) {
            return
          }
          root.panel.switchTab(0)
          root.panel.goTo(Mpd.parentDir(Mpd.song.file))
        }
      }
    }

    Text {
      id: titleText

      width: parent.width
      height: s(17)
      verticalAlignment: Text.AlignVCenter
      text: Mpd.song ? Mpd.song.title : "Nothing playing"
      color: Theme.text
      font.family: Theme.fontFamily
      font.pixelSize: s(16)
      font.bold: true
      elide: Text.ElideRight
    }

    Text {
      id: artistText

      width: parent.width
      height: s(12)
      verticalAlignment: Text.AlignVCenter
      text: Mpd.song
        ? ((Mpd.song.artist.length > 0 ? Mpd.song.artist : "Unknown artist")
          + (Mpd.song.album.length > 0 ? " · " + Mpd.song.album : ""))
        : ""
      color: Theme.subtext
      font.family: Theme.fontFamily
      font.pixelSize: s(10)
      font.weight: Font.Medium
      elide: Text.ElideRight
      visible: text.length > 0
    }

    Text {
      id: audioInfoText

      width: parent.width
      height: s(10)
      verticalAlignment: Text.AlignVCenter
      text: {
        if (!Mpd.song) {
          return ""
        }
        const parts = []
        if (Mpd.bitrate > 0) {
          parts.push(Mpd.bitrate + " kbps")
        }
        const af = Mpd.audioFormat
        if (af && af.length > 0) {
          const segs = af.split(":")
          if (segs.length >= 3) {
            const sr = parseInt(segs[0])
            if (!isNaN(sr) && sr > 0) {
              parts.push((sr / 1000).toFixed(1).replace(/\.0$/, "") + " kHz")
            }
            if (segs[1] && segs[1] !== "f") {
              parts.push(segs[1] + "-bit")
            }
            const ch = parseInt(segs[2])
            if (!isNaN(ch) && ch > 0 && ch !== 2) {
              parts.push(ch === 1 ? "mono" : ch + " ch")
            }
          } else {
            parts.push(af)
          }
        }
        return parts.join(" · ")
      }
      color: Theme.subtext
      font.family: "monospace"
      font.pixelSize: s(9)
      elide: Text.ElideRight
      visible: text.length > 0
    }
  }

  Item {
    id: favPinWrap

    anchors.top: parent.top
    anchors.right: parent.right
    width: s(60)
    height: s(26)

    Rectangle {
      id: favButton

      width: s(26)
      height: s(26)
      radius: s(13)
      anchors.left: parent.left
      color: favHover.containsMouse ? Theme.surfaceHigher : Theme.surface

      Text {
        anchors.centerIn: parent
        text: Icons.get(
          Mpd.song && Mpd.isFavorite(Mpd.song.file) ? "heart-filled" : "heart"
        )
        font.family: Theme.iconFamily
        font.pixelSize: s(13)
        color: Mpd.song && Mpd.isFavorite(Mpd.song.file) ? Theme.red : Theme.text
      }

      MouseArea {
        id: favHover

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
          if (!Mpd.song) {
            return
          }
          Mpd.setFavorite(Mpd.song.file, !Mpd.isFavorite(Mpd.song.file))
        }
      }
    }

    Rectangle {
      id: pinButton

      width: s(26)
      height: s(26)
      radius: s(13)
      anchors.right: parent.right
      color: pinHover.containsMouse ? Theme.surfaceHigher : Theme.surface

      Text {
        anchors.centerIn: parent
        text: Icons.get(Mpd.song && Mpd.isPinned(Mpd.song.file) ? "pin-filled" : "pin")
        font.family: Theme.iconFamily
        font.pixelSize: s(13)
        color: Mpd.song && Mpd.isPinned(Mpd.song.file) ? Theme.mauve : Theme.text
      }

      MouseArea {
        id: pinHover

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
          if (!Mpd.song) {
            return
          }
          Mpd.setPinned(Mpd.song.file, !Mpd.isPinned(Mpd.song.file))
        }
      }
    }
  }
}
