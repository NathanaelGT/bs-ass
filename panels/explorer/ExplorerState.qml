import QtQuick
import Quickshell
import Quickshell.Io
import QtQml.WorkerScript
import "../../theme"
import "../../components"
import "../../services"
import "../../drivers"
import "../../components/scroll"
import "../base"

PanelBase {
  id: root

  panelName: "explorer"
  align: "center"
  readonly property int cardOuterHeight: modelData ? Math.round(modelData.height * 0.6) : 648
  cardWidth: modelData ? modelData.width - Theme.barMargin * 2 : 1280
  concave: root.screenId === "eDP-1"
  fixedCardHeight: root.cardOuterHeight - root.shadowPad * 2
  exclusiveFocus: true
  forceKeyboard: root.open
  typingActive: root.searchOpen
  popupOpen: root.bookmarkOpen || root.actionOpen || root.zoxideOpen
  captureEscape: root.previewKeys
  cancelItem: (
    root.tableFilterInputRef && root.tableFilterInputRef.activeFocus
      ? root.tableFilterBoxRef
      : null
  )
  onCancelRequested: {
    root.applyTableFilter()
    root.focusKeyCatcher()
    root.disarmExitClose()
  }
  scrollDriver: root.activeScroll

  readonly property string homeRoot: Quickshell.env("HOME") || ""
  readonly property string startDir: root.homeRoot + "/dev"
  readonly property int rowHeight: Math.round(24 * Theme.scale)

  property string currentPath: ""
  property var currentEntries: []
  property bool currentDenied: false
  property bool currentTimedOut: false
  property bool loadingCurrent: false
  property bool slowRead: false
  property bool loadingParent: false
  property bool slowParent: false
  property bool parentRefreshed: false
  property bool loadingPreview: false
  property bool slowPreview: false
  property int selected: -1
  property var parentEntries: []
  property string previewPath: ""
  property var previewEntries: []
  property var previewTables: []
  property int tableHover: -1
  property int tableSelection: 0
  property int tableColumn: 0
  property bool previewFocused: false
  readonly property bool previewIsPdf: (
    root.previewKind === "image"
    && root.previewImageSource === "thumb"
    && root.previewMime === "application/pdf"
  )
  readonly property bool previewKeys: root.previewFocused && (
    root.previewKind === "text"
    || root.previewKind === "sqlite"
    || root.previewIsPdf
  )
  readonly property int tableRowHeight: Math.round(40 * Theme.scale)
  readonly property var tableStops: root.previewTables.map((table, i) => i * root.tableRowHeight)
  property var tableOpen: null
  property int tableIndex: -1
  property int tablePage: 0
  property var tableRows: []
  property bool tableHasMore: false
  property int tableTotal: -1
  property int tableSort: -1
  property bool tableDesc: false
  property string tableFilter: ""
  property var tableAfters: []
  property bool tableLoading: false
  property string tableError: ""
  property int tableSeq: 0
  property var tableWidths: []
  readonly property int tableCursorThreshold: 100000
  readonly property bool tableCursor: (
    root.tableOpen !== null
    && root.tableOpen.type !== "view"
    && (root.tableOpen.count < 0 || root.tableOpen.count >= root.tableCursorThreshold)
  )
  readonly property int tableCellHeight: Math.round(26 * Theme.scale)
  readonly property int tableCellPad: Math.round(8 * Theme.scale)
  readonly property int previewEdgeRows: 1000000000
  readonly property var tableCellStops: root.tableRows.map((row, i) => i * root.tableCellHeight)
  readonly property bool tablePinned: (
    root.tableOpen !== null
    && root.tableOpen.columns.length > 1
    && root.tableOpen.columns[0].pk > 0
  )
  readonly property int tablePinWidth: root.tablePinned ? root.tableColumnWidth(0) : 0
  readonly property var tableOffsets: {
    const out = []
    let x = 0
    const count = root.tableOpen ? root.tableOpen.columns.length : 0
    for (let i = 0; i < count; i++) {
      out.push(x)
      x += root.tableColumnWidth(i)
    }
    return out
  }
  property var currentAll: []
  property var parentAll: []
  property var previewAll: []
  property string previewKind: ""
  property string previewTarget: ""
  property string previewMime: ""
  property int previewLineCount: 0
  property int previewLineLimit: 0
  property int previewTotalLines: -1
  readonly property int textCountBytes: 102400
  property bool loadingMoreText: false
  property int textPendingLine: -1
  readonly property int textLineHeight: Math.ceil(
    root.textMetricsRef ? root.textMetricsRef.height : 0
  )
  readonly property int textVisibleLines: Math.max(
    1,
    Math.floor(
      (root.previewPaneRef ? root.previewPaneRef.height : 0)
      / Math.max(1, root.textLineHeight)
    )
  )
  readonly property int textBufferLines: 4
  readonly property int textMoreLines: 100
  readonly property int textScrollLines: 3
  readonly property string textLineNumbers: {
    const out = []
    for (let i = 1; i <= root.previewLineCount; i++) {
      out.push(i)
    }
    return out.join("\n")
  }
  readonly property var textLineStops: {
    const out = []
    for (let i = 0; i <= root.previewLineCount; i++) {
      out.push(i * root.textLineHeight)
    }
    return out
  }
  property string previewError: ""
  property string previewReason: ""
  property string previewText: ""
  property var previewMeta: ({})
  readonly property string previewPlaceholder: {
    if (root.previewKind === "text" && root.previewLineCount === 0) {
      return "Empty file"
    }
    if (root.previewKind === "sqlite" && root.previewTables.length === 0) {
      return "No tables"
    }
    if (
      root.previewKind === "dir"
      && root.previewError.length === 0
      && root.previewEntries.length === 0
      && root.previewPath.length > 0
    ) {
      return (
        root.loadingPreview
        || (root.previewTimerRef ? root.previewTimerRef.running : false)
      ) ? "Loading…" : "Empty"
    }
    return ""
  }
  property string previewImagePath: ""
  property string previewImageState: ""
  property string previewImageSource: ""
  property var previewEntry: null
  property int previewGeneration: 0
  readonly property int previewMaxBytes: 1048576
  readonly property int pdfMaxBytes: 209715200
  readonly property string sqliteMime: "application/vnd.sqlite3"
  property string pendingSelectName: ""
  property bool showHidden: true
  property var cursorMemory: ({})
  property string previousPath: ""
  property bool motionPending: false
  property var cache: ({})
  property int lastReadMs: 0
  property int buildMs: 0
  property int sortMs: 0
  property var sortRequests: ({})
  property int sortSeq: 0
  readonly property int sortChunkChars: 4000000
  property int sortToken: 0
  property var sortGroup: null
  property bool openerHeld: false
  property bool searchOpen: false
  property string searchDraft: ""
  property string searchCommitted: ""
  property var searchMatches: []
  property int searchIndex: -1
  property int searchOriginIndex: -1
  property real searchOriginY: 0
  readonly property string searchQuery: root.searchOpen ? root.searchDraft : root.searchCommitted
  property string sortField: "name"
  property bool sortReverse: false
  property string linemode: "none"
  property string pendingPrefix: ""
  property bool bookmarkOpen: false
  property int bookmarkSelection: 0
  property bool actionOpen: false
  property int actionSelection: 0
  property bool actionOnCurrent: false
  property bool phoneMenu: false
  readonly property int zoxideLimit: 4
  property bool zoxideOpen: false
  property string zoxideDraft: ""
  property var zoxideResults: []
  property int zoxideSelection: 0
  property string zoxideStatus: ""
  property bool zoxideAcceptPending: false
  readonly property var sortKeys: ({
      n: "name",
      m: "mtime",
      s: "size",
      e: "ext"
    })
  readonly property var linemodeKeys: ({
      s: "size",
      m: "mtime",
      p: "permissions",
      o: "owner",
      n: "none"
    })
  readonly property var motions: ({
      gg: () => root.goFirst(),
      G: () => root.goLast(),
      halfDown: () => root.moveHalfPage(1),
      halfUp: () => root.moveHalfPage(-1)
    })
  readonly property var pathActions: [
    {
      letter: "c",
      icon: "brand-vscode",
      label: "Open in VS Code",
      argv: (path, dir) => ["code", path]
    },
    {
      letter: "t",
      icon: "terminal",
      label: "Kitty terminal here",
      argv: (path, dir) => ["kitty", "-d", dir]
    },
    {
      letter: "o",
      icon: "external-link",
      label: "Open with default app",
      argv: (path, dir) => ["xdg-open", path]
    },
    {
      letter: "y",
      icon: "copy",
      label: "Copy path",
      argv: (path, dir) => ["wl-copy", path]
    },
    {
      letter: "v",
      icon: "pencil",
      label: "Edit in nvim",
      argv: (path, dir) => ["kitty", "-d", dir, "-e", "nvim", path]
    },
    {
      letter: "s",
      icon: "app-window",
      label: "Open in Strata",
      argv: (path, dir) => ["strata", dir]
    },
    {
      letter: "p",
      icon: "upload",
      label: "Send to phone",
      phones: true
    }
  ]
  property string flashText: ""
  property string dragPath: ""
  property var countCache: ({})
  property var freshCounts: ({})
  property var probeCache: ({})
  property var readStamps: ({})
  property var watchedPaths: []
  property string previewStamp: ""
  property string previewImageStamp: ""
  property int previewPages: 1
  property var previewPageFiles: []
  property int pdfPagePending: 0
  readonly property var pageStops: {
    const out = []
    for (let i = 0; i < root.previewPages; i++) {
      out.push(i * (root.pageViewRef ? root.pageViewRef.height : 0))
    }
    return out
  }
  property int selectionDirection: 1
  property int lastSelected: -1
  property var preloadImages: []
  readonly property int preloadReach: 4
  readonly property int preloadReachFast: 14
  readonly property int fastScrollGapMs: 220
  property real lastMoveAt: 0
  property bool fastScroll: false
  readonly property int preloadDirItems: 2000
  readonly property int largeDirItems: 20000
  readonly property int headDirItems: 5000
  property var headCache: ({})
  property var hoverTarget: null
  property SmoothScroll activeScroll: null

  property var ansiTextRef: null
  property var currentColumnRef: null
  property var dirWatcherRef: null
  property var flashTimerRef: null
  property var hoverTimerRef: null
  property var jumpProcRef: null
  property var pageScrollRef: null
  property var pageViewRef: null
  property var parentColumnRef: null
  property var parentSlowTimerRef: null
  property var pointerTimerRef: null
  property var preloadSettleTimerRef: null
  property var preloadTimerRef: null
  property var previewCacheRef: null
  property var previewColumnRef: null
  property var previewImageRef: null
  property var previewSlowTimerRef: null
  property var previewTimerRef: null
  property var searchInputRef: null
  property var slowTimerRef: null
  property var sortWorkerRef: null
  property var tableFilterInputRef: null
  property var tableFilterBoxRef: null
  property var tableFilterTimerRef: null
  property var tableGridRef: null
  property var tableGridScrollRef: null
  property var tableMetricsRef: null
  property var tableScrollRef: null
  property var tableViewRef: null
  property var textBodyRef: null
  property var textPreviewRef: null
  property var textPreviewScrollRef: null
  property var textMetricsRef: null
  property var previewPaneRef: null
  property var zoxideCardRef: null
  property var zoxideProcRef: null
}
