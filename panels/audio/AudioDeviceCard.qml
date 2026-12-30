import QtQuick
import "../../theme"
import "../../components"
import "../../services"

Item {
  id: root

  property string kind: "output"
  property var devices: []
  property bool showAll: false
  property bool waveActive: true
  property real maxVolume: 1.5
  property var flickable: null

  signal setDefault(var node)
  signal togglePin(string name)
  signal wheeled(var node, real angleDelta)
  signal reordered(string name, int target)

  DragReorder {
    id: dragger

    listView: deviceList
    model: deviceModel
    keyRole: "key"
    rowObjectName: "deviceRow"
    flickable: root.flickable
    onMoved: (key, target) => root.reordered(key, target)
  }

  property var activeEditor: null
  property var nameEditors: []
  property var activePercentEditor: null
  property var percentEditors: []

  ListModel {
    id: deviceModel
  }

  function syncDevices() {
    const devices = root.devices
    for (let i = deviceModel.count - 1; i >= 0; i--) {
      const key = deviceModel.get(i).key
      let found = false
      for (let j = 0; j < devices.length; j++) {
        if (devices[j].name === key) {
          found = true
          break
        }
      }
      if (!found) {
        deviceModel.remove(i)
      }
    }
    for (let j = 0; j < devices.length; j++) {
      const entry = devices[j]
      const key = entry.name
      let at = -1
      for (let i = 0; i < deviceModel.count; i++) {
        if (deviceModel.get(i).key === key) {
          at = i
          break
        }
      }
      if (at < 0) {
        deviceModel.insert(j, {
          key: key,
          present: entry.present === true,
          current: entry.current === true,
          pinned: entry.pinned === true,
          sticky: entry.sticky === true,
          dormant: entry.dormant === true,
          monitored: entry.monitored === true
        })
      } else {
        if (at !== j) {
          deviceModel.move(at, j, 1)
        }
        if (deviceModel.get(j).present !== (entry.present === true)) {
          deviceModel.setProperty(j, "present", entry.present === true)
        }
        if (deviceModel.get(j).current !== (entry.current === true)) {
          deviceModel.setProperty(j, "current", entry.current === true)
        }
        if (deviceModel.get(j).pinned !== (entry.pinned === true)) {
          deviceModel.setProperty(j, "pinned", entry.pinned === true)
        }
        if (deviceModel.get(j).sticky !== (entry.sticky === true)) {
          deviceModel.setProperty(j, "sticky", entry.sticky === true)
        }
        if (deviceModel.get(j).dormant !== (entry.dormant === true)) {
          deviceModel.setProperty(j, "dormant", entry.dormant === true)
        }
        if (deviceModel.get(j).monitored !== (entry.monitored === true)) {
          deviceModel.setProperty(j, "monitored", entry.monitored === true)
        }
      }
    }
  }

  onDevicesChanged: root.syncDevices()

  function registerEditor(editor, key) {
    const next = root.nameEditors.slice()
    next.push({
      editor: editor,
      key: key
    })
    root.nameEditors = next
  }

  function unregisterEditor(editor) {
    root.nameEditors = root.nameEditors.filter(entry => entry.editor !== editor)
  }

  function findNameEditor(displayText) {
    for (let i = 0; i < root.nameEditors.length; i++) {
      if (root.nameEditors[i].editor.text === displayText) {
        return root.nameEditors[i].editor
      }
    }
    return null
  }

  function testNodeName(displayText) {
    for (let i = 0; i < root.nameEditors.length; i++) {
      if (root.nameEditors[i].editor.text === displayText) {
        return root.nameEditors[i].key
      }
    }
    return ""
  }

  function registerPercentEditor(editor, key) {
    const next = root.percentEditors.slice()
    next.push({
      editor: editor,
      key: key
    })
    root.percentEditors = next
  }

  function unregisterPercentEditor(editor) {
    root.percentEditors = root.percentEditors.filter(entry => entry.editor !== editor)
  }

  function findPercentEditor(nodeName) {
    for (let i = 0; i < root.percentEditors.length; i++) {
      if (root.percentEditors[i].key === nodeName) {
        return root.percentEditors[i].editor
      }
    }
    return null
  }

  function cancelEdit() {
    const editor = root.activeEditor
    root.activeEditor = null
    if (editor) {
      editor.cancel()
    }
    const percentEditor = root.activePercentEditor
    root.activePercentEditor = null
    if (percentEditor) {
      percentEditor.cancel()
    }
  }

  function nodeFor(key) {
    for (let i = 0; i < root.devices.length; i++) {
      if (root.devices[i].name === key) {
        return root.devices[i].node
      }
    }
    return null
  }

  implicitHeight: cardColumn.implicitHeight + Math.round(16 * Theme.scale)

  MouseArea {
    anchors.fill: parent
    enabled: dragger.dragging
    acceptedButtons: Qt.RightButton
    z: 10
    onPressed: mouse => {
      if (mouse.button === Qt.RightButton) {
        dragger.cancel()
      }
    }
  }

  Rectangle {
    anchors.fill: parent
    radius: Theme.cardRadius
    color: Theme.surface
    antialiasing: true

    Column {
      id: cardColumn

      anchors.left: parent.left
      anchors.right: parent.right
      anchors.top: parent.top
      anchors.leftMargin: Math.round(12 * Theme.scale)
      anchors.rightMargin: Math.round(12 * Theme.scale)
      anchors.topMargin: Math.round(8 * Theme.scale)
      spacing: 0

      Item {
        width: cardColumn.width
        height: deviceList.contentHeight

        ListView {
          id: deviceList

          anchors.fill: parent
          interactive: false
          focus: false
          clip: !dragger.dragging
          model: deviceModel
          cacheBuffer: 100000
          move: Transition {
            enabled: !dragger.suppressMove
            NumberAnimation {
              property: "y"
              duration: 220
              easing.type: Easing.OutCubic
            }
          }
          displaced: Transition {
            enabled: !dragger.suppressMove
            NumberAnimation {
              property: "y"
              duration: 220
              easing.type: Easing.OutCubic
            }
          }

          delegate: AudioDeviceRow {
            card: root
            drag: dragger
            listWidth: deviceList.width
          }
        }
      }
    }
  }
}
