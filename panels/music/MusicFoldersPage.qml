import QtQuick
import QtQuick.Controls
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

  width: parent.width
  height: parent.height
  x: -root.panel.currentTab * width

  readonly property ListView listView: foldersList
  readonly property SmoothScroll scrollControl: foldersScroll

  function s(n) {
    return Math.round(n * Theme.scale)
  }

  function syncCrumbs() {
    crumbs.syncCrumbs()
  }

  function reviveItem(store, dying, key, comp, props) {
    return crumbs.reviveItem(store, dying, key, comp, props)
  }

  Behavior on x {
    NumberAnimation {
      duration: 200
      easing.type: Easing.OutCubic
    }
  }

  Column {
    id: headArea

    width: parent.width
    spacing: 0

    Row {
      id: listHead

      width: headArea.width
      height: s(32)
      spacing: s(6)

      Rectangle {
        id: backButton

        readonly property bool canGoBack: root.panel.browsePath.length > 0

        width: s(29)
        height: s(29)
        radius: s(6)
        anchors.verticalCenter: parent.verticalCenter
        color: backButton.canGoBack && backHover.containsMouse
          ? Theme.surface
          : "transparent"

        CrossfadeSwapText {
          anchors.centerIn: parent
          want: Icons.get(backButton.canGoBack ? "chevron-left" : "music")
          font.family: Theme.iconFamily
          font.pixelSize: s(14)
          color: Theme.text
        }

        MouseArea {
          id: backHover

          anchors.fill: parent
          hoverEnabled: true
          cursorShape: backButton.canGoBack ? Qt.PointingHandCursor : Qt.ArrowCursor
          onClicked: if (backButton.canGoBack) {
            root.panel.goTo(root.panel.backPath())
          }
        }
      }

      MusicCrumbs {
        id: crumbs

        panel: root.panel
        width: parent.width - playBtn.width - s(6) - backButton.width - s(6)
        height: parent.height
      }

      Rectangle {
        id: playBtn

        width: playRow.implicitWidth + s(18)
        height: s(24)
        radius: s(7)
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.mauve
        opacity: root.panel.canPlayCurrent() ? 1 : 0.45

        Row {
          id: playRow

          anchors.centerIn: parent
          spacing: s(3)

          Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Icons.get("player-play")
            font.family: Theme.iconFamily
            font.pixelSize: s(10)
            color: Theme.onAccent
          }

          FadeSwapText {
            anchors.verticalCenter: parent.verticalCenter
            want: root.panel.playLabel()
            color: Theme.onAccent
            font.family: Theme.fontFamily
            font.pixelSize: s(9)
            font.bold: true
          }
        }

        MouseArea {
          anchors.fill: parent
          enabled: root.panel.canPlayCurrent()
          cursorShape: root.panel.canPlayCurrent()
            ? Qt.PointingHandCursor
            : Qt.ArrowCursor
          onClicked: root.panel.playCurrent()
        }
      }
    }

    Text {
      id: listMeta

      width: headArea.width
      height: visible ? s(12) : 0
      visible: text.length > 0
      text: root.panel.metaText()
      leftPadding: s(12)
      verticalAlignment: Text.AlignVCenter
      color: Theme.subtext
      font.family: "monospace"
      font.pixelSize: s(9)
    }
  }

  ListView {
    id: foldersList

    anchors.top: headArea.bottom
    anchors.topMargin: s(4)
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    model: root.listModel
    spacing: s(4)
    boundsBehavior: Flickable.StopAtBounds
    clip: true
    layer.enabled: true
    layer.effect: MultiEffect {
      maskEnabled: true
      maskSource: foldersMask
      maskSpreadAtMin: 1.0
      maskThresholdMin: 0.5
    }

    delegate: DelegateChooser {
      role: "kind"

      DelegateChoice {
        roleValue: "file"

        MusicTrackRow {
          panel: root.panel
          listWidth: root.listView.width
          num: model.num
          path: model.path
        }
      }

      DelegateChoice {
        MusicFolderRow {
          kind: model.kind
          path: model.path
          label: model.label
          activeSource: Mpd.playSource === model.path
          onOpen: p => root.panel.goTo(p)
          onPlayRow: p => model.kind === "dir"
            ? Mpd.playFolder(p, root.panel.screenId)
            : root.panel.playRowPath(p)
        }
      }
    }
  }

  Text {
    width: root.width
    height: visible ? s(24) : 0
    visible: root.panel.searchPending
      || (root.panel.collectionRows.length === 0
        && root.panel.folderRows.length === 0
        && root.panel.trackRows.length === 0)
    text: root.panel.searchPending
      ? "Searching…"
      : (root.panel.searching
        ? "No matches"
        : (root.panel.listingPending ? "Loading…" : "Empty folder"))
    horizontalAlignment: Text.AlignHCenter
    color: Theme.subtext
    font.family: Theme.fontFamily
    font.pixelSize: s(10)
    topPadding: s(6)
    anchors.top: headArea.bottom
    anchors.topMargin: s(10)
  }

  Rectangle {
    id: foldersMask

    anchors.fill: foldersList
    visible: false
    radius: s(8)
    color: "white"
    antialiasing: true
    layer.enabled: true
  }

  SmoothScroll {
    id: foldersScroll

    target: foldersList
    snapStops: root.panel.folderStops
    anchors.fill: foldersList
  }

  MouseArea {
    anchors.fill: foldersList
    acceptedButtons: Qt.NoButton
    onWheel: event => {
      foldersScroll.wheel(event)
      event.accepted = true
    }
  }
}
