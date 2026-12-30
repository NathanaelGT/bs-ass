import QtQuick
import Quickshell
import Quickshell.Io

IpcHandler {
  id: root

  target: "test"

  property var host

  property ShellTestCore c: ShellTestCore {
    host: root.host
  }
  property ShellTestMusic m: ShellTestMusic {}
  property ShellTestVolumeEdit v: ShellTestVolumeEdit {}
  property ShellTestVolumeSections vs: ShellTestVolumeSections {}
  property ShellTestNetwork n: ShellTestNetwork {}
  property ShellTestDevices d: ShellTestDevices {}
  property ShellTestExplorer e: ShellTestExplorer {
    host: root.host
  }
  property ShellTestLauncher l: ShellTestLauncher {}
  property ShellTestBattery b: ShellTestBattery {}
  property ShellTestTray t: ShellTestTray {}
  property ShellTestNotifications f: ShellTestNotifications {}
  property ShellTestSystem s: ShellTestSystem {}

  function enabled(): bool { return c.enabled() }
  function setActive(enabled: bool): bool { return c.setActive(enabled) }
  function workState(): string { return c.workState() }
  function reloadError(): string { return c.reloadError() }
  function setWatchFiles(state: bool): bool { return c.setWatchFiles(state) }
  function iconIndex(): string { return c.iconIndex() }
  function appIcon(appId: string): string { return c.appIcon(appId) }
  function appimageState(): string { return c.appimageState() }
  function reloadNow(hard: bool): bool { return c.reloadNow(hard) }
  function beginWork(): string { return c.beginWork() }
  function endWork(): string { return c.endWork() }
  function openVolume(screen: string): bool { return c.openVolume(screen) }

  function queueState(): string { return m.queueState() }
  function queueDrag(from: int, to: int): string { return m.queueDrag(from, to) }
  function queueDragHold(from: int, to: int): string { return m.queueDragHold(from, to) }
  function queueDrop(): string { return m.queueDrop() }
  function queueDragEdge(edge: string): string { return m.queueDragEdge(edge) }
  function queueDragY(y: real): string { return m.queueDragY(y) }
  function queueCancel(): string { return m.queueCancel() }
  function queueRects(index: int): string { return m.queueRects(index) }
  function queueSwipe(
    index: int, offset: int, release: bool
  ): string {
    return m.queueSwipe(index, offset, release)
  }
  function queueRelease(): string { return m.queueRelease() }
  function musicRouteState(): string { return m.musicRouteState() }
  function musicRouteOpen(): string { return m.musicRouteOpen() }
  function musicRoute(name: string): bool { return m.musicRoute(name) }

  function closePanel(): bool { return c.closePanel() }
  function dashState(): string { return c.dashState() }
  function dashPick(index: int): bool { return c.dashPick(index) }
  function dashPlayerOpen(): bool { return c.dashPlayerOpen() }
  function dashMonth(delta: int): string { return c.dashMonth(delta) }
  function clockAltTime(enabled: bool): bool { return c.clockAltTime(enabled) }
  function musicPillState(screen: string): string { return c.musicPillState(screen) }
  function bellPillState(screen: string): string { return c.bellPillState(screen) }
  function clockPillState(screen: string): string { return c.clockPillState(screen) }

  function volumeState(): string { return v.volumeState() }
  function deviceNames(): string { return v.deviceNames() }
  function editorRect(text: string): string { return v.editorRect(text) }
  function priorityOrder(kind: string): string { return v.priorityOrder(kind) }
  function priorityMove(
    kind: string, name: string, target: int
  ): bool {
    return v.priorityMove(kind, name, target)
  }
  function appOrder(): string { return v.appOrder() }
  function appMove(name: string, target: int): bool { return v.appMove(name, target) }
  function beginName(text: string): bool { return v.beginName(text) }
  function setDraft(text: string): bool { return v.setDraft(text) }
  function dispatch(x: real, y: real): string { return v.dispatch(x, y) }
  function commit(): bool { return v.commit() }
  function cancelEdit(): bool { return v.cancelEdit() }
  function beginDevicePercent(
    kind: string, text: string
  ): bool {
    return v.beginDevicePercent(kind, text)
  }
  function beginAppPercent(app: string, index: int): bool { return v.beginAppPercent(app, index) }
  function devicePercentRect(
    kind: string, text: string
  ): string {
    return v.devicePercentRect(kind, text)
  }
  function appPercentRect(app: string, index: int): string { return v.appPercentRect(app, index) }
  function nodeName(text: string): string { return v.nodeName(text) }
  function clearAlias(node: string): bool { return v.clearAlias(node) }

  function openPanel(name: string, screen: string): bool { return e.openPanel(name, screen) }
  function prewarm(name: string): bool { return e.prewarm(name) }
  function prewarmClear(): bool { return e.prewarmClear() }
  function panelState(name: string): string { return e.panelState(name) }

  function osdState(screen: string): string { return c.osdState(screen) }
  function osdShow(): string { return c.osdShow() }
  function osdShowOn(screen: string): string { return c.osdShowOn(screen) }
  function switcherState(): string { return c.switcherState() }
  function switcherStep(): string { return c.switcherStep() }

  function explorerState(): string { return e.explorerState() }
  function explorerCacheState(): string { return e.explorerCacheState() }
  function explorerMove(delta: int): bool { return e.explorerMove(delta) }
  function explorerSelect(name: string): bool { return e.explorerSelect(name) }
  function explorerTableOpen(name: string): bool { return e.explorerTableOpen(name) }
  function explorerTableSort(column: int): bool { return e.explorerTableSort(column) }
  function explorerTablePage(page: int): bool { return e.explorerTablePage(page) }
  function explorerTableFilter(text: string): bool { return e.explorerTableFilter(text) }
  function explorerEnter(): bool { return e.explorerEnter() }
  function explorerLeave(): bool { return e.explorerLeave() }
  function explorerScrollEnd(): bool { return e.explorerScrollEnd() }
  function explorerNavigate(path: string): bool { return e.explorerNavigate(path) }
  function explorerMotion(name: string): bool { return e.explorerMotion(name) }
  function explorerHome(): bool { return e.explorerHome() }
  function explorerBack(): bool { return e.explorerBack() }
  function explorerHidden(value: bool): bool { return e.explorerHidden(value) }
  function explorerSearch(query: string): bool { return e.explorerSearch(query) }
  function explorerSearchCommit(): bool { return e.explorerSearchCommit() }
  function explorerSearchCancel(): bool { return e.explorerSearchCancel() }
  function explorerSearchStep(direction: string): bool { return e.explorerSearchStep(direction) }
  function explorerSort(key: string): bool { return e.explorerSort(key) }
  function explorerLinemode(mode: string): bool { return e.explorerLinemode(mode) }
  function explorerKey(text: string): bool { return e.explorerKey(text) }
  function explorerRow(index: int, column: string): string { return e.explorerRow(index, column) }
  function explorerBookmarkState(): string { return e.explorerBookmarkState() }
  function explorerBookmark(): bool { return e.explorerBookmark() }
  function explorerBookmarkOverlay(value: bool): bool { return e.explorerBookmarkOverlay(value) }
  function explorerBookmarkMove(delta: int): bool { return e.explorerBookmarkMove(delta) }
  function explorerBookmarkReorder(delta: int): bool { return e.explorerBookmarkReorder(delta) }
  function explorerBookmarkDelete(): bool { return e.explorerBookmarkDelete() }
  function explorerBookmarkJump(number: int): bool { return e.explorerBookmarkJump(number) }
  function explorerActionOpen(): bool { return e.explorerActionOpen() }
  function explorerActionOpenCurrent(): bool { return e.explorerActionOpenCurrent() }
  function explorerActionMove(delta: int): bool { return e.explorerActionMove(delta) }
  function explorerActionRun(letter: string): bool { return e.explorerActionRun(letter) }
  function explorerActionClose(): bool { return e.explorerActionClose() }
  function explorerPhoneSend(index: int): bool { return e.explorerPhoneSend(index) }
  function explorerZoxide(query: string): bool { return e.explorerZoxide(query) }
  function explorerZoxideMove(delta: int): bool { return e.explorerZoxideMove(delta) }
  function explorerZoxideAccept(): bool { return e.explorerZoxideAccept() }
  function explorerZoxidePick(index: int): bool { return e.explorerZoxidePick(index) }
  function explorerZoxideClose(): bool { return e.explorerZoxideClose() }

  function allState(): string { return m.allState() }
  function musicState(): string { return m.musicState() }
  function musicCmd(cmd: string): string { return m.musicCmd(cmd) }
  function musicTab(index: int): bool { return m.musicTab(index) }
  function folderState(): string { return m.folderState() }
  function folderNavigate(path: string): bool { return m.folderNavigate(path) }
  function folderSearch(query: string): bool { return m.folderSearch(query) }
  function folderRowRect(index: int): string { return m.folderRowRect(index) }

  function toggleSection(section: string): bool { return vs.toggleSection(section) }
  function setSectionExpanded(
    section: string, state: bool
  ): bool {
    return vs.setSectionExpanded(section, state)
  }
  function setAppExpanded(app: string, state: bool): bool { return vs.setAppExpanded(app, state) }
  function appRows(app: string): string { return vs.appRows(app) }
  function routeStream(
    app: string, index: int, target: string
  ): bool {
    return vs.routeStream(app, index, target)
  }
  function toggleApp(name: string): bool { return vs.toggleApp(name) }
  function pinDevice(kind: string, text: string): bool { return vs.pinDevice(kind, text) }
  function defaultDevice(kind: string, text: string): bool { return vs.defaultDevice(kind, text) }
  function currentDevice(kind: string): string { return vs.currentDevice(kind) }
  function appNames(): string { return vs.appNames() }
  function toggleStreamPin(app: string, index: int): bool { return vs.toggleStreamPin(app, index) }
  function pinApp(app: string): bool { return vs.pinApp(app) }

  function wifiState(): string { return n.wifiState() }
  function wifiBeginPass(name: string): bool { return n.wifiBeginPass(name) }
  function wifiSetPass(text: string): bool { return n.wifiSetPass(text) }
  function wifiPassEcho(): string { return n.wifiPassEcho() }
  function wifiShowToggle(): bool { return n.wifiShowToggle() }
  function wifiPassRect(): string { return n.wifiPassRect() }
  function wifiPassSubmit(): bool { return n.wifiPassSubmit() }
  function wifiForgetAsk(name: string): bool { return n.wifiForgetAsk(name) }
  function wifiForgetConfirm(): bool { return n.wifiForgetConfirm() }
  function wifiForgetCancel(): bool { return n.wifiForgetCancel() }
  function wifiExpand(name: string): bool { return n.wifiExpand(name) }
  function wifiAutoToggle(name: string): bool { return n.wifiAutoToggle(name) }
  function wifiQrToggle(name: string): bool { return n.wifiQrToggle(name) }
  function wifiSpeedtest(): bool { return n.wifiSpeedtest() }
  function wifiSpeedtestMock(
    phase: string, down: real, up: real
  ): bool {
    return n.wifiSpeedtestMock(phase, down, up)
  }
  function wifiSpeedtestPreload(): bool { return n.wifiSpeedtestPreload() }
  function wifiSectionToggle(section: string): bool { return n.wifiSectionToggle(section) }
  function wifiSectionSet(
    section: string, state: bool
  ): bool {
    return n.wifiSectionSet(section, state)
  }
  function wifiScanOpen(): bool { return n.wifiScanOpen() }
  function wifiScanClose(): bool { return n.wifiScanClose() }
  function wifiScanState(): string { return n.wifiScanState() }
  function wifiScanDecode(file: string): bool { return n.wifiScanDecode(file) }
  function wifiScanJoin(): bool { return n.wifiScanJoin() }
  function wifiScanPaste(): bool { return n.wifiScanPaste() }

  function devicesState(): string { return d.devicesState() }
  function devicesAction(key: string, action: string): bool { return d.devicesAction(key, action) }
  function devicesEdit(
    key: string, action: string, value: string
  ): bool {
    return d.devicesEdit(key, action, value)
  }
  function devicesDrop(
    key: string, url: string, imageName: string, linkTarget: string
  ): bool {
    return d.devicesDrop(key, url, imageName, linkTarget)
  }
  function devicesRefresh(): bool { return d.devicesRefresh() }
  function headphoneParkState(): string { return d.headphoneParkState() }
  function headphonePark(trigger: string): bool { return d.headphonePark(trigger) }
  function headphoneRestore(trigger: string): bool { return d.headphoneRestore(trigger) }
  function bluetoothState(): string { return d.bluetoothState() }
  function bluetoothSectionToggle(
    section: string
  ): bool {
    return d.bluetoothSectionToggle(section)
  }
  function bluetoothSectionSet(
    section: string, state: bool
  ): bool {
    return d.bluetoothSectionSet(section, state)
  }
  function bluetoothExpand(address: string): bool { return d.bluetoothExpand(address) }
  function bluetoothRemoveAsk(address: string): bool { return d.bluetoothRemoveAsk(address) }
  function bluetoothRemoveConfirm(): bool { return d.bluetoothRemoveConfirm() }
  function bluetoothRemoveCancel(): bool { return d.bluetoothRemoveCancel() }
  function bluetoothTrusted(address: string): bool { return d.bluetoothTrusted(address) }
  function bluetoothConnected(address: string): bool { return d.bluetoothConnected(address) }

  function panelRect(name: string, screen: string): string { return e.panelRect(name, screen) }
  function barState(screen: string): string { return e.barState(screen) }
  function hyprState(): string { return e.hyprState() }
  function barRect(screen: string): string { return e.barRect(screen) }
  function shotRect(rect): string { return e.shotRect(rect) }
  function shotPanel(name: string, screen: string): string { return e.shotPanel(name, screen) }
  function shotBar(screen: string): string { return e.shotBar(screen) }
  function shotOsd(screen: string): string { return e.shotOsd(screen) }
  function shotPoll(): string { return e.shotPoll() }

  function launcherQuery(text: string): bool { return l.launcherQuery(text) }
  function launcherSelect(index: int): bool { return l.launcherSelect(index) }
  function launcherState(): string { return l.launcherState() }
  function launcherEval(expression: string): string { return l.launcherEval(expression) }
  function launcherKitty(command: string): string { return l.launcherKitty(command) }
  function launcherActivate(): bool { return l.launcherActivate() }
  function launcherDebug(): string { return l.launcherDebug() }
  function launcherFavorite(): bool { return l.launcherFavorite() }
  function launcherBackspace(): bool { return l.launcherBackspace() }
  function launcherVisibleTarget(offset: int): int { return l.launcherVisibleTarget(offset) }
  function launcherProviderMock(
    key: string, payload: string
  ): bool {
    return l.launcherProviderMock(key, payload)
  }
  function launcherParamState(): string { return l.launcherParamState() }
  function launcherSetParam(
    key: string, text: string
  ): bool {
    return l.launcherSetParam(key, text)
  }
  function launcherFocusParam(key: string): bool { return l.launcherFocusParam(key) }
  function launcherFocusTerm(): bool { return l.launcherFocusTerm() }
  function launcherParamFocus(direction: int): bool { return l.launcherParamFocus(direction) }
  function launcherCandidateStep(direction: int): bool { return l.launcherCandidateStep(direction) }
  function launcherCandidateAccept(): bool { return l.launcherCandidateAccept() }
  function launcherParamKey(
    name: string, modifier: int
  ): bool {
    return l.launcherParamKey(name, modifier)
  }
  function launcherTypeParam(text: string): bool { return l.launcherTypeParam(text) }
  function launcherProviderUrl(key: string): string { return l.launcherProviderUrl(key) }
  function launcherValidate(
    spec: string, raw: string
  ): string {
    return l.launcherValidate(spec, raw)
  }

  function procFilter(text: string): bool { return b.procFilter(text) }
  function memPage(page: int): bool { return b.memPage(page) }
  function procSlash(): bool { return b.procSlash() }
  function procEscape(): bool { return b.procEscape() }
  function procFilterState(): string { return b.procFilterState() }
  function procRows(): string { return b.procRows() }
  function procMenu(row: int): bool { return b.procMenu(row) }
  function procMenuState(): string { return b.procMenuState() }
  function procMenuInvoke(index: int): string { return b.procMenuInvoke(index) }
  function procMenuClose(): bool { return b.procMenuClose() }
  function procRowRect(row: int): string { return b.procRowRect(row) }

  function trayActiveItems() { return t.trayActiveItems() }
  function trayItems(): string { return t.trayItems() }
  function trayOpen(index: int, screen: string): bool { return t.trayOpen(index, screen) }
  function trayActivate(index: int): bool { return t.trayActivate(index) }
  function trayState(screen: string): string { return t.trayState(screen) }
  function trayExpand(index: int, screen: string): string { return t.trayExpand(index, screen) }
  function trayInvoke(index: int, screen: string): string { return t.trayInvoke(index, screen) }
  function trayRowRect(index: int, screen: string): string { return t.trayRowRect(index, screen) }

  function notifScrollState(screen: string): string { return f.notifScrollState(screen) }
  function notifScrollTo(
    position: real, screen: string
  ): bool {
    return f.notifScrollTo(position, screen)
  }
  function notifState(): string { return f.notifState() }
  function bannerState(): string { return f.bannerState() }
  function bannerShot(): string { return f.bannerShot() }
  function bannerDismiss(): bool { return f.bannerDismiss() }
  function bannerSelect(index: int): bool { return f.bannerSelect(index) }
  function bannerSelectRow(index: int): bool { return f.bannerSelectRow(index) }
  function bannerDismissRow(index: int): bool { return f.bannerDismissRow(index) }
  function bannerInvoke(zone: string): bool { return f.bannerInvoke(zone) }
  function bannerHold(enabled: bool): bool { return f.bannerHold(enabled) }
  function bannerHover(enabled: bool): bool { return f.bannerHover(enabled) }
  function bannerAdvance(ms: int): bool { return f.bannerAdvance(ms) }
  function bannerDismissAll(): bool { return f.bannerDismissAll() }
  function notifQuery(sql: string): bool { return f.notifQuery(sql) }
  function notifDnd(enabled: bool): bool { return f.notifDnd(enabled) }
  function notifRaw(): string { return f.notifRaw() }
  function notifStacks(payload: string): string { return f.notifStacks(payload) }

  function lockPreview(open: string): bool { return s.lockPreview(open) }
  function lockAttempt(password: string): string { return s.lockAttempt(password) }
  function lockState(): string { return s.lockState() }
  function polkitShow(screen: string): string { return s.polkitShow(screen) }
  function polkitHide(): string { return s.polkitHide() }
  function polkitFail(): string { return s.polkitFail() }
  function polkitState(): string { return s.polkitState() }
  function brightnessState(): string { return s.brightnessState() }
  function idleState(): string { return s.idleState() }
  function idleArm(
    idleSeconds: int, dimSeconds: int, dpmsSeconds: int, lockSeconds: int
  ): string {
    return s.idleArm(idleSeconds, dimSeconds, dpmsSeconds, lockSeconds)
  }
  function idleDisarm(): string { return s.idleDisarm() }
  function idleDimRoundTrip(): string { return s.idleDimRoundTrip() }
}
