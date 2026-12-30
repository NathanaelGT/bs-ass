import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Services.Pipewire
import "../theme"
import "../components"
import "../services"
import "../services/audio"
import "audio"
import "base"

PanelBase {
  id: root

  panelName: "volume"
  pillWell: true
  popupOpen: routePopup.opened
  animateCardHeight: true

  property var routeStream: null
  property var routeDismissed: null
  property real routeClosedAt: 0
  property bool outputExpanded: false
  property bool inputExpanded: false
  property bool appExpanded: false
  property bool measuring: false
  property var appOverrides: ({})
  property var appSnapshot: []
  property var streamNameCache: ({})
  property var iconCache: ({})
  property string activeSig: ""

  property var outputSticky: []
  property var inputSticky: []

  readonly property var nodes: Pipewire.nodes ? Pipewire.nodes.values : []
  readonly property var defaultSink: Audio.sink
  readonly property var defaultSource: Audio.source
  readonly property bool waveLive: root.open || root.morphingOut

  readonly property var activeNameEditor: outputSection.card.activeEditor
    ? outputSection.card.activeEditor
    : inputSection.card.activeEditor
  readonly property var activeDevicePercentEditor: outputSection.card.activePercentEditor
    ? outputSection.card.activePercentEditor
    : inputSection.card.activePercentEditor
  property var appPercentEditor: null
  readonly property var activePercentEditor: root.activeDevicePercentEditor
    ? root.activeDevicePercentEditor
    : root.appPercentEditor
  readonly property var activeEditor: root.activeNameEditor
    ? root.activeNameEditor
    : root.activePercentEditor

  function mediaClass(node) { return deviceLogic.mediaClass(node) }
  function nodesOf(cls) { return deviceLogic.nodesOf(cls) }

  readonly property var sinks: nodesOf("Audio/Sink")
  readonly property var sources: nodesOf("Audio/Source")
  readonly property var playbackStreams: nodesOf("Stream/Output/Audio")
  readonly property var captureStreams: nodesOf("Stream/Input/Audio")
  readonly property var streams: playbackStreams.concat(captureStreams)

  function deviceList(kind) { return deviceLogic.deviceList(kind) }
  function deviceDefault(kind) { return deviceLogic.deviceDefault(kind) }
  function devicePins(kind) { return deviceLogic.devicePins(kind) }
  function streamRouteTarget(stream) { return deviceLogic.streamRouteTarget(stream) }
  function routeTargetMatches(node, target) { return deviceLogic.routeTargetMatches(node, target) }
  function streamTargetsNode(stream, node) { return deviceLogic.streamTargetsNode(stream, node) }
  function nodeHasStreamSignal(kind, node) { return deviceLogic.nodeHasStreamSignal(kind, node) }
  function captureSnapshot(kind) { return deviceLogic.captureSnapshot(kind) }
  function capture() { return deviceLogic.capture() }
  function deviceLabel(entry) { return deviceLogic.deviceLabel(entry) }
  function devicePriority(kind, name) { return deviceLogic.devicePriority(kind, name) }
  function isLoopbackSource(node) { return deviceLogic.isLoopbackSource(node) }
  function deviceEntries(kind) { return deviceLogic.deviceEntries(kind) }
  function reorderDevice(kind, name, target) {
    return deviceLogic.reorderDevice(kind, name, target)
  }
  function setDefault(kind, node) { return deviceLogic.setDefault(kind, node) }
  function pruneSticky(kind) { return deviceLogic.pruneSticky(kind) }
  function togglePin(kind, name) { return deviceLogic.togglePin(kind, name) }
  function streamKind(stream) { return streamLogic.streamKind(stream) }
  function streamProps(stream) { return streamLogic.streamProps(stream) }
  function streamFingerprint(stream) { return streamLogic.streamFingerprint(stream) }
  function streamKey(stream) { return streamLogic.streamKey(stream) }
  function routeTargets(kind) { return streamLogic.routeTargets(kind) }
  function streamTarget(stream) { return streamLogic.streamTarget(stream) }
  function targetLabel(node) { return streamLogic.targetLabel(node) }
  function targetName(node) { return streamLogic.targetName(node) }
  function streamName(stream) { return streamLogic.streamName(stream) }
  function appName(stream) { return streamLogic.appName(stream) }
  function iconCandidates(stream) { return streamLogic.iconCandidates(stream) }
  function resolveIcon(value) { return streamLogic.resolveIcon(value) }
  function streamIcon(stream) { return streamLogic.streamIcon(stream) }
  function effectiveExpanded(name) { return streamLogic.effectiveExpanded(name) }
  function toggleApp(name) { return streamLogic.toggleApp(name) }
  function toggleAppPin(name) { return streamLogic.toggleAppPin(name) }
  function hasVisibleAppCards() { return streamLogic.hasVisibleAppCards() }
  function activeCount(list) { return streamLogic.activeCount(list) }
  function pinnedCount(list) { return streamLogic.pinnedCount(list) }
  function sortStreamRows(list) { return streamLogic.sortStreamRows(list) }
  function assignViewKeys(list) { return streamLogic.assignViewKeys(list) }
  function hiddenStream(stream) { return streamLogic.hiddenStream(stream) }
  function computeActiveSig() { return streamLogic.computeActiveSig() }
  function requestAppsRefresh() { return runtime.requestAppsRefresh() }
  function appCards() {
    return appsSection.appCards()
  }
  function syncApps() {
    appsSection.syncGroups(root.appSnapshot)
  }
  function appRows(group) { return appLogic.appRows(group) }
  function groupIconFor(group) { return appLogic.groupIconFor(group) }
  function streamSerial(stream) { return streamLogic.streamSerial(stream) }
  function genericStreamName(name, stream) { return streamLogic.genericStreamName(name, stream) }
  function streamDisplayName(stream, names) { return streamLogic.streamDisplayName(stream, names) }
  function captureApps() { return appLogic.captureApps() }
  function routeRows() { return appLogic.routeRows() }
  function resolveRouteStream(key, node) { return appLogic.resolveRouteStream(key, node) }
  function openRoute(stream, anchor) {
    if (!stream) {
      return
    }
    if (root.routeStream === stream) {
      closeRoute()
      return
    }
    if (root.routeDismissed === stream && Date.now() - root.routeClosedAt < 250) {
      root.routeDismissed = null
      return
    }
    root.routeDismissed = null
    root.routeStream = stream
    const offset = Math.round(4 * Theme.scale)
    const reference = routePopup.parent
    const anchorX = anchor.width - routePopup.width
    const anchorY = anchor.height + offset
    const point = reference
      ? anchor.mapToItem(reference, anchorX, anchorY)
      : anchor.mapToItem(null, anchorX, anchorY)
    routePopup.x = point.x
    routePopup.y = point.y
    routePopup.open()
  }
  function closeRoute() {
    root.routeStream = null
    routePopup.close()
  }
  function streamIsLive(stream) { return streamLogic.streamIsLive(stream) }
  function routeTo(node) {
    const stream = root.routeStream
    if (!stream) {
      return
    }
    if (!root.streamIsLive(stream)) {
      closeRoute()
      return
    }
    if (node) {
      Quickshell.execDetached([
        "pw-metadata",
        "-n",
        "default",
        String(stream.id),
        "target.object",
        node.name,
        "Spa:String"
      ])
    } else {
      Quickshell.execDetached([
        "pw-metadata",
        "-n",
        "default",
        "-d",
        String(stream.id),
        "target.object"
      ])
    }
    Audio.setStreamTarget(stream, node ? node.name : "")
    closeRoute()
  }
  function cancelEdits() {
    outputSection.card.cancelEdit()
    inputSection.card.cancelEdit()
    const cards = root.appCards()
    for (let i = 0; i < cards.length; i++) {
      cards[i].cancelPercentEdits()
    }
    root.appPercentEditor = null
  }
  function refreshAppPercentEditor() { return appLogic.refreshAppPercentEditor() }
  function testFindDevicePercentEditor(kind, displayText) {
    return testApi.testFindDevicePercentEditor(kind, displayText)
  }
  function testFindAppPercentEditor(appName, rowIndex) {
    return testApi.testFindAppPercentEditor(appName, rowIndex)
  }
  function testPercentRect(editor) { return testApi.testPercentRect(editor) }
  function testDevicePercentRect(kind, displayText) {
    return testApi.testDevicePercentRect(kind, displayText)
  }
  function testAppPercentRect(appName, rowIndex) {
    return testApi.testAppPercentRect(appName, rowIndex)
  }
  function testFindEditor(displayText) { return testApi.testFindEditor(displayText) }
  function testNodeName(displayText) { return testApi.testNodeName(displayText) }
  function testDeviceNames() { return testApi.testDeviceNames() }
  function testPriorityOrder(kind) { return testApi.testPriorityOrder(kind) }
  function testPriorityMove(kind, name, target) {
    return testApi.testPriorityMove(kind, name, target)
  }
  function testEditorRect(displayText) { return testApi.testEditorRect(displayText) }
  function testCurrentDevice(kind) { return testApi.testCurrentDevice(kind) }
  function testAppNames() { return testApi.testAppNames() }
  function testAppOrder() { return testApi.testAppOrder() }
  function testMoveApp(name, target) { return testApi.testMoveApp(name, target) }
  function testClearAlias(nodeName) { return testApi.testClearAlias(nodeName) }
  function testToggleStreamPin(app, rowIndex) { return testApi.testToggleStreamPin(app, rowIndex) }
  function testPinApp(app) { return testApi.testPinApp(app) }
  function testToggleSection(section) { return testApi.testToggleSection(section) }
  function testSetSection(section, state) { return testApi.testSetSection(section, state) }
  function testSetApp(app, state) { return testApi.testSetApp(app, state) }
  function testAppRows(app) { return testApi.testAppRows(app) }
  function testRouteStream(app, rowIndex, targetText) {
    return testApi.testRouteStream(app, rowIndex, targetText)
  }
  function testFindEntry(kind, displayText) { return testApi.testFindEntry(kind, displayText) }
  function testPinDevice(kind, displayText) { return testApi.testPinDevice(kind, displayText) }
  function testDefaultDevice(kind, displayText) {
    return testApi.testDefaultDevice(kind, displayText)
  }

  AudioVolumeDeviceLogic {
    id: deviceLogic

    panel: root
  }

  AudioVolumeStreamLogic {
    id: streamLogic

    panel: root
  }

  AudioVolumeAppLogic {
    id: appLogic

    panel: root
  }

  AudioVolumeTestApi {
    id: testApi

    panel: root
    outputCard: outputSection.card
    inputCard: inputSection.card
  }

  AudioVolumeRuntime {
    id: runtime

    panel: root
    panelOpen: root.open
  }

  onActiveEditorChanged: {
    if (!root.activeEditor) {
      root.focusKeyCatcher()
    }
  }
  cancelItem: root.activeEditor
  onCancelRequested: root.cancelEdits()
  onOpened: {
    root.capture()
    root.captureApps()
    Audio.refreshStreamTargets()
    root.measuring = true
    runtime.startMeasure()
    root.routeDismissed = null
    root.closeRoute()
  }

  onStreamsChanged: root.requestAppsRefresh()

  onDefaultSinkChanged: root.pruneSticky("output")
  onDefaultSourceChanged: root.pruneSticky("input")
  onScrolled: root.closeRoute()

  AudioVolumeDeviceSection {
    id: outputSection

    kind: "output"
    label: "Output"
    expanded: root.outputExpanded
    devices: root.deviceEntries("output")
    waveActive: root.waveLive
    flickable: root.scrollerItem
    maxVolume: Audio.maxVolume
    onToggleRequested: {
      root.cancelEdits()
      root.outputExpanded = !root.outputExpanded
    }
    onSetDefault: node => root.setDefault("output", node)
    onTogglePin: name => root.togglePin("output", name)
    onWheeled: (node, angleDelta) => Audio.wheelAdjust(node, angleDelta)
    onReordered: (name, target) => root.reorderDevice("output", name, target)
  }

  AudioVolumeDeviceSection {
    id: inputSection

    kind: "input"
    label: "Input"
    expanded: root.inputExpanded
    devices: root.deviceEntries("input")
    waveActive: root.waveLive
    flickable: root.scrollerItem
    maxVolume: Audio.maxVolume
    onToggleRequested: {
      root.cancelEdits()
      root.inputExpanded = !root.inputExpanded
    }
    onSetDefault: node => root.setDefault("input", node)
    onTogglePin: name => root.togglePin("input", name)
    onWheeled: (node, angleDelta) => Audio.wheelAdjust(node, angleDelta)
    onReordered: (name, target) => root.reorderDevice("input", name, target)
  }

  SectionHeaderRow {
    label: "Application Volumes"
    expanded: root.appExpanded
    onToggleRequested: {
      root.cancelEdits()
      root.appExpanded = !root.appExpanded
    }
  }

  AudioVolumeAppsSection {
    id: appsSection

    measuring: root.measuring
    appExpanded: root.appExpanded
    waveActive: root.waveLive
    routeStream: root.routeStream
    flickable: root.scrollerItem
    geometrySettled: root.geometrySettled
    expandedFor: name => root.effectiveExpanded(name)
    hasVisibleAppCards: () => root.hasVisibleAppCards()
    targetFor: node => root.targetLabel(node)
    onToggleApp: name => root.toggleApp(name)
    onToggleAppPin: name => root.toggleAppPin(name)
    onPinToggled: key => Pins.toggleStream(key)
    onRoutePressed: (key, node, anchor) => {
      root.openRoute(root.resolveRouteStream(key, node), anchor)
    }
    onWheeled: (node, angleDelta) => Audio.wheelAdjust(node, angleDelta)
    onPercentEditing: editor => {
      if (editor) {
        root.appPercentEditor = editor
      } else {
        root.refreshAppPercentEditor()
      }
    }
  }

  Connections {
    target: root

    function onOpenChanged() {
      if (!root.open) {
        routePopup.close()
        root.appPercentEditor = null
      }
    }

    function onKeyPressed(event) {
      if (event.key === Qt.Key_Escape && routePopup.opened) {
        closeRoute()
        event.accepted = true
      }
    }
  }

  AudioVolumeRoutePopup {
    id: routePopup

    routeStream: root.routeStream
    rows: root.routeRows()
    streamTarget: node => root.streamTarget(node)
    streamRouteTarget: stream => root.streamRouteTarget(stream)
    targetName: node => root.targetName(node)
    onRouteTo: node => root.routeTo(node)
    onClosed: {
      root.routeDismissed = root.routeStream
      root.routeClosedAt = Date.now()
      root.routeStream = null
    }
  }
}
