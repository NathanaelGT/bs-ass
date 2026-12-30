import QtQuick
import "../../theme"
import "../../components"
import "../../components/scroll"

Item {
  id: root

  property var host: null

  readonly property alias view: tableGrid
  readonly property alias scroll: tableGridScroll

  Flickable {
    id: tableGrid

    anchors.fill: parent
    contentWidth: host.tableWidths.reduce((sum, width) => sum + width, 0)
    contentHeight: host.tableRows.length * host.tableCellHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    interactive: false

    Repeater {
      model: host.tableRows

      delegate: Rectangle {
        id: gridRow

        required property var modelData
        required property int index

        y: gridRow.index * host.tableCellHeight
        width: Math.max(tableGrid.width, tableGrid.contentWidth)
        height: host.tableCellHeight
        radius: Theme.rowRadius
        color: gridRowArea.containsMouse ? Theme.surface : "transparent"

        Rectangle {
          x: tableGrid.contentX
          z: 1
          width: host.tablePinWidth
          height: parent.height
          visible: host.tablePinned
          radius: Theme.rowRadius
          color: gridRowArea.containsMouse ? Theme.surface : Theme.base

          Rectangle {
            anchors.right: parent.right
            width: parent.radius
            height: parent.height
            color: parent.color
          }
        }

        Repeater {
          model: gridRow.modelData

          delegate: Text {
            id: gridCell

            required property var modelData
            required property int index

            x: host.tableColumnX(gridCell.index)
            z: host.tablePinned && gridCell.index === 0 ? 2 : 0
            width: host.tableWidths[gridCell.index] || 0
            height: host.tableCellHeight
            leftPadding: host.tableCellPad
            rightPadding: host.tableCellPad
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: (
              (
                gridCell.modelData.type === "integer"
                || gridCell.modelData.type === "real"
                || (
                  gridCell.modelData.type === "null"
                  && host.tableOpen !== null
                  && host.numericColumn(host.tableOpen.columns[gridCell.index])
                )
              )
                ? Text.AlignRight
                : Text.AlignLeft
            )
            text: gridCell.modelData.text
            color: (
              gridCell.modelData.type === "null" || gridCell.modelData.type === "blob"
                ? Theme.overlay
                : Theme.text
            )
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            font.italic: gridCell.modelData.type === "null"
            elide: Text.ElideRight
          }
        }

        MouseArea {
          id: gridRowArea

          anchors.fill: parent
          acceptedButtons: Qt.NoButton
          hoverEnabled: true
        }
      }
    }
  }

  SmoothScroll {
    id: tableGridScroll

    target: tableGrid
    snapStops: host.tableCellStops
    snapRows: 3
    anchors.fill: tableGrid
  }

  MouseArea {
    anchors.fill: tableGrid
    acceptedButtons: Qt.NoButton
    onWheel: event => {
      const sideways = (
        event.angleDelta.x !== 0
          ? -event.angleDelta.x
          : (
            (event.modifiers & Qt.ShiftModifier) !== 0
              ? -event.angleDelta.y
              : 0
          )
      )
      if (sideways !== 0) {
        tableGrid.contentX = Math.max(
          0,
          Math.min(
            tableGrid.contentWidth - tableGrid.width,
            tableGrid.contentX + sideways / 120 * host.tableCellHeight * 3
          )
        )
        event.accepted = true
      } else {
        host.wheelScroll(tableGridScroll, event)
      }
    }
  }
}
