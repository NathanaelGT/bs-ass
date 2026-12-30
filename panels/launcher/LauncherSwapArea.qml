import QtQuick
import "../../components"
import "../../components/scroll"

Item {
  id: root

  property var launcher: null
  property alias listView: list
  property alias listScrollView: listScroll
  property alias morphView: morphCard
  property alias viewLoader: customViewLoader

  width: parent.width
  height: launcher.customViewActive
    ? customViewLoader.height
    : (morphCard.visible && list.visible
      ? morphCard.emptyHeight
      : (morphCard.visible ? morphCard.height : list.height))
  clip: true

  Loader {
    id: customViewLoader

    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    height: item ? item.implicitHeight : 0
    active: launcher.customViewActive
    visible: launcher.customViewActive
    focus: launcher.customViewActive && launcher.viewOwnsInput
      && launcher.focusTarget === "term"
    source: launcher.customViewUrl
    onLoaded: {
      if (item) {
        item.launcher = root.launcher
      }
    }
  }

  LauncherMorphCard {
    id: morphCard

    launcher: root.launcher
  }

  SectionList {
    id: list

    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    visible: !launcher.customViewActive && (!morphCard.visible || launcher.xfadeActive)
    entries: launcher.shownEntries
    reorderAnimation: false
    fadeAnimation: false
    height: Math.min(contentHeight, launcher.listCap)

    HoverHandler {
      onHoveredChanged: if (!hovered) {
        launcher.pointerOrigin = null
      }
      onPointChanged: if (hovered) {
        launcher.selectOnPointerMove(point.scenePosition)
      }
    }

    delegate: LauncherEntry {
      launcher: root.launcher
    }
  }

  SmoothScroll {
    id: listScroll

    target: list
    anchors.fill: list
  }
}
