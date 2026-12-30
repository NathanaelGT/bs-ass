import QtQuick
import Quickshell.Networking

QtObject {
  id: root

  property var panel: null

  function sortValue(network) {
    const s = panel.sortStrength[network.name]
    return s === undefined ? (network.signalStrength || 0) : s
  }
  function rebuildSortStrength() {
    if (panel.interacting) {
      return
    }
    for (let i = 0; i < panel.allNetworks.length; i++) {
      if (panel.allNetworks[i].stateChanging) {
        return
      }
    }
    const next = {}
    for (let i = 0; i < panel.allNetworks.length; i++) {
      next[panel.allNetworks[i].name] = panel.allNetworks[i].signalStrength || 0
    }
    panel.sortStrength = next
  }
  function pruneFlowState() {
    if (panel.pending !== "" && !panel.findNetwork(panel.pending)) {
      panel.pending = ""
    }
    if (panel.confirmForget !== "" && !panel.findNetwork(panel.confirmForget)) {
      panel.confirmForget = ""
    }
    if (panel.expanded !== "" && !panel.findNetwork(panel.expanded)) {
      panel.expanded = ""
    }
  }
  function closeRowFlows() {
    panel.pending = ""
    panel.confirmForget = ""
    panel.expanded = ""
    panel.sharing = ""
  }
  function closeSectionFlows(section) {
    if (panel.pending !== "" && panel.rowSection(panel.pending) === section) {
      panel.pending = ""
    }
    if (panel.confirmForget !== "" && panel.rowSection(panel.confirmForget) === section) {
      panel.confirmForget = ""
    }
    if (panel.expanded !== "" && panel.rowSection(panel.expanded) === section) {
      panel.expanded = ""
    }
  }
  function rowSection(name) {
    const net = panel.findNetwork(name)
    if (!net) {
      return ""
    }
    if (net.connected) {
      return panel.connectedNetwork && name === panel.connectedNetwork.name ? "connected" : ""
    }
    return net.known ? "saved" : "available"
  }
  function applySection(section, value) {
    if (section === "connected") {
      panel.connectedExpanded = value
    } else if (section === "saved") {
      panel.savedExpanded = value
    } else if (section === "available") {
      panel.availableExpanded = value
    } else {
      return false
    }
    if (!value) {
      panel.closeSectionFlows(section)
    }
    panel.sharing = ""
    if (panel.pending !== "" || panel.confirmForget !== "") {
      panel.focusKeyCatcher()
    }
    return true
  }
  function toggleSection(section) {
    return panel.applySection(section, !panel.sectionExpanded(section))
  }
  function sectionExpanded(section) {
    if (section === "connected") {
      return panel.connectedExpanded
    }
    if (section === "saved") {
      return panel.savedExpanded
    }
    if (section === "available") {
      return panel.availableExpanded
    }
    return false
  }
  function signalPct(network) {
    const s = network && network.signalStrength ? network.signalStrength : 0
    return Math.round(s > 1 ? s : s * 100)
  }
  function glyphFor(network) {
    const pct = signalPct(network)
    if (pct > 66) {
      return "wifi-2"
    }
    if (pct > 33) {
      return "wifi-1"
    }
    return "wifi-0"
  }
  function secured(network) {
    return network.security !== WifiSecurityType.Open
  }
  function rescan() {
    if (!panel.device || !panel.open || panel.scanOpen || panel.workers.scanProc.running) {
      return
    }
    panel.device.scannerEnabled = true
    panel.scanning = true
    panel.scanInFlight = true
    panel.workers.scanProc.command = [
      "nmcli", "device", "wifi", "list", "ifname", panel.device.name, "--rescan", "yes"
    ]
    panel.workers.scanProc.running = true
    panel.workers.scanWatchdog.restart()
  }
  function lastRefreshAge() {
    return Date.now() - panel.lastRefresh
  }
  function maybeRescan() {
    if (panel.scanOpen || panel.scanning || panel.lastRefreshAge() <= 5000) {
      return
    }
    panel.rescan()
  }
  function activate(network) {
    if (!network) {
      return
    }
    if (secured(network) && !network.known) {
      const wasPending = panel.pending === network.name
      panel.closeRowFlows()
      if (!wasPending) {
        panel.pending = network.name
        panel.showPassword = false
      }
      return
    }
    const wasExpanded = panel.expanded === network.name
    panel.closeRowFlows()
    if (!wasExpanded) {
      panel.expanded = network.name
    }
  }
  function requestForget(network) {
    if (!network) {
      return
    }
    const keepExpanded = panel.expanded
    const wasConfirm = panel.confirmForget === network.name
    panel.closeRowFlows()
    panel.expanded = keepExpanded
    if (!wasConfirm) {
      panel.confirmArmedAt = Date.now()
    }
    panel.confirmForget = wasConfirm ? "" : network.name
  }
  function toggleExpanded(network) {
    if (!network) {
      return false
    }
    const wasExpanded = panel.expanded === network.name
    panel.closeRowFlows()
    if (!wasExpanded) {
      panel.expanded = network.name
    }
    return true
  }
  function autoEnabled(name) {
    return panel.autoConnect[name] !== false
  }
  function queryAutoConnect() {
    if (panel.workers.queryProc.running) {
      panel.queryPending = true
      return
    }
    panel.queryPending = false
    panel.workers.queryProc.command = [
      "nmcli", "-t", "-f", "NAME,AUTOCONNECT", "connection", "show"
    ]
    panel.workers.queryProc.running = true
  }
  function setAutoConnect(name, value) {
    const next = {}
    for (const k in panel.autoConnect) {
      next[k] = panel.autoConnect[k]
    }
    next[name] = value
    panel.autoConnect = next
    panel.modifyQueue.push([name, value ? "yes" : "no"])
    panel.pumpModify()
  }
  function pumpModify() {
    if (panel.workers.modifyProc.running || panel.modifyQueue.length === 0) {
      return
    }
    const job = panel.modifyQueue.shift()
    panel.workers.modifyProc.command = [
      "nmcli", "connection", "modify", job[0], "connection.autoconnect", job[1]
    ]
    panel.workers.modifyProc.running = true
    panel.modifyInFlight = true
    panel.workers.modifyWatchdog.restart()
  }
  function qrHasPassword(network) {
    if (!network) {
      return false
    }
    return network.security !== WifiSecurityType.Open && network.security !== WifiSecurityType.Owe
  }
  function qrKind(network) {
    const s = network.security
    if (
      s === WifiSecurityType.StaticWep || s === WifiSecurityType.DynamicWep ||
      s === WifiSecurityType.Leap
    ) {
      return "WEP"
    }
    return "WPA"
  }
  function qrEscape(value) {
    return String(value).replace(/([\\;,":])/g, "\\$1")
  }
  function pskValid(network, text) {
    if (!network || text.length === 0) {
      return false
    }
    return panel.qrKind(network) === "WEP" || text.length >= 8
  }
  function submitPsk() {
    const network = panel.findNetwork(panel.pending)
    if (!network) {
      panel.pending = ""
      return false
    }
    const editor = panel.editorForName(panel.pending)
    const text = editor ? editor.text : ""
    if (!panel.pskValid(network, text)) {
      return false
    }
    panel.pskAttempt = panel.pending
    network.connectWithPsk(text)
    panel.pending = ""
    return true
  }
  function pskLoaded(name) {
    return panel.pskCache[name] !== undefined
  }
  function qrPayload(name) {
    const network = panel.findNetwork(name)
    if (!network || !network.known) {
      return ""
    }
    const ssid = panel.qrEscape(network.name)
    if (!panel.qrHasPassword(network)) {
      return "WIFI:T:nopass;S:" + ssid + ";;"
    }
    const psk = panel.pskCache[name]
    if (psk === undefined || psk === "") {
      return ""
    }
    return "WIFI:T:" + panel.qrKind(network) + ";S:" + ssid + ";P:" + panel.qrEscape(psk) + ";;"
  }
  function requestPsk(name) {
    if (!name || panel.pskLoaded(name)) {
      return
    }
    if (
      panel.pskQueue.indexOf(name) < 0 &&
      !(panel.workers.pskProc.running && panel.workers.pskProc.target === name)
    ) {
      panel.pskQueue.push(name)
    }
    panel.pumpPsk()
  }
  function pskProperty(name) {
    const network = panel.findNetwork(name)
    if (!network) {
      return "802-11-wireless-security.psk"
    }
    if (network.security === WifiSecurityType.Leap) {
      return "802-11-wireless-security.leap-password"
    }
    if (panel.qrKind(network) === "WEP") {
      return "802-11-wireless-security.wep-key0"
    }
    return "802-11-wireless-security.psk"
  }
  function pumpPsk() {
    if (panel.workers.pskProc.running || panel.pskQueue.length === 0) {
      return
    }
    const name = panel.pskQueue.shift()
    panel.workers.pskProc.target = name
    panel.workers.pskProc.output = ""
    panel.workers.pskProc.command = [
      "nmcli", "-s", "-g", panel.pskProperty(name), "connection", "show", name
    ]
    panel.workers.pskProc.running = true
    panel.pskInFlight = true
    panel.workers.pskWatchdog.restart()
  }
  function storePsk(name, output) {
    const psk = output.replace(/\n+$/, "")
    const next = {}
    for (const k in panel.pskCache) {
      if (k !== name && panel.pskCache[k] !== "") {
        next[k] = panel.pskCache[k]
      }
    }
    if (psk !== "") {
      next[name] = psk
    }
    panel.pskCache = next
  }
  function dropPsk(name) {
    if (!name || panel.pskCache[name] === undefined) {
      return
    }
    const next = {}
    for (const k in panel.pskCache) {
      if (k !== name) {
        next[k] = panel.pskCache[k]
      }
    }
    panel.pskCache = next
  }
  function toggleSharing(network) {
    if (!network) {
      return false
    }
    const next = panel.sharing === network.name ? "" : network.name
    panel.sharing = next
    if (next !== "" && panel.qrHasPassword(network)) {
      panel.requestPsk(network.name)
    }
    return true
  }
}
