import QtQuick
import "../../theme"
import "../../components"

Row {
  id: root

  property var panel

  width: parent.width
  height: s(30)
  spacing: s(8)

  function s(n) {
    return Math.round(n * Theme.scale)
  }

  Rectangle {
    id: tabBar

    readonly property real tabWidth: (width - s(4) * 2) / 2

    width: s(118)
    height: s(30)
    implicitHeight: height
    radius: s(8)
    color: Theme.surface
    clip: true

    Rectangle {
      id: tabIndicator

      x: s(2) + root.panel.currentTab * (tabBar.tabWidth + s(4))
      y: s(2)
      width: tabBar.tabWidth
      height: parent.height - s(4)
      radius: s(6)
      color: Theme.surfaceHigh

      Behavior on x {
        NumberAnimation {
          duration: 200
          easing.type: Easing.OutCubic
        }
      }
    }

    Row {
      anchors.fill: parent
      anchors.margins: s(2)
      spacing: s(4)

      Repeater {
        model: ["Folders", "Queue"]

        Rectangle {
          width: (parent.width - s(4)) / 2
          height: parent.height
          radius: s(6)
          color: tabHover.containsMouse && root.panel.currentTab !== index
            ? Theme.surfaceHigh
            : "transparent"

          Text {
            anchors.centerIn: parent
            text: modelData
            color: root.panel.currentTab === index ? Theme.text : Theme.subtext
            font.family: Theme.fontFamily
            font.pixelSize: s(10)
            font.bold: true
          }

          MouseArea {
            id: tabHover

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.panel.switchTab(index)
          }
        }
      }
    }
  }

  Rectangle {
    id: searchBox

    width: parent.width - tabBar.width - s(8)
    height: s(30)
    radius: s(8)
    color: Theme.surface
    border.width: searchInput.activeFocus ? 1 : 0
    border.color: Theme.primary

    Text {
      anchors.left: parent.left
      anchors.leftMargin: s(10)
      anchors.verticalCenter: parent.verticalCenter
      text: Icons.get("search")
      font.family: Theme.iconFamily
      font.pixelSize: s(12)
      color: searchInput.activeFocus ? Theme.primary : Theme.subtext
    }

    TextInput {
      id: searchInput

      anchors.left: parent.left
      anchors.leftMargin: s(26)
      anchors.right: parent.right
      anchors.rightMargin: s(8)
      anchors.verticalCenter: parent.verticalCenter
      color: Theme.text
      font.family: Theme.fontFamily
      font.pixelSize: s(10)
      clip: true
      verticalAlignment: TextInput.AlignVCenter
      text: root.panel.searchText
      onTextChanged: root.panel.searchText = text
      Keys.onEscapePressed: event => {
        text = ""
        root.panel.focusKeyCatcher()
        event.accepted = true
      }

      Text {
        anchors.fill: parent
        visible: searchInput.text === ""
        text: root.panel.searchPlaceholder()
        color: Theme.subtext
        font.family: Theme.fontFamily
        font.pixelSize: s(10)
        verticalAlignment: TextInput.AlignVCenter
      }
    }

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.IBeamCursor
      onClicked: searchInput.forceActiveFocus()
      z: -1
    }
  }
}
