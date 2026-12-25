import QtQuick
import "../theme"
import "../services"

Item {
  id: root

  property var launcher: null
  property bool attached: false
  property bool syncingInput: false
  property int selectedIndex: 0
  property string copiedTarget: ""

  default property alias detailContent: detailCol.data

  property bool debouncedSearch: true
  property bool showRetry: true
  property bool showNoResultsIcon: true
  property bool errorBorder: false
  property bool itemDots: false
  property string searchIconName: "search"
  property string searchPlaceholder: ""
  property string listHeader: "Entries"
  property string listEmptyText: "Entries appear here"
  property string listSearchingText: "Searching..."
  property string listErrorText: "Lookup failed"
  property string listNoItemsText: "No entries"
  property string errorHint: "Press Enter to retry"
  property string noResultsNoun: "entries"
  property string noResultsHint: "Press Enter to search again"
  property string hintTitle: "Look up a word"
  property string hintBody: ""
  property string idleStatus: "hint"
  property string emptyStatus: "no-results"
  property string enterCopyTarget: ""
  property string shortcutCopyTarget: ""
  property string footerHint: ""
  property var footerActions: []
  property var extraState: null
  property var parseContext: null
  property var preferredSelectedIndex: null
  property var items: root.results
  property var itemTitle: function (item) {
    return item && item.word !== undefined && item.word !== null ? String(item.word) : ""
  }
  property var itemTrailing: function (item) {
    return ""
  }
  property var itemColor: function (item) {
    return ""
  }

  signal copyRequested(string target)
  signal itemSelected(int index)

  readonly property int barHeight: Math.round(34 * Theme.scale)
  readonly property int paneHeight: Math.round(260 * Theme.scale)
  readonly property int panePad: Math.round(12 * Theme.scale)
  readonly property int toolbarHeight: Math.round(28 * Theme.scale)
  readonly property int rowHeight: Math.round(32 * Theme.scale)
  readonly property int rowGap: Math.round(3 * Theme.scale)
  readonly property int rowStride: root.rowHeight + root.rowGap
  readonly property int rowHeaderTop: Math.round(8 * Theme.scale)
  readonly property int rowBottomPad: Math.round(4 * Theme.scale)
  readonly property int rowVisibleRows: Math.max(1, Math.floor((root.paneHeight - root.rowHeaderTop - root.toolbarHeight - root.rowBottomPad + root.rowGap) / root.rowStride))
  readonly property int rowViewportHeight: root.rowVisibleRows * root.rowStride - root.rowGap
  readonly property int edgePad: Math.round(2 * Theme.scale)

  readonly property var provider: root.launcher ? root.launcher.currentProvider : null
  readonly property var session: root.launcher ? root.launcher.providerSession : ({
      loading: false,
      error: "",
      results: []
    })
  readonly property string trimmedInput: inputEdit.text.trim()
  readonly property bool loading: root.session.loading === true
  readonly property bool dirty: root.launcher ? root.launcher.providerDirty === true : false
  readonly property bool searching: root.trimmedInput.length > 0 && (root.loading || root.dirty)
  readonly property bool settled: root.trimmedInput.length > 0 && !root.loading && !root.dirty
  readonly property bool hasError: root.settled && String(root.session.error || "").length > 0
  readonly property var results: root.settled && String(root.session.error || "").length === 0 ? (root.session.results || []) : []
  readonly property bool showResults: root.results.length > 0
  readonly property bool noResults: root.settled && String(root.session.error || "").length === 0 && root.results.length === 0
  readonly property var sideRows: {
    const out = []
    if (!root.items || root.items.length === undefined) {
      return out
    }
    for (let i = 0; i < root.items.length; i++) {
      const item = root.items[i]
      const title = root.itemTitle(item)
      out.push({
        key: String(i) + ":" + title,
        title: title,
        trailing: root.itemTrailing(item),
        color: root.itemColor(item),
        dot: root.itemDots
      })
    }
    return out
  }
  readonly property bool showList: root.sideRows.length > 0
  readonly property var selectedItem: {
    if (!root.showList) {
      return null
    }
    if (root.selectedIndex >= 0 && root.selectedIndex < root.items.length) {
      return root.items[root.selectedIndex]
    }
    return root.items[0]
  }
  readonly property var sideStops: {
    const out = []
    for (let i = 0; i < root.sideRows.length; i++) {
      out.push(i * root.rowStride)
    }
    return out
  }
  readonly property real listScrollY: sideFlick ? sideFlick.contentY : 0
  readonly property real detailScrollY: detailFlick ? detailFlick.contentY : 0

  implicitHeight: layoutCol.implicitHeight + root.edgePad * 2

  function goBack() {
    if (root.launcher) {
      root.launcher.clearPill()
    }
  }

  function focusInput() {
    inputEdit.forceActiveFocus()
  }

  function setInputText(text) {
    const next = String(text === undefined || text === null ? "" : text)
    if (inputEdit.text === next) {
      return
    }
    root.syncingInput = true
    inputEdit.text = next
    inputEdit.cursorPosition = next.length
    root.syncingInput = false
  }

  function clearInput() {
    searchDebounce.stop()
    root.setInputText("")
    if (root.launcher) {
      root.launcher.setProviderTerm("")
    }
    root.focusInput()
  }

  function triggerSearch() {
    searchDebounce.stop()
    if (!root.launcher || root.trimmedInput.length === 0 || root.loading) {
      return
    }
    root.launcher.search()
  }

  function retrySearch() {
    searchDebounce.stop()
    if (!root.launcher || root.trimmedInput.length === 0 || root.loading) {
      return
    }
    root.launcher.search()
  }

  function retryIfDirty() {
    if (!root.debouncedSearch || !root.attached || !root.launcher || root.trimmedInput.length === 0) {
      return
    }
    if (root.launcher.providerSession.loading || !root.launcher.providerDirty) {
      return
    }
    Qt.callLater(function () {
      if (!root.debouncedSearch || !root.launcher || root.launcher.providerSession.loading || !root.launcher.providerDirty || root.trimmedInput.length === 0) {
        return
      }
      root.triggerSearch()
    })
  }

  function copyAndClose(target) {
    if (String(target).length === 0) {
      return
    }
    root.copyRequested(String(target))
    root.focusInput()
    Panels.close()
  }

  function requestCopy(target) {
    if (String(target).length === 0) {
      return
    }
    root.copyRequested(String(target))
    root.focusInput()
  }

  function handleEnter() {
    searchDebounce.stop()
    if (!root.launcher) {
      return
    }
    if (root.showResults && root.selectedItem && root.enterCopyTarget.length > 0) {
      root.copyAndClose(root.enterCopyTarget)
      return
    }
    if (root.trimmedInput.length > 0 && !root.loading && root.debouncedSearch) {
      root.launcher.search()
    }
  }

  function handleCopyShortcut(key, modifiers, hasSelection) {
    if (key === Qt.Key_C && (modifiers & Qt.ControlModifier) && !(modifiers & (Qt.ShiftModifier | Qt.AltModifier | Qt.MetaModifier)) && !hasSelection && root.showResults && root.selectedItem && root.shortcutCopyTarget.length > 0) {
      root.requestCopy(root.shortcutCopyTarget)
      return true
    }
    return false
  }

  function selectRelative(delta) {
    if (!root.showList) {
      return
    }
    const next = Math.max(0, Math.min(root.sideRows.length - 1, root.selectedIndex + delta))
    if (next === root.selectedIndex) {
      return
    }
    root.setSelected(next)
  }

  function setSelected(index) {
    if (!root.showList || index < 0 || index >= root.sideRows.length) {
      return
    }
    root.selectedIndex = index
    root.resetDetailScroll()
    root.ensureListVisible(index)
    root.itemSelected(index)
  }

  function resetDetailScroll() {
    detailScroll.snap()
    detailFlick.contentY = 0
  }

  function ensureListVisible(index) {
    if (index < 0 || index >= root.sideRows.length) {
      return
    }
    const rowTop = index * root.rowStride
    const maxY = Math.max(0, sideFlick.contentHeight - sideFlick.height)
    let target = sideFlick.contentY
    if (rowTop < target) {
      target = rowTop
    } else if (rowTop + root.rowHeight > target + sideFlick.height) {
      target = rowTop + root.rowHeight - sideFlick.height
    }
    sideScroll.snap()
    sideFlick.contentY = Math.max(0, Math.min(maxY, target))
  }

  function flashCopied(target) {
    root.copiedTarget = target
    copyFeedbackTimer.restart()
  }

  function leftPlaceholder() {
    if (root.trimmedInput.length === 0) {
      return root.listEmptyText
    }
    if (root.searching) {
      return root.listSearchingText
    }
    if (root.hasError) {
      return root.listErrorText
    }
    return root.listNoItemsText
  }

  function statusName() {
    if (root.trimmedInput.length === 0) {
      return root.idleStatus
    }
    if (root.searching) {
      return "searching"
    }
    if (root.hasError) {
      return "error"
    }
    if (root.noResults) {
      return root.emptyStatus
    }
    return "results"
  }

  function attachLauncher() {
    if (!root.launcher || root.attached) {
      return
    }
    root.attached = true
    Qt.callLater(function () {
      if (!root.launcher) {
        return
      }
      root.setInputText(root.launcher.providerTerm)
      root.focusInput()
      if (root.debouncedSearch && root.trimmedInput.length > 0) {
        root.triggerSearch()
      }
    })
  }

  function testViewState() {
    const state = {
      status: root.statusName(),
      inputText: inputEdit.text,
      term: root.trimmedInput,
      inputFocused: inputEdit.activeFocus,
      loading: root.loading,
      dirty: root.dirty,
      searching: root.searching,
      error: root.session.error || "",
      resultCount: root.results.length,
      selectedIndex: root.selectedIndex,
      copied: root.copiedTarget,
      wordScrollY: root.listScrollY,
      detailScrollY: root.detailScrollY
    }
    if (root.extraState) {
      const extra = root.extraState()
      for (const key in extra) {
        state[key] = extra[key]
      }
    }
    return state
  }

  onLauncherChanged: {
    if (root.launcher) {
      root.attachLauncher()
    }
  }

  onSideRowsChanged: {
    sideScroll.snap()
    sideFlick.contentY = 0
    detailScroll.snap()
    detailFlick.contentY = 0
    if (root.sideRows.length > 0) {
      const preferred = root.preferredSelectedIndex ? root.preferredSelectedIndex() : 0
      root.selectedIndex = Math.max(0, Math.min(root.sideRows.length - 1, preferred))
      Qt.callLater(function () {
        root.ensureListVisible(root.selectedIndex)
      })
    } else {
      root.selectedIndex = -1
    }
  }

  Component.onDestruction: {
    searchDebounce.stop()
    copyFeedbackTimer.stop()
  }

  Connections {
    target: root.launcher

    function onQueryChanged() {
      if (!root.launcher || root.launcher.syncingTerm || !root.launcher.providerMode) {
        return
      }
      const next = root.launcher.providerTerm
      if (inputEdit.text.trim() !== next) {
        root.setInputText(next)
        if (root.debouncedSearch) {
          if (next.length > 0) {
            searchDebounce.restart()
          } else {
            searchDebounce.stop()
          }
        }
      }
    }

    function onProviderSessionChanged() {
      root.retryIfDirty()
    }
  }

  Timer {
    id: searchDebounce

    interval: 320
    repeat: false
    onTriggered: root.triggerSearch()
  }

  Timer {
    id: copyFeedbackTimer

    interval: 1500
    repeat: false
    onTriggered: root.copiedTarget = ""
  }

  component ActionButton: Rectangle {
    id: button

    property string label: ""
    property string glyph: "copy"
    property bool highlight: false

    signal clicked

    width: contentRow.implicitWidth + Theme.chipPadX * 2
    height: Theme.chipHeight
    radius: Theme.chipRadius
    color: buttonMouse.containsMouse ? Theme.surfaceHigher : Theme.surfaceHigh
    antialiasing: true

    Row {
      id: contentRow

      anchors.centerIn: parent
      spacing: Math.round(4 * Theme.scale)

      Icon {
        anchors.verticalCenter: parent.verticalCenter
        name: button.highlight ? "check" : button.glyph
        color: button.highlight ? Theme.green : Theme.text
        font.pixelSize: Math.round(11 * Theme.scale)
      }

      Text {
        anchors.verticalCenter: parent.verticalCenter
        text: button.label
        color: button.highlight ? Theme.green : Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
      }
    }

    MouseArea {
      id: buttonMouse

      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: button.clicked()
    }
  }

  Column {
    id: layoutCol

    x: root.edgePad
    y: root.edgePad
    width: parent.width - root.edgePad * 2
    spacing: Theme.gap

    Rectangle {
      id: searchBar

      width: parent.width
      height: root.barHeight
      radius: Theme.rowRadius
      color: Theme.surface
      border.width: inputEdit.activeFocus || root.errorBorder && root.hasError ? 1 : 0
      border.color: root.errorBorder && root.hasError ? Theme.red : Theme.primary
      antialiasing: true

      Icon {
        id: searchIcon

        anchors.left: parent.left
        anchors.leftMargin: Math.round(10 * Theme.scale)
        anchors.verticalCenter: parent.verticalCenter
        name: root.searchIconName
        color: root.errorBorder && root.hasError ? Theme.red : inputEdit.activeFocus ? Theme.primary : Theme.subtext
        font.pixelSize: Theme.iconSize
      }

      Text {
        anchors.left: inputEdit.left
        anchors.right: trailingRow.left
        anchors.rightMargin: Math.round(8 * Theme.scale)
        anchors.verticalCenter: parent.verticalCenter
        visible: inputEdit.text.length === 0
        text: root.searchPlaceholder
        color: Theme.overlay
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeLarge
        elide: Text.ElideRight
        maximumLineCount: 1
      }

      TextInput {
        id: inputEdit

        anchors.left: searchIcon.right
        anchors.leftMargin: Math.round(8 * Theme.scale)
        anchors.right: trailingRow.left
        anchors.rightMargin: Math.round(8 * Theme.scale)
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.text
        selectionColor: Theme.primary
        selectedTextColor: Theme.onAccent
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeLarge
        clip: true
        focus: true
        selectByMouse: true

        onActiveFocusChanged: {
          if (activeFocus && root.launcher && !root.launcher.focusLock) {
            root.launcher.commitParam()
            root.launcher.focusTarget = "term"
            root.launcher.dropdownOpen = false
          }
        }

        onTextChanged: {
          if (root.syncingInput || !root.launcher) {
            return
          }
          let value = text
          if (/^\s/.test(value)) {
            root.syncingInput = true
            const removed = value.length - value.replace(/^\s+/, "").length
            value = value.replace(/^\s+/, "")
            inputEdit.text = value
            inputEdit.cursorPosition = Math.max(0, inputEdit.cursorPosition - removed)
            root.syncingInput = false
          }
          root.launcher.setProviderTerm(value)
          if (root.debouncedSearch) {
            if (value.trim().length > 0) {
              searchDebounce.restart()
            } else {
              searchDebounce.stop()
            }
          }
        }

        Keys.onPressed: event => {
          if (!root.launcher) {
            return
          }
          if (root.handleCopyShortcut(event.key, event.modifiers, inputEdit.selectedText.length > 0)) {
            event.accepted = true
            return
          }
          if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.handleEnter()
            event.accepted = true
          } else if (event.key === Qt.Key_Up) {
            root.selectRelative(-1)
            event.accepted = true
          } else if (event.key === Qt.Key_Down) {
            root.selectRelative(1)
            event.accepted = true
          } else if (event.key === Qt.Key_Escape) {
            root.goBack()
            event.accepted = true
          } else if (event.key === Qt.Key_Backspace && inputEdit.length === 0 && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.ShiftModifier | Qt.MetaModifier))) {
            root.goBack()
            event.accepted = true
          }
        }
      }

      Row {
        id: trailingRow

        anchors.right: parent.right
        anchors.rightMargin: Math.round(6 * Theme.scale)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Math.round(4 * Theme.scale)
        width: implicitWidth
        height: implicitHeight

        Spinner {
          anchors.verticalCenter: parent.verticalCenter
          visible: root.searching && root.debouncedSearch
          running: root.searching && root.debouncedSearch
        }

        IconButton {
          anchors.verticalCenter: parent.verticalCenter
          visible: inputEdit.text.length > 0
          size: Math.round(28 * Theme.scale)
          glyphSize: Math.round(12 * Theme.scale)
          name: "x"
          iconColor: hovered ? Theme.text : Theme.subtext
          onClicked: root.clearInput()
        }
      }
    }

    Row {
      id: panesRow

      width: parent.width
      spacing: Theme.gap

      Rectangle {
        id: leftPane

        width: Math.round((panesRow.width - Theme.gap) * 0.36)
        height: root.paneHeight
        radius: Theme.rowRadius
        color: Theme.surface
        antialiasing: true
        clip: true

        Item {
          id: leftHeader

          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: parent.top
          anchors.leftMargin: root.panePad
          anchors.rightMargin: root.panePad
          anchors.topMargin: root.rowHeaderTop
          height: root.toolbarHeight

          SectionLabel {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            label: root.listHeader
          }

          Text {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: root.showList
            text: root.sideRows.length
            color: Theme.overlay
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
          }
        }

        MouseArea {
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: leftHeader.bottom
          anchors.bottom: parent.bottom
          visible: root.showList
          acceptedButtons: Qt.NoButton
          onWheel: event => {
            sideScroll.wheel(event)
            event.accepted = true
          }
        }

        Flickable {
          id: sideFlick

          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: leftHeader.bottom
          anchors.leftMargin: root.panePad
          anchors.rightMargin: root.panePad
          height: root.rowViewportHeight
          visible: root.showList
          contentWidth: width
          contentHeight: Math.max(height, sideCol.implicitHeight)
          boundsBehavior: Flickable.StopAtBounds
          interactive: false
          clip: true

          Column {
            id: sideCol

            width: sideFlick.width
            spacing: root.rowGap

            Repeater {
              model: root.showList ? root.sideRows : []

              delegate: Rectangle {
                id: sideRow

                required property var modelData
                required property int index

                readonly property bool selected: root.selectedIndex === sideRow.index
                readonly property string trailingText: sideRow.modelData.trailing === undefined || sideRow.modelData.trailing === null ? "" : String(sideRow.modelData.trailing)

                width: sideCol.width
                height: root.rowHeight
                radius: Theme.chipRadius
                color: sideRow.selected || sideMouse.containsMouse ? Theme.surfaceHigh : "transparent"
                antialiasing: true

                Rectangle {
                  id: dot

                  visible: sideRow.modelData.dot === true
                  anchors.left: parent.left
                  anchors.leftMargin: Theme.chipPadX
                  anchors.verticalCenter: parent.verticalCenter
                  width: visible ? Math.round(7 * Theme.scale) : 0
                  height: width
                  radius: width / 2
                  color: sideRow.modelData.color ? sideRow.modelData.color : Theme.overlay
                }

                Text {
                  anchors.left: parent.left
                  anchors.leftMargin: Theme.chipPadX + (sideRow.modelData.dot === true ? Math.round(7 * Theme.scale) + Math.round(6 * Theme.scale) : 0)
                  anchors.right: trailing.left
                  anchors.rightMargin: Math.round(4 * Theme.scale)
                  anchors.verticalCenter: parent.verticalCenter
                  text: String(sideRow.modelData.title)
                  color: sideRow.selected ? Theme.primary : Theme.text
                  font.family: Theme.fontFamily
                  font.pixelSize: Theme.fontSize
                  font.weight: sideRow.selected ? Font.Medium : Font.Normal
                  elide: Text.ElideRight
                  maximumLineCount: 1
                }

                Text {
                  id: trailing

                  anchors.right: chevron.left
                  anchors.rightMargin: trailingText.length > 0 ? Math.round(4 * Theme.scale) : 0
                  anchors.verticalCenter: parent.verticalCenter
                  text: trailingText
                  color: Theme.overlay
                  font.family: Theme.fontFamily
                  font.pixelSize: Theme.fontSizeSmall
                }

                Icon {
                  id: chevron

                  anchors.right: parent.right
                  anchors.rightMargin: Theme.chipPadX
                  anchors.verticalCenter: parent.verticalCenter
                  visible: sideRow.selected
                  name: "chevron-right"
                  color: Theme.primary
                  font.pixelSize: Math.round(11 * Theme.scale)
                }

                MouseArea {
                  id: sideMouse

                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: {
                    root.setSelected(sideRow.index)
                    root.focusInput()
                  }
                  onDoubleClicked: {
                    root.setSelected(sideRow.index)
                    if (root.showResults && root.enterCopyTarget.length > 0) {
                      root.copyAndClose(root.enterCopyTarget)
                    } else {
                      root.focusInput()
                    }
                  }
                }
              }
            }
          }
        }

        SmoothScroll {
          id: sideScroll

          target: sideFlick
          snapStops: root.sideStops
          snapRows: 2
          anchors.fill: sideFlick
        }

        ScrollGutter {
          track: sideScroll
          x: leftPane.width - Theme.scrollThumbStrip
          y: sideFlick.y
          height: sideFlick.height
        }

        Text {
          anchors.centerIn: parent
          width: parent.width - root.panePad * 2
          visible: !root.showList
          horizontalAlignment: Text.AlignHCenter
          wrapMode: Text.Wrap
          text: root.leftPlaceholder()
          color: Theme.overlay
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSizeSmall
        }
      }

      Rectangle {
        id: rightPane

        width: panesRow.width - leftPane.width - Theme.gap
        height: root.paneHeight
        radius: Theme.rowRadius
        color: Theme.surface
        antialiasing: true
        clip: true

        MouseArea {
          anchors.fill: parent
          visible: root.showList
          acceptedButtons: Qt.NoButton
          onWheel: event => {
            detailScroll.wheel(event)
            event.accepted = true
          }
        }

        Flickable {
          id: detailFlick

          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: parent.top
          anchors.bottom: detailFooter.top
          anchors.leftMargin: root.panePad
          anchors.rightMargin: root.panePad
          anchors.topMargin: root.panePad
          anchors.bottomMargin: Math.round(4 * Theme.scale)
          visible: root.showList
          contentWidth: width
          contentHeight: Math.max(height, detailCol.implicitHeight)
          boundsBehavior: Flickable.StopAtBounds
          interactive: false
          clip: true

          Column {
            id: detailCol

            width: detailFlick.width
            spacing: Theme.gap
          }
        }

        SmoothScroll {
          id: detailScroll

          target: detailFlick
          anchors.fill: detailFlick
        }

        ScrollGutter {
          track: detailScroll
          x: rightPane.width - Theme.scrollThumbStrip
          y: detailFlick.y
          height: detailFlick.height
        }

        Item {
          id: detailFooter

          anchors.left: parent.left
          anchors.right: parent.right
          anchors.bottom: parent.bottom
          anchors.leftMargin: root.panePad
          anchors.rightMargin: root.panePad
          anchors.bottomMargin: Math.round(6 * Theme.scale)
          height: root.toolbarHeight
          visible: root.showList

          Text {
            anchors.left: parent.left
            anchors.right: footerButtons.left
            anchors.rightMargin: Theme.gap
            anchors.verticalCenter: parent.verticalCenter
            text: root.footerHint
            color: Theme.overlay
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            elide: Text.ElideRight
            maximumLineCount: 1
          }

          Row {
            id: footerButtons

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.round(4 * Theme.scale)
            width: implicitWidth
            height: implicitHeight

            Repeater {
              model: root.footerActions

              delegate: ActionButton {
                required property var modelData

                label: String(modelData.label || "")
                glyph: String(modelData.glyph || "copy")
                highlight: root.copiedTarget === String(modelData.key || "")
                onClicked: root.requestCopy(String(modelData.key || ""))
              }
            }
          }
        }

        Item {
          anchors.centerIn: parent
          width: parent.width - root.panePad * 2
          height: loadingCol.implicitHeight
          visible: root.searching && root.debouncedSearch

          Column {
            id: loadingCol

            width: parent.width
            spacing: Theme.gap

            Item {
              width: parent.width
              height: loadingSpinner.implicitHeight

              Spinner {
                id: loadingSpinner

                anchors.centerIn: parent
                running: root.searching && root.debouncedSearch
              }
            }

            Text {
              width: parent.width
              horizontalAlignment: Text.AlignHCenter
              wrapMode: Text.Wrap
              text: "Looking up \"" + root.trimmedInput + "\""
              color: Theme.subtext
              font.family: Theme.fontFamily
              font.pixelSize: Theme.fontSize
            }
          }
        }

        Item {
          anchors.centerIn: parent
          width: parent.width - root.panePad * 2
          height: errorCol.implicitHeight
          visible: root.hasError

          Column {
            id: errorCol

            width: parent.width
            spacing: Theme.gap

            Text {
              width: parent.width
              horizontalAlignment: Text.AlignHCenter
              wrapMode: Text.Wrap
              text: root.session.error
              color: Theme.red
              font.family: Theme.fontFamily
              font.pixelSize: Theme.fontSizeLarge
            }

            Text {
              width: parent.width
              horizontalAlignment: Text.AlignHCenter
              wrapMode: Text.Wrap
              text: root.errorHint
              color: Theme.overlay
              font.family: Theme.fontFamily
              font.pixelSize: Theme.fontSizeSmall
            }

            Item {
              width: parent.width
              visible: root.showRetry
              height: root.showRetry ? retryButton.height : 0

              ActionButton {
                id: retryButton

                anchors.centerIn: parent
                label: "Retry"
                glyph: "refresh"
                onClicked: {
                  root.retrySearch()
                  root.focusInput()
                }
              }
            }
          }
        }

        Item {
          anchors.centerIn: parent
          width: parent.width - root.panePad * 2
          height: noResultsCol.implicitHeight
          visible: root.noResults

          Column {
            id: noResultsCol

            width: parent.width
            spacing: Theme.gap

            Item {
              width: parent.width
              visible: root.showNoResultsIcon
              height: root.showNoResultsIcon ? noResultsIcon.implicitHeight : 0

              Icon {
                id: noResultsIcon

                anchors.centerIn: parent
                name: "search"
                color: Theme.overlay
                font.pixelSize: Math.round(24 * Theme.scale)
              }
            }

            Text {
              width: parent.width
              horizontalAlignment: Text.AlignHCenter
              wrapMode: Text.Wrap
              text: "No " + root.noResultsNoun + " for \"" + root.trimmedInput + "\""
              color: Theme.text
              font.family: Theme.fontFamily
              font.pixelSize: Theme.fontSizeLarge
            }

            Text {
              width: parent.width
              horizontalAlignment: Text.AlignHCenter
              wrapMode: Text.Wrap
              text: root.noResultsHint
              color: Theme.overlay
              font.family: Theme.fontFamily
              font.pixelSize: Theme.fontSizeSmall
            }
          }
        }

        Item {
          anchors.centerIn: parent
          width: parent.width - root.panePad * 2
          height: hintCol.implicitHeight
          visible: root.trimmedInput.length === 0 && !root.showList

          Column {
            id: hintCol

            width: parent.width
            spacing: Theme.gap

            Item {
              width: parent.width
              height: hintIcon.implicitHeight

              Icon {
                id: hintIcon

                anchors.centerIn: parent
                name: "search"
                color: Theme.primary
                font.pixelSize: Math.round(26 * Theme.scale)
              }
            }

            Text {
              width: parent.width
              horizontalAlignment: Text.AlignHCenter
              wrapMode: Text.Wrap
              text: root.hintTitle
              color: Theme.text
              font.family: Theme.fontFamily
              font.pixelSize: Theme.fontSizeLarge
              font.weight: Font.Medium
            }

            Text {
              width: parent.width
              horizontalAlignment: Text.AlignHCenter
              wrapMode: Text.Wrap
              text: root.hintBody
              color: Theme.overlay
              font.family: Theme.fontFamily
              font.pixelSize: Theme.fontSizeSmall
            }
          }
        }
      }
    }
  }
}
