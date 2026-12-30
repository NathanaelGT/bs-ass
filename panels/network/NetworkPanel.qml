import QtQuick
import Quickshell
import Quickshell.Networking
import "../../theme"
import "../../components"
import "../../services"
import "../base"

PanelBase {
  id: root
  panelName: "network"
  pillWell: true
  property var workers: NetworkWifiWorkers {
    panel: root
  }
  property var logic: NetworkWifiLogic {
    panel: root
  }
  property var scanLogic: NetworkWifiScan {
    panel: root
  }
  property var testHook: NetworkWifiTest {
    panel: root
  }
  property string pending: ""
  property bool showPassword: false
  property string confirmForget: ""
  property string expanded: ""
  property string activating: ""
  property string pskAttempt: ""
  property string sharing: ""
  property bool scanning: false
  property double lastRefresh: 0
  property var autoConnect: ({})
  property var modifyQueue: []
  property var pskCache: ({})
  property var pskQueue: []
  property bool connectedExpanded: true
  property bool savedExpanded: true
  property bool availableExpanded: true
  property var sortStrength: ({})
  property double confirmArmedAt: 0
  property bool queryPending: false
  property bool scanInFlight: false
  property bool modifyInFlight: false
  property bool pskInFlight: false
  property bool scanOpen: false
  property string scanPhase: "idle"
  property string scanStatus: ""
  property string scanFrame: ""
  property string scanLastPayload: ""
  property string scanTriedPayload: ""
  property var scanDecoded: null
  property string scanTarget: ""
  property var scanParsed: null
  property string scanResumePhase: "scanning"
  property string decodeMode: ""
  property bool joinInFlight: false
  readonly property string scanToolPath: Quickshell.configDir + "/tools/qrscan/qrscan.mjs"
  readonly property bool interacting: pending !== "" || expanded !== "" ||
    confirmForget !== "" || sharing !== "" || activating !== ""
  readonly property bool enabled: Networking.wifiEnabled
  readonly property var device: {
    const list = Networking.devices ? Networking.devices.values : []
    for (let i = 0; i < list.length; i++) {
      if (list[i].type === DeviceType.Wifi) {
        return list[i]
      }
    }
    return null
  }
  onDeviceChanged: {
    if (root.device && root.open) {
      root.device.scannerEnabled = true
    }
  }
  readonly property var allNetworks: {
    if (!device || !device.networks) {
      return []
    }
    const list = device.networks.values ? device.networks.values : device.networks
    const out = []
    for (let i = 0; i < list.length; i++) {
      out.push(list[i])
    }
    return out
  }
  readonly property var connectedNetwork: {
    for (let i = 0; i < allNetworks.length; i++) {
      if (allNetworks[i].connected) {
        return allNetworks[i]
      }
    }
    return null
  }
  readonly property var savedNetworks: {
    const out = []
    for (let i = 0; i < allNetworks.length; i++) {
      const n = allNetworks[i]
      if (n.known && !n.connected) {
        out.push(n)
      }
    }
    out.sort((a, b) => root.sortValue(b) - root.sortValue(a))
    return out
  }
  readonly property var availableNetworks: {
    const out = []
    for (let i = 0; i < allNetworks.length; i++) {
      const n = allNetworks[i]
      if (!n.known && !n.connected) {
        out.push(n)
      }
    }
    out.sort((a, b) => root.sortValue(b) - root.sortValue(a))
    return out
  }
  readonly property var rows: {
    const out = []
    if (connectedNetwork) {
      out.push({
        kind: "label",
        section: "connected",
        text: "Connected"
      })
      if (root.connectedExpanded) {
        out.push({
          kind: "connected",
          section: "connected",
          itemKey: connectedNetwork.name,
          active: !!connectedNetwork.connected
        })
      }
    }
    if (savedNetworks.length > 0) {
      out.push({
        kind: "label",
        section: "saved",
        text: "Saved"
      })
      if (root.savedExpanded) {
        for (let i = 0; i < savedNetworks.length; i++) {
          out.push({
            kind: "net",
            section: "saved",
            itemKey: savedNetworks[i].name,
            active: !!savedNetworks[i].connected
          })
        }
      }
    }
    if (availableNetworks.length > 0) {
      out.push({
        kind: "label",
        section: "available",
        text: "Available"
      })
      if (root.availableExpanded) {
        for (let i = 0; i < availableNetworks.length; i++) {
          out.push({
            kind: "net",
            section: "available",
            itemKey: availableNetworks[i].name,
            active: !!availableNetworks[i].connected
          })
        }
      }
    }
    return out
  }
  onAllNetworksChanged: {
    root.pruneFlowState()
    root.rebuildSortStrength()
  }
  onInteractingChanged: if (!root.interacting) {
    root.rebuildSortStrength()
  }
  onEnabledChanged: {
    if (!root.enabled) {
      root.closeScanCard()
      return
    }
    if (!root.open) {
      return
    }
    root.maybeRescan()
  }
  onCardHoveredChanged: {
    if (cardHovered) {
      root.maybeRescan()
    }
  }
  function sortValue(network) { return root.logic.sortValue(network) }
  function rebuildSortStrength() { return root.logic.rebuildSortStrength() }
  function pruneFlowState() { return root.logic.pruneFlowState() }
  function closeRowFlows() { return root.logic.closeRowFlows() }
  function closeSectionFlows(section) { return root.logic.closeSectionFlows(section) }
  function rowSection(name) { return root.logic.rowSection(name) }
  function applySection(section, value) { return root.logic.applySection(section, value) }
  function toggleSection(section) { return root.logic.toggleSection(section) }
  function sectionExpanded(section) { return root.logic.sectionExpanded(section) }
  function signalPct(network) { return root.logic.signalPct(network) }
  function glyphFor(network) { return root.logic.glyphFor(network) }
  function secured(network) { return root.logic.secured(network) }
  function rescan() { return root.logic.rescan() }
  function lastRefreshAge() { return root.logic.lastRefreshAge() }
  function maybeRescan() { return root.logic.maybeRescan() }
  function activate(network) { return root.logic.activate(network) }
  function requestForget(network) { return root.logic.requestForget(network) }
  function toggleExpanded(network) { return root.logic.toggleExpanded(network) }
  function autoEnabled(name) { return root.logic.autoEnabled(name) }
  function queryAutoConnect() { return root.logic.queryAutoConnect() }
  function setAutoConnect(name, value) { return root.logic.setAutoConnect(name, value) }
  function pumpModify() { return root.logic.pumpModify() }
  function qrHasPassword(network) { return root.logic.qrHasPassword(network) }
  function qrKind(network) { return root.logic.qrKind(network) }
  function qrEscape(value) { return root.logic.qrEscape(value) }
  function pskValid(network, text) { return root.logic.pskValid(network, text) }
  function submitPsk() { return root.logic.submitPsk() }
  function pskLoaded(name) { return root.logic.pskLoaded(name) }
  function qrPayload(name) { return root.logic.qrPayload(name) }
  function requestPsk(name) { return root.logic.requestPsk(name) }
  function pskProperty(name) { return root.logic.pskProperty(name) }
  function pumpPsk() { return root.logic.pumpPsk() }
  function storePsk(name, output) { return root.logic.storePsk(name, output) }
  function dropPsk(name) { return root.logic.dropPsk(name) }
  function toggleSharing(network) { return root.logic.toggleSharing(network) }
  function startScan() { return root.scanLogic.startScan() }
  function stopScan() { return root.scanLogic.stopScan() }
  function scanHandleError(msg) { return root.scanLogic.scanHandleError(msg) }
  function scanLine(data) { return root.scanLogic.scanLine(data) }
  function decodeLine(data) { return root.scanLogic.decodeLine(data) }
  function scanProcExited(code) { return root.scanLogic.scanProcExited(code) }
  function parseWifiPayload(text) { return root.scanLogic.parseWifiPayload(text) }
  function handleScanPayload(payload) { return root.scanLogic.handleScanPayload(payload) }
  function joinScanned(parsed) { return root.scanLogic.joinScanned(parsed) }
  function joinFailed(reason) { return root.scanLogic.joinFailed(reason) }
  function openScanCard() { return root.scanLogic.openScanCard() }
  function closeScanCard() { return root.scanLogic.closeScanCard() }
  function pasteScan() { return root.scanLogic.pasteScan() }
  function toggleScanCard() { return root.scanLogic.toggleScanCard() }
  function rowDelegates() {
    const out = []
    const kids = list.contentItem.children
    for (let i = 0; i < kids.length; i++) {
      if (kids[i] && kids[i].objectName === "wifiRow") {
        out.push(kids[i])
      }
    }
    return out
  }
  function editorForName(name) {
    if (!name) {
      return null
    }
    const rows = root.rowDelegates()
    for (let i = 0; i < rows.length; i++) {
      if (rows[i].itemKey === name) {
        return rows[i].passwordEditor
      }
    }
    return null
  }
  function findNetwork(name) {
    for (let i = 0; i < allNetworks.length; i++) {
      if (allNetworks[i].name === name) {
        return allNetworks[i]
      }
    }
    return null
  }
  function testBeginPassword(name) { return root.testHook.testBeginPassword(name) }
  function testSetPassword(text) { return root.testHook.testSetPassword(text) }
  function testPasswordEcho() { return root.testHook.testPasswordEcho() }
  function testToggleShowPassword() { return root.testHook.testToggleShowPassword() }
  function testPasswordRect() { return root.testHook.testPasswordRect() }
  function testSubmitPassword() { return root.testHook.testSubmitPassword() }
  function testAskForget(name) { return root.testHook.testAskForget(name) }
  function testConfirmForget() { return root.testHook.testConfirmForget() }
  function testCancelForget() { return root.testHook.testCancelForget() }
  function testToggleExpanded(name) { return root.testHook.testToggleExpanded(name) }
  function testToggleAutoConnect(name) { return root.testHook.testToggleAutoConnect(name) }
  function testSetSection(section, state) { return root.testHook.testSetSection(section, state) }
  function testToggleSharing(name) { return root.testHook.testToggleSharing(name) }
  function wifiIface() { return root.testHook.wifiIface() }
  function testToggleSpeedtest() { return root.testHook.testToggleSpeedtest() }
  function testPreloadSpeedtest() { return root.testHook.testPreloadSpeedtest() }
  function testMockSpeedtest(phase, down, up) {
    return root.testHook.testMockSpeedtest(phase, down, up)
  }
  function testScanOpen() { return root.testHook.testScanOpen() }
  function testScanClose() { return root.testHook.testScanClose() }
  function testScanState() { return root.testHook.testScanState() }
  function testScanDecodeFile(path) { return root.testHook.testScanDecodeFile(path) }
  function testScanJoin() { return root.testHook.testScanJoin() }
  function testWifiState() { return root.testHook.testWifiState() }
  onOpened: {
    if (root.device) {
      root.device.scannerEnabled = true
    }
    root.maybeRescan()
    root.rebuildSortStrength()
    closeRowFlows()
    pskAttempt = ""
    activating = ""
    showPassword = false
    scanOpen = false
    scanPhase = "idle"
    scanStatus = ""
    scanFrame = ""
    scanLastPayload = ""
    scanDecoded = null
    scanTarget = ""
    queryAutoConnect()
  }
  PanelHeader {
    title: "Wi-Fi"
    IconButton {
      name: "refresh"
      visible: root.enabled && root.rows.length > 0
      enabled: !root.scanning && !root.scanOpen
      iconColor: root.scanning ? Theme.overlay : Theme.text
      spinning: root.scanning
      onClicked: root.rescan()
    }
    IconButton {
      name: "camera"
      visible: root.enabled
      onClicked: root.toggleScanCard()
    }
    Switch {
      anchors.verticalCenter: parent.verticalCenter
      checked: root.enabled
      onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
    }
  }
  WifiScanCard {
    visible: root.scanOpen
    panel: root
  }
  PlaceholderCard {
    shown: !root.scanOpen &&
      (!root.enabled || (root.enabled && root.rows.length === 0))
    instant: !root.enabled
    icon: !root.enabled ? "wifi-off" : "wifi"
    text: !root.enabled ? "Wi-Fi is off" : "Scanning"
    rolling: root.enabled && root.rows.length === 0
    animateHeight: root.geometrySettled
  }
  SectionList {
    id: list
    visible: root.enabled && count > 0 && !root.scanOpen
    height: visible ? contentHeight : 0
    reorderAnimation: root.geometrySettled
    entries: root.rows
    sections: ({
        connected: root.connectedExpanded,
        saved: root.savedExpanded,
        available: root.availableExpanded
      })
    onSectionToggled: root.toggleSection(section)

    delegate: NetworkWifiRow {
      wifiPanel: root
      sectionList: list
    }
  }
}
