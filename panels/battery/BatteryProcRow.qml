import QtQuick
import "../../theme"
import "../../components"
import "BatteryProcFormat.js" as BatteryProcFormat
import "BatteryStats.js" as BatteryStats

Row {
  id: root

  property bool header: false
  property var item: null
  property var procCols: []
  property string procSort: "mem"
  property bool procAsc: false
  property bool procFiltered: false

  signal sortRequested(string key)
  signal groupToggleRequested(int key)

  readonly property bool isGroup: !header && item !== null && item.kind === "group"
  readonly property bool isChild: !header && item !== null && item.kind === "proc"
  readonly property real gapS: Math.round(8 * Theme.scale)
  readonly property real chevW: Math.round(12 * Theme.scale)
  readonly property real iconW: Math.round(16 * Theme.scale)
  readonly property real padR: Math.round(12 * Theme.scale)
  readonly property real nameW: {
    let fixed = 0
    for (let i = 0; i < root.procCols.length; i++) {
      fixed += root.procCols[i].w
    }
    return root.width - root.chevW - root.iconW - root.padR
      - Math.round(fixed * Theme.scale) - root.gapS * (root.procCols.length + 1)
  }

  spacing: gapS
  width: parent ? parent.width : 0
  height: header ? Math.round(18 * Theme.scale) : Math.round(22 * Theme.scale)

  Item {
    width: root.chevW
    height: root.height

    Icon {
      anchors.centerIn: parent
      visible: root.isGroup && root.item.count > 1
      name: root.isGroup && root.item.expanded ? "chevron-down" : "chevron-right"
      color: Theme.overlay
      font.pixelSize: Math.round(11 * Theme.scale)
    }

    MouseArea {
      anchors.fill: parent
      enabled: root.isGroup && root.item.count > 1 && !root.procFiltered
      cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
      onClicked: root.groupToggleRequested(root.item.key)
    }
  }

  Item {
    width: root.iconW
    height: root.height

    Image {
      anchors.centerIn: parent
      visible: root.isGroup && root.item.icon !== ""
      source: root.isGroup ? root.item.icon : ""
      sourceSize: Qt.size(root.iconW, root.iconW)
    }

    Rectangle {
      anchors.centerIn: parent
      visible: root.isGroup && root.item.icon === ""
      width: root.iconW
      height: root.iconW
      radius: width / 2
      color: root.isGroup ? root.item.accent : "transparent"

      Text {
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: Math.round(0.5 * Theme.scale)
        anchors.verticalCenterOffset: Math.round(1 * Theme.scale)
        visible: root.isGroup && root.item.icon === ""
        text: root.isGroup ? root.item.letter : ""
        color: Theme.onAccent
        font.family: Theme.fontFamily
        font.pixelSize: Math.round(9 * Theme.scale)
        font.bold: true
      }
    }

    MouseArea {
      anchors.fill: parent
      enabled: root.isGroup && root.item.count > 1 && !root.procFiltered
      cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
      onClicked: root.groupToggleRequested(root.item.key)
    }
  }

  Item {
    width: root.nameW
    height: root.height

    Text {
      id: nameTxt

      anchors.fill: parent
      verticalAlignment: Text.AlignVCenter
      text: {
        if (root.header) {
          return "Name" + (root.procSort === "name" ? (root.procAsc ? " ▴" : " ▾") : "")
        }
        if (root.item === null) {
          return ""
        }
        if (root.isGroup) {
          return root.item.name + (root.item.count > 1 ? "  (" + root.item.count + ")" : "")
        }
        return root.item.name
      }
      color: {
        if (root.header) {
          return root.procSort === "name" ? Theme.text : Theme.overlay
        }
        return root.isChild ? Theme.subtext : Theme.text
      }
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSizeSmall
      font.bold: root.header && root.procSort === "name"
      elide: Text.ElideRight
    }

    MouseArea {
      anchors.fill: parent
      enabled: root.header || (root.isGroup && root.item.count > 1 && !root.procFiltered)
      cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
      onClicked: {
        if (root.header) {
          root.sortRequested("name")
        } else {
          root.groupToggleRequested(root.item.key)
        }
      }
    }
  }

  Repeater {
    model: root.procCols

    delegate: Item {
      id: cell

      required property int index
      required property var modelData

      readonly property bool active: root.procSort === cell.modelData.key

      width: Math.round(cell.modelData.w * Theme.scale)
      height: root.height

      Text {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: {
          if (root.header) {
            return cell.modelData.label + (cell.active ? (root.procAsc ? " ▴" : " ▾") : "")
          }
          if (root.item === null) {
            return ""
          }
          return BatteryProcFormat.procCellText(root.item, cell.modelData.key,
            BatteryStats.fmtBytes)
        }
        color: {
          if (root.header) {
            return cell.active ? Theme.text : Theme.overlay
          }
          if (root.item === null) {
            return Theme.overlay
          }
          return BatteryProcFormat.procCellColor(root.item, cell.modelData.key, Theme)
        }
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        font.bold: root.header && cell.active
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignRight
      }

      MouseArea {
        anchors.fill: parent
        visible: root.header
        cursorShape: Qt.PointingHandCursor
        onClicked: root.sortRequested(cell.modelData.key)
      }
    }
  }

  Item {
    width: root.padR
    height: 1
  }
}
