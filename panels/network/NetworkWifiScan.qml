import QtQuick
import Quickshell

QtObject {
  id: root

  property var panel: null

  function startScan() {
    if (panel.workers.qrProc.running) {
      return
    }
    panel.scanFrame = ""
    panel.workers.qrProc.command = ["bun", panel.scanToolPath]
    panel.workers.qrProc.running = true
    panel.workers.scanFailTimer.restart()
  }
  function stopScan() {
    if (panel.workers.qrProc.running) {
      panel.workers.qrProc.running = false
    }
    panel.scanFrame = ""
  }
  function scanHandleError(msg) {
    if (msg.error === "camera-unavailable") {
      panel.scanPhase = "unavailable"
      panel.scanStatus = "Camera unavailable"
      return true
    }
    if (msg.error === "missing-deps") {
      panel.scanPhase = "missing"
      panel.scanStatus = "Decoder missing"
      return true
    }
    if (msg.error === "no-image") {
      panel.scanStatus = "No image in clipboard"
      return true
    }
    return false
  }
  function scanLine(data) {
    const line = data.trim()
    if (line === "") {
      return
    }
    let msg
    try {
      msg = JSON.parse(line)
    } catch (e) {
      return
    }
    if (panel.scanHandleError(msg)) {
      return
    }
    if (msg.payload !== undefined) {
      panel.scanLastPayload = msg.payload
      if (!panel.workers.joinProc.running && msg.payload !== panel.scanTriedPayload) {
        panel.handleScanPayload(msg.payload)
        if (panel.scanPhase === "connecting") {
          panel.scanTriedPayload = msg.payload
        }
      }
      return
    }
    if (msg.frame !== undefined) {
      panel.scanFrame = msg.frame
    }
  }
  function decodeLine(data) {
    if (panel.decodeMode === "") {
      return
    }
    const line = data.trim()
    if (line === "") {
      return
    }
    let msg
    try {
      msg = JSON.parse(line)
    } catch (e) {
      return
    }
    if (panel.scanHandleError(msg)) {
      return
    }
    if (msg.payload === undefined) {
      return
    }
    panel.scanLastPayload = msg.payload
    if (panel.decodeMode === "file") {
      panel.scanDecoded = panel.parseWifiPayload(msg.payload)
      return
    }
    if (panel.workers.joinProc.running) {
      panel.scanStatus = "Still connecting to " + panel.scanTarget
      return
    }
    panel.handleScanPayload(msg.payload)
  }
  function scanProcExited(code) {
    if (!panel.scanOpen || panel.scanPhase === "connecting") {
      return
    }
    if (code === 2) {
      panel.scanPhase = "unavailable"
      panel.scanStatus = "Camera unavailable"
      return
    }
    if (code === 3) {
      panel.scanPhase = "missing"
      panel.scanStatus = "Decoder missing"
      return
    }
    panel.scanPhase = "error"
    panel.scanStatus = "Scan stopped"
  }
  function parseWifiPayload(text) {
    if (text.indexOf("WIFI:") !== 0) {
      return null
    }
    const body = text.slice(5)
    const fields = []
    let cur = ""
    let esc = false
    for (let i = 0; i < body.length; i++) {
      const c = body[i]
      if (esc) {
        cur += c
        esc = false
        continue
      }
      if (c === "\\") {
        esc = true
        continue
      }
      if (c === ";") {
        fields.push(cur)
        cur = ""
        continue
      }
      cur += c
    }
    fields.push(cur)
    const out = {
      hidden: false,
      psk: ""
    }
    for (let i = 0; i < fields.length; i++) {
      const idx = fields[i].indexOf(":")
      if (idx < 0) {
        if (fields[i] === "H") {
          out.hidden = true
        }
        continue
      }
      if (idx === 0) {
        continue
      }
      const key = fields[i].slice(0, idx)
      const value = fields[i].slice(idx + 1)
      if (key === "T") {
        out.security = value
      } else if (key === "S") {
        out.ssid = value
      } else if (key === "P") {
        out.psk = value
      } else if (key === "H") {
        out.hidden = value === "true" || value === "h"
      }
    }
    if (!out.ssid) {
      return null
    }
    if (out.security === "WPA2" || out.security === "WPA3") {
      out.security = "WPA"
    }
    if (!out.security || out.security === "nopass") {
      out.security = "nopass"
      out.psk = ""
    } else if (out.security !== "WPA" && out.security !== "WEP") {
      return null
    }
    if (out.security !== "nopass" && out.psk === "") {
      return null
    }
    return out
  }
  function handleScanPayload(payload) {
    if (panel.scanPhase === "connecting") {
      return
    }
    const parsed = panel.parseWifiPayload(payload)
    if (!parsed) {
      panel.scanStatus = "Not a Wi-Fi code"
      return
    }
    panel.joinScanned(parsed)
  }
  function joinScanned(parsed) {
    if (!parsed) {
      return false
    }
    if (panel.connectedNetwork && parsed.ssid === panel.connectedNetwork.name) {
      panel.scanStatus = "Already connected"
      return true
    }
    panel.scanParsed = parsed
    panel.scanTarget = parsed.ssid
    panel.scanResumePhase = panel.workers.qrProc.running ? "scanning" : panel.scanPhase
    panel.scanPhase = "connecting"
    panel.scanStatus = "Connecting to " + parsed.ssid + "..."
    const cmd = ["nmcli", "device", "wifi", "connect", parsed.ssid, "ifname", panel.wifiIface()]
    if (parsed.hidden) {
      cmd.push("hidden", "yes")
    }
    if (parsed.security === "WPA" || parsed.security === "WEP") {
      cmd.push("password", parsed.psk)
    }
    panel.workers.joinProc.command = cmd
    panel.workers.joinProc.running = true
    panel.joinInFlight = true
    panel.workers.joinWatchdog.restart()
    return true
  }
  function joinFailed(reason) {
    panel.joinInFlight = false
    panel.workers.joinWatchdog.stop()
    Quickshell.execDetached([
      "notify-send", "-a", "opencode", "-u", "normal", "opencode",
      "Wi-Fi: connection to " + panel.scanTarget + " failed (" + reason + ")"
    ])
    if (!panel.scanOpen || panel.scanPhase !== "connecting") {
      return
    }
    panel.scanPhase = panel.scanResumePhase
    panel.scanStatus = "Failed: " + reason
  }
  function openScanCard() {
    if (!panel.enabled) {
      return false
    }
    if (panel.scanOpen) {
      return true
    }
    panel.closeRowFlows()
    panel.scanOpen = true
    panel.scanPhase = "scanning"
    panel.scanStatus = "Scanning..."
    panel.scanTriedPayload = ""
    panel.startScan()
    return true
  }
  function closeScanCard() {
    if (!panel.scanOpen) {
      return false
    }
    panel.scanOpen = false
    panel.scanPhase = "idle"
    panel.scanStatus = ""
    panel.stopScan()
    if (panel.decodeMode === "paste") {
      panel.decodeMode = ""
      panel.workers.decodeProc.running = false
    }
    panel.focusKeyCatcher()
    return true
  }
  function pasteScan() {
    if (!panel.scanOpen || panel.workers.decodeProc.running) {
      return false
    }
    panel.decodeMode = "paste"
    panel.workers.decodeProc.command = ["bun", panel.scanToolPath, "--paste"]
    panel.workers.decodeProc.running = true
    return true
  }
  function toggleScanCard() {
    return panel.scanOpen ? panel.closeScanCard() : panel.openScanCard()
  }
}
