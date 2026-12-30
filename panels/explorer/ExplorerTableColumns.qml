import QtQuick
import "../../theme"

Item {
  id: root

  property var host: null
  property var grid: null

  Item {
    x: root.grid ? -root.grid.contentX : 0
    width: root.grid ? root.grid.contentWidth : 0
    height: host.tableCellHeight

    Repeater {
      model: host.tableOpen ? host.tableOpen.columns : []

      delegate: Rectangle {
        id: columnHead

        required property var modelData
        required property int index

        x: host.tableColumnX(columnHead.index)
        z: host.tablePinned && columnHead.index === 0 ? 1 : 0
        width: host.tableColumnWidth(columnHead.index)
        height: host.tableCellHeight
        radius: Theme.rowRadius
        color: (
          host.previewKeys && host.tableColumn === columnHead.index
            ? Theme.surfaceHigh
            : (
              columnHeadArea.containsMouse
                ? Theme.surface
                : (host.tablePinned && columnHead.index === 0 ? Theme.base : "transparent")
            )
        )

        Text {
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.leftMargin: host.tableCellPad
          anchors.rightMargin: host.tableCellPad
          anchors.verticalCenter: parent.verticalCenter
          horizontalAlignment: (
            host.numericColumn(columnHead.modelData)
              ? Text.AlignRight
              : Text.AlignLeft
          )
          text: (
            columnHead.modelData.name
            + (
              host.tableSort === columnHead.index
                ? (host.tableDesc ? " ↑" : " ↓")
                : ""
            )
          )
          color: columnHead.modelData.pk > 0 ? Theme.primary : Theme.subtext
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSizeSmall
          font.weight: Font.Medium
          elide: Text.ElideRight
        }

        MouseArea {
          id: columnHeadArea

          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: host.sortTable(columnHead.index)
        }
      }
    }
  }
}
