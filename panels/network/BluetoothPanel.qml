import QtQuick
import Quickshell.Bluetooth
import "../../theme"
import "../../components"
import "../../services"
import "../../bar/widgets"
import "../base"

PanelBase {
  id: root

  panelName: "bluetooth"
  pillWell: true
  property var workers: NetworkBtWorkers {
    panel: root
  }
  property var logic: NetworkBtLogic {
    panel: root
  }

  property string expanded: ""
  property string confirmRemove: ""
  property double confirmAt: 0
  property string activating: ""
  property bool activatingIsConnect: false
  property string failed: ""
  property double lastRefresh: 0
  property bool connectedExpanded: true
  property bool pairedExpanded: true
  property bool availableExpanded: true
  property var sortNames: ({})

  readonly property var adapter: Bluetooth.defaultAdapter
  readonly property bool enabled: root.adapter !== null && BtPower.powered
  readonly property bool scanning: root.workers.scanProc.running
  readonly property bool interacting: root.expanded !== "" ||
    root.confirmRemove !== "" || root.activating !== ""

  readonly property var allDevices: {
    if (!root.adapter || !root.adapter.devices) {
      return []
    }
    const list = root.adapter.devices.values ? root.adapter.devices.values : root.adapter.devices
    const out = []
    for (let i = 0; i < list.length; i++) {
      out.push(list[i])
    }
    return out
  }

  readonly property var connectedDevices: root.matchingDevices(d => d.connected)
  readonly property var pairedDevices: root.matchingDevices(
    d => !d.connected && root.pairedOrBonded(d)
  )
  readonly property var availableDevices: root.matchingDevices(
    d => !d.connected && !root.pairedOrBonded(d)
  )

  onAllDevicesChanged: root.rebuildSortNames()
  onInteractingChanged: if (!root.interacting) {
    root.rebuildSortNames()
  }
  onScanningChanged: if (!root.scanning) {
    root.rebuildSortNames()
  }

  readonly property var rows: {
    const out = []
    const groups = [
      {
        section: "connected",
        text: "Connected",
        devices: root.connectedDevices,
        active: true
      },
      {
        section: "paired",
        text: "Paired",
        devices: root.pairedDevices,
        active: false
      },
      {
        section: "available",
        text: "Available",
        devices: root.availableDevices,
        active: false
      }
    ]
    for (let g = 0; g < groups.length; g++) {
      const group = groups[g]
      if (group.devices.length === 0) {
        continue
      }
      out.push({
        kind: "label",
        section: group.section,
        text: group.text
      })
      for (let i = 0; i < group.devices.length; i++) {
        out.push({
          kind: "device",
          section: group.section,
          itemKey: group.devices[i].address,
          active: group.active
        })
      }
    }
    return out
  }
  function matchingDevices(predicate) { return root.logic.matchingDevices(predicate) }
  function sortNameOf(device) { return root.logic.sortNameOf(device) }
  function rebuildSortNames() { return root.logic.rebuildSortNames() }
  function nameOf(device) { return root.logic.nameOf(device) }
  function findDevice(address) { return root.logic.findDevice(address) }
  function glyphFor(device) { return root.logic.glyphFor(device) }
  function batteryPct(device) { return root.logic.batteryPct(device) }
  function batteryGlyph(device) { return root.logic.batteryGlyph(device) }
  function busy(device) { return root.logic.busy(device) }
  function failDevice(address) { return root.logic.failDevice(address) }
  function clearFailure(address) { return root.logic.clearFailure(address) }
  function rescan() { return root.logic.rescan() }
  function maybeRescan() { return root.logic.maybeRescan() }
  function pairedOrBonded(device) { return root.logic.pairedOrBonded(device) }
  function activate(device) { return root.logic.activate(device) }
  function requestPair(device) { return root.logic.requestPair(device) }
  function requestRemove(device) { return root.logic.requestRemove(device) }
  function rowSection(address) { return root.logic.rowSection(address) }
  function applySection(section, value) { return root.logic.applySection(section, value) }
  function toggleSection(section) { return root.logic.toggleSection(section) }
  function sectionExpanded(section) { return root.logic.sectionExpanded(section) }
  function toggleTrusted(device) { return root.logic.toggleTrusted(device) }
  function toggleConnected(device) { return root.logic.toggleConnected(device) }
  function testBluetoothState() { return root.logic.testBluetoothState() }
  function testToggleSection(section) { return root.logic.testToggleSection(section) }
  function testSetSection(section, state) { return root.logic.testSetSection(section, state) }
  function testToggleExpanded(address) { return root.logic.testToggleExpanded(address) }
  function testAskRemove(address) { return root.logic.testAskRemove(address) }
  function testConfirmRemove() { return root.logic.testConfirmRemove() }
  function testCancelRemove() { return root.logic.testCancelRemove() }
  function testToggleTrusted(address) { return root.logic.testToggleTrusted(address) }
  function testToggleConnected(address) { return root.logic.testToggleConnected(address) }
  onOpenChanged: {
    if (root.open) {
      root.expanded = ""
      root.confirmRemove = ""
      root.activating = ""
      root.failed = ""
      root.rescan()
    } else {
      root.workers.scanProc.running = false
    }
  }
  PanelHeader {
    title: "Bluetooth"

    IconButton {
      name: "refresh"
      visible: root.enabled
      enabled: !root.scanning
      iconColor: root.scanning ? Theme.overlay : Theme.text
      spinning: root.scanning
      onClicked: root.rescan()
    }

    Switch {
      anchors.verticalCenter: parent.verticalCenter
      enabled: root.adapter !== null
      opacity: root.adapter ? 1 : 0.4
      checked: root.enabled
      onToggled: BtPower.setPowered(!root.enabled)
    }
  }

  Rectangle {
    visible: root.enabled
    width: parent.width
    height: visible ? Math.round(44 * Theme.scale) : 0
    radius: Theme.rowRadius
    color: Theme.surface
    antialiasing: true

    Text {
      anchors.left: parent.left
      anchors.leftMargin: Math.round(14 * Theme.scale)
      anchors.verticalCenter: parent.verticalCenter
      anchors.right: discoverSwitch.left
      anchors.rightMargin: Math.round(8 * Theme.scale)
      text: "Discoverable by nearby devices"
      color: Theme.text
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSize
      elide: Text.ElideRight
    }

    Switch {
      id: discoverSwitch

      anchors.right: parent.right
      anchors.rightMargin: Math.round(10 * Theme.scale)
      anchors.verticalCenter: parent.verticalCenter
      checked: root.adapter ? root.adapter.discoverable : false
      onToggled: if (root.adapter) {
        root.adapter.discoverable = !root.adapter.discoverable
      }
    }
  }

  PlaceholderCard {
    shown: !root.enabled || root.rows.length === 0
    instant: !root.enabled
    icon: root.enabled ? "bluetooth" : "bluetooth-off"
    text: !root.enabled ?
      (root.adapter ? "Bluetooth is off" : "No Bluetooth adapter found") :
      root.scanning ? "Scanning" : "No devices found"
    rolling: root.enabled && root.rows.length === 0 && root.scanning
    animateHeight: root.geometrySettled
  }

  SectionList {
    id: list

    visible: root.enabled && count > 0
    height: visible ? contentHeight : 0
    reorderAnimation: root.geometrySettled
    entries: root.rows
    sections: ({
        connected: root.connectedExpanded,
        paired: root.pairedExpanded,
        available: root.availableExpanded
      })
    onSectionToggled: root.toggleSection(section)

    delegate: NetworkBtRow {
      btPanel: root
      sectionList: list
    }
  }
}
