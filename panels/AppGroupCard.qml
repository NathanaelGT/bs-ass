import QtQuick
import Quickshell
import "../theme"
import "../components"
import "../services"
import "../services/audio"
import "audio"

Rectangle {
  id: root

  property var group: null
  property bool expanded: false
  property bool appPinned: false
  property bool sectionVisible: true
  property bool waveActive: true
  property bool animate: true
  property var routeStream: null
  property var targetFor: null
  property real maxVolume: 1.5
  property bool dragging: false
  property bool settling: false
  property real dragDelta: 0
  property real dropShift: 0
  property real previewShift: 0
  property bool snapPreview: false

  readonly property string dragKey: root.group ? root.group.name : ""

  signal toggleExpanded
  signal appPinToggled
  signal pinToggled(string key)
  signal routePressed(string key, var node, var anchor)
  signal wheeled(var node, real angleDelta)
  signal percentEditing(var editor)
  signal dragStarted(string key, real sceneY)
  signal dragMoved(real sceneY)
  signal dragEnded
  signal dragCancelled

  property var activePercentEditor: null

  function liveNode(viewKey) {
    const rows = root.group ? root.group.rows : []
    for (let i = 0; i < rows.length; i++) {
      const row = rows[i]
      if (row.separator !== true && row.viewKey === viewKey) {
        return row.node
      }
    }
    return null
  }

  ListModel {
    id: rowModel
  }

  function streamKids() {
    return rowView.streamKids()
  }

  function refreshPercentEditor() {
    let found = null
    const kids = root.streamKids()
    for (let i = 0; i < kids.length; i++) {
      const editor = kids[i].streamEditor
      if (editor && editor.editing) {
        found = editor
        break
      }
    }
    root.activePercentEditor = found
  }

  function cancelPercentEdits() {
    const kids = root.streamKids()
    for (let i = 0; i < kids.length; i++) {
      const editor = kids[i].streamEditor
      if (editor && editor.editing) {
        editor.cancel()
      }
    }
    root.activePercentEditor = null
  }

  function percentEditorAt(rowIndex) {
    let seen = -1
    let target = ""
    for (let i = 0; i < rowModel.count; i++) {
      const row = rowModel.get(i)
      if (row.separator) {
        continue
      }
      seen += 1
      if (seen === rowIndex) {
        target = row.rowKey
        break
      }
    }
    if (!target) {
      return null
    }
    const kids = root.streamKids()
    for (let i = 0; i < kids.length; i++) {
      if (kids[i].rowKey === target) {
        return kids[i].streamEditor
      }
    }
    return null
  }

  function viewKeyAt(rows, viewKey) {
    for (let j = 0; j < rows.length; j++) {
      const row = rows[j]
      if ((row.separator === true ? "__separator__" : row.viewKey) === viewKey) {
        return j
      }
    }
    return -1
  }

  function syncRows() {
    const rows = root.group ? root.group.rows : []
    for (let i = rowModel.count - 1; i >= 0; i--) {
      if (root.viewKeyAt(rows, rowModel.get(i).viewKey) < 0) {
        rowModel.remove(i)
      }
    }
    for (let j = 0; j < rows.length; j++) {
      const row = rows[j]
      const viewKey = row.separator === true ? "__separator__" : row.viewKey
      const rowKey = row.separator === true ? "__separator__" : row.key
      const kind = row.kind ? row.kind : ""
      const label = row.name ? row.name : ""
      const separator = row.separator === true
      let at = -1
      for (let i = 0; i < rowModel.count; i++) {
        if (rowModel.get(i).viewKey === viewKey) {
          at = i
          break
        }
      }
      if (at < 0) {
        rowModel.insert(j, {
          viewKey: viewKey,
          rowKey: rowKey,
          kind: kind,
          label: label,
          separator: separator
        })
      } else {
        if (at !== j) {
          rowModel.move(at, j, 1)
        }
        if (rowModel.get(j).rowKey !== rowKey) {
          rowModel.setProperty(j, "rowKey", rowKey)
        }
        if (rowModel.get(j).kind !== kind) {
          rowModel.setProperty(j, "kind", kind)
        }
        if (rowModel.get(j).label !== label) {
          rowModel.setProperty(j, "label", label)
        }
        if (rowModel.get(j).separator !== separator) {
          rowModel.setProperty(j, "separator", separator)
        }
      }
    }
  }

  onGroupChanged: root.syncRows()

  readonly property bool anyInputShown: {
    if (!root.group) {
      return false
    }
    for (let i = 0; i < root.group.inputs.length; i++) {
      if (root.streamRowShown(root.group.inputs[i].key, root.group.inputs[i].node)) {
        return true
      }
    }
    return false
  }
  readonly property bool anyOutputShown: {
    if (!root.group) {
      return false
    }
    for (let i = 0; i < root.group.outputs.length; i++) {
      if (root.streamRowShown(root.group.outputs[i].key, root.group.outputs[i].node)) {
        return true
      }
    }
    return false
  }
  readonly property bool hasStreams: root.group
    ? (root.group.inputs.length + root.group.outputs.length) > 0
    : false
  readonly property bool hasContent: root.hasStreams
  readonly property bool hasPinned: {
    if (root.group && Pins.isAppPinned(root.group.name)) {
      return true
    }
    if (!root.group || !root.group.rows) {
      return false
    }
    const rows = root.group.rows
    for (let i = 0; i < rows.length; i++) {
      if (rows[i].separator !== true && Pins.isStreamPinned(rows[i].key)) {
        return true
      }
    }
    return false
  }
  readonly property bool liveActive: {
    const rows = root.group ? root.group.rows : []
    for (let i = 0; i < rows.length; i++) {
      const row = rows[i]
      if (row.separator === true) {
        continue
      }
      if (Audio.streamActive(row.node)) {
        return true
      }
    }
    return false
  }

  function streamRowShown(key, node) {
    if (root.expanded) {
      return true
    }
    if (Pins.isStreamPinned(key)) {
      return true
    }
    return Audio.streamActive(node)
  }

  function rowShownAt(i) {
    const rows = root.group ? root.group.rows : []
    if (i < 0 || i >= rows.length) {
      return false
    }
    const row = rows[i]
    if (row.separator === true) {
      return root.anyInputShown && root.anyOutputShown
    }
    return root.streamRowShown(row.key, row.node)
  }

  function hasStreamAfter(key) {
    const rows = root.group ? root.group.rows : []
    let seen = false
    for (let j = 0; j < rows.length; j++) {
      const row = rows[j]
      if (!seen) {
        if (row.separator !== true && row.key === key) {
          seen = true
        }
        continue
      }
      if (row.separator === true) {
        if (root.anyInputShown && root.anyOutputShown) {
          return false
        }
      } else if (root.rowShownAt(j)) {
        return true
      }
    }
    return false
  }

  width: parent ? parent.width : 0
  height: ((root.expanded || root.hasPinned || root.liveActive) && root.hasContent)
    || (root.appPinned && root.sectionVisible && !root.hasContent)
    ? column.implicitHeight + Math.round(16 * Theme.scale)
    : 0
  opacity: (((root.expanded || root.hasPinned || root.liveActive) && root.hasContent)
    || (root.appPinned && root.sectionVisible && !root.hasContent)
    ? 1 : 0) * (root.dragging || root.settling ? 0.5 : 1)
  layer.enabled: root.dragging || root.settling
  radius: Theme.rowRadius
  color: Theme.surface
  antialiasing: true
  clip: true

  transform: [
    Translate {
      y: root.settling ? root.dropShift : (root.dragging ? root.dragDelta : 0)
    },
    Translate {
      y: root.dragging ? 0 : root.previewShift
      Behavior on y {
        enabled: !root.snapPreview
        NumberAnimation {
          duration: 180
          easing.type: Easing.OutCubic
        }
      }
    }
  ]

  Behavior on height {
    enabled: root.animate
    NumberAnimation {
      duration: 220
      easing.type: Easing.OutCubic
    }
  }
  Behavior on opacity {
    enabled: root.animate
    NumberAnimation {
      duration: 160
      easing.type: Easing.OutCubic
    }
  }

  Column {
    id: column

    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.leftMargin: Math.round(12 * Theme.scale)
    anchors.rightMargin: Math.round(12 * Theme.scale)
    anchors.topMargin: Math.round(8 * Theme.scale)
    spacing: 0

    AudioAppGroupHeader {
      group: root.group
      expanded: root.expanded
      appPinned: root.appPinned
      sectionVisible: root.sectionVisible
      dragging: root.dragging
      dragKey: root.dragKey
      onToggleExpanded: root.toggleExpanded()
      onAppPinToggled: root.appPinToggled()
      onDragStarted: (key, sceneY) => root.dragStarted(key, sceneY)
      onDragMoved: sceneY => root.dragMoved(sceneY)
      onDragEnded: root.dragEnded()
      onDragCancelled: root.dragCancelled()
    }

    AudioAppGroupRowList {
      id: rowView

      model: rowModel
      group: root.group
      animate: root.animate
      expanded: root.expanded
      sectionVisible: root.sectionVisible
      waveActive: root.waveActive
      routeStream: root.routeStream
      targetFor: root.targetFor
      anyInputShown: root.anyInputShown
      anyOutputShown: root.anyOutputShown
      maxVolume: root.maxVolume
      liveNode: viewKey => root.liveNode(viewKey)
      streamRowShown: (key, node) => root.streamRowShown(key, node)
      hasStreamAfter: key => root.hasStreamAfter(key)
      onPinToggled: key => root.pinToggled(key)
      onRoutePressed: (key, node, anchor) => root.routePressed(key, node, anchor)
      onWheeled: (node, angleDelta) => root.wheeled(node, angleDelta)
      onPercentEditingChanged: editor => {
        if (editor) {
          root.activePercentEditor = editor
        } else {
          root.refreshPercentEditor()
        }
        root.percentEditing(root.activePercentEditor)
      }
    }
  }
}
