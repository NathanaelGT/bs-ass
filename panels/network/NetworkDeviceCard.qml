import QtQuick
import "../../theme"
import "../../components"
import "../../services"

Rectangle {
  id: root

  required property string modelData
  property var devicesPanel: null

  readonly property var device: ConnectedDevices.find(root.modelData)
  readonly property var driver: Drivers.driverFor(root.device)
  readonly property var actions: root.driver && root.device ? root.driver.actions(root.device) : []
  readonly property var groups: devicesPanel ?
    devicesPanel.actionGroups(root.actions) : []
  readonly property string status: root.driver && root.device ? root.driver.status(root.device) : ""
  readonly property string detail: root.driver && root.device && root.driver.detail ?
    root.driver.detail(root.device) : ""
  readonly property var transfer: root.driver && root.device && root.driver.transfer ?
    root.driver.transfer(root.device) : null
  readonly property string error: DeviceMessages.shown(root.modelData, root.status)
  readonly property bool errorOnScreen: !!devicesPanel && devicesPanel.open &&
    root.status !== ""
  readonly property string notice: root.driver && root.device && root.driver.notice ?
    root.driver.notice(root.device) : ""
  readonly property string noticeKey: root.modelData + "\nnotice"
  readonly property string shownNotice: root.transfer === null ?
    DeviceMessages.shown(root.noticeKey, root.notice) : ""
  readonly property bool noticeOnScreen: !!devicesPanel && devicesPanel.open &&
    root.notice !== ""
  readonly property var battery: root.device ? root.device.battery : null
  readonly property bool low: ConnectedDevices.isLow(root.battery)
  readonly property int headerHeight: Math.round(50 * Theme.scale)
  readonly property int chipHeight: Math.round(26 * Theme.scale)
  readonly property int chipGap: Math.round(6 * Theme.scale)
  readonly property int actionHeight: root.groups.length > 0 ?
    root.groups.length * (root.chipHeight + root.chipGap) +
    Math.round(4 * Theme.scale) : 0
  readonly property bool dropTarget: !!devicesPanel && devicesPanel.dropActive &&
    devicesPanel.droppable(root.modelData)
  readonly property bool dropHover: !!devicesPanel &&
    devicesPanel.dropKey === root.modelData
  readonly property var dropZones: devicesPanel ?
    devicesPanel.linkTargets(root.modelData) : []

  Component.onCompleted: {
    if (!devicesPanel) {
      return
    }
    if (devicesPanel.open && root.driver && root.device) {
      root.driver.refresh(root.device)
    }
    devicesPanel.markSeen(root.modelData, root.status)
    devicesPanel.markSeen(root.noticeKey, root.notice)
  }
  onStatusChanged: if (devicesPanel) {
    devicesPanel.markSeen(root.modelData, root.status)
  }
  onErrorOnScreenChanged: if (root.errorOnScreen && devicesPanel) {
    devicesPanel.markSeen(root.modelData, root.status)
  }
  onNoticeChanged: if (devicesPanel) {
    devicesPanel.markSeen(root.noticeKey, root.notice)
  }
  onNoticeOnScreenChanged: if (root.noticeOnScreen && devicesPanel) {
    devicesPanel.markSeen(root.noticeKey, root.notice)
  }

  width: parent.width
  height: root.headerHeight + root.actionHeight
  radius: Theme.rowRadius
  color: root.dropHover ?
    Qt.tint(Theme.surface, Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.22)) :
    Theme.surface
  border.width: root.dropTarget ? Math.round(2 * Theme.scale) : 0
  border.color: Theme.primary
  antialiasing: true

  Icon {
    id: typeIcon

    anchors.left: parent.left
    anchors.leftMargin: Math.round(14 * Theme.scale)
    y: Math.round((root.headerHeight - height) / 2)
    name: root.device ? root.device.glyph : "devices"
    color: Theme.primary
    font.pixelSize: Theme.iconSizeLarge
  }

  Column {
    id: headerText

    anchors.left: typeIcon.right
    anchors.leftMargin: Math.round(12 * Theme.scale)
    anchors.right: batteryRow.left
    anchors.rightMargin: Math.round(10 * Theme.scale)
    y: Math.round((root.headerHeight - height) / 2)

    EditableLabel {
      id: nameEditor

      width: parent.width
      text: root.device ? root.device.name : ""
      bold: true
      onEdited: value => ConnectedDevices.setAlias(root.modelData, value)
      onEditingChanged: {
        if (editing) {
          devicesPanel.activeEditor = nameEditor
        } else if (devicesPanel && devicesPanel.activeEditor === nameEditor) {
          devicesPanel.activeEditor = null
        }
      }
      Component.onDestruction: if (devicesPanel && devicesPanel.activeEditor === nameEditor) {
        devicesPanel.activeEditor = null
      }
    }

    Item {
      width: parent.width
      height: detailText.implicitHeight
      visible: root.error !== "" || root.detail !== "" ||
        root.transfer !== null || root.shownNotice !== ""

      Text {
        id: detailText

        width: root.transfer || root.shownNotice !== "" ?
          Math.min(implicitWidth, parent.width) : parent.width
        text: root.error !== "" ? root.error : root.detail
        color: root.error !== "" ? Theme.red : Theme.subtext
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        elide: Text.ElideRight
      }

      Icon {
        id: transferIcon

        anchors.left: detailText.right
        anchors.leftMargin: Math.round(8 * Theme.scale)
        anchors.verticalCenter: parent.verticalCenter
        visible: root.transfer !== null || root.shownNotice !== ""
        name: root.transfer ? root.transfer.glyph : "check"
        color: root.transfer ? Theme.subtext : Theme.green
        font.pixelSize: Math.round(10 * Theme.scale)
      }

      Text {
        anchors.left: transferIcon.right
        anchors.leftMargin: Math.round(3 * Theme.scale)
        anchors.right: cancelButton.left
        anchors.rightMargin: Math.round(4 * Theme.scale)
        anchors.verticalCenter: parent.verticalCenter
        visible: root.transfer !== null || root.shownNotice !== ""
        text: root.transfer ? root.transfer.text : root.shownNotice
        color: root.transfer ? Theme.subtext : Theme.green
        font.family: Theme.fontFamily
        font.pixelSize: Math.round(8 * Theme.scale)
        elide: Text.ElideRight
      }

      IconButton {
        id: cancelButton

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: root.transfer !== null && !!root.driver.cancel
        size: parent.height
        glyphSize: Math.round(10 * Theme.scale)
        name: "x"
        onClicked: root.driver.cancel(root.device)
      }
    }
  }

  Rectangle {
    anchors.left: parent.left
    anchors.leftMargin: Math.round(14 * Theme.scale)
    anchors.right: parent.right
    anchors.rightMargin: Math.round(14 * Theme.scale)
    y: Math.round((headerText.y + headerText.height + root.headerHeight - height) / 2)
    height: Math.round(2 * Theme.scale)
    radius: height / 2
    visible: root.transfer !== null
    color: Theme.surfaceHigher

    Rectangle {
      width: Math.round(parent.width * Math.min(1, root.transfer ? root.transfer.progress : 0))
      height: parent.height
      radius: parent.radius
      color: Theme.primary
    }
  }

  Row {
    id: batteryRow

    anchors.right: parent.right
    anchors.rightMargin: Math.round(14 * Theme.scale)
    y: Math.round((root.headerHeight - height) / 2)
    spacing: Math.round(4 * Theme.scale)
    visible: root.battery !== null

    Icon {
      anchors.verticalCenter: parent.verticalCenter
      name: root.battery && devicesPanel ?
        devicesPanel.batteryGlyph(root.battery) : ""
      color: root.low ? Theme.red : Theme.subtext
      font.pixelSize: Theme.iconSize
    }

    Text {
      anchors.verticalCenter: parent.verticalCenter
      text: root.battery && devicesPanel ?
        devicesPanel.batteryText(root.battery) : ""
      color: root.low ? Theme.red : Theme.subtext
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSizeSmall
    }
  }

  NetworkDeviceActions {
    id: deviceActions
    card: root
    devicesPanel: root.devicesPanel
  }

  Row {
    anchors.fill: parent
    anchors.margins: root.border.width
    visible: root.dropTarget && root.dropZones.length > 0

    Repeater {
      model: root.dropZones

      delegate: Rectangle {
        id: zone

        required property var modelData
        required property int index
        readonly property real outerRadius: Math.max(0, Theme.rowRadius - root.border.width)
        readonly property bool first: zone.index === 0
        readonly property bool last: zone.index === root.dropZones.length - 1

        width: parent.width / root.dropZones.length
        height: parent.height
        topLeftRadius: zone.first ? zone.outerRadius : 0
        bottomLeftRadius: zone.first ? zone.outerRadius : 0
        topRightRadius: zone.last ? zone.outerRadius : 0
        bottomRightRadius: zone.last ? zone.outerRadius : 0
        color: root.dropHover && devicesPanel &&
          devicesPanel.dropZone === zone.modelData.key ?
          Qt.tint(Theme.surface, Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.22)) :
          Theme.surface

        Row {
          anchors.centerIn: parent
          spacing: Math.round(6 * Theme.scale)

          Icon {
            anchors.verticalCenter: parent.verticalCenter
            name: zone.modelData.glyph
            color: Theme.primary
            font.pixelSize: Theme.iconSizeLarge
          }

          Text {
            anchors.verticalCenter: parent.verticalCenter
            text: zone.modelData.label
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            font.bold: true
          }
        }
      }
    }
  }
}
