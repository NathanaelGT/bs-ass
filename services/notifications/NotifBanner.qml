import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import ".."
import "../../bar/widgets"

QtObject {
  id: root

  property var host: null

  function bannerGroupList() {
    const out = []
    if (host.locked) {
      return out
    }
    for (let i = host.records.length - 1; i >= 0; i--) {
      const record = host.records[i]
      if (!host.shouldToast(record.n)) {
        continue
      }
      out.push(record)
    }
    return out
  }

  function bannerRowsList() {
    const group = host.bannerGroup
    const out = []
    for (let i = 0; i < group.length && out.length < host.bannerRowLimit; i++) {
      if (group[i] !== host.bannerSelected) {
        out.push(group[i])
      }
    }
    return out
  }

  function bannerCriticalActive() {
    const group = host.bannerGroup
    for (let i = 0; i < group.length; i++) {
      if (group[i].n.urgency === NotificationUrgency.Critical) {
        return true
      }
    }
    return false
  }

  function selectedIndex() {
    const group = host.bannerGroup
    for (let i = 0; i < group.length; i++) {
      if (group[i] === host.bannerSelected) {
        return i
      }
    }
    return -1
  }

  function findRecord(n) {
    for (let i = 0; i < host.records.length; i++) {
      if (host.records[i].n === n) {
        return host.records[i]
      }
    }
    return null
  }

  function timeOf(n) {
    const r = host.findRecord(n)
    return r ? r.snap.ts : Math.floor(Date.now() / 1000)
  }

  function stickyOf(n) {
    return n.urgency === NotificationUrgency.Critical || n.resident || n.expireTimeout === 0
  }

  function shouldToast(n) {
    if (host.locked) {
      return false
    }
    if (host.dnd && n.urgency !== NotificationUrgency.Critical) {
      return false
    }
    return true
  }

  function isSticky(n) {
    const r = host.findRecord(n)
    return r ? r.sticky : stickyOf(n)
  }

  function remainingFor(n) {
    const r = host.findRecord(n)
    return r ? Math.max(0, Math.ceil(r.remaining)) : -1
  }

  function hoverPaused(n) {
    const r = host.findRecord(n)
    return r ? r.hoverPause : false
  }

  function setBannerHover(hovered) {
    host.bannerHover = hovered
    const targets = hovered ? host.bannerGroup : host.records
    for (let i = 0; i < targets.length; i++) {
      targets[i].hoverPause = hovered
    }
  }

  function setBannerHold(enabled) {
    host.bannerHold = enabled
  }

  function timeoutFor(n) {
    if (n.expireTimeout > 0) {
      return n.expireTimeout
    }
    if (n.urgency === NotificationUrgency.Critical) {
      return 0
    }
    if (n.urgency === NotificationUrgency.Low) {
      return 4000
    }
    return 5000
  }

  function dismissAll() {
    const list = host.active
    if (!list) {
      return
    }
    const vals = Array.from(list.values)
    for (let i = 0; i < vals.length; i++) {
      vals[i].dismiss()
    }
  }

  function pickBannerScreen() {
    const screens = Quickshell.screens
    let hasLaptop = false
    for (let i = 0; i < screens.length; i++) {
      if (screens[i].name === "eDP-1") {
        hasLaptop = true
      }
    }
    if (hasLaptop && !Hypr.fullscreen("eDP-1")) {
      return "eDP-1"
    }
    let fallback = ""
    for (let i = 0; i < screens.length; i++) {
      const name = screens[i].name
      if (name === "eDP-1" || Hypr.fullscreen(name)) {
        continue
      }
      if (name === Hypr.focusedScreenName) {
        return name
      }
      if (fallback === "") {
        fallback = name
      }
    }
    return fallback
  }

  function screenConnected(name) {
    const screens = Quickshell.screens
    for (let i = 0; i < screens.length; i++) {
      if (screens[i].name === name) {
        return true
      }
    }
    return false
  }

  function bannerScreenWaiting() {
    if (host.bannerScreen === "" || host.bannerScreen === "eDP-1") {
      return false
    }
    if (!host.screenConnected(host.bannerScreen)) {
      return false
    }
    return !Panels.barReadyFor(host.bannerScreen)
  }

  function panelIsNotifications() {
    return Panels.panel === "notifications" && Panels.screenName === host.bannerScreen
  }

  function bannerSuppressed() {
    if (Panels.panel === "" || Panels.screenName !== host.bannerScreen
        || host.bannerScreen === "") {
      return false
    }
    return host.sidePanels.indexOf(Panels.panel) === -1
  }

  function stopBanner() {
    if (host.bannerHover) {
      host.setBannerHover(false)
    }
    host.bannerPending = false
    host.bannerPhase = "hidden"
    host.bannerScreen = ""
    host.bannerSelected = null
    host.bannerRemaining = 0
    host.bannerCompactRemaining = 0
    host.bannerRetreatRemaining = 0
    host.bannerElapsed = 0
    host.bannerManual = false
  }

  function startBanner() {
    if (host.locked || host.bannerGroup.length === 0) {
      return
    }
    if (!host.bannerVisible && !host.bannerPending) {
      host.bannerScreen = host.pickBannerScreen()
    }
    if (host.bannerSuppressed()) {
      return
    }
    if (host.bannerScreenWaiting()) {
      host.bannerPending = true
      return
    }
    host.bannerPending = false
    host.bannerAcknowledged = false
    host.bannerDeferred = false
    host.bannerReplayPending = false
    host.bannerManual = false
    host.bannerSelected = host.bannerGroup.indexOf(host.bannerLatest) !== -1
      ? host.bannerLatest
      : host.bannerGroup[0]
    host.bannerPhase = "expanded"
    host.bannerCompactRemaining = 0
    host.bannerRemaining = host.bannerSession
    host.bannerRetreatRemaining = 0
    host.bannerElapsed = 0
    if (host.bannerHover) {
      host.setBannerHover(false)
    }
  }

  function handleBarReady(screen, ready) {
    if (!host.bannerPending || screen !== host.bannerScreen || !ready) {
      return
    }
    host.startBanner()
  }

  function presentArrival(record) {
    if (host.locked) {
      return
    }
    host.bannerLatest = record
    if (!host.bannerVisible && !host.bannerPending) {
      host.bannerScreen = host.pickBannerScreen()
    }
    if (host.bannerSuppressed()) {
      if (host.panelIsNotifications()) {
        host.bannerAcknowledged = true
        host.bannerDeferred = false
      } else {
        host.bannerAcknowledged = false
        host.bannerDeferred = true
      }
      return
    }
    if (host.bannerPhase === "hidden") {
      host.startBanner()
      return
    }
    host.bannerAcknowledged = false
    host.bannerDeferred = false
    host.bannerRemaining = host.bannerSession
    if (host.bannerPhase === "retreating" || host.bannerPhase === "compact") {
      host.bannerPhase = "expanded"
      host.bannerCompactRemaining = 0
      host.bannerRetreatRemaining = 0
      host.bannerElapsed = 0
    }
    if (!host.bannerManual && !host.bannerHover) {
      host.bannerSelected = record
    }
    if (host.bannerSelected === null) {
      host.bannerSelected = record
    }
  }

  function startRetreat() {
    if (host.bannerPhase === "hidden" || host.bannerPhase === "retreating") {
      return
    }
    host.bannerPhase = "retreating"
    host.bannerCompactRemaining = 0
    host.bannerRemaining = 0
    host.bannerRetreatRemaining = host.bannerRetreatMs
  }

  function finishRetreat() {
    const replay = host.bannerReplayPending
    host.stopBanner()
    host.bannerAcknowledged = false
    host.bannerDeferred = false
    host.bannerReplayPending = false
    if (replay && !host.locked && !host.bannerSuppressed() && host.bannerGroup.length > 0) {
      host.startBanner()
    }
  }

  function acknowledgeBanner() {
    host.bannerAcknowledged = true
    host.bannerDeferred = false
    host.bannerReplayPending = false
    if (host.bannerPhase !== "hidden" || host.bannerPending) {
      host.stopBanner()
    }
  }

  function expandBannerNow() {
    if (host.bannerPhase !== "compact") {
      return false
    }
    host.bannerCompactRemaining = 0
    host.bannerPhase = "expanded"
    return true
  }

  function selectBanner(record) {
    if (!record || host.bannerGroup.indexOf(record) === -1) {
      return false
    }
    host.bannerSelected = record
    host.bannerManual = true
    return true
  }

  function selectBannerIndex(index) {
    const group = host.bannerGroup
    if (index < 0 || index >= group.length) {
      return false
    }
    return host.selectBanner(group[index])
  }

  function selectBannerRow(index) {
    const rows = host.bannerRows
    if (index < 0 || index >= rows.length) {
      return false
    }
    return host.selectBanner(rows[index])
  }

  function dismissBannerSelected() {
    if (host.bannerSelected === null) {
      return false
    }
    host.bannerSelected.n.dismiss()
    return true
  }

  function dismissBannerRow(index) {
    const rows = host.bannerRows
    if (index < 0 || index >= rows.length) {
      return false
    }
    rows[index].n.dismiss()
    return true
  }
}
