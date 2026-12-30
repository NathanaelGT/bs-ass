import QtQuick
import ".."

QtObject {
  id: root

  property var host: null

  function reconcileBanner() {
    const group = host.bannerGroup
    if (group.length === 0) {
      if (host.bannerPending) {
        host.stopBanner()
      } else if (host.bannerPhase !== "hidden") {
        host.startRetreat()
      }
      host.bannerDeferred = false
      host.bannerReplayPending = false
      return
    }
    if (host.bannerPhase === "hidden") {
      return
    }
    if (host.bannerSelected !== null && group.indexOf(host.bannerSelected) !== -1) {
      return
    }
    host.bannerSelected = group[0]
    host.bannerManual = false
  }

  function handlePanels() {
    if (host.bannerSuppressed()) {
      if (host.panelIsNotifications()) {
        host.bannerAcknowledged = true
        host.bannerDeferred = false
        host.bannerReplayPending = false
        if (host.bannerPhase !== "hidden" || host.bannerPending) {
          host.stopBanner()
        }
        return
      }
      if (host.bannerPhase !== "hidden" || host.bannerPending) {
        host.bannerAcknowledged = false
        host.bannerDeferred = true
        host.bannerReplayPending = false
        host.stopBanner()
      }
      return
    }
    if (host.bannerDeferred) {
      if (host.bannerAcknowledged || host.locked || host.bannerGroup.length === 0) {
        host.bannerDeferred = false
        host.bannerAcknowledged = false
        return
      }
      if (host.bannerPhase === "retreating") {
        host.bannerReplayPending = true
        return
      }
      if (host.bannerPhase === "hidden" && Panels.panel === "") {
        host.startBanner()
      }
      return
    }
  }

  function handlePanelClosed(screen) {
    if (host.bannerScreen === "" || screen !== host.bannerScreen) {
      return
    }
    host.handlePanels()
    if (!host.bannerVisible && !host.bannerDeferred) {
      host.bannerAcknowledged = false
    }
  }

  function stepBanner(delta) {
    if (host.bannerPhase === "hidden") {
      return
    }
    const paused = host.bannerHold || host.bannerHover || (host.idle && !host.locked)
    if (host.bannerPhase === "compact") {
      host.bannerCompactRemaining -= delta
      if (host.bannerCompactRemaining <= 0) {
        host.bannerCompactRemaining = 0
        host.bannerPhase = "expanded"
      }
    }
    if (paused) {
      return
    }
    if (host.bannerPhase === "retreating") {
      host.bannerRetreatRemaining -= delta
      if (host.bannerRetreatRemaining <= 0) {
        host.finishRetreat()
      }
      return
    }
    host.bannerElapsed += delta
    host.bannerRemaining -= delta
    if (host.bannerRemaining <= 0
        || (host.bannerCritical && host.bannerElapsed >= host.bannerCap)
        || host.bannerGroup.length === 0) {
      host.startRetreat()
    }
  }

  function advanceBanner(ms) {
    let left = Math.max(0, Math.floor(ms))
    while (left > 0) {
      const delta = Math.min(host.bannerStepMs, left)
      host.stepBanner(delta)
      left -= delta
    }
  }
}
