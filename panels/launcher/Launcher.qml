import QtQuick
import "../../theme"
import "LauncherCalc.js" as Calc
import "LauncherMatch.js" as Match
import "../base"

PanelBase {
  id: root

  panelName: "launcher"
  align: "center"
  topMargin: Math.round((modelData ? modelData.height : 0) * 0.16)
  property real cardWidthTarget: root.customViewWidth > 0 ? root.customViewWidth : Theme.panelWidth
  property real smoothCardWidth: root.cardWidthTarget
  cardWidth: {
    const parity = root.width % 2
    return Math.max(1, Math.round((root.smoothCardWidth - parity) / 2) * 2 + parity)
  }
  maxCardHeight: Math.min(Math.round((modelData ? modelData.height : 0) * 0.7),
    root.contentPad * 2 + root.headerHeight + Theme.gap + root.listCap)
  exclusiveFocus: true
  autoFocusKeyCatcher: false
  animateCardHeight: true
  scrollDriver: root.customViewActive ? null : root.listScroll

  property string query: ""
  property int selectedIndex: 0
  property var pointerOrigin: null
  property var shownEntries: []
  property int prevCount: 0
  property bool xfadeActive: false
  property string xfadeDir: ""
  property bool xfadeHold: false
  property int iconRefreshTick: 0

  readonly property int rowHeight: Math.round(48 * Theme.scale)
  readonly property int subtitleSize: Math.round(9 * Theme.scale)
  readonly property int maxVisibleRows: 8
  readonly property int iconInset: Math.round(12 * Theme.scale)
  readonly property int iconSlotSize: Math.round(24 * Theme.scale)
  readonly property int textGap: Math.round(12 * Theme.scale)
  readonly property int starSize: Math.round(24 * Theme.scale)
  readonly property int headerHeight: root.viewOwnsInput
    ? searchHeader.rowHeight + Math.round(20 * Theme.scale)
    : searchHeader.rowHeight + Theme.gap + 1
  readonly property int listCap: root.maxVisibleRows * root.rowHeight
    + (root.maxVisibleRows - 1) * Theme.gap
  readonly property int rowTextRight: root.iconInset + root.starSize

  readonly property var fieldWeights: ({
      name: 40, keywords: 25, genericName: 20, comment: 15
    })

  readonly property var installedApps: dataLogic.computeInstalledApps()
  readonly property bool atMode: root.atModeQuery()
  readonly property string atToken: root.atMode
    ? root.query.trim().slice(1).split(/\s+/)[0].toLowerCase() : ""
  readonly property var atMatches: dataLogic.computeAtMatches(root)
  readonly property int atRowCount: root.atMode && !root.providerMode ? root.atMatches.length : 0
  readonly property string activeProviderKey: dataLogic.computeActiveProviderKey(root)
  property var currentProvider: null
  readonly property bool providerMode: root.currentProvider !== null
  readonly property bool pillActive: root.providerMode
  readonly property string customViewUrl: root.currentProvider && root.currentProvider.view
    ? String(root.currentProvider.view) : ""
  readonly property bool customViewActive: root.providerMode && root.customViewUrl.length > 0
  readonly property bool viewOwnsInput: root.customViewActive
    && root.currentProvider.viewOwnsInput === true
  readonly property int customViewWidth: root.customViewActive && root.currentProvider.viewWidth
    ? Number(root.currentProvider.viewWidth) : 0
  property bool syncingInput: false
  property bool syncingTerm: false
  property var paramValues: ({})
  property var paramCandidates: []
  property int paramCandidateIndex: -1
  property var activeChip: null
  property var chipRegistry: ({})
  property bool dropdownOpen: false
  property bool focusLock: false
  property string focusTarget: "term"
  property var paramEditBase: ({})
  property string paramDirty: ""

  property var providerSessions: ({})
  property var providerProcs: ({})
  property var providerStaleRuns: ({})
  property string providerWatchdogKey: ""

  readonly property bool providerLocal: root.currentProvider !== null
    && root.currentProvider.local === true
  readonly property var providerSession: root.providerLocal
    ? root.localSession() : root.sessionFor(root.activeProviderKey)
  readonly property string providerTerm: root.providerMode
    ? root.query.trim().slice(1 + root.activeProviderKey.length).trim() : ""
  readonly property var providerValues: root.providerValuesFor(root.currentProvider)
  readonly property string providerValuesKey: root.valuesKeyOf(root.providerValues)
  readonly property bool providerDirty: root.providerTerm !== root.providerSession.searchedTerm
    || root.providerValuesKey !== root.providerSession.searchedValues
  readonly property string providerCard: providerLogic.computeProviderCard(root)
  readonly property var providerRows: providerLogic.computeProviderRows(root)

  readonly property string paramError: paramLogic.computeParamError(root)
  readonly property var paramClashes: paramLogic.computeParamClashes(root)
  readonly property var queryTokens: dataLogic.computeQueryTokens(root)
  readonly property var availableImages: dataLogic.computeAvailableImages(root)
  readonly property var results: dataLogic.computeResults(root)

  readonly property var calc: root.evaluate(root.query)
  readonly property bool commandMode: root.query.trim().indexOf("$") === 0
  readonly property string commandText: root.commandMode ? root.query.trim().slice(1).trim() : ""
  readonly property int rowCount: root.atMode
    ? (root.providerMode ? root.providerRows.length : root.atRowCount)
    : (root.commandMode
      ? (root.commandText.length > 0 ? 1 : 0)
      : root.results.length + (root.calc ? 1 : 0))
  readonly property int selected: root.rowCount === 0
    ? -1 : Math.max(0, Math.min(root.selectedIndex, root.rowCount - 1))
  readonly property var entries: dataLogic.computeEntries(root)

  readonly property var searchInput: searchHeader.input
  readonly property var searchIconSlot: searchHeader.iconSlot
  readonly property var list: swapArea.listView
  readonly property var listScroll: swapArea.listScrollView
  readonly property var morphCard: swapArea.morphView
  readonly property var customViewLoader: swapArea.viewLoader
  readonly property var paramDropdown: paramDropdownItem
  readonly property var xfadeTimerItem: xfadeTimer
  readonly property var xfadeAnimItem: xfadeAnim
  readonly property var providerWatchdogItem: providerWatchdog

  LauncherDataLogic { id: dataLogic }
  LauncherInputLogic { id: inputLogic }
  LauncherParamLogic { id: paramLogic }
  LauncherParamFocusLogic { id: paramFocusLogic }
  LauncherProviderLogic { id: providerLogic }
  LauncherProviderRunLogic { id: providerRunLogic }
  LauncherTestLogic { id: testLogic }
  LauncherXfadeLogic { id: xfadeLogic }

  function formatNumber(v) { return Calc.formatNumber(v) }
  function formatDisplay(v) { return Calc.formatDisplay(v) }
  function errorHex() { return dataLogic.errorHex(root) }
  function calcExpression() { return dataLogic.calcExpression(root) }
  function balanceParens(text) { return Calc.balanceParens(text) }
  function insertProducts(text) { return Calc.insertProducts(text) }
  function evaluate(input) { return Calc.evaluate(input) }
  function keywordsOf(app) { return Match.keywordsOf(app) }
  function appFields(app) { return Match.appFields(app) }
  function imageFields(image) { return Match.imageFields(image) }
  function appForKey(itemKey) { return dataLogic.appForKey(root, itemKey) }
  function appImagePathFor(app) { return dataLogic.appImagePathFor(app) }
  function versionForItem(itemKey) { return dataLogic.versionForItem(root, itemKey) }
  function imageForKey(itemKey) { return dataLogic.imageForKey(root, itemKey) }
  function testAppIcon(app, itemKey) { return dataLogic.testAppIcon(root, app, itemKey) }
  function editDistance(a, b, limit) { return Match.editDistance(a, b, limit) }
  function isSubsequence(token, word) { return Match.isSubsequence(token, word) }
  function fieldMatchScore(token, field) { return Match.fieldMatchScore(token, field) }
  function scoreFields(tokens, fields) {
    return Match.scoreFields(tokens, fields, root.fieldWeights)
  }
  function rowTop(index) { return dataLogic.rowTop(root, index) }
  function isFavoritableKey(itemKey) { return dataLogic.isFavoritableKey(itemKey) }
  function indexOfKey(key) { return dataLogic.indexOfKey(root, key) }
  function toggleFavoriteItem(itemKey) { return dataLogic.toggleFavoriteItem(root, itemKey) }
  function favoriteSelected() { return dataLogic.favoriteSelected(root) }
  function moveSelection(delta) { return inputLogic.moveSelection(root, delta) }
  function selectOnPointerMove(position) {
    return inputLogic.selectOnPointerMove(root, position)
  }
  function firstVisibleIndex() { return inputLogic.firstVisibleIndex(root) }
  function visibleIndexFor(offset) { return inputLogic.visibleIndexFor(root, offset) }
  function activateVisible(offset) { return inputLogic.activateVisible(root, offset) }
  function ensureRowVisible(index) { return inputLogic.ensureRowVisible(root, index) }
  function scrollToTop() { return inputLogic.scrollToTop(root) }
  function searchPlaceholder() { return dataLogic.searchPlaceholder(root) }
  function atModeQuery() { return dataLogic.atModeQuery(root) }
  function providerForKey(key) { return dataLogic.providerForKey(key) }
  function sessionFor(key) { return providerLogic.sessionFor(root, key) }
  function localSession() { return providerLogic.localSession(root) }
  function updateSession(key, patch) { return providerLogic.updateSession(root, key, patch) }
  function providerValuesFor(provider) {
    return providerLogic.providerValuesFor(root, provider)
  }
  function valuesKeyOf(values) { return providerLogic.valuesKeyOf(values) }
  function providerCtx() { return providerLogic.providerCtx(root) }
  function providerRowFor(itemKey) { return providerLogic.providerRowFor(root, itemKey) }
  function providerKeyOfQuery(query) {
    return providerLogic.providerKeyOfQuery(query)
  }
  function pillRemainderOf(query) { return providerLogic.pillRemainderOf(query) }
  function providerParams() { return paramLogic.providerParams(root) }
  function findParam(key) { return paramLogic.findParam(root, key) }
  function labelOfParam(key) { return paramLogic.labelOfParam(root, key) }
  function paramState(key) { return paramLogic.paramState(root, key) }
  function paramValueOf(key) { return paramLogic.paramValueOf(root, key) }
  function errorTextOf(key) { return paramLogic.errorTextOf(root, key) }
  function paramStateWithError(key) { return paramLogic.paramStateWithError(root, key) }
  function conflictingValues(param) { return paramLogic.conflictingValues(root, param) }
  function initParams(provider) { return paramFocusLogic.initParams(root, provider) }
  function writeParam(key, value, text, error, set) {
    return paramFocusLogic.writeParam(root, key, value, text, error, set)
  }
  function missingParams() { return paramLogic.missingParams(root) }
  function invalidParams() { return paramLogic.invalidParams(root) }
  function focusInvalidParam() { return paramLogic.focusInvalidParam(root) }
  function clashingParams() { return paramLogic.clashingParams(root) }
  function paramsReady() { return paramLogic.paramsReady(root) }
  function missingLabel() { return paramLogic.missingLabel(root) }
  function missingHint() { return paramLogic.missingHint(root) }
  function providerCardTitle() { return paramLogic.providerCardTitle(root) }
  function providerCardHint() { return paramLogic.providerCardHint(root) }
  function setProviderTerm(text) { return paramLogic.setProviderTerm(root, text) }
  function setParams(map) { return paramLogic.setParams(root, map) }
  function search() { return paramFocusLogic.search(root) }
  function focusTerm() { return paramFocusLogic.focusTerm(root) }
  function paramKeyAt(index) { return paramLogic.paramKeyAt(root, index) }
  function jumpToParam(index) { return paramLogic.jumpToParam(root, index) }
  function registerChip(key, chip) { return paramFocusLogic.registerChip(root, key, chip) }
  function unregisterChip(key) { return paramFocusLogic.unregisterChip(root, key) }
  function focusParam(key) { return paramFocusLogic.focusParam(root, key) }
  function onParamMoveFocus(direction) {
    return paramFocusLogic.onParamMoveFocus(root, direction)
  }
  function setParamBase(key, text) {
    return paramFocusLogic.setParamBase(root, key, text)
  }
  function commitParam() { return paramFocusLogic.commitParam(root) }
  function onParamEdited(key, text, final) {
    return paramFocusLogic.onParamEdited(root, key, text, final)
  }
  function onParamPicked(key, value) {
    return paramFocusLogic.onParamPicked(root, key, value)
  }
  function onParamAccept() { return paramFocusLogic.onParamAccept(root) }
  function refreshCandidates() { return paramFocusLogic.refreshCandidates(root) }
  function candidateStep(direction) {
    return paramFocusLogic.candidateStep(root, direction)
  }
  function candidateAccept() { return paramFocusLogic.candidateAccept(root) }
  function positionDropdown() { return paramFocusLogic.positionDropdown(root) }
  function syncInputToQuery() { return inputLogic.syncInputToQuery(root) }
  function exactProviderKey(text) { return inputLogic.exactProviderKey(text) }
  function handleSearchText(text) { return inputLogic.handleSearchText(root, text) }
  function atTokenText() { return inputLogic.atTokenText(root) }
  function providerListIndex(key) { return inputLogic.providerListIndex(key) }
  function selectProviderInList(key) {
    return inputLogic.selectProviderInList(root, key)
  }
  function handleAtBackspace() { return inputLogic.handleAtBackspace(root) }
  function clearPill() { return inputLogic.clearPill(root) }
  function completeAtProvider(itemKey) {
    return inputLogic.completeAtProvider(root, itemKey)
  }
  function runProviderSearch() { return providerRunLogic.runProviderSearch(root) }
  function handleProviderOutput(key, text) {
    return providerRunLogic.handleProviderOutput(root, key, text)
  }
  function handleProviderExit(key, code) {
    return providerRunLogic.handleProviderExit(root, key, code)
  }
  function testProviderMock(key, payload) {
    return providerRunLogic.testProviderMock(root, key, payload)
  }
  function providerUrl(key) { return providerRunLogic.providerUrl(root, key) }
  function providerProc(key) { return providerRunLogic.providerProc(root, key) }
  function registerProviderProc(key, proc) {
    return providerRunLogic.registerProviderProc(root, key, proc)
  }
  function procStale(key) { return providerRunLogic.procStale(root, key) }
  function markProcStale(key, stale) {
    return providerRunLogic.markProcStale(root, key, stale)
  }
  function armProviderWatchdog(key) {
    return providerRunLogic.armProviderWatchdog(root, key)
  }
  function disarmProviderWatchdog(key) {
    return providerRunLogic.disarmProviderWatchdog(root, key)
  }
  function providerWatchdogFired() { return providerRunLogic.providerWatchdogFired(root) }
  function kittyArgv(command) { return dataLogic.kittyArgv(command) }
  function acceptCurrent() { return inputLogic.acceptCurrent(root) }
  function activateIndex(index) { return inputLogic.activateIndex(root, index) }
  function testSetQuery(text) { return testLogic.testSetQuery(root, text) }
  function testSelect(index) { return testLogic.testSelect(root, index) }
  function testState() { return testLogic.testState(root) }
  function testParams() { return testLogic.testParams(root) }
  function testParamCandidates() { return testLogic.testParamCandidates(root) }
  function paramCandidateLabels() { return paramLogic.paramCandidateLabels(root) }
  function testSetParam(key, text) { return testLogic.testSetParam(root, key, text) }
  function testFocusParam(key) { return testLogic.testFocusParam(root, key) }
  function testTypeParam(text) { return testLogic.testTypeParam(root, text) }
  function testFocusTerm() { return testLogic.testFocusTerm(root) }
  function testMoveParamFocus(direction) {
    return testLogic.testMoveParamFocus(root, direction)
  }
  function testPickParam(index) { return testLogic.testPickParam(root, index) }
  function testCandidateStep(direction) {
    return testLogic.testCandidateStep(root, direction)
  }
  function testParamKey(name, modifier) {
    return testLogic.testParamKey(root, name, modifier)
  }
  function testFavorite() { return testLogic.testFavorite(root) }
  function testBackspace() { return testLogic.testBackspace(root) }
  function testVisibleTarget(offset) { return testLogic.testVisibleTarget(root, offset) }
  function testLayout() { return testLogic.testLayout(root) }
  function testEval(expression) { return testLogic.testEval(root, expression) }
  function testKittyArgv(command) { return testLogic.testKittyArgv(root, command) }
  function plainText(markup) { return dataLogic.plainText(markup) }
  function testProviderUrl(key) { return testLogic.testProviderUrl(root, key) }
  function testValidate(spec, raw) { return testLogic.testValidate(spec, raw) }
  function testDebug() { return testLogic.testDebug(root) }
  function testActivate() { return testLogic.testActivate(root) }
  function snapMorphHeight() { return root.morphCard.snapHeight() }
  function startXfade(dir) { return xfadeLogic.startXfade(root, dir) }
  function finishXfade() { return xfadeLogic.finishXfade(root) }
  function abortXfade() { return xfadeLogic.abortXfade(root) }
  function handleEntriesChanged() { return xfadeLogic.handleEntriesChanged(root) }

  Behavior on smoothCardWidth {
    enabled: root.geometrySettled
    NumberAnimation {
      duration: 110
      easing.type: Easing.OutCubic
    }
  }

  Timer {
    id: xfadeTimer

    interval: 160
    onTriggered: root.finishXfade()
  }

  Timer {
    id: providerWatchdog

    interval: 15000
    repeat: false
    onTriggered: root.providerWatchdogFired()
  }

  NumberAnimation {
    id: xfadeAnim

    target: root.morphCard
    property: "opacity"
    duration: 160
    easing.type: Easing.OutCubic
  }

  LauncherProviderRunner { launcher: root }

  onEntriesChanged: root.handleEntriesChanged()

  Component.onCompleted: {
    root.shownEntries = root.entries.slice()
    root.prevCount = root.entries.length
  }

  onQueryChanged: inputLogic.onQueryChanged(root)

  onActiveProviderKeyChanged: providerLogic.onActiveProviderKeyChanged(root)

  onViewOwnsInputChanged: inputLogic.onViewOwnsInputChanged(root)

  onCardWidthChanged: if (root.dropdownOpen) {
    Qt.callLater(function () {
      root.positionDropdown()
    })
  }

  onSelectedChanged: if (selected >= 0) {
    ensureRowVisible(selected)
  }

  onOpened: inputLogic.onOpened(root)

  headerData: LauncherHeader {
    id: searchHeader

    launcher: root
  }

  overlayData: LauncherOverlay {
    id: paramDropdownItem

    launcher: root
  }

  LauncherSwapArea {
    id: swapArea

    launcher: root
  }
}
