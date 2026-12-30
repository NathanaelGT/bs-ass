import QtQuick
import "../../theme"
import "../../components"
import "../../components/scroll"

Item {
  id: root

  property var host: null
  property int padding: 0

  readonly property alias view: tableView
  readonly property alias scroll: tableScroll

  anchors.fill: parent
  visible: host.previewKind === "sqlite" && host.tableOpen === null

  Flickable {
    id: tableView

    anchors.fill: parent
    visible: root.visible
    contentWidth: width
    contentHeight: host.previewTables.length * host.tableRowHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: false

    Repeater {
      model: host.previewTables

      delegate: Item {
        id: tableRow

        required property var modelData
        required property int index

        y: tableRow.index * host.tableRowHeight
        width: tableView.width
        height: host.tableRowHeight

        Rectangle {
          id: tableCard

          anchors.fill: parent
          anchors.leftMargin: root.padding
          anchors.rightMargin: Math.round(2 * Theme.scale)
          radius: Theme.rowRadius
          color: (
            tableHoverArea.containsMouse
              || (host.previewKeys && host.tableSelection === tableRow.index)
              ? Theme.surface
              : "transparent"
          )
        }

        Text {
          id: tableName

          anchors.left: tableCard.left
          anchors.right: tableCount.left
          anchors.leftMargin: root.padding
          anchors.rightMargin: Math.round(8 * Theme.scale)
          anchors.top: parent.top
          anchors.topMargin: Math.round(4 * Theme.scale)
          text: tableRow.modelData.name
          color: Theme.text
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSize
          elide: Text.ElideRight
        }

        Text {
          id: tableCount

          anchors.right: parent.right
          anchors.rightMargin: root.padding
          anchors.baseline: tableName.baseline
          text: (
            tableRow.modelData.count < 0
              ? "…"
              : host.formatCount(tableRow.modelData.count)
                + (tableRow.modelData.count === 1 ? " row" : " rows")
          )
          color: Theme.overlay
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSizeSmall
        }

        Text {
          anchors.left: tableName.left
          anchors.right: parent.right
          anchors.rightMargin: root.padding
          anchors.top: tableName.bottom
          text: host.tableColumnsText(tableRow.modelData)
          textFormat: Text.StyledText
          color: Theme.overlay
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSizeSmall
          elide: Text.ElideRight
        }

        MouseArea {
          id: tableHoverArea

          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: host.openTable(tableRow.index)
          onContainsMouseChanged: {
            if (containsMouse) {
              host.tableHover = tableRow.index
            } else if (host.tableHover === tableRow.index) {
              host.tableHover = -1
            }
          }
        }
      }
    }
  }

  SmoothScroll {
    id: tableScroll

    target: tableView
    snapStops: host.tableStops
    snapRows: 2
    anchors.fill: tableView
  }

  MouseArea {
    anchors.fill: tableView
    acceptedButtons: Qt.NoButton
    visible: tableView.visible
    onWheel: event => host.wheelScroll(tableScroll, event)
  }
}
