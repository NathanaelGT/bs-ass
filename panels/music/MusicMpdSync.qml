import QtQuick
import "../../services"
import "../../services/music"

Connections {
  id: root

  property var panel

  target: Mpd

  function onQueueChanged() {
    if (root.panel) {
      root.panel.syncQueueModel()
    }
  }

  function onGreetedChanged() {
    if (!root.panel) {
      return
    }
    root.panel.searchPending = false
    root.panel.searchResults = []
    if (Mpd.greeted && root.panel.inCollection) {
      root.panel.loadPath()
    }
  }

  function onFoldersChanged() {
    if (!root.panel) {
      return
    }
    if (!root.panel.inCollection && !Mpd.folders[root.panel.browsePath]) {
      root.panel.loadPath()
    }
  }

  function onAllSongsLoadedChanged() {
    if (!root.panel) {
      return
    }
    if (root.panel.inCollection && !Mpd.allSongsLoaded) {
      root.panel.loadPath()
    }
  }
}
