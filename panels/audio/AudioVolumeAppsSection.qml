import QtQuick
import "../../theme"
import "../../components"
import "../../services"
import ".."
import "../../services/audio"

Item {
  id: root

  property bool measuring: false
  property bool appExpanded: false
  property bool waveActive: true
  property var routeStream: null
  property var flickable: null
  property bool geometrySettled: false
  property var expandedFor: null
  property var hasVisibleAppCards: null
  property var targetFor: null

  signal toggleApp(string name)
  signal toggleAppPin(string name)
  signal pinToggled(string key)
  signal routePressed(string key, var node, var anchor)
  signal wheeled(var node, real angleDelta)
  signal percentEditing(var editor)

  function appCards() {
    const out = []
    const kids = appList.contentItem.children
    for (let i = 0; i < kids.length; i++) {
      const child = kids[i]
      if (child && child.objectName === "appCard" && child.card) {
        out.push(child.card)
      }
    }
    return out
  }

  function syncGroups(groups) {
    for (let i = appModel.count - 1; i >= 0; i--) {
      const name = appModel.get(i).name
      let found = false
      for (let j = 0; j < groups.length; j++) {
        if (groups[j].name === name) {
          found = true
          break
        }
      }
      if (!found) {
        appModel.remove(i)
      }
    }
    for (let j = 0; j < groups.length; j++) {
      const item = groups[j]
      let at = -1
      for (let i = 0; i < appModel.count; i++) {
        if (appModel.get(i).name === item.name) {
          at = i
          break
        }
      }
      if (at < 0) {
        appModel.insert(j, {
          name: item.name,
          groupData: item
        })
      } else {
        if (at !== j) {
          appModel.move(at, j, 1)
        }
        appModel.setProperty(j, "groupData", item)
      }
    }
  }

  ListModel {
    id: appModel
  }

  width: parent.width
  height: appColumn.height

  Column {
    id: appColumn

    width: parent.width
    spacing: 0

    Item {
      width: parent.width
      height: appList.contentHeight

      DragReorder {
        id: appDragger

        listView: appList
        model: appModel
        keyRole: "name"
        rowObjectName: "appCard"
        flickable: root.flickable
        maxTarget: Pins.apps.length - 1
        onMoved: (key, target) => Pins.reorderApp(key, target)
      }

      ListView {
        id: appList

        anchors.fill: parent
        interactive: false
        focus: false
        clip: !appDragger.dragging
        model: appModel
        spacing: Theme.gap
        cacheBuffer: 100000
        move: Transition {
          enabled: !root.measuring && !appDragger.suppressMove
          NumberAnimation {
            property: "y"
            duration: 220
            easing.type: Easing.OutCubic
          }
        }
        displaced: Transition {
          enabled: !root.measuring && !appDragger.suppressMove
          NumberAnimation {
            property: "y"
            duration: 220
            easing.type: Easing.OutCubic
          }
        }

        delegate: Item {
          id: appDelegate

          objectName: "appCard"

          readonly property string dragKey: groupData.name
          readonly property var card: appCard

          width: appList.width
          height: appCard.height
          z: appCard.dragging || appCard.settling ? 2 : 0

          AppGroupCard {
            id: appCard

            width: parent.width
            group: groupData
            expanded: root.expandedFor(group.name)
            appPinned: Pins.isAppPinned(group.name)
            sectionVisible: root.appExpanded
            waveActive: root.waveActive
            animate: !root.measuring
            routeStream: root.routeStream
            targetFor: node => root.targetFor(node)
            maxVolume: Audio.maxVolume
            dragging: appDragger.dragging && appDragger.dragKey === groupData.name
            settling: appDragger.settling && appDragger.settleKey === groupData.name
            dragDelta: appDragger.dragDelta
            dropShift: appDragger.dropShift
            previewShift: appDragger.previewForKey(groupData.name)
            snapPreview: appDragger.snapPreview
            onToggleExpanded: root.toggleApp(group.name)
            onAppPinToggled: root.toggleAppPin(group.name)
            onPinToggled: key => root.pinToggled(key)
            onRoutePressed: (key, node, anchor) => root.routePressed(key, node, anchor)
            onWheeled: (node, angleDelta) => root.wheeled(node, angleDelta)
            onPercentEditing: editor => root.percentEditing(editor)
            onDragStarted: (key, sceneY) => appDragger.begin(key, sceneY)
            onDragMoved: sceneY => appDragger.update(sceneY)
            onDragEnded: () => appDragger.end()
            onDragCancelled: () => appDragger.cancel()
          }
        }
      }

      MouseArea {
        anchors.fill: parent
        enabled: appDragger.dragging
        acceptedButtons: Qt.RightButton
        z: 10
        onPressed: mouse => {
          if (mouse.button === Qt.RightButton) {
            appDragger.cancel()
          }
        }
      }
    }

    Rectangle {
      id: appPlaceholder

      width: parent.width
      height: !root.hasVisibleAppCards() ? Math.round(76 * Theme.scale) + Theme.gap : 0
      radius: Theme.rowRadius
      color: Theme.surface
      antialiasing: true
      visible: !root.hasVisibleAppCards() || appPlaceholder.height > 0.5
      clip: true
      opacity: !root.hasVisibleAppCards() ? 1 : 0

      Behavior on height {
        enabled: root.geometrySettled
        NumberAnimation {
          duration: 220
          easing.type: Easing.OutCubic
        }
      }
      Behavior on opacity {
        NumberAnimation {
          duration: 120
          easing.type: Easing.OutCubic
        }
      }

      Column {
        anchors.centerIn: parent
        spacing: Math.round(8 * Theme.scale)

        Icon {
          anchors.horizontalCenter: parent.horizontalCenter
          name: "volume-off"
          color: Theme.overlay
          font.pixelSize: Math.round(22 * Theme.scale)
        }

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          text: "No apps are playing or recording audio"
          color: Theme.subtext
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSizeSmall
        }
      }
    }
  }
}
