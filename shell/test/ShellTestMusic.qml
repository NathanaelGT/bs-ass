import QtQuick
import Quickshell
import "../../services"
import "../../services/audio"
import "../../services/music"

QtObject {
  id: root

  function queueState(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("music")
    if (!panel) {
      return "{\"enabled\":true,\"open\":false}"
    }
    const state = panel.testQueueState()
    state.enabled = true
    return JSON.stringify(state)
  }

  function queueDrag(from: int, to: int): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("music")
    if (!panel || !panel.open) {
      return "{\"enabled\":true,\"open\":false}"
    }
    const moved = panel.testQueueDrag(from, to)
    moved.enabled = true
    moved.open = true
    return JSON.stringify(moved)
  }

  function queueDragHold(from: int, to: int): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("music")
    if (!panel || !panel.open) {
      return "{\"enabled\":true,\"open\":false}"
    }
    const moved = panel.testQueueDragHold(from, to)
    moved.enabled = true
    moved.open = true
    return JSON.stringify(moved)
  }

  function queueDrop(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("music")
    if (!panel || !panel.open) {
      return "{\"enabled\":true,\"open\":false}"
    }
    panel.testQueueDrop()
    return JSON.stringify({
      enabled: true,
      open: true,
      dropped: true
    })
  }

  function queueDragEdge(edge: string): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("music")
    if (!panel || !panel.open) {
      return "{\"enabled\":true,\"open\":false}"
    }
    panel.testQueueDragEdge(edge)
    return JSON.stringify({
      enabled: true,
      open: true,
      edge: edge
    })
  }

  function queueDragY(y: real): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("music")
    if (!panel || !panel.open) {
      return "{\"enabled\":true,\"open\":false}"
    }
    panel.testQueueDragUpdate(y)
    return JSON.stringify({
      enabled: true,
      open: true,
      y: y
    })
  }

  function queueCancel(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("music")
    if (!panel || !panel.open) {
      return "{\"enabled\":true,\"open\":false}"
    }
    panel.testQueueCancel()
    return JSON.stringify({
      enabled: true,
      open: true,
      cancelled: true
    })
  }

  function queueRects(index: int): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("music")
    if (!panel || !panel.open) {
      return "{\"enabled\":true,\"open\":false}"
    }
    const rects = panel.testControlRects(index)
    if (!rects) {
      return "{\"enabled\":true,\"open\":true,\"empty\":true}"
    }
    rects.enabled = true
    rects.open = true
    return JSON.stringify(rects)
  }

  function queueSwipe(index: int, offset: int, release: bool): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("music")
    if (!panel || !panel.open) {
      return "{\"enabled\":true,\"open\":false}"
    }
    const state = panel.testSwipe(index, offset, release)
    if (!state) {
      return "{\"enabled\":true,\"open\":true,\"empty\":true}"
    }
    state.enabled = true
    state.open = true
    return JSON.stringify(state)
  }

  function queueRelease(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("music")
    if (!panel || !panel.open) {
      return "{\"enabled\":true,\"open\":false}"
    }
    const state = panel.testSwipeRelease()
    if (!state) {
      return "{\"enabled\":true,\"open\":true,\"empty\":true}"
    }
    state.enabled = true
    state.open = true
    return JSON.stringify(state)
  }

  function musicRouteState(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("music")
    if (!panel) {
      return "{\"enabled\":true,\"open\":false}"
    }
    const state = panel.testRouteState()
    state.enabled = true
    return JSON.stringify(state)
  }

  function musicRouteOpen(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("music")
    if (!panel || !panel.open) {
      return "{\"enabled\":true,\"open\":false}"
    }
    return JSON.stringify({
      enabled: true,
      open: true,
      popup: panel.testRouteOpen()
    })
  }

  function musicRoute(name: string): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("music")
    if (!panel || !panel.open) {
      return false
    }
    return panel.testRouteTo(name)
  }

  function allState(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const players = []
    const list = Media.players
    for (let i = 0; i < list.length; i++) {
      players.push({
        identity: list[i].identity,
        dbusName: list[i].dbusName,
        state: Media.playerState(list[i]),
        canPlay: list[i].canPlay,
        canPause: list[i].canPause,
        recorded: Media.holds(list[i].dbusName)
      })
    }
    return JSON.stringify({
      enabled: true,
      pauseSet: Media.pauseSet,
      pausable: Media.pausable,
      mpd: Mpd.connected ? Mpd.state : "disconnected",
      fading: Media.fading,
      volume: Math.round(Audio.volume * 1000) / 1000,
      pauseVolume: Media.pauseVolume,
      pauseSink: Media.pauseSink,
      headphoneMode: HeadphonePark.modeRequest,
      players: players
    })
  }

  function musicState(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("music")
    return JSON.stringify({
      enabled: true,
      open: panel !== null && panel !== undefined && panel.open,
      connected: Mpd.connected,
      version: Mpd.version,
      state: Mpd.state,
      song: Mpd.song,
      elapsed: Mpd.elapsed,
      volume: Mpd.volume,
      displayVolume: Mpd.displayVolume,
      streamStable: Mpd.streamStable,
      repeat: Mpd.repeat,
      random: Mpd.random,
      single: Mpd.single,
      queueLength: Mpd.queue.length,
      queue: Mpd.queue,
      musicDir: Mpd.musicDir,
      artUrl: Mpd.artUrl,
      socketPath: Mpd.socketPath
    })
  }

  function musicCmd(cmd: string): string {
    if (!TestDriver.active) {
      return "inactive"
    }
    const at = cmd.indexOf("@")
    const screen = at >= 0 ? cmd.slice(at + 1) : ""
    const base = at >= 0 ? cmd.slice(0, at) : cmd
    if (base === "toggle") {
      Mpd.toggle(screen)
    } else if (base === "play") {
      if (Mpd.state !== "play") {
        Mpd.toggle(screen)
      }
    } else if (base === "pause") {
      if (Mpd.state === "play") {
        Mpd.toggle(screen)
      }
    } else if (base === "next") {
      Mpd.next(screen)
    } else if (base === "prev") {
      Mpd.prev(screen)
    } else if (base === "shuffle") {
      Mpd.setRandomWeighted(!Mpd.weightedRandom)
    } else if (base === "refresh") {
      Mpd.refresh()
    } else if (base.startsWith("seek ")) {
      Mpd.seek(parseFloat(base.slice(5)))
    } else if (base.startsWith("volume ")) {
      Mpd.setVolume(parseFloat(base.slice(7)))
    } else {
      return "unknown"
    }
    return "ok"
  }

  function musicTab(index: int): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("music")
    if (!panel || !panel.open) {
      return false
    }
    panel.switchTab(index)
    return true
  }

  function folderState(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("music")
    if (!panel || !panel.open) {
      return "{\"enabled\":true,\"open\":false}"
    }
    const state = panel.testFolderState()
    state.enabled = true
    return JSON.stringify(state)
  }

  function folderNavigate(path: string): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("music")
    if (!panel || !panel.open) {
      return false
    }
    return panel.testFolderNavigate(path)
  }

  function folderSearch(query: string): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("music")
    if (!panel || !panel.open) {
      return false
    }
    return panel.testFolderSearch(query)
  }

  function folderRowRect(index: int): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("music")
    if (!panel || !panel.open) {
      return "{\"enabled\":true,\"open\":false}"
    }
    const rect = panel.testFolderRowRect(index)
    if (!rect) {
      return "{\"enabled\":true,\"open\":true,\"found\":false}"
    }
    rect.enabled = true
    rect.open = true
    rect.found = true
    return JSON.stringify(rect)
  }
}
