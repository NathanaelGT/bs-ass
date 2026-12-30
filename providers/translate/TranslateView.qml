import QtQuick
import Quickshell
import "../../theme"
import "../../services"

Item {
  id: root

  property var launcher: null
  property bool attached: false
  property bool syncingInput: false
  property bool copiedFeedback: false

  readonly property int selectorHeight: Math.round(34 * Theme.scale)
  readonly property int paneHeight: Math.round(180 * Theme.scale)
  readonly property int panePad: Math.round(12 * Theme.scale)
  readonly property int toolbarHeight: Math.round(28 * Theme.scale)
  readonly property int edgePad: Math.round(2 * Theme.scale)

  readonly property var provider: root.launcher ? root.launcher.currentProvider : null
  readonly property var session: root.launcher ? root.launcher.providerSession : ({
      searchedTerm: "",
      searchedValues: "",
      loading: false,
      error: "",
      results: [],
      meta: ({})
    })
  readonly property string fromValue: root.launcher ? root.launcher.paramValueOf("from") : "auto"
  readonly property string toValue: root.launcher ? root.launcher.paramValueOf("to") : "en"
  readonly property var fromState: root.launcher ? root.launcher.paramStateWithError("from") : null
  readonly property var toState: root.launcher ? root.launcher.paramStateWithError("to") : null
  readonly property string detectedLang: root.session && root.session.meta
    && root.session.meta.detectedLang
    ? String(root.session.meta.detectedLang)
    : ""
  readonly property string detectedLabel: root.detectedLang.length > 0
    && root.provider && root.provider.languageName
    ? root.provider.languageName(root.detectedLang)
    : ""
  readonly property string trimmedInput: panes.text.trim()
  readonly property bool hasOutput: root.trimmedInput.length > 0
    && root.session.results && root.session.results.length > 0
    && root.session.error.length === 0
  readonly property string outputText: root.hasOutput ? String(root.session.results[0]) : ""
  readonly property bool showError: root.trimmedInput.length > 0
    && !root.session.loading
    && root.session.error.length > 0
  readonly property bool canSwap: root.fromValue !== "auto"
    || (root.detectedLang.length > 0 && root.detectedLang !== root.toValue)
  readonly property int swapSize: Math.round(30 * Theme.scale)

  implicitHeight: layoutCol.implicitHeight + root.edgePad * 2

  function squirclePath(size) {
    const half = size / 2
    const power = 2 / 4
    const steps = 64
    let d = ""
    for (let i = 0; i < steps; i++) {
      const angle = i / steps * Math.PI * 2
      const c = Math.cos(angle)
      const s = Math.sin(angle)
      const x = half + half * Math.sign(c) * Math.pow(Math.abs(c), power)
      const y = half + half * Math.sign(s) * Math.pow(Math.abs(s), power)
      d += (i === 0 ? "M " : " L ") + x.toFixed(2) + " " + y.toFixed(2)
    }
    return d + " Z"
  }

  function goBack() {
    if (root.launcher) {
      root.launcher.clearPill()
    }
  }

  function handleShortcut(key, modifiers) {
    if (key === Qt.Key_S && (modifiers & Qt.ControlModifier)
      && !(modifiers & (Qt.ShiftModifier | Qt.AltModifier | Qt.MetaModifier))) {
      root.swapLanguages()
      return true
    }
    return false
  }

  function handleCopyShortcut(key, modifiers, hasSelection) {
    if (key === Qt.Key_C && (modifiers & Qt.ControlModifier)
      && !(modifiers & (Qt.ShiftModifier | Qt.AltModifier | Qt.MetaModifier))
      && !hasSelection && root.hasOutput) {
      root.copyOutput()
      return true
    }
    return false
  }

  function languageLabel(code) {
    if (!code || code.length === 0) {
      return "Select language"
    }
    if (root.provider && root.provider.languageName) {
      return root.provider.languageName(code)
    }
    return code
  }

  function sourceDisplayLabel() {
    if (root.fromValue === "auto" && root.trimmedInput.length > 0
      && root.detectedLabel.length > 0) {
      return "Detect · " + root.detectedLabel
    }
    return root.languageLabel(root.fromValue)
  }

  function setInputText(text) {
    const next = String(text === undefined || text === null ? "" : text)
    if (panes.text === next) {
      return
    }
    root.syncingInput = true
    panes.setText(next)
    root.syncingInput = false
  }

  function focusInput() {
    panes.focusInput()
  }

  function triggerTranslate() {
    translateDebounce.stop()
    if (!root.launcher || root.trimmedInput.length === 0) {
      return
    }
    root.launcher.search()
  }

  function maybeRetranslate() {
    if (!root.attached || !root.launcher || root.trimmedInput.length === 0) {
      return
    }
    Qt.callLater(function () {
      if (root.launcher && root.trimmedInput.length > 0 && root.launcher.paramsReady()
        && root.launcher.providerDirty) {
        root.launcher.search()
      }
    })
  }

  function swapLanguages() {
    if (!root.launcher || !root.canSwap) {
      return
    }
    const nextTo = root.fromValue === "auto" ? root.detectedLang : root.fromValue
    if (!nextTo || nextTo.length === 0 || nextTo === root.toValue) {
      return
    }
    const nextFrom = root.toValue
    const prevOutput = root.outputText
    const hadOutput = root.hasOutput && prevOutput.length > 0
    translateDebounce.stop()
    root.launcher.setParams({
      from: nextFrom,
      to: nextTo
    })
    if (hadOutput) {
      root.setInputText(prevOutput)
      root.launcher.setProviderTerm(prevOutput)
    }
    if (root.launcher.dropdownOpen) {
      root.launcher.focusTerm()
    } else {
      Qt.callLater(root.focusInput)
    }
    if (root.trimmedInput.length > 0) {
      Qt.callLater(root.triggerTranslate)
    }
  }

  function copyOutput() {
    if (!root.hasOutput || root.outputText.length === 0) {
      return
    }
    Quickshell.clipboardText = root.outputText
    root.copiedFeedback = true
    copyFeedbackTimer.restart()
  }

  function clearInput() {
    translateDebounce.stop()
    root.setInputText("")
    if (root.launcher) {
      root.launcher.setProviderTerm("")
    }
    root.focusInput()
  }

  function attachLauncher() {
    if (!root.launcher || root.attached) {
      return
    }
    root.attached = true
    root.launcher.registerChip("from", selectorRow.fromChip())
    root.launcher.registerChip("to", selectorRow.toChip())
    Qt.callLater(function () {
      if (!root.launcher) {
        return
      }
      root.setInputText(root.launcher.providerTerm)
      root.focusInput()
      if (root.trimmedInput.length > 0) {
        root.triggerTranslate()
      }
    })
  }

  function ensureCursorVisible(flick, rect) {
    const pad = Math.round(6 * Theme.scale)
    const maxY = Math.max(0, flick.contentHeight - flick.height)
    let nextY = flick.contentY
    if (rect.y - pad < nextY) {
      nextY = rect.y - pad
    } else if (rect.y + rect.height + pad > nextY + flick.height) {
      nextY = rect.y + rect.height + pad - flick.height
    }
    flick.contentY = Math.max(0, Math.min(maxY, nextY))
  }

  function testViewState() {
    return {
      from: root.fromValue,
      to: root.toValue,
      fromLabel: root.sourceDisplayLabel(),
      toLabel: root.languageLabel(root.toValue),
      detectedLang: root.detectedLang,
      canSwap: root.canSwap,
      inputText: panes.text,
      outputText: root.outputText,
      loading: root.session.loading === true,
      error: root.session.error || "",
      inputFocused: panes.inputActiveFocus,
      dropdownOpen: root.launcher ? root.launcher.dropdownOpen : false,
      copied: root.copiedFeedback
    }
  }

  onLauncherChanged: {
    if (root.launcher) {
      root.attachLauncher()
    }
  }

  onFromValueChanged: root.maybeRetranslate()
  onToValueChanged: root.maybeRetranslate()

  Component.onDestruction: {
    if (root.launcher) {
      root.launcher.unregisterChip("from")
      root.launcher.unregisterChip("to")
    }
  }

  Connections {
    target: root.launcher

    function onQueryChanged() {
      if (!root.launcher || root.launcher.syncingTerm || !root.launcher.providerMode) {
        return
      }
      const next = root.launcher.providerTerm
      if (panes.text.trim() !== next) {
        root.setInputText(next)
        if (next.length > 0) {
          translateDebounce.restart()
        } else {
          translateDebounce.stop()
        }
      }
    }
  }

  Timer {
    id: translateDebounce

    interval: 450
    repeat: false
    onTriggered: root.triggerTranslate()
  }

  Timer {
    id: copyFeedbackTimer

    interval: 1500
    repeat: false
    onTriggered: root.copiedFeedback = false
  }

  Column {
    id: layoutCol

    x: root.edgePad
    y: root.edgePad
    width: parent.width - root.edgePad * 2
    spacing: Theme.gap

    TranslateSelectorRow {
      id: selectorRow

      width: parent.width
      height: root.selectorHeight
      launcher: root.launcher
      swapSize: root.swapSize
      edgePad: root.edgePad
      selectorHeight: root.selectorHeight
      panePad: root.panePad
      canSwap: root.canSwap
      fromState: root.fromState
      toState: root.toState
      fromLabel: root.sourceDisplayLabel()
      toLabel: root.languageLabel(root.toValue)
      shortcutHandler: function (key, modifiers) {
        return root.handleShortcut(key, modifiers)
      }
      copyShortcutHandler: function (key, modifiers, hasSelection) {
        return root.handleCopyShortcut(key, modifiers, hasSelection)
      }
      pathBuilder: function (size) {
        return root.squirclePath(size)
      }
      onSwapRequested: root.swapLanguages()
    }

    TranslatePanes {
      id: panes

      launcher: root.launcher
      paneHeight: root.paneHeight
      panePad: root.panePad
      toolbarHeight: root.toolbarHeight
      trimmedInput: root.trimmedInput
      hasOutput: root.hasOutput
      outputText: root.outputText
      loading: root.session.loading
      errorText: root.session.error || ""
      showError: root.showError
      copiedFeedback: root.copiedFeedback
      syncingInput: root.syncingInput
      shortcutHandler: function (key, modifiers) {
        return root.handleShortcut(key, modifiers)
      }
      copyShortcutHandler: function (key, modifiers, hasSelection) {
        return root.handleCopyShortcut(key, modifiers, hasSelection)
      }
      cursorHandler: function (flick, rect) {
        return root.ensureCursorVisible(flick, rect)
      }
      onDebounceRestart: translateDebounce.restart()
      onDebounceStop: translateDebounce.stop()
      onCopyAndCloseRequested: {
        root.copyOutput()
        Panels.close()
      }
      onTranslateRequested: root.triggerTranslate()
      onGoBackRequested: root.goBack()
      onClearRequested: root.clearInput()
      onCopyRequested: root.copyOutput()
    }
  }
}
