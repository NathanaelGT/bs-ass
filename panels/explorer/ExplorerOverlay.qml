import QtQuick
import "../../theme"
import "../../components"
import "../../services"

Item {
  id: surface

  property var host: null
  property alias searchField: searchInput
  property alias parentColumnAccess: parentColumn
  property alias currentColumnAccess: currentColumn
  property alias previewPaneAccess: previewPane
  property alias zoxideCardAccess: zoxideCard

  anchors.fill: parent

  Text {
    id: pathText

    anchors.left: parent.left
    anchors.right: infoText.left
    anchors.top: parent.top
    anchors.leftMargin: host.contentPad
    anchors.rightMargin: Theme.gap
    anchors.topMargin: host.contentPad
    height: Math.round(20 * Theme.scale)
    text: host.shortPath(host.currentPath)
    color: Theme.subtext
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize
    font.weight: Font.Medium
    elide: Text.ElideMiddle
    verticalAlignment: Text.AlignVCenter
  }

  Text {
    id: infoText

    anchors.right: searchBox.left
    anchors.rightMargin: Theme.gap
    anchors.verticalCenter: pathText.verticalCenter
    text: host.selectedInfoText()
    color: Theme.overlay
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSizeSmall
  }

  Rectangle {
    id: searchBox

    anchors.right: readSpinner.left
    anchors.rightMargin: Theme.gap
    anchors.verticalCenter: pathText.verticalCenter
    width: host.searchOpen ? Math.round(240 * Theme.scale) : 0
    height: Math.round(22 * Theme.scale)
    radius: height / 2
    color: Theme.surface
    visible: host.searchOpen
    border.width: searchInput.activeFocus ? Math.round(1 * Theme.scale) : 0
    border.color: Theme.primary

    Text {
      id: searchSlash

      anchors.left: parent.left
      anchors.leftMargin: Math.round(8 * Theme.scale)
      anchors.verticalCenter: parent.verticalCenter
      text: "/"
      color: Theme.primary
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSizeSmall
      font.weight: Font.Medium
    }

    TextInput {
      id: searchInput

      anchors.left: searchSlash.right
      anchors.leftMargin: Math.round(5 * Theme.scale)
      anchors.right: parent.right
      anchors.rightMargin: Math.round(8 * Theme.scale)
      anchors.verticalCenter: parent.verticalCenter
      color: Theme.text
      selectionColor: Theme.primary
      selectedTextColor: Theme.onAccent
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSizeSmall
      clip: true
      verticalAlignment: TextInput.AlignVCenter
      onTextChanged: host.setSearchDraft(text)
      onAccepted: host.commitSearch()
      Keys.onPressed: event => {
        if (event.isAutoRepeat && host.openerHeld) {
          event.accepted = true
        } else {
          host.openerHeld = false
        }
      }
      Keys.onEscapePressed: event => {
        host.cancelSearch()
        event.accepted = true
      }

      cursorDelegate: Rectangle {
        width: Math.max(1, Math.round(Theme.scale))
        color: Theme.primary
      }

      Text {
        anchors.fill: parent
        visible: searchInput.text.length === 0
        text: "Search"
        color: Theme.overlay
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        verticalAlignment: TextInput.AlignVCenter
      }
    }

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.IBeamCursor
      onClicked: searchInput.forceActiveFocus()
    }
  }

  Spinner {
    id: readSpinner

    anchors.right: parent.right
    anchors.rightMargin: host.contentPad
    anchors.verticalCenter: pathText.verticalCenter
    width: Math.round(14 * Theme.scale)
    height: width
    visible: host.loadingCurrent && host.slowRead
    running: visible
    layer.enabled: visible
    layer.samples: 4
  }

  Item {
    id: columnsArea

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.BackButton | Qt.ForwardButton
      onClicked: mouse => {
        if (mouse.button === Qt.BackButton) {
          host.goParent()
        } else {
          host.enterSelected()
        }
      }
    }

    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: pathText.bottom
    anchors.bottom: parent.bottom
    anchors.leftMargin: host.contentPad
    anchors.rightMargin: host.contentPad
    anchors.topMargin: Theme.gap
    anchors.bottomMargin: host.contentPad

    Row {
      anchors.fill: parent
      spacing: 0

      ExplorerColumn {
        id: parentColumn
        host: surface.host

        width: Math.round(columnsArea.width / 8) - previewPane.padding
        height: parent.height
        entries: host.parentEntries
        cursor: host.parentIndex()
        busy: host.loadingParent && host.slowParent
        emptyText: ""
        clickable: true
        basePath: host.parentOf(host.currentPath)
        onRowClicked: index => host.clickParentRow(index)
      }

      Item {
        width: previewPane.padding
        height: parent.height
      }

      Rectangle {
        width: 1
        height: parent.height
        color: Theme.surfaceHigher
      }

      Item {
        width: previewPane.padding
        height: parent.height
      }

      ExplorerColumn {
        id: currentColumn
        host: surface.host

        width: Math.round(columnsArea.width * 3 / 8) - previewPane.padding * 2
        height: parent.height
        entries: host.currentEntries
        cursor: host.selected
        clickable: true
        highlightQuery: host.searchQuery
        linemode: host.linemode
        basePath: host.currentPath
        headerLabel: host.sortLabel()
        bookmarkNumber: name => Bookmarks.numberFor(host.childPath(host.currentPath, name))
        emptyText: (
          host.loadingCurrent
            ? ""
            : (
              host.currentDenied
                ? host.deniedText(host.currentPath, host.currentTimedOut)
                : "Empty"
            )
        )
        onRowClicked: index => host.clickRow(index)
        onPointerRowChanged: {
          if (pointerRow >= 0) {
            host.pointerTimerRef.restart()
          }
        }
        onRowActivated: index => {
          host.selected = index
          const entry = host.selectedEntry()
          if (entry && entry.isDir) {
            host.enterSelected()
          } else if (entry) {
            host.openActionOverlay(false)
          }
        }
      }

      Item {
        width: previewPane.padding
        height: parent.height
      }

      Rectangle {
        width: 1
        height: parent.height
        color: host.previewKeys ? Theme.primary : Theme.surfaceHigher
      }

      ExplorerPreviewPane {
        id: previewPane
        host: surface.host
        width: (
          columnsArea.width
          - Math.round(columnsArea.width / 8)
          - Math.round(columnsArea.width * 3 / 8)
          - 2
        )
        height: parent.height
      }
    }
  }

  ModalListCard {
    anchors.fill: parent
    visible: host.bookmarkOpen
    title: "Bookmarks"
    hint: "j/k move · J/K reorder · d delete · Esc close"
    maxWidth: Math.round(560 * Theme.scale)
    keyWidth: Math.round(28 * Theme.scale)
    rowHeight: host.rowHeight
    selection: host.bookmarkSelection
    textElide: Text.ElideMiddle
    entries: {
      const out = []
      const paths = Bookmarks.paths
      for (let i = 0; i < Bookmarks.slotCount; i++) {
        const slotPath = paths[i] || ""
        out.push({
          key: "F" + (i + 1),
          text: slotPath.length > 0 ? host.shortPath(slotPath) : "Empty",
          muted: slotPath.length === 0
        })
      }
      return out
    }
  }

  ModalListCard {
    anchors.fill: parent
    visible: host.actionOpen
    kicker: host.phoneMenu ? "Send to phone" : "Path actions"
    title: host.baseName(host.actionTarget())
    subtitle: host.shortPath(host.parentOf(host.actionTarget()))
    headerIcon: MaterialIcons.url(host.baseName(host.actionTarget()), host.actionIsDir())
    hint: (
      host.phoneMenu
        ? "F-key or Enter send · j/k move · Esc close"
        : "j/k move · Enter run · Esc close"
    )
    maxWidth: Math.round(480 * Theme.scale)
    keyWidth: Math.round(24 * Theme.scale)
    rowHeight: host.rowHeight
    selection: host.actionSelection
    entries: host.phoneMenu ? ConnectedDevices.phones.map((phone, index) => ({
          key: "F" + (index + 1),
          icon: phone.glyph,
          text: phone.name + " · " + (phone.reachable ? phone.route || "online" : "offline"),
          muted: !phone.reachable
        })) : host.pathActions.map(action => ({
          key: action.letter,
          icon: action.icon,
          text: action.label
        }))
  }

  ModalListCard {
    id: zoxideCard

    anchors.fill: parent
    visible: host.zoxideOpen
    title: "Jump to directory"
    hint: "↑/↓ move · Enter or F-key go · Esc close"
    maxWidth: Math.round(560 * Theme.scale)
    keyWidth: Math.round(28 * Theme.scale)
    rowHeight: host.rowHeight
    selection: host.zoxideSelection
    textElide: Text.ElideMiddle
    inputEnabled: true
    inputPlaceholder: "Type part of a path"
    emptyText: host.zoxideStatus
    minRows: host.zoxideLimit
    onInputEdited: text => host.setZoxideDraft(text)
    onInputKeyPressed: event => {
      if (event.isAutoRepeat && host.openerHeld) {
        event.accepted = true
        return
      }
      host.openerHeld = false
      event.accepted = host.handleZoxideKey(event.key)
    }
    entries: host.zoxideResults.map((path, index) => ({
          key: "F" + (index + 1),
          text: host.shortPath(path)
        }))
  }

  Rectangle {
    id: flashBanner

    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: host.contentPad
    width: flashLabel.implicitWidth + Math.round(24 * Theme.scale)
    height: Math.round(26 * Theme.scale)
    radius: height / 2
    color: Theme.surfaceHigh
    visible: host.flashText.length > 0

    Text {
      id: flashLabel

      anchors.centerIn: parent
      text: host.flashText
      color: Theme.yellow
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSizeSmall
      font.weight: Font.Medium
    }
  }
}
