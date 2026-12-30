import QtQuick
import QtQuick.Effects
import "../../theme"
import "../../components"
import "../../services"

Item {
  id: root

  property var target: null
  property bool multiPlayer: false
  property bool playerPopupOpened: false
  property var scaleFn: null
  property var hairline: null

  signal playerPressed(var anchor)

  readonly property var playerButton: playerBtn

  width: parent.width
  height: artWrap.height

  Rectangle {
    id: artWrap

    anchors.left: parent.left
    anchors.verticalCenter: parent.verticalCenter
    width: root.scaleFn(92)
    height: width
    radius: root.scaleFn(10)
    color: Theme.surfaceHigh
    antialiasing: true
    border.width: root.hairline()
    border.color: Qt.rgba(1, 1, 1, 0.2)
    clip: true

    Item {
      anchors.fill: parent
      layer.enabled: true
      layer.effect: MultiEffect {
        maskEnabled: true
        maskSource: artMask
        maskSpreadAtMin: 1.0
        maskThresholdMin: 0.5
      }

      Icon {
        anchors.centerIn: parent
        visible: !(root.target && root.target.trackArtUrl.length > 0)
        name: "music"
        font.pixelSize: root.scaleFn(30)
        color: Theme.overlay
      }

      Image {
        anchors.fill: parent
        visible: root.target && root.target.trackArtUrl.length > 0
        source: root.target ? root.target.trackArtUrl : ""
        fillMode: Image.PreserveAspectCrop
        smooth: true
        mipmap: true
        sourceSize.width: artWrap.width * 2
        sourceSize.height: artWrap.height * 2
      }
    }

    Rectangle {
      id: artMask

      anchors.fill: parent
      visible: false
      radius: artWrap.radius
      color: "white"
      antialiasing: true
      layer.enabled: true
    }
  }

  Column {
    id: textColumn

    anchors.left: artWrap.right
    anchors.leftMargin: root.scaleFn(15)
    anchors.verticalCenter: parent.verticalCenter
    spacing: root.scaleFn(5)
    width: parent.width - artWrap.width - root.scaleFn(15)

    Item {
      width: parent.width
      height: identityRow.implicitHeight

      Row {
        id: identityRow

        spacing: root.scaleFn(5)

        Icon {
          anchors.verticalCenter: parent.verticalCenter
          name: "devices"
          font.pixelSize: root.scaleFn(11)
          lineHeight: root.scaleFn(11)
          lineHeightMode: Text.FixedHeight
          color: Theme.mauve
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          width: identityRow.parent.width - identityRow.spacing - root.scaleFn(11)
          text: root.target ? root.target.identity || "Unknown player" : ""
          color: Theme.subtext
          font.family: "monospace"
          font.pixelSize: root.scaleFn(9)
          lineHeight: root.scaleFn(11)
          lineHeightMode: Text.FixedHeight
          elide: Text.ElideRight
        }
      }
    }

    Text {
      width: parent.width
      height: Math.min(implicitHeight, root.scaleFn(34))
      verticalAlignment: Text.AlignVCenter
      text: root.target
        ? (root.target.trackTitle.length > 0
          ? root.target.trackTitle
          : "Unknown title")
        : ""
      color: Theme.text
      font.family: Theme.fontFamily
      font.pixelSize: root.scaleFn(16)
      font.bold: true
      lineHeight: root.scaleFn(17)
      lineHeightMode: Text.FixedHeight
      wrapMode: Text.Wrap
      maximumLineCount: 2
      elide: Text.ElideRight
    }

    Text {
      width: parent.width
      height: root.scaleFn(12)
      verticalAlignment: Text.AlignVCenter
      text: {
        if (!root.target) {
          return ""
        }
        const artist = root.target.trackArtist
          && root.target.trackArtist.length > 0
          ? root.target.trackArtist
          : "Unknown artist"
        const album = root.target.trackAlbum
          && root.target.trackAlbum.length > 0
          ? " · " + root.target.trackAlbum
          : ""
        return artist + album
      }
      color: Theme.subtext
      font.family: Theme.fontFamily
      font.pixelSize: root.scaleFn(10)
      font.weight: Font.Medium
      elide: Text.ElideRight
      visible: root.target !== null
    }
  }

  Rectangle {
    id: playerBtn

    anchors.top: parent.top
    anchors.right: parent.right
    width: root.scaleFn(20)
    height: root.scaleFn(20)
    radius: root.scaleFn(10)
    visible: root.multiPlayer
    color: playerBtnHover.containsMouse || root.playerPopupOpened
      ? Qt.rgba(1, 1, 1, 0.14)
      : Qt.rgba(1, 1, 1, 0.08)

    Text {
      anchors.centerIn: parent
      text: Icons.get("playlist")
      font.family: Theme.iconFamily
      font.pixelSize: root.scaleFn(11)
      color: Theme.text
    }

    MouseArea {
      id: playerBtnHover

      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: root.playerPressed(playerBtn)
    }
  }
}
