import QtQuick
import "../../theme"
import "../../components"
import "../../services"
import ".."
import "../../services/audio"

Item {
  id: root

  property var model: null
  property var group: null
  property bool animate: true
  property bool expanded: false
  property bool sectionVisible: true
  property bool waveActive: true
  property var routeStream: null
  property var targetFor: null
  property bool anyInputShown: false
  property bool anyOutputShown: false
  property real maxVolume: 1.5
  property var liveNode: null
  property var streamRowShown: null
  property var hasStreamAfter: null

  signal pinToggled(string key)
  signal routePressed(string key, var node, var anchor)
  signal wheeled(var node, real angleDelta)
  signal percentEditingChanged(var editor)

  function streamKids() {
    const out = []
    const kids = rowList.contentItem.children
    for (let i = 0; i < kids.length; i++) {
      if (kids[i] && kids[i].objectName === "streamRow") {
        out.push(kids[i])
      }
    }
    return out
  }

  width: parent ? parent.width : 0
  height: rowList.contentHeight

  ListView {
    id: rowList

    anchors.fill: parent
    interactive: false
    focus: false
    clip: true
    model: root.model
    cacheBuffer: 100000
    move: Transition {
      enabled: root.animate
      NumberAnimation {
        property: "y"
        duration: 220
        easing.type: Easing.OutCubic
      }
    }
    displaced: Transition {
      enabled: root.animate
      NumberAnimation {
        property: "y"
        duration: 220
        easing.type: Easing.OutCubic
      }
    }

    delegate: Item {
      id: rowItem

      objectName: "streamRow"

      required property string viewKey
      required property string rowKey
      required property string kind
      required property string label
      required property bool separator

      readonly property var node: root.liveNode(viewKey)

      readonly property bool pinned: !separator && Pins.isStreamPinned(rowKey)
      readonly property bool shown: separator
        ? (root.anyInputShown && root.anyOutputShown)
        : root.streamRowShown(rowKey, node)
      readonly property bool showDivider: !separator && shown && root.hasStreamAfter(rowKey)
      readonly property var streamEditor: streamRow.percentEditor

      width: rowList.width
      height: shown
        ? (separator ? Math.round(1 * Theme.scale) : streamRow.implicitHeight)
          + Math.round(12 * Theme.scale)
        : 0
      opacity: shown ? 1 : 0
      clip: true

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

      Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        height: Math.round(1 * Theme.scale)
        visible: rowItem.separator
        color: Theme.surfaceHigh
      }

      Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.round(2 * Theme.scale)
        height: Math.round(1 * Theme.scale)
        visible: rowItem.showDivider
        color: Theme.surfaceHigh
      }

      AppStreamRow {
        id: streamRow

        visible: !rowItem.separator
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        node: rowItem.node
        kind: rowItem.kind
        label: rowItem.label
        target: root.targetFor ? root.targetFor(rowItem.node) : "Default"
        pinned: rowItem.pinned
        pinVisible: root.sectionVisible || root.expanded
        open: root.routeStream === rowItem.node
        active: Audio.streamActive(rowItem.node)
        waveActive: root.waveActive && rowItem.shown
        maxVolume: root.maxVolume
        onPinToggled: root.pinToggled(rowItem.rowKey)
        onRoutePressed: anchor => root.routePressed(rowItem.rowKey, rowItem.node, anchor)
        onWheeled: angleDelta => root.wheeled(rowItem.node, angleDelta)
        onPercentEditing: editor => root.percentEditingChanged(editor)
      }
    }
  }
}
