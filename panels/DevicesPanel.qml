import QtQuick
import "../theme"
import "../components"
import "../services"
import "../bar/widgets"
import "base"
import "network"

PanelBase {
  id: root

  panelName: "devices"
  pillWell: true

  property var rowKeys: []
  property var activeEditor: null
  property string dropKey: ""
  property string dropZone: ""
  property bool dropLink: false
  readonly property bool dropActive: Panels.deviceDrag || dropArea.containsDrag

  cancelItem: root.activeEditor
  dragActive: root.dropActive
  property var logic: NetworkDevicesLogic {
    panel: root
  }

  function syncRowKeys() { return root.logic.syncRowKeys() }
  function markSeen(key, text) { return root.logic.markSeen(key, text) }
  function batteryGlyph(battery) { return root.logic.batteryGlyph(battery) }
  function batteryText(battery) { return root.logic.batteryText(battery) }
  function runAction(key, actionKey) { return root.logic.runAction(key, actionKey) }
  function editAction(key, actionKey, value) { return root.logic.editAction(key, actionKey, value) }
  function actionGroups(actions) { return root.logic.actionGroups(actions) }
  function droppable(key) { return root.logic.droppable(key) }
  function isLinkDrag(drag) { return root.logic.isLinkDrag(drag) }
  function linkTargets(key) { return root.logic.linkTargets(key) }
  function isImage(drop) { return root.logic.isImage(drop) }
  function mozString(drop, format) { return root.logic.mozString(drop, format) }
  function isInline(url) { return root.logic.isInline(url) }
  function imageName(drop, url) { return root.logic.imageName(drop, url) }
  function inlineImage(drop, url) { return root.logic.inlineImage(drop, url) }
  function dropUrls(drop) { return root.logic.dropUrls(drop) }
  function dropOn(key, urls, imageName, imageData, linkTarget) {
    return root.logic.dropOn(key, urls, imageName, imageData, linkTarget)
  }
  function testDevicesState() { return root.logic.testDevicesState() }

  function dropCardAt(x, y) {
    for (let i = 0; i < cardRepeater.count; i++) {
      const card = cardRepeater.itemAt(i)
      if (card && card.contains(dropArea.mapToItem(card, x, y)) && root.droppable(card.modelData)) {
        return card
      }
    }
    return null
  }

  function dropZoneAt(card, x, y) {
    const targets = card ? root.linkTargets(card.modelData) : []
    if (targets.length === 0) {
      return ""
    }
    const slot = Math.floor(dropArea.mapToItem(card, x, y).x / card.width * targets.length)
    return targets[Math.max(0, Math.min(targets.length - 1, slot))].key
  }

  function trackDrag(x, y) {
    const card = root.dropCardAt(x, y)
    root.dropKey = card ? card.modelData : ""
    root.dropZone = root.dropZoneAt(card, x, y)
  }

  function endDrag() {
    root.dropKey = ""
    root.dropZone = ""
    root.dropLink = false
  }

  Component.onCompleted: root.syncRowKeys()
  onOpenChanged: if (root.open) {
    Drivers.refreshAll(ConnectedDevices.devices)
  }
  onCancelRequested: if (root.activeEditor) {
    root.activeEditor.cancel()
  }
  onActiveEditorChanged: if (!root.activeEditor) {
    root.focusKeyCatcher()
  }

  Connections {
    target: ConnectedDevices

    function onDevicesChanged() {
      root.syncRowKeys()
    }
  }

  overlayData: DropArea {
    id: dropArea

    anchors.fill: parent
    onEntered: drag => {
      drag.accepted = drag.hasUrls
      root.dropLink = drag.hasUrls && root.isLinkDrag(drag)
      root.trackDrag(drag.x, drag.y)
    }
    onPositionChanged: drag => root.trackDrag(drag.x, drag.y)
    onExited: root.endDrag()
    onDropped: drop => {
      const card = root.dropCardAt(drop.x, drop.y)
      const key = card ? card.modelData : ""
      const zone = root.dropZoneAt(card, drop.x, drop.y)
      const urls = root.dropUrls(drop)
      root.endDrag()
      Panels.deviceDrag = false
      if (
        key.length > 0 && urls.length > 0 &&
        root.dropOn(
          key, urls, root.imageName(drop, urls[0]),
          root.inlineImage(drop, urls[0]), zone
        )
      ) {
        drop.accept(Qt.CopyAction)
      }
    }
  }

  PanelHeader {
    title: "Devices"
  }

  PlaceholderCard {
    shown: root.rowKeys.length === 0
    icon: "devices"
    text: "No devices connected"
    animateHeight: root.geometrySettled
  }

  Column {
    width: parent.width
    spacing: Math.round(6 * Theme.scale)

    Repeater {
      id: cardRepeater

      model: root.rowKeys

      delegate: NetworkDeviceCard {
        devicesPanel: root
      }
    }
  }
}
