import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import "../../theme"
import "../../components"
import "../../services"
import "MusicCoreLogic.js" as CoreLogic
import "MusicFolderLogic.js" as FolderLogic
import "MusicFolderRows.js" as FolderRows
import "MusicQueueLogic.js" as QueueLogic
import "MusicRouteLogic.js" as RouteLogic
import "../../services/audio"
import "../../services/music"
import "../base"

PanelBase {
  id: root

  panelName: "music"
  align: "center"
  animateCardWidth: true
  animateCardHeight: true
  cardWidth: Panels.clusterWidth(root.screenId) + root.contentOuterPad * 2
  horizontalOffset: Panels.clusterRight(root.screenId)
    - Math.round((root.width - root.cardWidth) / 2) - root.cardWidth
    + root.contentOuterPad
  pillWell: true
  popupOpen: routePopup.opened
  cancelItem: root.activeEditor
  onCancelRequested: {
    if (root.activeEditor) {
      root.activeEditor.cancel()
    }
  }
  scrollDriver: root.currentTab === 0
    ? foldersPage.scrollControl
    : queuePage.scrollControl
  gutterData: [
    ScrollGutter {
      track: foldersPage.scrollControl

      visible: root.currentTab === 0
      y: root.viewportY + contentArea.y - root.scrollY + foldersPage.listView.y
      height: foldersPage.listView.height
    },
    ScrollGutter {
      track: queuePage.scrollControl

      visible: root.currentTab === 1
      y: root.viewportY + contentArea.y - root.scrollY
      height: queuePage.listView.height
    }
  ]

  readonly property var song: Mpd.song
  readonly property bool playing: Mpd.state === "play"
  readonly property real seekFraction: Mpd.duration > 0
    ? Math.max(0, Math.min(1, Mpd.elapsed / Mpd.duration))
    : 0
  property bool seeking: false
  property real seekPreview: 0
  property int currentTab: Mpd.lastTab
  property string browsePath: ""
  property var searchResults: []
  property int searchSeq: 0
  property bool searchPending: false
  property string searchText: ""
  property int navDirection: 1
  property var activeEditor: null
  readonly property bool bulkQueueSync: queueModel.count > 150
  readonly property int queueMatchCount: QueueLogic.queueMatchCount(root, queueModel)
  readonly property var queueStops: QueueLogic.queueStops(root, queueModel)
  readonly property bool inCollection: root.browsePath === "pinned"
    || root.browsePath === "favorites"
  readonly property bool searching: root.searchText.trim().length > 0
  readonly property bool listingPending: !root.inCollection
    && !Mpd.folders[root.browsePath]
  readonly property var currentDirEntries: root.inCollection
    ? []
    : FolderRows.dirEntries(Mpd, root.browsePath)
  readonly property var collectionEntries: root.inCollection
    ? Mpd.collectionEntries(
      root.browsePath === "pinned" ? Mpd.pinned : Mpd.favorites
    )
    : []
  readonly property var collectionRows: root.searching
    || root.browsePath.length > 0
    ? []
    : [
      { kind: "pinned", path: "pinned", label: "Pinned" },
      { kind: "favorites", path: "favorites", label: "Favorites" }
    ]
  readonly property var folderRows: root.searching || root.inCollection
    ? []
    : root.currentDirEntries.filter(e => e.type === "dir")
  readonly property var trackRows: FolderRows.trackRows(root)
  readonly property var folderStops: FolderRows.folderStops(root)
  readonly property var folderListRows: FolderRows.folderListRows(root)
  readonly property var breadcrumb: FolderRows.breadcrumb(root)
  property var crumbItems: ({})
  property var sepItems: ({})
  property var dyingCrumbs: ({})
  property var dyingSeps: ({})
  property real routeDismissedAt: 0

  onSearchTextChanged: FolderLogic.searchTextChanged(root, searchTimer)
  onFolderListRowsChanged: root.syncFolderModel()

  function s(n) { return Math.round(n * Theme.scale) }
  function matchesSearch(title, artist) { return CoreLogic.matchesSearch(root, title, artist) }
  function queueRowHeight(i) { return QueueLogic.queueRowHeight(root, queueModel, i) }
  function hairline() { return Math.max(1, Math.round(Theme.scale)) }
  function fmtTime(seconds) { return Mpd.fmtTime(seconds) }
  function previewSeek(fraction) { CoreLogic.previewSeek(root, Mpd, seekCommitTimer, fraction) }
  function commitSeek() { CoreLogic.commitSeek(root, Mpd) }
  function wheelSeek(delta) { CoreLogic.wheelSeek(Mpd, delta) }
  function wheelVolume(delta) { CoreLogic.wheelVolume(Mpd, delta) }
  function switchTab(i) { CoreLogic.switchTab(Mpd, i) }
  function testQueueState() {
    return QueueLogic.testQueueState(
      root, queueModel, queuePage.listView, queuePage.scrollControl, Mpd
    )
  }
  function testQueueDragHold(from, to) {
    return QueueLogic.testQueueDragHold(
      queuePage.listView, queueModel, queuePage.dragControl, from, to
    )
  }
  function testQueueDrag(from, to) {
    return QueueLogic.testQueueDrag(
      queuePage.listView, queueModel, queuePage.dragControl, from, to
    )
  }
  function testQueueDrop() {
    QueueLogic.testQueueDrop(queuePage.dragControl)
  }
  function testQueueDragEdge(edge) {
    QueueLogic.testQueueDragEdge(queuePage.listView, queuePage.dragControl, edge)
  }
  function testQueueDragUpdate(y) {
    QueueLogic.testQueueDragUpdate(queuePage.dragControl, y)
  }
  function testQueueCancel() {
    QueueLogic.testQueueCancel(
      queuePage.scrollControl, queuePage.dragControl, queuePage.listView
    )
  }
  function testControlRects(index) {
    return QueueLogic.testControlRects(queuePage.listView, index)
  }

  function syncQueueModel() { QueueLogic.syncQueueModel(queueModel, Mpd.queue) }
  function syncFolderModel() { FolderLogic.syncFolderModel(folderModel, root.folderListRows) }
  function dirEntries(path) { return FolderRows.dirEntries(Mpd, path) }
  function matchesQuery(entry, q) { return FolderRows.matchesQuery(entry, q) }
  function trackEntry(path) { return FolderRows.trackEntry(root.trackRows, path) }
  function isAncestorOf(ancestor, path) { return FolderLogic.isAncestorOf(ancestor, path) }
  function backPath() { return FolderLogic.backPath(root.browsePath) }

  function goTo(path) {
    FolderLogic.goTo(
      root, Mpd, foldersPage.listView, foldersPage.scrollControl,
      navAnim, searchTimer, path
    )
  }

  function loadPath() { FolderLogic.loadPath(root, Mpd) }
  function parentFolderLabel() { return coverHeader.parentFolderLabel() }
  function reviveItem(store, dying, key, comp, props) {
    return foldersPage.reviveItem(store, dying, key, comp, props)
  }
  function syncCrumbs() { foldersPage.syncCrumbs() }
  function playRowPath(path) { FolderLogic.playRowPath(root, Mpd, path) }
  function canPlayCurrent() { return FolderLogic.canPlayCurrent(root) }
  function playCurrent() { FolderLogic.playCurrent(root, Mpd) }
  function playSearchFrom(entry) { FolderLogic.playSearchFrom(root, Mpd, entry) }
  function trackCountText(n) { return FolderLogic.trackCountText(n) }
  function metaText() { return FolderLogic.metaText(root, Mpd) }
  function playLabel() { return FolderLogic.playLabel(root) }
  function searchPlaceholder() { return FolderLogic.searchPlaceholder(root) }
  function runSearch() { FolderLogic.runSearch(root, Mpd) }
  function testFolderState() { return FolderLogic.testFolderState(root, Mpd) }
  function testFolderNavigate(path) {
    return FolderLogic.testFolderNavigate(
      root, Mpd, foldersPage.listView, foldersPage.scrollControl,
      navAnim, searchTimer, path
    )
  }
  function testFolderSearch(query) {
    return FolderLogic.testFolderSearch(root, Mpd, searchTimer, query)
  }
  function testFolderRowRect(index) {
    return FolderLogic.testFolderRowRect(foldersPage.listView, index)
  }

  function outputSinks() { return RouteLogic.outputSinks(Audio) }
  function routeTargetName() { return RouteLogic.routeTargetName(Mpd, Audio) }
  function targetLabel(node) { return RouteLogic.targetLabel(Aliases, node) }
  function routeRows() { return RouteLogic.routeRows(root, Audio) }
  function openRoute(anchor) { RouteLogic.openRoute(root, routePopup, anchor, Theme.scale) }
  function closeRoute() { RouteLogic.closeRoute(root, routePopup) }

  function setRoute(node) {
    const stream = Mpd.streamNode
    if (!stream) {
      return
    }
    if (node) {
      Quickshell.execDetached([
        "pw-metadata", "-n", "default", String(stream.id), "target.object",
        node.name, "Spa:String"
      ])
    } else {
      Quickshell.execDetached([
        "pw-metadata", "-n", "default", "-d", String(stream.id),
        "target.object"
      ])
    }
    Audio.setStreamTarget(stream, node ? node.name : "")
    root.closeRoute()
  }
  function testRouteState() {
    return RouteLogic.testRouteState(root, Mpd, routePopup, Audio, Aliases)
  }
  function testRouteOpen() {
    return RouteLogic.testRouteOpen(root, routePopup, volumeRow, Theme.scale)
  }
  function testRouteTo(name) {
    return RouteLogic.testRouteTo(root, Mpd, routePopup, Audio, Aliases, name)
  }
  function testSwipe(index, offset, release) {
    return QueueLogic.testSwipe(queuePage.listView, index, offset, release)
  }
  function testSwipeRelease() {
    return QueueLogic.testSwipeRelease(queuePage.listView)
  }

  function resetReveals() {
    QueueLogic.resetReveals(queueModel, queuePage.listView)
  }

  onOpened: {
    Mpd.refresh()
    Mpd.seedLibrary()
    Audio.refreshStreamTargets()
  }

  onScrolled: root.closeRoute()

  Component.onCompleted: {
    root.syncQueueModel()
    root.syncFolderModel()
    root.syncCrumbs()
  }

  Connections {
    target: root

    function onOpenChanged() {
      if (!root.open) {
        root.resetReveals()
      }
    }
  }

  MusicMpdSync {
    panel: root
  }

  ListModel {
    id: queueModel
  }

  ListModel {
    id: folderModel
  }

  Timer {
    id: seekCommitTimer

    interval: 200
    onTriggered: root.commitSeek()
  }

  Timer {
    id: searchTimer

    interval: 250
    onTriggered: root.runSearch()
  }

  NumberAnimation {
    id: navAnim

    target: foldersPage.listView
    property: "x"
    duration: 200
    easing.type: Easing.OutCubic
  }

  onKeyPressed: event => {
    CoreLogic.keyPressed(root, Mpd, event, [
      Qt.Key_Space, Qt.Key_Left, Qt.Key_Right, Qt.Key_Up, Qt.Key_Down,
      Qt.Key_Escape
    ])
  }

  MusicCoverHeader {
    id: coverHeader

    panel: root
  }

  MusicSeekRow {
    id: seekRow

    panel: root
  }

  MusicTransport {
    id: transportRow

    panel: root
  }

  MusicVolumeRow {
    id: volumeRow

    panel: root
  }

  Rectangle {
    id: hairlineRect

    width: parent.width
    height: hairline()
    implicitHeight: height
    color: Theme.surfaceHigher
  }

  MusicTabsRow {
    id: tabsRow

    panel: root
  }

  Item {
    id: contentArea

    width: parent.width
    height: s(284)
    implicitHeight: height
    clip: true

    MusicFoldersPage {
      id: foldersPage

      panel: root
      listModel: folderModel
    }

    MusicQueuePage {
      id: queuePage

      panel: root
      listModel: queueModel
    }
  }

  Text {
    visible: !Mpd.connected
    width: parent.width
    height: visible ? s(20) : 0
    text: "Nothing playing"
    horizontalAlignment: Text.AlignHCenter
    color: Theme.subtext
    font.family: Theme.fontFamily
    font.pixelSize: s(12)
  }

  Connections {
    target: root

    function onOpenChanged() {
      if (!root.open) {
        routePopup.close()
      }
    }
  }

  MusicRoutePopup {
    id: routePopup

    panel: root
  }
}
