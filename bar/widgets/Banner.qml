import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Notifications
import "../../theme"
import "../../components"
import "../../services"
import "../../services/notifications"

Item {
  id: root

  property var screen
  property real clockWidth: 0
  property real bellWidth: 0
  property real centerGap: 0
  property bool lobeHovered: false
  property var displayed: null
  property real blobWidth: root.restWidth
  property real expand: 0
  property real swapOpacity: 1
  readonly property bool separated: Notifs.bannerPhase === "hidden"
    || Notifs.bannerPhase === "retreating"
  property real separation: 1
  property real lobeOpacity: 0
  readonly property real innerRadius: Theme.capsuleRadius * root.separation

  readonly property string screenId: screen.name
  readonly property bool open: screen.name === Notifs.bannerScreen && Notifs.bannerVisible
  readonly property bool detailOpen: Notifs.bannerPhase === "expanded"
  readonly property bool critical: Notifs.bannerCritical
  readonly property real restWidth: clockWidth + centerGap + bellWidth
  readonly property real pad: Math.round(12 * Theme.scale)
  readonly property real headerDrop: root.detailOpen
    ? Math.max(0, Math.round(root.pad
      - (Theme.capsuleThickness - Theme.bannerIconSize) / 2)) : 0
  readonly property real pillY: (Theme.barThickness - Theme.capsuleThickness) / 2
  readonly property real compactLeft: pad + bellWidth + centerGap
  readonly property real compactRight: blobWidth - pad
  readonly property real compactWidth: Math.max(0, compactRight - compactLeft)
  readonly property real expandTarget: Math.min(Theme.bannerMaxExpand,
    Math.round(pad * 2 + contentCol.implicitHeight))
  readonly property bool hovered: hoverHandler.hovered || root.lobeHovered
  readonly property var rows: Notifs.bannerRows
  readonly property int count: Notifs.bannerCount
  readonly property int more: Notifs.bannerMore
  readonly property bool hasRows: rows.length > 0
  readonly property bool hasBody: root.displayed !== null && String(root.displayed.body).length > 0
  readonly property bool hasImage: root.displayed !== null
    && String(root.displayed.image).length > 0
  readonly property string appIconSource: root.displayed !== null
    ? Quickshell.iconPath(AppIcons.forNotification(root.displayed.appIcon,
      root.displayed.desktopEntry, root.displayed.appName), "dialog-information")
    : ""
  property string lastIcon: ""
  property real iconDock: 0
  property real iconOpacity: 0
  readonly property real iconRestLeft: (root.bellWidth - Theme.bannerIconSize) / 2
  readonly property int actionCount: Math.min(3,
    root.displayed !== null ? root.displayed.actions.length : 0)

  onAppIconSourceChanged: if (root.appIconSource !== "") {
    root.lastIcon = root.appIconSource
  }

  width: blobWidth
  height: Theme.barThickness + Theme.bannerMaxExpand
  visible: screen.name === Notifs.bannerScreen

  function snapshot(record) {
    return {
      n: record.n,
      appName: record.snap.appName,
      appIcon: record.snap.appIcon,
      desktopEntry: record.snap.desktopEntry,
      summary: record.snap.summary,
      body: record.snap.body,
      urgency: record.snap.urgency,
      actions: record.snap.actions,
      image: record.snap.image || String(record.n.image || "")
    }
  }

  function setDisplayed(record) {
    anims.replace.stop()
    root.displayed = root.snapshot(record)
    root.swapOpacity = 1
  }

  function sameDisplay(a, b) {
    if (a === null || b === null) {
      return false
    }
    return a.n === b.n && a.appName === b.appName && a.appIcon === b.appIcon
      && a.desktopEntry === b.desktopEntry && a.summary === b.summary
      && a.body === b.body && a.urgency === b.urgency
      && String(a.image) === String(b.image)
      && a.actions.join("\u001f") === b.actions.join("\u001f")
  }

  function syncSelected() {
    if (!root.open || Notifs.bannerSelected === null) {
      return
    }
    if (root.displayed === null) {
      root.setDisplayed(Notifs.bannerSelected)
      return
    }
    const next = root.snapshot(Notifs.bannerSelected)
    if (root.sameDisplay(root.displayed, next)) {
      return
    }
    if (root.displayed.n === next.n) {
      root.displayed = next
      return
    }
    if (anims.replace.running) {
      return
    }
    anims.replace.restart()
  }

  function syncIcon() {
    if (Notifs.bannerPhase === "compact" || Notifs.bannerPhase === "expanded") {
      anims.iconHide.stop()
      anims.dockOut.stop()
      anims.iconRetreatFade.stop()
      anims.iconShow.restart()
      anims.dockIn.restart()
      return
    }
    anims.dockIn.stop()
    anims.dockOut.restart()
    if (Notifs.bannerPhase === "retreating") {
      anims.iconHide.stop()
      anims.iconRetreatFade.restart()
      return
    }
    if (Notifs.bannerPhase === "hidden") {
      anims.iconHide.restart()
    }
  }

  function syncSeparation() {
    if (Notifs.bannerPhase === "hidden") {
      anims.close.stop()
      anims.lobeShow.stop()
      if (!anims.split.running && root.separation < 0.999) {
        anims.split.restart()
      }
      if (!anims.lobeHide.running && root.lobeOpacity > 0.001) {
        anims.lobeHide.restart()
      }
      return
    }
    if (root.separated) {
      anims.close.stop()
      anims.lobeHide.stop()
      if (!anims.split.running && root.separation < 0.999) {
        anims.split.restart()
      }
      if (!anims.lobeShow.running && root.lobeOpacity < 0.999) {
        anims.lobeShow.restart()
      }
      return
    }
    anims.split.stop()
    anims.close.restart()
    anims.lobeHide.stop()
    if (!anims.lobeShow.running && root.lobeOpacity < 0.999) {
      anims.lobeShow.restart()
    }
  }

  function openNotifications() {
    if (Notifs.bannerVisible) {
      Notifs.acknowledgeBanner()
    }
    Panels.toggle("notifications", root.screen.name)
  }

  function invokeAction(index) {
    if (root.displayed === null || !root.displayed.n) {
      return false
    }
    const n = root.displayed.n
    if (index < 0 || index >= n.actions.length) {
      return false
    }
    n.actions[index].invoke()
    n.dismiss()
    return true
  }

  function testInvoke(zone) {
    if (!root.open) {
      return false
    }
    if (zone === "bell") {
      root.openNotifications()
      return true
    }
    if (zone === "compact") {
      return Notifs.expandBannerNow()
    }
    if (zone === "detail" || zone === "more") {
      root.openNotifications()
      return true
    }
    if (zone === "dismissSelected") {
      return Notifs.dismissBannerSelected()
    }
    if (zone === "dismissAll" || zone === "bellDismissAll") {
      Notifs.dismissAll()
      return true
    }
    if (zone === "bellDnd") {
      Notifs.dnd = !Notifs.dnd
      return true
    }
    if (zone === "altTime") {
      ClockState.showAltTime = !ClockState.showAltTime
      return true
    }
    if (zone.indexOf("row") === 0) {
      return Notifs.selectBannerRow(Number(zone.substring(3)))
    }
    if (zone.indexOf("dismissRow") === 0) {
      return Notifs.dismissBannerRow(Number(zone.substring(10)))
    }
    if (zone.indexOf("action") === 0) {
      return root.invokeAction(Number(zone.substring(6)))
    }
    return false
  }

  function testRect() {
    if (!root.open) {
      return null
    }
    return {
      x: root.x,
      y: root.pillY,
      width: root.blobWidth,
      height: Theme.capsuleThickness + root.expand
    }
  }

  function testMetrics() {
    return {
      width: Math.round(root.blobWidth),
      expand: Math.round(root.expand),
      target: Math.round(root.expandTarget),
      content: Math.round(contentCol.implicitHeight),
      compactWidth: Math.round(root.compactWidth),
      detailOpen: root.detailOpen,
      displayed: root.displayed !== null,
      bodyVisible: contentCol.bodyVisible,
      bodyHeight: Math.round(contentCol.bodyHeight),
      rightLobeOpacity: Math.round(visuals.rightLobeOpacity * 100) / 100,
      separation: Math.round(root.separation * 100) / 100
    }
  }

  onExpandTargetChanged: if (root.detailOpen) {
    root.expand = root.expandTarget
  }

  onDetailOpenChanged: root.expand = root.detailOpen ? root.expandTarget : 0

  onHoveredChanged: if (root.open) {
    Notifs.setBannerHover(root.hovered)
  }

  onOpenChanged: {
    if (root.open) {
      if (root.hovered) {
        Notifs.setBannerHover(true)
      }
    } else {
      Notifs.setBannerHover(false)
    }
  }

  Behavior on blobWidth {
    NumberAnimation {
      duration: 380
      easing.type: Easing.OutBack
      easing.overshoot: 1.05
    }
  }

  Behavior on expand {
    NumberAnimation {
      duration: 320
      easing.type: Easing.OutCubic
    }
  }

  Behavior on swapOpacity {
    NumberAnimation {
      duration: 120
      easing.type: Easing.OutCubic
    }
  }

  Component.onCompleted: TestDriver.register("banner", screen.name, root)

  Connections {
    target: Notifs

    function onArrivalsChanged() {
      visuals.shakeIcon()
    }

    function onBannerSelectedChanged() {
      root.syncSelected()
    }

    function onBannerRevisionChanged() {
      root.syncSelected()
    }

    function onBannerPhaseChanged() {
      root.syncSeparation()
      root.syncIcon()
      if (!Notifs.bannerVisible) {
        anims.replace.stop()
        root.displayed = null
        root.swapOpacity = 1
        root.expand = 0
        return
      }
      if (root.displayed === null && Notifs.bannerSelected !== null) {
        root.setDisplayed(Notifs.bannerSelected)
      }
    }
  }

  HoverHandler {
    id: hoverHandler

    enabled: root.open
  }

  BannerAnims {
    id: anims

    host: root
  }

  BannerVisuals {
    id: visuals

    host: root
  }

  BannerContent {
    id: contentCol

    host: root
  }
}
