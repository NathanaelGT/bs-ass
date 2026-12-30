import QtQuick
import Quickshell.Services.Pipewire
import "../../services"

QtObject {
  id: root

  property var panel: null
  property bool panelOpen: false
  property int measureAttempts: 0

  function requestAppsRefresh() {
    if (!panel.open) {
      return
    }
    if (panel.routeStream) {
      panel.closeRoute()
    }
    if (!root.appsCap.running) {
      root.appsCap.start()
    }
    root.appsDebounce.restart()
  }

  function startMeasure() {
    root.measureAttempts = 0
    root.measureTimer.restart()
  }

  property PwObjectTracker tracker: PwObjectTracker {
    objects: {
      const out = []
      if (!root.panel) {
        return out
      }
      const nodes = root.panel.nodes
      for (let i = 0; i < nodes.length; i++) {
        if (nodes[i].audio) {
          out.push(nodes[i])
        }
      }
      return out
    }
  }

  property Timer appsDebounce: Timer {
    interval: 800
    running: false
    repeat: false
    onTriggered: {
      root.appsCap.stop()
      root.panel.captureApps()
    }
  }

  property Timer appsCap: Timer {
    interval: 2000
    running: false
    repeat: false
    onTriggered: {
      root.appsDebounce.stop()
      root.panel.captureApps()
    }
  }

  property Timer activePoll: Timer {
    interval: 2000
    running: root.panelOpen
    repeat: true
    onTriggered: {
      if (root.panel.computeActiveSig() !== root.panel.activeSig) {
        root.panel.requestAppsRefresh()
      }
    }
  }

  property Timer measureTimer: Timer {
    interval: 60
    running: false
    repeat: false

    onTriggered: {
      root.measureAttempts += 1
      if (root.measureAttempts < 8
        && (root.panel.maxCardHeight <= 0 || root.panel.viewportHeight <= 0)) {
        root.measureTimer.restart()
        return
      }
      root.panel.measuring = false
    }
  }

  property Connections pinsConnections: Connections {
    target: Pins

    function onStreamsChanged() {
      if (root.panel.open) {
        root.panel.captureApps()
      }
    }

    function onAppsChanged() {
      if (root.panel.open) {
        root.panel.captureApps()
      }
    }
  }
}
