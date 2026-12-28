pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  property var pending: null
  property var queued: null

  function activate(item) {
    if (!item) {
      return
    }
    if (resolveProc.running) {
      root.queued = {
        item: item
      }
      return
    }
    root.resolve(item)
  }

  function resolve(item) {
    root.pending = {
      item: item
    }
    resolveProc.command = [Quickshell.shellDir + "/services/tray-item-pids.sh", item.id]
    resolveProc.running = true
  }

  function finish(text) {
    const request = root.pending
    root.pending = null
    if (request) {
      const pids = []
      const lines = text.trim().split("\n")
      for (let i = 0; i < lines.length; i++) {
        const pid = parseInt(lines[i], 10)
        if (!Number.isNaN(pid) && pid > 0) {
          pids.push(pid)
        }
      }
      if (pids.length === 0 || !Hypr.focusWindowForPids(pids)) {
        request.item.activate()
      }
    }
    if (root.queued) {
      const next = root.queued
      root.queued = null
      Qt.callLater(() => root.resolve(next.item))
    }
  }

  Process {
    id: resolveProc

    stdout: StdioCollector {
      onStreamFinished: root.finish(text)
    }
  }
}
