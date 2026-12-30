import QtQuick
import "../../services"

QtObject {
  id: root

  property var panel: null

  function testBeginPassword(name) {
    const network = panel.findNetwork(name)
    if (!network || !panel.secured(network) || network.known) {
      return false
    }
    panel.closeRowFlows()
    panel.pending = name
    panel.showPassword = false
    return true
  }
  function testSetPassword(text) {
    const editor = panel.editorForName(panel.pending)
    if (!editor) {
      return false
    }
    editor.text = text
    return true
  }
  function testPasswordEcho() {
    const editor = panel.editorForName(panel.pending)
    if (!editor) {
      return ""
    }
    return editor.echoMode === TextInput.Password ? "hidden" : "shown"
  }
  function testToggleShowPassword() {
    panel.showPassword = !panel.showPassword
    return panel.showPassword
  }
  function testPasswordRect() {
    const editor = panel.editorForName(panel.pending)
    if (!editor) {
      return null
    }
    const point = editor.mapToItem(null, 0, 0)
    if (!point) {
      return null
    }
    return {
      x: point.x,
      y: point.y,
      width: editor.width,
      height: editor.height,
      echo: panel.testPasswordEcho()
    }
  }
  function testSubmitPassword() {
    if (!panel.pending) {
      return false
    }
    return panel.submitPsk()
  }
  function testAskForget(name) {
    const network = panel.findNetwork(name)
    if (!network) {
      return false
    }
    panel.requestForget(network)
    return true
  }
  function testConfirmForget() {
    if (!panel.confirmForget) {
      return false
    }
    const network = panel.findNetwork(panel.confirmForget)
    if (!network) {
      panel.confirmForget = ""
      return false
    }
    network.forget()
    panel.dropPsk(network.name)
    panel.confirmForget = ""
    return true
  }
  function testCancelForget() {
    if (!panel.confirmForget) {
      return false
    }
    panel.confirmForget = ""
    return true
  }
  function testToggleExpanded(name) {
    const network = panel.findNetwork(name)
    if (!network) {
      return false
    }
    return panel.toggleExpanded(network)
  }
  function testToggleAutoConnect(name) {
    const network = panel.findNetwork(name)
    if (!network || !network.known) {
      return false
    }
    panel.setAutoConnect(name, !panel.autoEnabled(name))
    return true
  }
  function testSetSection(section, state) {
    return panel.applySection(section, state === true)
  }
  function testToggleSharing(name) {
    const network = panel.findNetwork(name)
    if (!network || !network.known) {
      return false
    }
    return panel.toggleSharing(network)
  }
  function wifiIface() {
    return panel.device ? panel.device.name : ""
  }
  function testToggleSpeedtest() {
    if (!panel.connectedNetwork) {
      return false
    }
    return Speedtest.toggle(panel.connectedNetwork.name, panel.wifiIface())
  }
  function testPreloadSpeedtest() {
    return Speedtest.preload()
  }
  function testMockSpeedtest(phase, down, up) {
    if (!panel.connectedNetwork) {
      return false
    }
    return Speedtest.mock(panel.connectedNetwork.name, phase, down, up)
  }
  function testScanOpen() {
    return panel.openScanCard()
  }
  function testScanClose() {
    return panel.closeScanCard()
  }
  function testScanState() {
    return {
      open: panel.scanOpen,
      phase: panel.scanPhase,
      status: panel.scanStatus,
      frame: panel.scanFrame !== "",
      lastPayload: panel.scanLastPayload,
      decoded: panel.scanDecoded,
      target: panel.scanTarget,
      wifi: panel.enabled
    }
  }
  function testScanDecodeFile(path) {
    if (panel.workers.decodeProc.running) {
      return false
    }
    panel.decodeMode = "file"
    panel.scanDecoded = null
    panel.workers.decodeProc.command = ["bun", panel.scanToolPath, "--file", path]
    panel.workers.decodeProc.running = true
    return true
  }
  function testScanJoin() {
    if (!panel.scanDecoded) {
      return false
    }
    return panel.joinScanned(panel.scanDecoded)
  }
  function testWifiState() {
    return {
      pending: panel.pending,
      showPassword: panel.showPassword,
      confirm: panel.confirmForget,
      expanded: panel.expanded,
      sharing: panel.sharing,
      sharePayload: panel.sharing !== "" ? panel.qrPayload(panel.sharing) : "",
      activating: panel.activating,
      scanning: panel.scanning,
      lastRefresh: panel.lastRefresh,
      auto: panel.autoConnect,
      connectedExpanded: panel.connectedExpanded,
      savedExpanded: panel.savedExpanded,
      availableExpanded: panel.availableExpanded,
      connected: panel.connectedNetwork ? panel.connectedNetwork.name : "",
      saved: panel.savedNetworks.map(n => n.name),
      available: panel.availableNetworks.map(n => n.name),
      speedtest: Speedtest.state()
    }
  }
}
