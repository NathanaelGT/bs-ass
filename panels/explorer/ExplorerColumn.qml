import QtQuick
import "../../theme"
import "../../components"
import "../../services"
import "../../components/scroll"

Item {
  id: column

  property var host: null

  property var entries: []
  property int cursor: -1
  property bool clickable: false
  property string emptyText: ""
  property string highlightQuery: ""
  property string linemode: ""
  property string basePath: ""
  property string headerLabel: ""
  property bool busy: false
  property var bookmarkNumber: null
  property int pointerRow: -1
  property alias scrollDriver: columnScroll
  signal rowClicked(int index)
  signal rowActivated(int index)
  signal rowHovered(int index)

  readonly property int rowHeight: host.rowHeight
  readonly property int iconSize: Math.round(16 * Theme.scale)
  readonly property int headerHeight: headerLabel.length > 0 ? Math.round(20 * Theme.scale) : 0
  readonly property int count: entries ? entries.length : 0
  readonly property int viewportRows: Math.max(1, Math.floor(view.height / rowHeight))
  readonly property int firstVisible: Math.max(0, Math.floor(view.contentY / rowHeight) - 2)
  readonly property int visibleCount: Math.min(
    Math.max(0, count - firstVisible),
    Math.ceil(view.height / rowHeight) + 4
  )
  readonly property real contentY: view.contentY
  readonly property real contentHeight: view.contentHeight
  readonly property var rowStops: {
    const out = []
    const h = column.rowHeight
    for (let i = 0; i < column.count; i++) {
      out.push(i * h)
    }
    return out
  }

  function reveal(index) {
    if (index < 0 || view.height <= 0) {
      return
    }
    columnScroll.snap()
    const top = index * rowHeight
    if (top < view.contentY) {
      view.contentY = top
    } else if (top + rowHeight > view.contentY + view.height) {
      view.contentY = Math.max(
        0,
        Math.min(view.contentHeight - view.height, top + rowHeight - view.height)
      )
    }
  }

  function scrollTo(y) {
    columnScroll.snap()
    view.contentY = Math.max(0, Math.min(view.contentHeight - view.height, y))
  }

  function scrollToEnd() {
    columnScroll.snap()
    view.contentY = Math.max(0, view.contentHeight - view.height)
  }

  function escapeHtml(text) {
    return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
  }

  function rowText(name) {
    if (column.highlightQuery.length === 0 || name.length === 0) {
      return column.escapeHtml(name)
    }
    const sensitive = host.hasUpper(column.highlightQuery)
    const needle = sensitive ? column.highlightQuery : column.highlightQuery.toLowerCase()
    const hay = sensitive ? name : name.toLowerCase()
    let out = ""
    let position = 0
    let hit = hay.indexOf(needle)
    while (hit >= 0) {
      out += column.escapeHtml(name.slice(position, hit))
      out += (
        "<b><font color=\"" + Theme.yellow + "\">"
        + column.escapeHtml(name.slice(hit, hit + needle.length))
        + "</font></b>"
      )
      position = hit + needle.length
      hit = hay.indexOf(needle, position)
    }
    return out + column.escapeHtml(name.slice(position))
  }

  function styled(entry) {
    return column.highlightQuery.length > 0 || entry.isLink
  }

  function linkSuffix(entry) {
    if (!entry.isLink) {
      return ""
    }
    if (entry.linkTarget.length === 0) {
      return " →"
    }
    return (
      " <font color=\"" + Theme.overlay + "\">→ "
      + column.escapeHtml(host.shortPath(entry.linkTarget))
      + "</font>"
    )
  }

  function lineText(entry) {
    if (!entry || column.linemode.length === 0) {
      return ""
    }
    return host.linemodeText(entry, column.basePath, column.linemode)
  }

  function bookmarkSlotFor(name) {
    if (!column.bookmarkNumber) {
      return 0
    }
    return column.bookmarkNumber(name)
  }

  clip: true

  Spinner {
    anchors.top: parent.top
    anchors.right: parent.right
    anchors.topMargin: Math.round(6 * Theme.scale)
    anchors.rightMargin: Math.round(8 * Theme.scale)
    width: Math.round(14 * Theme.scale)
    height: width
    visible: column.busy
    running: visible
    layer.enabled: visible
    layer.samples: 4
    z: 5
  }

  Text {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.leftMargin: Math.round(10 * Theme.scale)
    anchors.rightMargin: Math.round(8 * Theme.scale)
    height: column.headerHeight
    visible: column.headerHeight > 0
    text: column.headerLabel
    color: Theme.overlay
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSizeSmall
    font.bold: true
    verticalAlignment: Text.AlignVCenter
  }

  Flickable {
    id: view

    anchors.fill: parent
    anchors.topMargin: column.headerHeight
    contentWidth: width
    contentHeight: column.count * column.rowHeight
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    interactive: false
    clip: true

    Repeater {
      model: column.visibleCount

      delegate: Item {
        id: rowItem

        required property int index

        readonly property int entryIndex: column.firstVisible + rowItem.index
        readonly property var entry: column.entries[rowItem.entryIndex]
        readonly property int bookmarkSlot: (
          rowItem.entry ? column.bookmarkSlotFor(rowItem.entry.name) : 0
        )

        y: rowItem.entryIndex * column.rowHeight
        onEntryIndexChanged: {
          if (rowHover.containsMouse) {
            column.pointerRow = rowItem.entryIndex
          }
        }
        width: view.width
        height: column.rowHeight

        Drag.active: rowHover.drag.active && column.clickable
        Drag.dragType: Drag.Automatic
        Drag.supportedActions: Qt.CopyAction
        Drag.mimeData: rowItem.entry ? ({
            "text/uri-list": host.fileUri(host.childPath(column.basePath, rowItem.entry.name))
          }) : ({})
        Drag.onDragStarted: if (rowItem.entry) {
          host.beginDrag(host.childPath(column.basePath, rowItem.entry.name))
        }
        Drag.onDragFinished: host.endDrag()

        Rectangle {
          anchors.fill: parent
          anchors.leftMargin: Math.round(2 * Theme.scale)
          anchors.rightMargin: Math.round(2 * Theme.scale)
          radius: Theme.rowRadius
          color: (
            rowItem.entryIndex === column.cursor
              ? Theme.surface
              : (rowHover.containsMouse ? Theme.surface : "transparent")
          )
        }

        Image {
          id: rowIcon

          anchors.left: parent.left
          anchors.leftMargin: Math.round(10 * Theme.scale)
          anchors.verticalCenter: parent.verticalCenter
          width: column.iconSize
          height: column.iconSize
          source: (
            rowItem.entry
              ? MaterialIcons.url(
                  rowItem.entry.name,
                  rowItem.entry.isDir && !rowItem.entry.broken
                )
              : ""
          )
          sourceSize.width: column.iconSize * 2
          sourceSize.height: column.iconSize * 2
          fillMode: Image.PreserveAspectFit
          asynchronous: true
          opacity: (
            rowItem.entry && (rowItem.entry.broken || !host.isEntryReadable(rowItem.entry))
              ? 0.5
              : 1
          )
        }

        Text {
          anchors.left: rowIcon.right
          anchors.leftMargin: Math.round(6 * Theme.scale)
          anchors.right: (
            bookmarkBadge.visible
              ? bookmarkBadge.left
              : (lineField.visible ? lineField.left : parent.right)
          )
          anchors.rightMargin: (
            lineField.visible || bookmarkBadge.visible
              ? Math.round(6 * Theme.scale)
              : Math.round(8 * Theme.scale)
          )
          anchors.verticalCenter: parent.verticalCenter
          text: (
            rowItem.entry
              ? (
                column.styled(rowItem.entry)
                  ? column.rowText(rowItem.entry.name)
                    + column.linkSuffix(rowItem.entry)
                  : rowItem.entry.name
              )
              : ""
          )
          textFormat: (
            rowItem.entry && column.styled(rowItem.entry)
              ? Text.StyledText
              : Text.PlainText
          )
          color: host.entryColor(rowItem.entry)
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSize
          elide: Text.ElideRight
        }

        Rectangle {
          id: bookmarkBadge

          anchors.right: lineField.visible ? lineField.left : parent.right
          anchors.rightMargin: Math.round(6 * Theme.scale)
          anchors.verticalCenter: parent.verticalCenter
          width: bookmarkBadgeLabel.implicitWidth + Math.round(10 * Theme.scale)
          height: Math.round(16 * Theme.scale)
          radius: height / 2
          color: Theme.surfaceHigh
          visible: rowItem.bookmarkSlot > 0

          Text {
            id: bookmarkBadgeLabel

            anchors.centerIn: parent
            text: "F" + rowItem.bookmarkSlot
            color: Theme.yellow
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.Medium
          }
        }

        Text {
          id: lineField

          anchors.right: parent.right
          anchors.rightMargin: Math.round(8 * Theme.scale)
          anchors.verticalCenter: parent.verticalCenter
          width: Math.min(implicitWidth, Math.round(parent.width * 0.55))
          text: column.lineText(rowItem.entry)
          visible: text.length > 0
          color: Theme.overlay
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSizeSmall
          horizontalAlignment: Text.AlignRight
          elide: Text.ElideLeft
        }

        MouseArea {
          id: rowHover

          anchors.fill: parent
          visible: column.clickable
          hoverEnabled: column.clickable
          cursorShape: Qt.PointingHandCursor
          drag.target: dragAnchor
          drag.threshold: 10
          onClicked: column.rowClicked(rowItem.entryIndex)
          onDoubleClicked: column.rowActivated(rowItem.entryIndex)
          onContainsMouseChanged: {
            if (containsMouse) {
              column.pointerRow = rowItem.entryIndex
              column.rowHovered(rowItem.entryIndex)
            } else if (column.pointerRow === rowItem.entryIndex) {
              column.pointerRow = -1
            }
          }
        }

        Item {
          id: dragAnchor

          width: 1
          height: 1
        }
      }
    }
  }

  SmoothScroll {
    id: columnScroll

    target: view
    snapStops: column.rowStops
    snapRows: 2
    anchors.fill: view
  }

  MouseArea {
    anchors.fill: view
    acceptedButtons: Qt.NoButton
    onWheel: event => host.wheelScroll(columnScroll, event)
  }

  Text {
    anchors.centerIn: parent
    visible: column.count === 0 && column.emptyText.length > 0
    text: column.emptyText
    color: Theme.overlay
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize
  }
}
