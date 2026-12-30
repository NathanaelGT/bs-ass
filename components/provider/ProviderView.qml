import QtQuick
import "../../theme"
import "../../services"
import "ProviderLogic.js" as Logic
import ".."
import "../scroll"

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
  readonly property int rowVisibleRows: Math.max(
    1,
    Math.floor((root.paneHeight - root.rowHeaderTop - root.toolbarHeight
      - root.rowBottomPad + root.rowGap) / root.rowStride)
  )
  readonly property int rowViewportHeight: root.rowVisibleRows * root.rowStride - root.rowGap
  readonly property int edgePad: Math.round(2 * Theme.scale)

  property ProviderData providerData: ProviderData { view: root }

  readonly property var provider: root.launcher ? root.launcher.currentProvider : null
  readonly property var session: root.providerData.session
  readonly property string trimmedInput: searchBar.text.trim()
  readonly property bool loading: root.session.loading === true
  readonly property bool dirty: root.launcher ? root.launcher.providerDirty === true : false
  readonly property bool searching: root.trimmedInput.length > 0 && (root.loading || root.dirty)
  readonly property bool settled: root.trimmedInput.length > 0 && !root.loading && !root.dirty
  readonly property bool hasError: root.settled && String(root.session.error || "").length > 0
  readonly property var results: root.providerData.results
  readonly property bool showResults: root.results.length > 0
  readonly property bool noResults: root.providerData.noResults
  readonly property var sideRows: root.providerData.sideRows
  readonly property bool showList: root.sideRows.length > 0
  readonly property var selectedItem: root.providerData.selectedItem
  readonly property var sideStops: root.providerData.sideStops
  readonly property real listScrollY: leftPane ? leftPane.scrollY : 0
  readonly property real detailScrollY: detailFlick ? detailFlick.contentY : 0

  implicitHeight: layoutCol.implicitHeight + root.edgePad * 2

  function goBack() {
    Logic.goBack(root)
  }

  function focusInput() {
    searchBar.focusInput()
  }

  function setInputText(text) {
    Logic.setInputText(root, searchBar, text)
  }

  function clearInput() {
    Logic.clearInput(root, searchDebounce)
  }

  function triggerSearch() {
    Logic.triggerSearch(root, searchDebounce)
  }

  function retrySearch() {
    Logic.retrySearch(root, searchDebounce)
  }

  function retryIfDirty() {
    Logic.retryIfDirty(root, function (fn) {
      Qt.callLater(fn)
    })
  }

  function copyAndClose(target) {
    Logic.copyAndClose(root, function () {
      Panels.close()
    }, target)
  }

  function requestCopy(target) {
    Logic.requestCopy(root, target)
  }

  function handleEnter() {
    Logic.handleEnter(root, searchDebounce)
  }

  function handleCopyShortcut(key, modifiers, hasSelection) {
    return Logic.handleCopyShortcut(
      root,
      key,
      modifiers,
      hasSelection,
      Qt.Key_C,
      Qt.ControlModifier,
      Qt.ShiftModifier | Qt.AltModifier | Qt.MetaModifier
    )
  }

  function selectRelative(delta) {
    Logic.selectRelative(root, delta)
  }

  function setSelected(index) {
    Logic.setSelected(root, index)
  }

  function resetDetailScroll() {
    detailScroll.snap()
    detailFlick.contentY = 0
  }

  function ensureListVisible(index) {
    leftPane.ensureVisible(index)
  }

  function flashCopied(target) {
    Logic.flashCopied(root, copyFeedbackTimer, target)
  }

  function leftPlaceholder() {
    return Logic.leftPlaceholder(root)
  }

  function statusName() {
    return Logic.statusName(root)
  }

  function attachLauncher() {
    Logic.attachLauncher(root, function (fn) {
      Qt.callLater(fn)
    })
  }

  function testViewState() {
    return Logic.testViewState(root, searchBar.text, searchBar.inputActiveFocus)
  }

  onLauncherChanged: root.attachLauncher()

  onSideRowsChanged: {
    Logic.sideRowsChanged(root, leftPane, detailScroll, detailFlick, function (fn) {
      Qt.callLater(fn)
    })
  }

  Component.onDestruction: Logic.stopTimers(searchDebounce, copyFeedbackTimer)

  Connections {
    target: root.launcher

    function onQueryChanged() {
      Logic.queryChanged(root, searchBar, searchDebounce)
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

  Column {
    id: layoutCol

    x: root.edgePad
    y: root.edgePad
    width: parent.width - root.edgePad * 2
    spacing: Theme.gap

    ProviderSearchBar {
      id: searchBar

      width: parent.width
      height: root.barHeight
      iconName: root.searchIconName
      placeholder: root.searchPlaceholder
      errorBorder: root.errorBorder
      hasError: root.hasError
      launcher: root.launcher
      syncing: root.syncingInput
      debouncedSearch: root.debouncedSearch
      searching: root.searching
      copyShortcutHandler: function (key, modifiers, hasSelection) {
        return root.handleCopyShortcut(key, modifiers, hasSelection)
      }
      onDebounceRestart: searchDebounce.restart()
      onDebounceStop: searchDebounce.stop()
      onEnterPressed: root.handleEnter()
      onUpPressed: root.selectRelative(-1)
      onDownPressed: root.selectRelative(1)
      onEscapePressed: root.goBack()
      onBackspaceEmpty: root.goBack()
      onClearRequested: root.clearInput()
    }

    Row {
      id: panesRow

      width: parent.width
      spacing: Theme.gap

      ProviderSidePane {
        id: leftPane

        width: Math.round((panesRow.width - Theme.gap) * 0.36)
        height: root.paneHeight
        panePad: root.panePad
        rowHeaderTop: root.rowHeaderTop
        toolbarHeight: root.toolbarHeight
        rowHeight: root.rowHeight
        rowGap: root.rowGap
        rowStride: root.rowStride
        rowViewportHeight: root.rowViewportHeight
        listHeader: root.listHeader
        showList: root.showList
        sideRows: root.sideRows
        sideStops: root.sideStops
        selectedIndex: root.selectedIndex
        placeholderText: root.leftPlaceholder()
        onRowClicked: index => {
          root.setSelected(index)
          root.focusInput()
        }
        onRowDoubleClicked: index => {
          root.setSelected(index)
          if (root.showResults && root.enterCopyTarget.length > 0) {
            root.copyAndClose(root.enterCopyTarget)
          } else {
            root.focusInput()
          }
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

        ProviderDetailFooter {
          id: detailFooter
          panePad: root.panePad
          toolbarHeight: root.toolbarHeight
          showList: root.showList
          footerHint: root.footerHint
          footerActions: root.footerActions
          copiedTarget: root.copiedTarget
          onCopyAction: target => root.requestCopy(target)
        }

        ProviderStatePane {
          anchors.fill: parent
          panePad: root.panePad
          searching: root.searching
          debouncedSearch: root.debouncedSearch
          trimmedInput: root.trimmedInput
          hasError: root.hasError
          sessionError: root.session.error || ""
          errorHint: root.errorHint
          showRetry: root.showRetry
          noResults: root.noResults
          showNoResultsIcon: root.showNoResultsIcon
          noResultsNoun: root.noResultsNoun
          noResultsHint: root.noResultsHint
          hintTitle: root.hintTitle
          hintBody: root.hintBody
          showList: root.showList
          onRetryRequested: {
            root.retrySearch()
            root.focusInput()
          }
        }
      }
    }
  }
}
