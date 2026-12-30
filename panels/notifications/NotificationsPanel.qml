import QtQuick
import QtQuick.Effects
import Quickshell
import "../../theme"
import "../../components"
import "../../services"
import "NotificationProbe.js" as Probe
import "../../services/notifications"
import "../base"

PanelBase {
  id: root

  panelName: "notifications"
  align: "center"
  animateCardHeight: true
  animateCardWidth: true
  cardWidth: Panels.clusterWidth(root.screenId) + root.contentOuterPad * 2
  horizontalOffset: Panels.clusterRight(root.screenId)
    - Math.round((root.width - root.cardWidth) / 2) - root.cardWidth
    + root.contentOuterPad
  pillWell: true
  scrollDriver: notifList.scroll
  gutterData: ScrollGutter {
    id: notifGutter

    track: notifList.scroll

    y: root.viewportY + notifList.y - root.scrollY
    height: notifList.height
  }
  readonly property int budgetCount: 5
  readonly property real minCardHeight: Math.round(16 * Theme.scale)
    + Math.round(8 * Theme.scale)
    + Math.max(cardMetric.implicitHeight, Math.round(16 * Theme.scale))
    + Math.round(20 * Theme.scale) + Math.round(8 * Theme.scale)

  property int layoutEpoch: 0

  function resetLayout() {
    root.layoutEpoch += 1
  }

  readonly property var items: {
    const epoch = root.layoutEpoch
    const active = Notifs.active && Notifs.active.values ? Notifs.active.values : []
    const history = NotifStore.history
    const entries = []
    for (let i = 0; i < active.length; i++) {
      const n = active[i]
      const ts = Notifs.timeOf(n)
      entries.push({
        active: true,
        notification: n,
        id: n.id,
        sortId: Number(n.id) || 0,
        ts: ts,
        day: NotifStore.dayLabel(ts),
        appName: n.appName || "",
        appIcon: n.appIcon || "",
        desktopEntry: n.desktopEntry || "",
        summary: n.summary || "",
        body: n.body || "",
        urgency: n.urgency,
        transient: n.transient === true,
        actionTexts: n.actions ? n.actions.map(a => a.text) : [],
        imageSource: n.image || ""
      })
    }
    for (let i = 0; i < history.length; i++) {
      const e = history[i]
      entries.push({
        active: false,
        id: e.id,
        sortId: Number(e.id) || 0,
        ts: e.ts,
        day: NotifStore.dayLabel(e.ts),
        appName: e.appName || "",
        appIcon: e.appIcon || "",
        desktopEntry: e.desktopEntry || "",
        summary: e.summary || "",
        body: e.body || "",
        urgency: e.urgency,
        transient: e.transient === true,
        actionTexts: [],
        imageSource: "",
        hasImage: e.hasImage
      })
    }
    const stacks = NotifStacks.stacksFor(entries)
    for (let i = 0; i < stacks.length; i++) {
      stacks[i].firstInDay = i === 0 || stacks[i - 1].day !== stacks[i].day
      stacks[i].lastInDay = i === stacks.length - 1 || stacks[i + 1].day !== stacks[i].day
    }
    return stacks
  }

  property bool modelFrozen: false
  property bool thawPending: false
  property var frozenItems: []
  readonly property var sourceItems: root.modelFrozen ? root.frozenItems : root.items
  property var displayItems: []
  property var cardHeights: []
  property bool metricsReady: false
  property bool applyingItems: false

  function applyItems() {
    if (!root.metricsReady) {
      return
    }
    root.cardHeights = cardMetrics.cardHeights(root.sourceItems, root.contentInnerWidth)
    root.applyingItems = true
    root.displayItems = root.sourceItems
    root.restoreScrollAnchor()
    root.applyingItems = false
  }

  function freezeModel() {
    if (root.modelFrozen) {
      return
    }
    root.frozenItems = root.items
    root.modelFrozen = true
  }

  function thawModel() {
    if (!root.modelFrozen) {
      return
    }
    root.closingIndex = -1
    root.thawPending = false
    root.modelFrozen = false
  }

  function thawWhenSettled() {
    root.thawPending = true
    root.settleModel()
  }

  property int closingIndex: -1
  property real closingHeight: 0
  readonly property var scrollRowHeights: {
    if (root.closingIndex < 0) {
      return root.cardHeights
    }
    const out = root.cardHeights.slice()
    out[root.closingIndex] = root.closingHeight
    return out
  }
  readonly property bool scrollBusy: notifList.scroll.animating
    || notifList.scroll.dragActive

  property string scrollAnchorKey: ""
  property int scrollAnchorIndex: -1
  property string scrollAnchorLead: ""
  property real scrollAnchorInset: 0
  property real scrollAnchorHeight: 0

  function leadKey(stack) {
    const lead = stack.members[0]
    return [lead.ts, lead.appName, lead.summary, lead.body].join("\u001f")
  }

  function captureScrollAnchor() {
    if (root.applyingItems || !notifList.list.visible
        || notifList.list.count === 0) {
      return
    }
    const position = notifList.scroll.position()
    const index = notifList.scroll.rowAt(position)
    if (index >= root.displayItems.length) {
      return
    }
    root.scrollAnchorKey = root.displayItems[index].key
    root.scrollAnchorLead = root.leadKey(root.displayItems[index])
    root.scrollAnchorIndex = index
    root.scrollAnchorInset = position - notifList.scroll.rowOffsets[index]
    root.scrollAnchorHeight = root.cardHeights[index]
  }

  function restoreScrollAnchor() {
    if (root.displayItems.length === 0 || root.scrollAnchorIndex < 0) {
      return
    }
    let target = root.displayItems.findIndex(item => item.key === root.scrollAnchorKey)
    if (target < 0) {
      target = root.displayItems.findIndex(item => root.leadKey(item) === root.scrollAnchorLead)
    }
    let inset = root.scrollAnchorInset
    if (target < 0) {
      target = Math.min(root.scrollAnchorIndex, root.displayItems.length - 1)
      inset = 0
    } else if (inset > 0 && root.leadKey(root.displayItems[target]) !== root.scrollAnchorLead) {
      inset = Math.max(0, inset + root.cardHeights[target] - root.scrollAnchorHeight)
    }
    notifList.scroll.beginDrag()
    notifList.scroll.moveTo(
      Math.min(notifList.scroll.maxScroll, notifList.scroll.rowOffsets[target] + inset))
  }

  function checkEnd() {
    if (!NotifStore.ready || NotifStore.exhausted || NotifStore.loadingMore
        || root.closingCount > 0 || root.clearing || notifList.scroll.dragActive) {
      return
    }
    if (notifList.scroll.maxScroll > 0
        && notifList.scroll.position() >= notifList.scroll.maxScroll - 0.5) {
      NotifStore.loadMore()
    }
  }

  function settleModel() {
    if (root.scrollBusy || root.clearing || (root.closingCount > 0 && !root.thawPending)) {
      return
    }
    root.thawModel()
    root.checkEnd()
  }

  onScrollBusyChanged: {
    if (root.scrollBusy) {
      root.freezeModel()
    } else {
      Qt.callLater(root.settleModel)
    }
  }

  readonly property real listBudget: {
    if (root.displayItems.length === 0) {
      return 0
    }
    if (root.displayItems.length < root.budgetCount) {
      return root.minCardHeight * root.budgetCount + Theme.gap * (root.budgetCount - 1)
    }
    let sum = 0
    for (let i = 0; i < root.budgetCount; i++) {
      sum += root.cardHeights[i]
    }
    return sum + Theme.gap * (root.budgetCount - 1)
  }
  readonly property real listChrome: root.contentPad + root.contentOuterPad
    + root.contentInset + headerCard.implicitHeight + Theme.gap
  readonly property real listHeight: Math.max(0,
    Math.min(root.listBudget, root.maxCardHeight - root.listChrome))

  function gutterDebug() {
    return Probe.gutterDebug(notifGutter, notifList.scroll)
  }

  function testScrollTo(position) {
    Probe.testScrollTo(notifList.scroll, position)
  }

  function testScrollState() {
    return Probe.testScrollState(root, notifList.list, notifList.scroll, notifGutter)
  }

  property bool undoArmed: false
  property bool restoring: false
  property bool clearing: false
  property int closingCount: 0
  readonly property int clearSlideMs: 180
  readonly property int clearStagger: Math.round(clearSlideMs * 0.2)

  function clearAll() {
    if (root.clearing) {
      return
    }
    try {
      root.clearAllInner()
    } catch (e) {
      Notifs.lastError = "clearAll: " + String(e) + " | " + (e && e.stack ? e.stack : "")
      root.clearing = false
    }
  }

  function clearAllInner() {
    root.clearing = true
    root.freezeModel()
    const visible = []
    for (let i = 0; i < notifList.list.count; i++) {
      const d = notifList.list.itemAtIndex(i)
      if (!d || d.closing) {
        continue
      }
      const y = d.y - notifList.list.contentY
      if (y + d.height > 0 && y < notifList.list.height) {
        visible.push({
          d: d,
          y: y
        })
      }
    }
    visible.sort((a, b) => b.y - a.y)
    let lastDelay = 0
    for (let i = 0; i < visible.length; i++) {
      lastDelay = i * root.clearStagger
      visible[i].d.beginClear(lastDelay)
    }
    headerCard.scheduleClear(lastDelay + root.clearSlideMs + 60)
  }

  function finalizeClear() {
    Notifs.dismissAll()
    NotifStore.clearHistory()
    root.restoring = false
    root.undoArmed = true
    headerCard.restartUndo()
    root.clearing = false
    root.thawModel()
  }

  function undoClear() {
    root.restoring = true
    headerCard.stopUndo()
    NotifStore.undoClear(() => {
      root.restoring = false
      root.undoArmed = false
    })
  }

  onOpenChanged: {
    if (root.open) {
      NotifStore.markSeen()
      notifList.scroll.snap()
      notifList.scroll.moveTo(0)
      root.scrollAnchorKey = ""
      root.scrollAnchorIndex = -1
    }
  }

  Component.onCompleted: {
    root.metricsReady = true
    root.applyItems()
  }

  onSourceItemsChanged: root.applyItems()
  onContentInnerWidthChanged: root.applyItems()

  Connections {
    target: notifList.list

    function onMovementStarted() {
      notifList.scroll.snap()
    }

    function onContentYChanged() {
      root.checkEnd()
      if (notifList.list.contentY !== 0) {
        root.captureScrollAnchor()
      } else {
        scrollAnchorTimer.restart()
      }
    }
  }

  Timer {
    id: scrollAnchorTimer

    interval: 200
    onTriggered: root.captureScrollAnchor()
  }

  NotificationHeader {
    id: headerCard

    panel: root
  }

  PlaceholderCard {
    shown: root.sourceItems.length === 0
    instant: Notifs.dnd
    icon: Notifs.dnd ? "bell-off" : "bell"
    text: !NotifStore.ready ? "Loading" : Notifs.dnd ? "Do not disturb" : "No notifications"
    rolling: !NotifStore.ready
  }

  Text {
    id: cardMetric

    visible: false
    text: "X"
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize
    font.bold: true
  }

  NotificationCardMetrics {
    id: cardMetrics
  }

  NotificationList {
    id: notifList

    panel: root
    metrics: cardMetrics
    width: root.contentInnerWidth
    height: root.listHeight
  }
}
