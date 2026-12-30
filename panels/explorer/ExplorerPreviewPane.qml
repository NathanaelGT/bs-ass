import QtQuick
import "../../theme"

Item {
  id: previewPane

  property var host: null

  readonly property int padding: Math.round(10 * Theme.scale)
  readonly property alias column: previewColumn
  readonly property alias textArea: textAreaItem
  readonly property alias tableArea: tableListItem
  readonly property alias browser: tableBrowserItem
  readonly property alias page: pageViewItem

  ExplorerColumn {
    id: previewColumn
    host: previewPane.host

    anchors.fill: parent
    visible: host.previewKind === "dir"
    entries: host.previewEntries
    cursor: -1
    busy: host.loadingPreview && host.slowPreview
    emptyText: ""
    clickable: true
    basePath: host.previewPath
    onRowClicked: index => host.clickPreviewRow(index)
    onRowHovered: index => host.hoverRow(host.previewPath, host.previewEntries[index])
  }

  Text {
    anchors.centerIn: parent
    visible: host.previewPlaceholder.length > 0
    text: host.previewPlaceholder
    color: Theme.overlay
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize
  }

  Text {
    anchors.centerIn: parent
    visible: host.previewKind === "dir" && host.previewError.length > 0
    text: host.previewError
    color: Theme.red
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize
  }

  Column {
    anchors.centerIn: parent
    width: parent.width - previewPane.padding * 2
    visible: host.previewKind === "bookmark-missing"
    spacing: Math.round(6 * Theme.scale)

    Text {
      width: parent.width
      text: "Bookmark missing"
      color: Theme.red
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSize
      horizontalAlignment: Text.AlignHCenter
    }

    Text {
      width: parent.width
      text: host.shortPath(host.previewTarget)
      color: Theme.overlay
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSizeSmall
      horizontalAlignment: Text.AlignHCenter
      elide: Text.ElideMiddle
    }
  }

  ExplorerTextPreview {
    id: textAreaItem
    host: previewPane.host
    padding: previewPane.padding
  }

  ExplorerTableList {
    id: tableListItem
    host: previewPane.host
    padding: previewPane.padding
  }

  ExplorerTableBrowser {
    id: tableBrowserItem
    host: previewPane.host
    padding: previewPane.padding
  }

  ExplorerPageView {
    id: pageViewItem
    host: previewPane.host
    padding: previewPane.padding
  }

  Column {
    anchors.fill: parent
    anchors.margins: previewPane.padding
    visible: host.previewKind === "meta"
    spacing: Math.round(6 * Theme.scale)

    Text {
      width: parent.width
      text: host.baseName(host.previewTarget)
      color: Theme.text
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSize
      font.weight: Font.Medium
      elide: Text.ElideMiddle
    }

    ExplorerMetaLine {
      label: "Size"
      value: host.previewMeta.size === undefined ? "" : host.formatSize(host.previewMeta.size)
    }

    ExplorerMetaLine {
      label: "Modified"
      value: host.previewMeta.mtime === undefined ? "" : host.formatMtime(host.previewMeta.mtime)
    }

    ExplorerMetaLine {
      label: "MIME"
      value: host.previewMime
    }

    Text {
      width: parent.width
      visible: host.previewError.length > 0
      text: host.previewError
      color: Theme.red
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSizeSmall
      wrapMode: Text.Wrap
    }
  }
}
