import QtQuick
import Quickshell
import Quickshell.Io
import QtQml.WorkerScript
import "../../theme"
import "../../components"
import "../../services"
import "../../drivers"
import "../../services/explorer"

ExplorerPreload {
  id: root

  function closeTable() {
    if (root.tableOpen === null) {
      return false
    }
    if (root.tableFilterInputRef.activeFocus) {
      root.focusKeyCatcher()
      root.disarmExitClose()
    }
    root.tableSeq += 1
    ExplorerTable.cancel()
    root.tableFilterTimerRef.stop()
    root.tableOpen = null
    root.tableRows = []
    root.tableLoading = false
    root.tableError = ""
    return true
  }

  function goTablePage(page) {
    if (page === 0) {
      root.tableAfters = [null]
    }
    root.tablePage = page
    root.tableSeq += 1
    root.tableLoading = true
    root.tableError = ""
    const table = root.tableOpen
    ExplorerTable.request({
      owner: root,
      seq: root.tableSeq,
      withCount: !root.tableCursor && (root.tableFilter.length > 0 || table.count < 0)
    }, ExplorerArchive.sourcePath(root.previewTarget), {
      table: table,
      sort: root.tableSort,
      desc: root.tableDesc,
      filter: root.tableFilter,
      cursor: root.tableCursor,
      after: root.tableCursor ? root.tableAfters[page] : null,
      offset: page * ExplorerTable.pageSize,
      withCount: !root.tableCursor && (root.tableFilter.length > 0 || table.count < 0)
    })
  }

  function sortTable(column) {
    if (root.tableSort !== column) {
      root.tableSort = column
      root.tableDesc = false
    } else if (!root.tableDesc) {
      root.tableDesc = true
    } else {
      root.tableSort = -1
      root.tableDesc = false
    }
    root.goTablePage(0)
  }

  function applyTableFilter() {
    root.tableFilterTimerRef.stop()
    if (root.tableOpen === null || root.tableFilterInputRef.text === root.tableFilter) {
      return
    }
    root.tableFilter = root.tableFilterInputRef.text
    root.goTablePage(0)
  }

  function tableColumnWidth(index) {
    return root.tableWidths[index] || Math.round(80 * Theme.scale)
  }

  function tableColumnX(index) {
    return root.tablePinned && index === 0
      ? root.tableGridRef.contentX
      : (root.tableOffsets[index] || 0)
  }

  function numericColumn(column) {
    return /INT|REAL|FLOA|DOUB|NUM|DEC/i.test(column.type || "")
  }

  function tableCellText(value, type) {
    if (type === "null") {
      return "NULL"
    }
    if (type === "blob") {
      return "BLOB " + root.formatSize(value)
    }
    return String(value).replace(/\n/g, "↵").replace(/[\x00-\x1f\x7f]/g, " ")
  }

  function finishTableRows(token, code, rows) {
    if (token.owner !== root || token.seq !== root.tableSeq || root.tableOpen === null) {
      return
    }
    root.tableLoading = false
    if (code !== 0) {
      root.tableError = code === 124 ? "Timed out" : "Cannot read table"
      root.tableRows = []
      root.tableHasMore = false
      return
    }
    const size = ExplorerTable.pageSize
    const page = rows.slice(0, size)
    const columns = root.tableOpen.columns
    root.tableHasMore = rows.length > size
    if (token.withCount) {
      root.tableTotal = page.length > 0 ? page[0].n : root.tablePage * size
    } else {
      root.tableTotal = root.tableOpen.count
    }
    if (root.tableCursor && page.length > 0) {
      const last = page[page.length - 1]
      const afters = root.tableAfters.slice(0, root.tablePage + 1)
      afters.push({
        sort: last.s,
        keys: (
          Object.keys(last)
            .filter(key => /^k\d+$/.test(key))
            .sort((a, b) => parseInt(a.slice(1)) - parseInt(b.slice(1)))
            .map(key => last[key])
        )
      })
      root.tableAfters = afters
    }
    const maxWidth = 240 * Theme.scale
    const widths = columns.map((column, i) => Math.max(
      (root.tableWidths[i] || 0) - root.tableCellPad * 2,
      root.tableMetricsRef.advanceWidth(column.name + " ↓")
    ))
    root.tableRows = page.map(row => columns.map((column, i) => {
        const text = root.tableCellText(row["v" + i], row["t" + i])
        if (widths[i] < maxWidth) {
          widths[i] = Math.max(widths[i], root.tableMetricsRef.advanceWidth(text.slice(0, 80)))
        }
        return {
          text: text,
          type: row["t" + i]
        }
      }))
    root.tableWidths = widths.map(width => Math.ceil(
      Math.min(maxWidth, Math.max(48 * Theme.scale, width)) + root.tableCellPad * 2
    ))
    root.tableGridScrollRef.snap()
    root.tableGridRef.contentY = 0
  }

  function tablePageButtons() {
    const size = ExplorerTable.pageSize
    const pages = Math.max(1, Math.ceil(root.tableTotal / size))
    const current = root.tablePage
    const wanted = [0, pages - 1, current - 1, current, current + 1]
      .filter(page => page >= 0 && page < pages)
    const unique = wanted.filter((page, i) => wanted.indexOf(page) === i).sort((a, b) => a - b)
    const out = []
    unique.forEach((page, i) => {
      if (i > 0 && page - unique[i - 1] > 1) {
        out.push(-1)
      }
      out.push(page)
    })
    return out
  }

  function tableRangeText() {
    if (root.tableRows.length === 0) {
      return ""
    }
    const first = root.tablePage * ExplorerTable.pageSize + 1
    const range = (
      root.formatCount(first)
      + "–"
      + root.formatCount(first + root.tableRows.length - 1)
    )
    return root.tableCursor || root.tableTotal < 0
      ? range
      : range + " of " + root.formatCount(root.tableTotal)
  }

  function showTables(tables) {
    root.previewKind = "sqlite"
    root.previewTables = tables
    root.tableHover = -1
    root.tableSelection = 0
    root.tableScrollRef.snap()
    root.tableViewRef.contentY = 0
  }

  function finishSqlite(token, path, code, tables) {
    if (token && token.preload) {
      if (code === 0) {
        root.previewCacheRef.put(token.path, token.entry, {
          kind: "sqlite",
          mime: token.mime,
          tables: tables
        })
      }
      return
    }
    const entry = root.previewEntry
    if (!entry || token !== root.previewGeneration || path !== root.previewTarget) {
      return
    }
    if (code !== 0) {
      root.applyMeta({
        path: path,
        gen: token,
        entry: entry
      }, "Cannot read database")
      return
    }
    root.previewCacheRef.put(path, entry, {
      kind: "sqlite",
      mime: root.previewMime,
      tables: tables
    })
    root.showTables(tables)
  }

  function applyMeta(job, error) {
    root.previewKind = "meta"
    root.previewMeta = {
      size: root.previewCacheRef.contentSize(job.entry),
      mtime: root.previewCacheRef.contentMtime(job.entry)
    }
    root.previewError = error
    if (error.length === 0) {
      root.previewCacheRef.put(job.path, job.entry, {
        kind: "meta",
        mime: root.previewMime,
        error: ""
      })
    }
  }

  function failImage(path) {
    if (
      root.previewKind !== "image"
      || path !== root.previewTarget
      || root.previewImageState === "converting"
    ) {
      return
    }
    if (root.previewImageSource === "converted" || root.previewImageSource === "thumb") {
      root.previewKind = "meta"
      root.previewImageState = "error"
      root.previewError = "Cannot render this image"
      root.previewReason = "image-unsupported"
      ExplorerPreview.discardTemp()
      return
    }
    root.previewImageState = "converting"
    root.requestImageConvert(path)
  }

  function requestImageConvert(path) {
    ExplorerPreview.convert(path, root.previewGeneration, root.screenId)
  }

  function thumbSource(mime, entry) {
    if (mime === "application/pdf" && root.previewCacheRef.contentSize(entry) <= root.pdfMaxBytes) {
      return "pdf"
    }
    if (mime.indexOf("font/") === 0) {
      return "font"
    }
    return mime.indexOf("video/") === 0 ? "video" : ""
  }

  function requestThumb(source, path, token, preload, page) {
    const ratio = root.modelData ? root.modelData.devicePixelRatio : 1
    ExplorerPreview.requestThumb(
      source,
      path,
      token,
      preload,
      Math.round(root.previewImageRef.width * ratio),
      Math.round(root.previewImageRef.height * ratio),
      page
    )
  }

  function thumbRecord(mime, file, pages) {
    return {
      kind: "thumb",
      mime: mime,
      file: file,
      pages: pages,
      pageFiles: [file]
    }
  }

  function showThumb(record) {
    root.previewKind = "image"
    root.previewImageSource = "thumb"
    root.previewImagePath = record.file
    root.previewImageState = root.previewImageRef.status === Image.Ready ? "ready" : "loading"
    root.previewPages = record.pages
    root.previewPageFiles = record.pageFiles.slice()
    root.pageScrollRef.snap()
    root.pageViewRef.contentY = 0
    root.requestPdfPages()
  }

  function requestPdfPages() {
    if (
      root.previewKind !== "image"
      || root.previewImageSource !== "thumb"
      || root.previewPages <= 1
      || root.pdfPagePending > 0
      || root.pageViewRef.height <= 0
    ) {
      return
    }
    const first = Math.floor(root.pageViewRef.contentY / root.pageViewRef.height)
    const last = Math.min(root.previewPages - 1, first + 2)
    for (let i = Math.max(0, first); i <= last; i++) {
      if (root.previewPageFiles[i] === undefined) {
        root.pdfPagePending = i + 1
        root.requestThumb("pdf", root.previewTarget, root.previewGeneration, false, i + 1)
        return
      }
    }
  }

  function finishPdfPage(token, path, code, file, page) {
    const entry = root.previewEntry
    const record = (
      entry && token === root.previewGeneration && path === root.previewTarget
        ? root.previewCacheRef.peek(path, entry)
        : null
    )
    if (token === root.previewGeneration) {
      root.pdfPagePending = 0
    }
    if (!record) {
      if (code === 0) {
        ExplorerPreview.discardThumb(file)
      }
      return
    }
    record.pageFiles[page - 1] = file
    const files = root.previewPageFiles.slice()
    files[page - 1] = file
    root.previewPageFiles = files
    root.requestPdfPages()
  }
}
