import QtQuick
import Quickshell
import Quickshell.Io
import QtQml.WorkerScript
import "../../theme"
import "../../components"
import "../../services"
import "../../drivers"

ExplorerEvents {
  id: root

  ansiTextRef: runtime.ansi
  currentColumnRef: overlay.currentColumnAccess
  dirWatcherRef: runtime.watcher
  flashTimerRef: runtime.flash
  hoverTimerRef: runtime.hover
  jumpProcRef: runtime.jumpProcess
  pageScrollRef: overlay.previewPaneAccess.page.scroll
  pageViewRef: overlay.previewPaneAccess.page.view
  parentColumnRef: overlay.parentColumnAccess
  parentSlowTimerRef: runtime.parentSlow
  pointerTimerRef: runtime.pointer
  preloadSettleTimerRef: runtime.preloadSettle
  preloadTimerRef: runtime.preload
  previewCacheRef: runtime.cache
  previewColumnRef: overlay.previewPaneAccess.column
  previewImageRef: overlay.previewPaneAccess.page.image
  previewPaneRef: overlay.previewPaneAccess
  previewSlowTimerRef: runtime.previewSlow
  previewTimerRef: runtime.preview
  searchInputRef: overlay.searchField
  slowTimerRef: runtime.slow
  sortWorkerRef: runtime.worker
  tableFilterBoxRef: overlay.previewPaneAccess.browser.header.box
  tableFilterInputRef: overlay.previewPaneAccess.browser.header.input
  tableFilterTimerRef: runtime.tableFilter
  tableGridRef: overlay.previewPaneAccess.browser.grid.view
  tableGridScrollRef: overlay.previewPaneAccess.browser.grid.scroll
  tableMetricsRef: runtime.metrics
  tableScrollRef: overlay.previewPaneAccess.tableArea.scroll
  tableViewRef: overlay.previewPaneAccess.tableArea.view
  textBodyRef: overlay.previewPaneAccess.textArea.body
  textMetricsRef: overlay.previewPaneAccess.textArea.metrics
  textPreviewRef: overlay.previewPaneAccess.textArea.preview
  textPreviewScrollRef: overlay.previewPaneAccess.textArea.scroll
  zoxideCardRef: overlay.zoxideCardAccess
  zoxideProcRef: runtime.zoxideProcess

  ExplorerRuntime {
    id: runtime
    host: root
  }

  overlayData: ExplorerOverlay {
    id: overlay
    host: root
  }
}
