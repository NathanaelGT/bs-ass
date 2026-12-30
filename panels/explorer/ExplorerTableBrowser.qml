import QtQuick
import "../../theme"

Item {
  id: root

  property var host: null
  property int padding: 0

  readonly property alias header: tableHeader
  readonly property alias columns: tableColumns
  readonly property alias grid: tableGrid
  readonly property alias footer: tableFooter

  anchors.fill: parent
  visible: host.previewKind === "sqlite" && host.tableOpen !== null

  ExplorerTableHeader {
    id: tableHeader
    host: root.host
    anchors.top: parent.top
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.leftMargin: root.padding
    anchors.rightMargin: root.padding
    height: Math.round(36 * Theme.scale)
  }

  ExplorerTableColumns {
    id: tableColumns
    host: root.host
    grid: tableGrid.view
    anchors.top: tableHeader.bottom
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.leftMargin: root.padding
    anchors.rightMargin: root.padding
    height: host.tableCellHeight
    clip: true
  }

  Rectangle {
    anchors.top: tableColumns.bottom
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.leftMargin: root.padding
    anchors.rightMargin: root.padding
    height: 1
    color: Theme.surfaceHigher
  }

  ExplorerTableGrid {
    id: tableGrid
    host: root.host
    anchors.top: tableColumns.bottom
    anchors.topMargin: 1
    anchors.bottom: tableFooter.top
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.leftMargin: root.padding
    anchors.rightMargin: root.padding
  }

  Rectangle {
    x: root.padding + host.tablePinWidth
    anchors.top: tableColumns.top
    anchors.bottom: tableGrid.bottom
    width: 1
    visible: host.tablePinned && tableGrid.view.contentX > 0
    color: Theme.surfaceHigher
  }

  Text {
    anchors.centerIn: tableGrid
    visible: !host.tableLoading && host.tableRows.length === 0
    text: (
      host.tableError.length > 0
        ? host.tableError
        : (host.tableFilter.length > 0 ? "No matches" : "No rows")
    )
    color: host.tableError.length > 0 ? Theme.red : Theme.overlay
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize
  }

  ExplorerTableFooter {
    id: tableFooter
    host: root.host
    anchors.bottom: parent.bottom
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.leftMargin: root.padding
    anchors.rightMargin: root.padding
    height: Math.round(36 * Theme.scale)
  }
}
