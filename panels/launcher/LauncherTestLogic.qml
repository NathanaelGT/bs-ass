import QtQuick
import Quickshell
import "../../services"

QtObject {
  id: root

  function testSetQuery(launcher, text) {
    const next = String(text)
    if (launcher.viewOwnsInput) {
      launcher.query = next
      return true
    }
    launcher.searchInput.text = next
    return true
  }

  function testSelect(launcher, index) {
    launcher.selectedIndex = index
    return true
  }

  function testState(launcher) {
    const rows = []
    const scored = {}
    for (let s = 0; s < launcher.results.length; s++) {
      scored[launcher.results[s].itemKey] = launcher.results[s]
    }
    for (let i = 0; i < launcher.entries.length; i++) {
      const entry = launcher.entries[i]
      let name = ""
      let detail = ""
      let icon = ""
      if (entry.kind === "calc") {
        name = launcher.calc && launcher.calc.value !== null
          ? launcher.formatDisplay(launcher.calc.value) : ""
        detail = launcher.calc ? launcher.calc.expression : ""
      } else if (entry.kind === "command") {
        name = launcher.commandText
      } else if (entry.kind === "providerRow") {
        const row = launcher.providerRowFor(entry.itemKey)
        name = row ? launcher.plainText(row.title) : ""
        detail = row ? launcher.plainText(row.subtitle) : ""
        icon = row ? row.glyph : ""
      } else if (entry.kind === "provider") {
        const provider = launcher.providerForKey(String(entry.itemKey).slice(9))
        name = provider ? provider.name : entry.itemKey
        detail = provider ? provider.desc : ""
        icon = provider ? provider.logo : ""
      } else if (entry.kind === "appimage") {
        const image = launcher.imageForKey(entry.itemKey)
        const metaName = image ? AppImages.nameFor(image.path) : ""
        const metaVersion = image ? AppImages.versionFor(image.path) : ""
        name = metaName.length > 0 ? metaName : (image ? image.name : entry.itemKey)
        detail = metaVersion.length > 0 ? metaVersion : (image ? image.detail : "")
        icon = image ? AppImages.iconFor(image.path) : ""
      } else {
        const app = launcher.appForKey(entry.itemKey)
        name = app && app.name ? app.name : entry.itemKey
        detail = launcher.versionForItem(entry.itemKey)
        icon = launcher.testAppIcon(app, entry.itemKey)
      }
      const match = scored[entry.itemKey]
      rows.push({
        kind: entry.kind,
        name: name,
        detail: detail,
        icon: icon,
        error: entry.kind === "calc" && launcher.calc ? launcher.calc.error : null,
        score: match ? Math.round(match.score * 100) / 100 : 0,
        field: match ? match.field : "",
        favorite: launcher.isFavoritableKey(entry.itemKey)
          ? Favorites.has(entry.itemKey) : false,
        selected: i === launcher.selected
      })
    }
    const viewItem = launcher.customViewLoader.item
    return {
      query: launcher.query,
      text: launcher.searchInput.text,
      inputFocus: launcher.searchInput.activeFocus,
      pillActive: launcher.pillActive,
      pillKey: launcher.activeProviderKey,
      pillName: launcher.currentProvider ? launcher.currentProvider.name : "",
      term: launcher.pillActive ? launcher.searchInput.text : "",
      selected: launcher.selected,
      atMode: launcher.atMode,
      atToken: launcher.atToken,
      providerMode: launcher.providerMode,
      providerKey: launcher.activeProviderKey,
      providerTerm: launcher.providerTerm,
      providerCard: launcher.providerCard,
      providerLoading: launcher.providerSession.loading,
      providerError: launcher.providerSession.error,
      providerValues: launcher.providerValues,
      focusTarget: launcher.focusTarget,
      chipFocus: launcher.activeChip ? launcher.activeChip.editorFocused : false,
      chipItemFocus: launcher.activeChip ? launcher.activeChip.editorHasFocus : false,
      termItemFocus: launcher.searchInput.focus,
      paramError: launcher.paramError,
      dropdownOpen: launcher.dropdownOpen,
      paramCandidateIndex: launcher.paramCandidateIndex,
      paramCandidates: launcher.paramCandidateLabels(),
      params: launcher.testParams(),
      customView: launcher.customViewActive,
      viewOwnsInput: launcher.viewOwnsInput,
      cardWidth: launcher.cardWidth,
      viewState: viewItem && viewItem.testViewState ? viewItem.testViewState() : null,
      clipboard: Quickshell.clipboardText,
      rows: rows,
      layout: launcher.testLayout()
    }
  }

  function testParams(launcher) {
    const params = launcher.providerParams()
    const out = []
    for (let i = 0; i < params.length; i++) {
      const state = launcher.paramState(params[i].key)
      out.push({
        key: params[i].key,
        label: params[i].label || params[i].key,
        type: params[i].type || "string",
        required: params[i].required === true,
        value: state ? String(state.value) : "",
        text: state ? state.text : "",
        error: launcher.errorTextOf(params[i].key),
        set: state ? state.set === true : false,
        active: launcher.focusTarget === params[i].key
      })
    }
    return out
  }

  function testParamCandidates(launcher) {
    return launcher.paramCandidateLabels()
  }

  function testSetParam(launcher, key, text) {
    return launcher.onParamEdited(key, String(text))
  }

  function testFocusParam(launcher, key) {
    return launcher.focusParam(String(key))
  }

  function testTypeParam(launcher, text) {
    if (!launcher.activeChip) {
      return false
    }
    launcher.activeChip.typeText(String(text))
    return true
  }

  function testFocusTerm(launcher) {
    launcher.focusTerm()
    return true
  }

  function testMoveParamFocus(launcher, direction) {
    return launcher.onParamMoveFocus(Number(direction))
  }

  function testPickParam(launcher, index) {
    const target = Number(index)
    if (target < 0 || target >= launcher.paramCandidates.length) {
      return launcher.candidateAccept()
    }
    const item = launcher.paramCandidates[target]
    if (!item) {
      return false
    }
    launcher.onParamPicked(launcher.focusTarget, Providers.valueOf(item))
    return true
  }

  function testCandidateStep(launcher, direction) {
    return launcher.candidateStep(Number(direction))
  }

  function testParamKey(launcher, name, modifier) {
    const keys = {
      "tab": Qt.Key_Tab,
      "backtab": Qt.Key_Backtab,
      "up": Qt.Key_Up,
      "down": Qt.Key_Down,
      "return": Qt.Key_Return,
      "enter": Qt.Key_Enter,
      "escape": Qt.Key_Escape,
      "space": Qt.Key_Space,
      "f1": Qt.Key_F1,
      "f2": Qt.Key_F2,
      "f3": Qt.Key_F3,
      "f4": Qt.Key_F4,
      "f5": Qt.Key_F5,
      "f6": Qt.Key_F6,
      "f7": Qt.Key_F7,
      "f8": Qt.Key_F8
    }
    const key = keys[String(name)]
    if (key === undefined || !launcher.activeChip) {
      return false
    }
    let modifiers = 0
    const mode = Number(modifier)
    if (mode === 1 || mode === 3) {
      modifiers |= Qt.ShiftModifier
    }
    if (mode === 2 || mode === 3) {
      modifiers |= Qt.ControlModifier
    }
    return launcher.activeChip.handleKey(key, modifiers)
  }

  function testFavorite(launcher) {
    return launcher.favoriteSelected()
  }

  function testBackspace(launcher) {
    return launcher.handleAtBackspace()
  }

  function testVisibleTarget(launcher, offset) {
    return launcher.visibleIndexFor(offset)
  }

  function testLayout(launcher) {
    const listOrigin = launcher.list.mapToItem(null, 0, 0)
    const iconOrigin = launcher.searchIconSlot.mapToItem(null, 0, 0)
    const textOrigin = launcher.searchInput.mapToItem(null, 0, 0)
    const morph = launcher.morphCard
    return {
      rowHeight: launcher.rowHeight,
      headerHeight: launcher.headerHeight,
      cardHeight: launcher.cardHeight,
      viewportHeight: launcher.viewportHeight,
      scrollY: launcher.list.contentY,
      listY: launcher.list.y,
      searchIconX: iconOrigin
        ? iconOrigin.x + launcher.searchIconSlot.width / 2 : -1,
      rowIconX: listOrigin
        ? listOrigin.x + launcher.iconInset + launcher.iconSlotSize / 2 : -1,
      searchTextX: textOrigin ? textOrigin.x : -1,
      rowTextX: listOrigin
        ? listOrigin.x + launcher.iconInset + launcher.iconSlotSize + launcher.textGap : -1,
      morphMode: morph.mode,
      morphVisible: morph.visible,
      morphHeight: morph.height,
      morphOpacity: morph.opacity,
      emptyOpacity: morph.emptyItem.opacity,
      commandOpacity: morph.commandItem.opacity,
      providerOpacity: morph.providerItem.opacity,
      listVisible: launcher.list.visible,
      xfadeActive: launcher.xfadeActive,
      xfadeDir: launcher.xfadeDir,
      shownCount: launcher.shownEntries.length,
      firstVisible: launcher.firstVisibleIndex()
    }
  }

  function testEval(launcher, expression) {
    const result = launcher.evaluate(expression)
    if (!result) {
      return {
        ok: false,
        value: "",
        expression: "",
        error: null
      }
    }
    return {
      ok: result.value !== null,
      value: result.value !== null ? launcher.formatDisplay(result.value) : "",
      expression: result.expression,
      error: result.error
    }
  }

  function testKittyArgv(launcher, command) {
    return launcher.kittyArgv(command)
  }

  function testProviderUrl(launcher, key) {
    return launcher.providerUrl(String(key))
  }

  function testValidate(spec, raw) {
    const param = {
      key: "t",
      label: "t",
      type: spec.type || "string",
      required: spec.required === true,
      list: spec.list || [],
      min: spec.min,
      max: spec.max,
      size: spec.size || 0
    }
    const result = Providers.validate(param, String(raw))
    return {
      ok: result.ok,
      value: String(result.value),
      error: result.error
    }
  }

  function testDebug(launcher) {
    return launcher.list.testDebug()
  }

  function testActivate(launcher) {
    return launcher.acceptCurrent()
  }
}
