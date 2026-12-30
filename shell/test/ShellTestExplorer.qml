import QtQuick
import Quickshell
import "../../services"

QtObject {
  id: root

  property var host

  function openPanel(name: string, screen: string): bool {
    if (!TestDriver.active) {
      return false
    }
    Panels.open(name, screen ? screen : "eDP-1")
    return true
  }

  function prewarm(name: string): bool {
    if (!TestDriver.active) {
      return false
    }
    Panels.prewarm(name)
    return true
  }

  function prewarmClear(): bool {
    if (!TestDriver.active) {
      return false
    }
    Panels.clearPrewarm()
    return true
  }

  function panelState(name: string): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel(name)
    if (!panel || !panel.open) {
      return JSON.stringify({
        enabled: true,
        open: false,
        screen: "",
        prewarmed: Panels.prewarmOn(name)
      })
    }
    return JSON.stringify({
      enabled: true,
      open: true,
      screen: panel.screenId,
      stemEnabled: panel.stemEnabled,
      stemX: panel.stemX,
      stemProgress: panel.stemProgress,
      cardX: panel.cardX,
      cardWidth: panel.cardWidth,
      prewarmed: Panels.prewarmOn(name),
      morphFrom: Panels.morphState.from,
      morphTo: Panels.morphState.to,
      morphing: panel.morphingIn || panel.morphOwning
    })
  }

  function explorerState(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const state = host.explorerCall(panel => panel.testState())
    if (!state) {
      return "{\"enabled\":true,\"open\":false}"
    }
    state.enabled = true
    return JSON.stringify(state)
  }

  function explorerCacheState(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const state = host.explorerCall(panel => panel.testCacheState())
    return JSON.stringify(state || {
      open: false
    })
  }

  function explorerMove(delta: int): bool {
    return host.explorerCall(panel => panel.testMove(delta)) === true
  }

  function explorerSelect(name: string): bool {
    return host.explorerCall(panel => panel.testSelect(name)) === true
  }

  function explorerTableOpen(name: string): bool {
    return host.explorerCall(panel => panel.testTableOpen(name)) === true
  }

  function explorerTableSort(column: int): bool {
    return host.explorerCall(panel => panel.testTableSort(column)) === true
  }

  function explorerTablePage(page: int): bool {
    return host.explorerCall(panel => panel.testTablePage(page)) === true
  }

  function explorerTableFilter(text: string): bool {
    return host.explorerCall(panel => panel.testTableFilter(text)) === true
  }

  function explorerEnter(): bool {
    return host.explorerCall(panel => panel.testEnter()) === true
  }

  function explorerLeave(): bool {
    return host.explorerCall(panel => panel.testLeave()) === true
  }

  function explorerScrollEnd(): bool {
    return host.explorerCall(panel => panel.testScrollEnd()) === true
  }

  function explorerNavigate(path: string): bool {
    return host.explorerCall(panel => panel.testNavigate(path)) === true
  }

  function explorerMotion(name: string): bool {
    return host.explorerCall(panel => panel.testMotion(name)) === true
  }

  function explorerHome(): bool {
    return host.explorerCall(panel => panel.testHome()) === true
  }

  function explorerBack(): bool {
    return host.explorerCall(panel => panel.testBack()) === true
  }

  function explorerHidden(value: bool): bool {
    return host.explorerCall(panel => panel.testHidden(value)) === true
  }

  function explorerSearch(query: string): bool {
    return host.explorerCall(panel => panel.testSearch(query)) === true
  }

  function explorerSearchCommit(): bool {
    return host.explorerCall(panel => panel.testSearchCommit()) === true
  }

  function explorerSearchCancel(): bool {
    return host.explorerCall(panel => panel.testSearchCancel()) === true
  }

  function explorerSearchStep(direction: string): bool {
    return host.explorerCall(panel => panel.testSearchStep(direction)) === true
  }

  function explorerSort(key: string): bool {
    return host.explorerCall(panel => panel.testSort(key)) === true
  }

  function explorerLinemode(mode: string): bool {
    return host.explorerCall(panel => panel.testLinemode(mode)) === true
  }

  function explorerKey(text: string): bool {
    return host.explorerCall(panel => panel.testKey(text)) === true
  }

  function explorerRow(index: int, column: string): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const row = host.explorerCall(panel => panel.testRow(index, column ? column : "current"))
    if (!row) {
      return "{\"enabled\":true,\"found\":false}"
    }
    row.enabled = true
    row.found = true
    return JSON.stringify(row)
  }

  function explorerBookmarkState(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    return JSON.stringify({
      enabled: true,
      loaded: Bookmarks.loaded,
      slots: Bookmarks.dump()
    })
  }

  function explorerBookmark(): bool {
    return host.explorerCall(panel => panel.testBookmark()) === true
  }

  function explorerBookmarkOverlay(value: bool): bool {
    return host.explorerCall(panel => panel.testBookmarkOverlay(value)) === true
  }

  function explorerBookmarkMove(delta: int): bool {
    return host.explorerCall(panel => panel.testBookmarkMove(delta)) === true
  }

  function explorerBookmarkReorder(delta: int): bool {
    return host.explorerCall(panel => panel.testBookmarkReorder(delta)) === true
  }

  function explorerBookmarkDelete(): bool {
    return host.explorerCall(panel => panel.testBookmarkDelete()) === true
  }

  function explorerBookmarkJump(number: int): bool {
    return host.explorerCall(panel => panel.testBookmarkJump(number)) === true
  }

  function explorerActionOpen(): bool {
    return host.explorerCall(panel => panel.testActionOpen()) === true
  }

  function explorerActionOpenCurrent(): bool {
    return host.explorerCall(panel => panel.testActionOpenCurrent()) === true
  }

  function explorerActionMove(delta: int): bool {
    return host.explorerCall(panel => panel.testActionMove(delta)) === true
  }

  function explorerActionRun(letter: string): bool {
    return host.explorerCall(panel => panel.testActionRun(letter)) === true
  }

  function explorerActionClose(): bool {
    return host.explorerCall(panel => panel.testActionClose()) === true
  }

  function explorerPhoneSend(index: int): bool {
    return host.explorerCall(panel => panel.testPhoneSend(index)) === true
  }

  function explorerZoxide(query: string): bool {
    return host.explorerCall(panel => panel.testZoxide(query)) === true
  }

  function explorerZoxideMove(delta: int): bool {
    return host.explorerCall(panel => panel.testZoxideMove(delta)) === true
  }

  function explorerZoxideAccept(): bool {
    return host.explorerCall(panel => panel.testZoxideAccept()) === true
  }

  function explorerZoxidePick(index: int): bool {
    return host.explorerCall(panel => panel.testZoxidePick(index)) === true
  }

  function explorerZoxideClose(): bool {
    return host.explorerCall(panel => panel.testZoxideClose()) === true
  }

  function panelRect(name: string, screen: string): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const rect = TestDriver.panelRect(name, screen)
    if (!rect) {
      return "{\"enabled\":true,\"found\":false}"
    }
    rect.enabled = true
    rect.found = true
    return JSON.stringify(rect)
  }

  function barState(screen: string): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const bar = TestDriver.bar(screen ? screen : "eDP-1")
    if (!bar) {
      return "{\"enabled\":true,\"found\":false}"
    }
    return JSON.stringify(bar.testState())
  }

  function hyprState(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    return JSON.stringify({
      enabled: true,
      fullscreen: Hypr.fullscreenMap,
      tileless: Hypr.tilelessMap,
      workspace: Hypr.workspaceMap,
      special: Hypr.specialMap
    })
  }

  function barRect(screen: string): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const rect = TestDriver.barRect(screen)
    if (!rect) {
      return "{\"enabled\":true,\"found\":false}"
    }
    rect.enabled = true
    rect.found = true
    return JSON.stringify(rect)
  }

  function shotRect(rect): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    if (!rect) {
      return "{\"enabled\":true,\"found\":false}"
    }
    const shot = TestDriver.runShot(rect)
    shot.enabled = true
    shot.found = true
    return JSON.stringify(shot)
  }

  function shotPanel(name: string, screen: string): string {
    return shotRect(TestDriver.panelRect(name, screen))
  }

  function shotBar(screen: string): string {
    return shotRect(TestDriver.barRect(screen))
  }

  function shotOsd(screen: string): string {
    return shotRect(TestDriver.osdRect(screen))
  }

  function shotPoll(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const result = TestDriver.shotResult
    result.enabled = true
    return JSON.stringify(result)
  }
}
