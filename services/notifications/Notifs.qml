pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import ".."
import "../PercentCode.js" as PercentCode
import "../../bar/widgets"

Singleton {
  id: root

  readonly property alias server: instance

  readonly property alias active: instance.trackedNotifications

  property bool dnd: false
  property bool idle: Idle.active
  property bool locked: false
  property var records: []
  property string lastError: ""
  property int arrivals: 0

  property string bannerPhase: "hidden"
  property string bannerScreen: ""
  property bool bannerPending: false
  property var bannerSelected: null
  property var bannerLatest: null
  property real bannerRemaining: 0
  property real bannerCompactRemaining: 0
  property real bannerRetreatRemaining: 0
  property real bannerElapsed: 0
  property bool bannerHover: false
  property bool bannerManual: false
  property bool bannerAcknowledged: false
  property bool bannerDeferred: false
  property bool bannerReplayPending: false
  property bool bannerHold: false
  property int bannerRevision: 0

  readonly property int bannerCap: 15000
  readonly property int bannerSession: 5000
  readonly property int bannerCompactDwell: 600
  readonly property int bannerStepMs: 50
  readonly property int bannerRetreatMs: 360
  readonly property int bannerRowLimit: 3
  readonly property var sidePanels: ["tray", "devices", "network", "bluetooth", "volume", "battery"]

  readonly property bool bannerVisible: bannerPhase !== "hidden"
  readonly property bool bannerCritical: bannerCriticalActive()
  readonly property int bannerCount: bannerGroup.length
  readonly property var bannerRows: bannerRowsList()
  readonly property int bannerMore: Math.max(0, bannerGroup.length - 1 - bannerRows.length)
  readonly property real bannerCriticalRemaining: bannerCritical
    ? Math.max(0, bannerCap - bannerElapsed) : -1

  readonly property var bannerGroup: bannerGroupList()

  readonly property string imageTmpDir: "/tmp/quickshell/notif-img"
  readonly property string soundDir: "/run/current-system/sw/share/sounds/freedesktop/stereo/"
  property int imageSeq: 0
  property int avatarCaptureRequest: 0
  property string avatarCaptureSource: ""
  property var avatarQueue: []
  property var avatarJob: null
  property bool avatarCaptureBusy: false
  property var avatarCaptureGen: ({})

  function bannerGroupList() { return bannerState.bannerGroupList() }
  function bannerRowsList() { return bannerState.bannerRowsList() }
  function bannerCriticalActive() { return bannerState.bannerCriticalActive() }
  function selectedIndex() { return bannerState.selectedIndex() }
  function findRecord(n) { return bannerState.findRecord(n) }
  function timeOf(n) { return bannerState.timeOf(n) }
  function stickyOf(n) { return bannerState.stickyOf(n) }
  function shouldToast(n) { return bannerState.shouldToast(n) }
  function isSticky(n) { return bannerState.isSticky(n) }
  function remainingFor(n) { return bannerState.remainingFor(n) }
  function hoverPaused(n) { return bannerState.hoverPaused(n) }
  function setBannerHover(hovered) { bannerState.setBannerHover(hovered) }
  function setBannerHold(enabled) { bannerState.setBannerHold(enabled) }
  function timeoutFor(n) { return bannerState.timeoutFor(n) }
  function dismissAll() { bannerState.dismissAll() }
  function pickBannerScreen() { return bannerState.pickBannerScreen() }
  function screenConnected(name) { return bannerState.screenConnected(name) }
  function bannerScreenWaiting() { return bannerState.bannerScreenWaiting() }
  function panelIsNotifications() { return bannerState.panelIsNotifications() }
  function bannerSuppressed() { return bannerState.bannerSuppressed() }
  function stopBanner() { bannerState.stopBanner() }
  function startBanner() { bannerState.startBanner() }
  function handleBarReady(screen, ready) { bannerState.handleBarReady(screen, ready) }
  function presentArrival(record) { bannerState.presentArrival(record) }
  function startRetreat() { bannerState.startRetreat() }
  function finishRetreat() { bannerState.finishRetreat() }
  function acknowledgeBanner() { bannerState.acknowledgeBanner() }
  function expandBannerNow() { return bannerState.expandBannerNow() }
  function selectBanner(record) { return bannerState.selectBanner(record) }
  function selectBannerIndex(index) { return bannerState.selectBannerIndex(index) }
  function selectBannerRow(index) { return bannerState.selectBannerRow(index) }
  function dismissBannerSelected() { return bannerState.dismissBannerSelected() }
  function dismissBannerRow(index) { return bannerState.dismissBannerRow(index) }

  function reconcileBanner() { bannerFlow.reconcileBanner() }
  function handlePanels() { bannerFlow.handlePanels() }
  function handlePanelClosed(screen) { bannerFlow.handlePanelClosed(screen) }
  function stepBanner(delta) { bannerFlow.stepBanner(delta) }
  function advanceBanner(ms) { bannerFlow.advanceBanner(ms) }

  function snapshotFor(n, ts) { return recordTools.snapshotFor(n, ts) }
  function stageImage(record) { recordTools.stageImage(record) }
  function refreshSnapshot(record) { recordTools.refreshSnapshot(record) }
  function updateRecord(record) { recordTools.updateRecord(record) }

  function arrive(n) {
    try {
      arriveInner(n)
    } catch (e) {
      root.lastError = String(e) + " | " + (e && e.stack ? e.stack : "")
    }
  }

  function arriveInner(n) {
    n.tracked = true
    n.closed.connect(reason => root.closed(n, reason))
    const timestamps = JSON.parse(persisted.timestamps)
    const ts = (n.lastGeneration && timestamps[n.id]) || Math.floor(Date.now() / 1000)
    timestamps[n.id] = ts
    persisted.timestamps = JSON.stringify(timestamps)
    const snap = root.snapshotFor(n, ts)
    const record = {
      n: n,
      remaining: root.locked ? 0 : root.timeoutFor(n),
      sticky: root.stickyOf(n),
      hoverPause: false,
      imageTmp: "",
      avatarKey: "",
      avatarSource: "",
      avatarPendingSource: "",
      avatarPendingKey: "",
      discard: false,
      updatePending: false,
      snap: snap
    }
    root.stageImage(record)
    root.requestAvatarCapture(record)
    const update = () => root.updateRecord(record)
    const queueUpdate = () => {
      record.updatePending = true
      Qt.callLater(update)
    }
    for (const changed of [n.summaryChanged, n.bodyChanged, n.actionsChanged,
      n.imageChanged, n.appNameChanged, n.appIconChanged,
      n.expireTimeoutChanged, n.hintsChanged]) {
      changed.connect(queueUpdate)
    }
    root.records = root.records.concat([record])
    if (root.locked) {
      NotifStore.noteArrival()
      root.arrivals += 1
      return
    }
    if (!n.lastGeneration) {
      NotifStore.noteArrival()
      root.arrivals += 1
      if (root.shouldToast(n)) {
        root.playChime(n)
        root.presentArrival(record)
      }
    }
  }

  function closed(n, reason) {
    const r = root.findRecord(n)
    if (!r) {
      return
    }
    if (r.updatePending) {
      root.refreshSnapshot(r)
    }
    r.discard = r.snap.transient
    root.records = root.records.filter(x => x.n !== n)
    const timestamps = {}
    for (const record of root.records) {
      timestamps[record.n.id] = record.snap.ts
    }
    persisted.timestamps = JSON.stringify(timestamps)
    if (r.snap.transient) {
      NotifStore.run(["rm", "-f", r.imageTmp].filter(p => p && p.length > 0))
      return
    }
    NotifStore.record({
      ts: r.snap.ts,
      appName: r.snap.appName,
      appIcon: r.snap.appIcon,
      desktopEntry: r.snap.desktopEntry,
      summary: r.snap.summary,
      body: r.snap.body,
      urgency: r.snap.urgency,
      actions: r.snap.actions,
      transient: r.snap.transient,
      imageTmp: r.imageTmp,
      avatarKey: r.snap.avatarKey
    })
  }

  function localImagePath(src) { return recordTools.localImagePath(src) }
  function avatarKeyOf(n) { return recordTools.avatarKeyOf(n) }
  function requestAvatarCapture(record) { recordTools.requestAvatarCapture(record) }
  function pumpAvatarCapture() { recordTools.pumpAvatarCapture() }
  function avatarCaptureReady(id, item) { recordTools.avatarCaptureReady(id, item) }
  function avatarCaptureFailed(id) { recordTools.avatarCaptureFailed(id) }
  function finishAvatarCapture(job, path) { recordTools.finishAvatarCapture(job, path) }

  function playChime(n) {
    if (chimeProc.running) {
      return
    }
    const hints = n.hints
    const sf = hints && hints["sound-file"] ? String(hints["sound-file"]) : ""
    const sn = hints && hints["sound-name"] ? String(hints["sound-name"]) : ""
    let file = ""
    if (sf !== "") {
      file = sf.indexOf("file://") === 0 ? PercentCode.decode(sf.substring(7)) : sf
    } else if (sn !== "") {
      file = root.soundDir + sn + (sn.indexOf(".") === -1 ? ".oga" : "")
    } else {
      file = root.soundDir + (n.urgency === NotificationUrgency.Critical
        ? "dialog-warning.oga" : "message-new-instant.oga")
    }
    chimeProc.command = ["pw-play", file]
    chimeProc.running = true
  }

  function tick() {
    const pausedByBanner = root.bannerVisible
    const group = root.bannerGroup
    const snapshot = root.records
    for (let i = 0; i < snapshot.length; i++) {
      const r = snapshot[i]
      const inBanner = pausedByBanner && group.indexOf(r) !== -1
      if (!r.sticky && !r.hoverPause && !inBanner && !(root.idle && !root.locked)) {
        r.remaining -= tickTimer.interval
        if (r.remaining <= 0) {
          r.n.expire()
        }
      }
    }
  }

  onRecordsChanged: root.reconcileBanner()

  onDndChanged: root.reconcileBanner()

  onLockedChanged: {
    if (root.locked) {
      root.bannerAcknowledged = true
      root.bannerDeferred = false
      root.bannerReplayPending = false
      root.stopBanner()
    } else if (root.bannerPhase === "hidden") {
      root.bannerAcknowledged = false
    }
    root.reconcileBanner()
  }

  Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", root.imageTmpDir])

  Timer {
    id: tickTimer

    interval: 250
    running: root.records.length > 0
    repeat: true
    onTriggered: root.tick()
  }

  Timer {
    id: bannerTimer

    interval: root.bannerStepMs
    running: root.bannerVisible
    repeat: true
    onTriggered: root.stepBanner(root.bannerStepMs)
  }

  NotifBanner {
    id: bannerState

    host: root
  }

  NotifBannerFlow {
    id: bannerFlow

    host: root
  }

  NotifRecords {
    id: recordTools

    host: root
  }

  Connections {
    target: Panels

    function onPanelChanged() {
      root.handlePanels()
    }

    function onScreenNameChanged() {
      root.handlePanels()
    }

    function onCloseCleared(name, screen) {
      root.handlePanelClosed(screen)
    }

    function onBarReadyStateChanged(screen, ready) {
      root.handleBarReady(screen, ready)
    }
  }

  PersistentProperties {
    id: persisted

    reloadableId: "notifs"

    property string timestamps: "{}"
  }

  Process {
    id: chimeProc
  }

  NotificationServer {
    id: instance

    keepOnReload: true
    bodySupported: true
    actionsSupported: true
    imageSupported: true

    onNotification: notification => root.arrive(notification)
  }
}
