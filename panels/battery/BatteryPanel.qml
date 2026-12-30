import QtQuick
import Quickshell
import Quickshell.Io
import "../../theme"
import "../../components"
import "../../services"
import "BatteryStats.js" as BatteryStats
import "BatteryCollect.js" as BatteryCollect
import "BatteryProcParse.js" as BatteryProcParse
import "BatteryProcModel.js" as BatteryProcModel
import "BatteryProcDisplay.js" as BatteryProcDisplay
import "BatteryProcFormat.js" as BatteryProcFormat
import "BatteryProcActions.js" as BatteryProcActions
import "BatteryProcTests.js" as BatteryProcTests
import "../base"

PanelBase {
  id: root

  panelName: "battery"
  pillWell: true
  cardWidth: Theme.panelWidth * 2 + root.wellWidthBonus
  exclusiveKeyboard: true
  typingActive: procCard.filterActive || root.procFiltered
  popupOpen: procMenu.opened

  property real cpuUsage: 0
  property real cpuTemp: -1
  property real cpuWatt: 0
  property real cpuClock: 0
  property string cpuName: ""
  property var cpuCores: []
  property int cpuThreads: 0
  property real memUsed: 0
  property real memTotal: 0
  property real zramUsed: 0
  property real zswapPool: 0
  property real swapfileUsed: 0
  property real tmpfsUsed: 0
  property real shmemUsed: 0
  property int memPage: 0
  property int spdType: 0
  property int spdTck: 0
  property real gpuUsage: 0
  property real gpuTemp: 0
  property real gpuWatt: 0
  property string gpuClock: ""
  property string gpuPstate: ""
  property string gpuName: ""
  property real gpuVramUsed: 0
  property real gpuVramTotal: 0
  property real igpuUsage: 0
  property real igpuTemp: 0
  property real igpuWatt: 0
  property real igpuClock: 0
  property real igpuVramUsed: 0
  property real igpuVramTotal: 0
  property string igpuName: ""

  property var procRaw: []
  property var procGpu: ({})
  property var procPrev: ({})
  property var procExpanded: ({})
  property var procGames: ({})
  property var procGroupPids: ({})
  property double procTs: 0
  property string procSort: "mem"
  property bool procAsc: false
  property string procFilter: ""
  readonly property bool procFiltered: root.procFilter.trim() !== ""
  readonly property var procAvatarPalette: [
    Theme.primary, Theme.mauve, Theme.teal, Theme.green, Theme.yellow, Theme.red
  ]
  readonly property var procIconAliases: ({
      hyprland: "file://" + Quickshell.env("HOME")
        + "/.local/share/icons/Wallbash-Icon/distro/hyprland.png",
      quickshell: "file://" + Quickshell.env("HOME")
        + "/.local/share/icons/hicolor/scalable/apps/org.quickshell.svg"
    })
  readonly property var procNameAliases: ({
      quickshell: "Quickshell"
    })
  property int procNcpu: 1
  property string procMenuKind: ""
  property int procMenuKey: 0
  property string procMenuName: ""
  property int procMenuPid: 0
  property bool procMenuStopped: false
  readonly property int procMax: 40
  readonly property var procCols: [
    {
      key: "cpu",
      label: "CPU",
      w: 46
    },
    {
      key: "mem",
      label: "Mem",
      w: 60
    },
    {
      key: "disk",
      label: "Disk",
      w: 76
    },
    {
      key: "net",
      label: "Net",
      w: 76
    },
    {
      key: "dgpu",
      label: "dGPU",
      w: 88
    },
    {
      key: "igpu",
      label: "iGPU",
      w: 88
    }
  ]
  readonly property var procTarget: buildProcDisplay()

  readonly property int animMs: 500
  property bool procFilled: false
  property bool primed: false
  property var procFill: null
  readonly property int procFillStep: 6
  readonly property bool cardMoving: root.morphActive || root.morphingIn
  property int procGen: 0
  readonly property int memSpeed: BatteryStats.memorySpeed(root.spdTck)

  function rowToModel(r) {
    return BatteryProcModel.rowToModel(r, Theme.primary)
  }
  function fillProcModel() {
    BatteryProcModel.fillProcModel(root, procModel, procMenu, Theme.primary)
  }
  function syncProcModel() {
    BatteryProcModel.syncProcModel(root, procModel, procMenu, Theme.primary)
  }
  function syncBodyHeight() {
    BatteryProcModel.syncBodyHeight(root, procCard.procBodyItem,
      procCard.bodyAnimItem, procModel)
  }
  function collectScript() {
    return BatteryCollect.collectScript()
  }
  function refresh() {
    procRuntime.refresh(root)
  }
  function pctFor(key) {
    return BatteryStats.pctFor(root, key)
  }
  function stripBrand(name) {
    return BatteryStats.stripBrand(name)
  }
  function subtitleFor(key) {
    return BatteryStats.subtitleFor(root, key)
  }
  function statsFor(key) {
    return BatteryStats.statsFor(root, key)
  }
  function barFor(key) {
    return BatteryStats.barFor(root, key)
  }
  function pctNumFor(key) {
    return BatteryStats.pctNumFor(root, key)
  }
  function fmtBytesParts(b) {
    return BatteryStats.fmtBytesParts(b)
  }
  function fmtBytes(b) {
    return BatteryStats.fmtBytes(b)
  }
  function refreshProcs() {
    procRuntime.refreshProcs(root)
  }
  function refreshGpu() {
    procRuntime.refreshGpu(root)
  }
  function resetState() {
    procRuntime.resetState(root)
  }
  function parseGpu(text) {
    BatteryProcParse.parseGpu(root, text)
  }
  function procRate(cur, old, dt, p) {
    return BatteryProcParse.procRate(cur, old, dt, p)
  }
  function parseProcs(text) {
    BatteryProcParse.parseProcs(root, text, procRuntime.followUpTimer)
  }
  function procAgg(procs, key, cap) {
    return BatteryProcDisplay.procAgg(procs, key, cap)
  }
  function procCompare(a, b) {
    return BatteryProcDisplay.procCompare(root, a, b)
  }
  function setProcSort(key) {
    BatteryProcDisplay.setProcSort(root, key)
  }
  function procSandboxed(comm) {
    return BatteryProcDisplay.procSandboxed(comm)
  }
  function procNormal(comm) {
    return BatteryProcDisplay.procNormal(comm)
  }
  function procMeta(comm) {
    return BatteryProcDisplay.procMeta(root, AppIcons, Quickshell, comm)
  }
  function procNameMatches(name, terms) {
    return BatteryProcDisplay.procNameMatches(name, terms)
  }
  function procMatches(p, groupName, terms) {
    return BatteryProcDisplay.procMatches(root, AppIcons, Quickshell, p,
      groupName, terms)
  }
  function procToplevelClasses() {
    return BatteryProcDisplay.procToplevelClasses(Hypr)
  }
  function procTopClass(procs, classes) {
    return BatteryProcDisplay.procTopClass(procs, classes)
  }
  function procRowFor(c) {
    return BatteryProcDisplay.procRowFor(c)
  }
  function buildProcDisplay() {
    return BatteryProcDisplay.buildProcDisplay(root, AppIcons, Quickshell, Hypr)
  }
  function toggleProcGroup(key) {
    BatteryProcDisplay.toggleProcGroup(root, key)
  }
  function procLeaderOf(pid) {
    return BatteryProcActions.procLeaderOf(root, pid)
  }
  function procGroupMembers(key) {
    return BatteryProcActions.procGroupMembers(root, key)
  }
  function procSignal(pids, sig, name) {
    BatteryProcActions.procSignal(procRuntime.killProcess, pids, sig, name)
  }
  function procCopy(text) {
    BatteryProcActions.procCopy(Quickshell, text)
  }
  function procCopyCmdline(pid) {
    BatteryProcActions.procCopyCmdline(procRuntime.cmdProcess, pid)
  }
  function procStateQuery(pid) {
    BatteryProcActions.procStateQuery(procRuntime.stateProcess, pid)
  }
  function procStateStopped(out) {
    return BatteryProcActions.procStateStopped(out)
  }
  function procMenuHeight(entries) {
    return BatteryProcActions.procMenuHeight(procMenu, entries, Theme.scale)
  }
  function procMenuOpen(item, x, y) {
    BatteryProcActions.procMenuOpen(root, item, x, y, procMenu, Theme.scale)
  }
  function focusProcFilter() {
    BatteryProcTests.focusProcFilter(root, procCard)
  }
  function releaseProcFilter() {
    BatteryProcTests.releaseProcFilter(root, procCard)
  }
  function testProcFilter(text) {
    return BatteryProcTests.testProcFilter(procCard, text)
  }
  function testMemPage(page) {
    return BatteryProcTests.testMemPage(root, page)
  }
  function testProcSlash() {
    return BatteryProcTests.testProcSlash(root, procCard, Qt.Key_Slash)
  }
  function testProcEscape() {
    return BatteryProcTests.testProcEscape(root, procCard)
  }
  function testProcFilterState() {
    return BatteryProcTests.testProcFilterState(procCard)
  }
  function testProcRows() {
    return BatteryProcTests.testProcRows(procModel)
  }
  function testProcMenu(row) {
    return BatteryProcTests.testProcMenu(root, procCard, procModel, row)
  }
  function testProcMenuState() {
    return BatteryProcTests.testProcMenuState(root, procMenu)
  }
  function testProcMenuInvoke(index) {
    return BatteryProcTests.testProcMenuInvoke(procMenu, index)
  }
  function testProcMenuClose() {
    return BatteryProcTests.testProcMenuClose(procMenu)
  }
  function testProcRowRect(row) {
    return BatteryProcTests.testProcRowRect(procCard, row)
  }
  function fmtRate(b) {
    return BatteryProcFormat.fmtRate(b)
  }
  function procCellText(item, key) {
    return BatteryProcFormat.procCellText(item, key, BatteryStats.fmtBytes)
  }
  function procCellColor(item, key) {
    return BatteryProcFormat.procCellColor(item, key, Theme)
  }
  onProcTargetChanged: root.syncProcModel()

  onContentClicked: pos => {
    const b = procCard.filterBox.mapToItem(null, 0, 0)
    if (pos.x < b.x || pos.y < b.y || pos.x > b.x + procCard.filterBox.width
      || pos.y > b.y + procCard.filterBox.height) {
      root.releaseProcFilter()
    }
  }

  onKeyPressed: event => {
    if (event.key === Qt.Key_Slash) {
      root.focusProcFilter()
      event.accepted = true
    }
  }

  PanelHeader {
    id: powerHeader

    title: "Power"

    IconButton {
      name: IdleEngine.noLock ? "lock-off" : "lock"
      iconColor: IdleEngine.noLock ? Theme.primary : Theme.text
      onClicked: IdleEngine.noLock = !IdleEngine.noLock
    }

    IconButton {
      name: IdleEngine.caffeine ? "coffee" : "coffee-off"
      iconColor: IdleEngine.caffeine ? Theme.primary : Theme.text
      onClicked: IdleEngine.caffeine = !IdleEngine.caffeine
    }
  }

  BatteryStatGrid {
    id: statGrid

    host: root
  }

  BatteryProcCard {
    id: procCard

    listModel: procModel
    procCols: root.procCols
    procSort: root.procSort
    procAsc: root.procAsc
    procFiltered: root.procFiltered
    procRaw: root.procRaw
    procTarget: root.procTarget
    procFill: root.procFill
    procMax: root.procMax
    maxCardHeight: root.maxCardHeight
    contentPad: root.contentPad
    contentOuterPad: root.contentOuterPad
    contentInset: root.contentInset
    powerHeaderHeight: powerHeader.height
    statGridHeight: statGrid.height
    contentWidth: root.contentInnerWidth

    onFilterChanged: text => root.procFilter = text
    onEscapeRequested: root.releaseProcFilter()
    onMenuRequested: (item, x, y) => root.procMenuOpen(item, x, y)
    onSortKeyChosen: key => root.setProcSort(key)
    onGroupToggleChosen: key => root.toggleProcGroup(key)
    onBodyTargetChanged: root.syncBodyHeight()
  }

  BatteryProcRuntime {
    id: procRuntime

    host: root
    menu: procMenu
    card: procCard
  }

  ContextMenu {
    id: procMenu

    parent: root
    z: 101
  }

  ListModel {
    id: procModel

    dynamicRoles: true
  }
}
