import QtQuick
import "../../theme"
import "../../services"

QtObject {
  id: root

  function initParams(launcher, provider) {
    const target = provider === undefined ? launcher.currentProvider : provider
    const values = {}
    const params = Providers.paramsOf(target)
    for (let i = 0; i < params.length; i++) {
      const def = Providers.defaultOf(params[i])
      values[params[i].key] = {
        value: def === undefined ? "" : def,
        text: "",
        error: "",
        set: false
      }
    }
    launcher.paramValues = values
    launcher.paramEditBase = {}
    launcher.paramDirty = ""
    launcher.paramCandidates = []
    launcher.paramCandidateIndex = -1
    launcher.dropdownOpen = false
  }

  function writeParam(launcher, key, value, text, error, set) {
    const values = {}
    const keys = Object.keys(launcher.paramValues)
    for (let i = 0; i < keys.length; i++) {
      values[keys[i]] = launcher.paramValues[keys[i]]
    }
    values[key] = {
      value: value,
      text: text,
      error: error,
      set: set
    }
    launcher.paramValues = values
  }

  function search(launcher) {
    return launcher.runProviderSearch()
  }

  function focusTerm(launcher) {
    launcher.commitParam()
    launcher.focusLock = true
    launcher.focusTarget = "term"
    launcher.dropdownOpen = false
    launcher.paramCandidates = []
    launcher.paramCandidateIndex = -1
    Qt.callLater(function () {
      const item = launcher.customViewLoader.item
      if (launcher.viewOwnsInput && item && item.focusInput) {
        item.focusInput()
      } else {
        launcher.searchInput.forceActiveFocus()
      }
      launcher.focusLock = false
    })
  }

  function registerChip(launcher, key, chip) {
    const chips = {}
    const keys = Object.keys(launcher.chipRegistry)
    for (let i = 0; i < keys.length; i++) {
      chips[keys[i]] = launcher.chipRegistry[keys[i]]
    }
    chips[key] = chip
    launcher.chipRegistry = chips
    if (launcher.focusTarget === key) {
      launcher.activeChip = chip
      chip.activateEditor()
      Qt.callLater(function () {
        launcher.positionDropdown()
      })
    }
  }

  function unregisterChip(launcher, key) {
    const removed = launcher.chipRegistry[key]
    const chips = {}
    const keys = Object.keys(launcher.chipRegistry)
    for (let i = 0; i < keys.length; i++) {
      if (keys[i] !== key) {
        chips[keys[i]] = launcher.chipRegistry[keys[i]]
      }
    }
    launcher.chipRegistry = chips
    if (removed && launcher.activeChip === removed) {
      launcher.activeChip = null
    }
  }

  function focusParam(launcher, key) {
    launcher.commitParam()
    const param = launcher.findParam(key)
    if (!param) {
      return false
    }
    const state = launcher.paramState(key)
    if (state && Providers.hasDropdown(param) && state.text.length > 0) {
      launcher.writeParam(key, state.value, "", "", state.set)
      launcher.setParamBase(key, "")
    } else {
      launcher.setParamBase(key, state ? state.text : "")
    }
    launcher.paramDirty = ""
    launcher.focusLock = true
    launcher.focusTarget = key
    launcher.paramCandidateIndex = -1
    launcher.refreshCandidates()
    const chip = launcher.chipRegistry[key]
    if (chip) {
      launcher.activeChip = chip
      chip.activateEditor()
    }
    if (Providers.hasDropdown(param)) {
      const value = launcher.paramValueOf(key)
      for (let i = 0; i < launcher.paramCandidates.length; i++) {
        if (Providers.valueOf(launcher.paramCandidates[i]) === value) {
          launcher.paramCandidateIndex = i
          break
        }
      }
      if (launcher.paramCandidateIndex < 0 && launcher.paramCandidates.length > 0) {
        launcher.paramCandidateIndex = 0
      }
    }
    launcher.dropdownOpen = Providers.hasDropdown(param)
    launcher.positionDropdown()
    Qt.callLater(function () {
      launcher.focusLock = false
    })
    return true
  }

  function onParamMoveFocus(launcher, direction) {
    const params = launcher.providerParams()
    if (params.length === 0) {
      return false
    }
    let index = -1
    for (let i = 0; i < params.length; i++) {
      if (params[i].key === launcher.focusTarget) {
        index = i
      }
    }
    if (index < 0) {
      launcher.focusParam(direction > 0 ? params[0].key : params[params.length - 1].key)
      return true
    }
    const next = index + direction
    if (next < 0 || next >= params.length) {
      launcher.focusTerm()
      return true
    }
    launcher.focusParam(params[next].key)
    return true
  }

  function setParamBase(launcher, key, text) {
    const next = {}
    const keys = Object.keys(launcher.paramEditBase)
    for (let i = 0; i < keys.length; i++) {
      next[keys[i]] = launcher.paramEditBase[keys[i]]
    }
    next[key] = text
    launcher.paramEditBase = next
  }

  function commitParam(launcher) {
    const key = launcher.focusTarget
    if (key === "term") {
      return
    }
    const state = launcher.paramState(key)
    if (!state || !launcher.findParam(key)) {
      return
    }
    const base = launcher.paramEditBase[key]
    if (launcher.paramDirty !== key && base !== undefined && base === state.text) {
      return
    }
    launcher.onParamEdited(key, state.text, true)
    launcher.setParamBase(key, state.text)
    launcher.paramDirty = ""
  }

  function onParamEdited(launcher, key, text, final) {
    const param = launcher.findParam(key)
    if (!param) {
      return false
    }
    const committed = final === true
    if (!committed && key === launcher.focusTarget) {
      launcher.paramDirty = key
    }
    const state = launcher.paramState(key)
    const current = state ? state.value : ""
    const wasSet = state ? state.set : false
    if (Providers.hasDropdown(param)) {
      const matched = Providers.matchOf(param, text)
      if (matched) {
        launcher.writeParam(key, Providers.valueOf(matched), text, "", true)
      } else if (text.length === 0 || !committed) {
        launcher.writeParam(key, current, text, "", wasSet)
      } else {
        const result = Providers.validate(param, text)
        launcher.writeParam(key, current, text, result.error, wasSet)
      }
      launcher.refreshCandidates()
      launcher.paramCandidateIndex = matched ? 0 : -1
      if (key === launcher.focusTarget) {
        launcher.dropdownOpen = true
        launcher.positionDropdown()
      }
      return matched !== null
    }
    if (text.length === 0) {
      const def = Providers.defaultOf(param)
      if (param.required === true && def === undefined) {
        launcher.writeParam(key, "", "", committed ? "required" : "", false)
        return false
      }
      launcher.writeParam(key, def === undefined ? "" : def, "", "", false)
      return true
    }
    const result = Providers.validate(param, text)
    launcher.writeParam(key, result.value, text, result.ok || !committed ? "" : result.error, true)
    return result.ok
  }

  function onParamPicked(launcher, key, value) {
    launcher.writeParam(key, value, value, "", true)
    launcher.setParamBase(key, value)
    if (launcher.paramDirty === key) {
      launcher.paramDirty = ""
    }
    launcher.dropdownOpen = false
    launcher.paramCandidates = []
    launcher.paramCandidateIndex = -1
  }

  function onParamAccept(launcher) {
    launcher.onParamMoveFocus(1)
  }

  function refreshCandidates(launcher) {
    const param = launcher.findParam(launcher.focusTarget)
    if (!param || !Providers.hasDropdown(param)) {
      launcher.paramCandidates = []
      launcher.paramCandidateIndex = -1
      return
    }
    const state = launcher.paramState(launcher.focusTarget)
    launcher.paramCandidates = Providers.candidates(param, state ? state.text : "",
      launcher.conflictingValues(param))
    if (launcher.paramCandidateIndex >= launcher.paramCandidates.length) {
      launcher.paramCandidateIndex = -1
    }
  }

  function candidateStep(launcher, direction) {
    const count = launcher.paramCandidates.length
    if (count === 0) {
      return false
    }
    let index = launcher.paramCandidateIndex + direction
    if (index < 0) {
      index = count - 1
    }
    if (index >= count) {
      index = 0
    }
    launcher.paramCandidateIndex = index
    launcher.paramDropdown.reveal(index)
    return true
  }

  function candidateAccept(launcher) {
    const param = launcher.findParam(launcher.focusTarget)
    if (!param) {
      return false
    }
    if (launcher.paramCandidateIndex >= 0
        && launcher.paramCandidateIndex < launcher.paramCandidates.length) {
      launcher.onParamPicked(launcher.focusTarget,
        Providers.valueOf(launcher.paramCandidates[launcher.paramCandidateIndex]))
      return true
    }
    if (launcher.paramCandidates.length > 0) {
      launcher.onParamPicked(launcher.focusTarget,
        Providers.valueOf(launcher.paramCandidates[0]))
      return true
    }
    const state = launcher.paramState(launcher.focusTarget)
    const matched = Providers.matchOf(param, state ? state.text : "")
    if (!matched) {
      return false
    }
    launcher.onParamPicked(launcher.focusTarget, Providers.valueOf(matched))
    return true
  }

  function positionDropdown(launcher) {
    if (!launcher.activeChip || !launcher.paramDropdown || !launcher.paramDropdown.parent) {
      return
    }
    const reference = launcher.paramDropdown.parent
    const chip = launcher.activeChip
    const below = chip.mapToItem(reference, 0, chip.height + Math.round(4 * Theme.scale))
    const above = chip.mapToItem(reference, 0, 0)
    if (!below || !above) {
      return
    }
    const margin = Math.round(6 * Theme.scale)
    const roomBelow = reference.height - below.y - margin
    const roomAbove = above.y - margin
    const preferred = Theme.dropdownRowHeight * 8
    let height = preferred
    let y = below.y
    if (roomBelow < preferred) {
      if (roomAbove > roomBelow) {
        height = Math.min(preferred, roomAbove)
        y = above.y - height - Math.round(4 * Theme.scale)
      } else {
        height = Math.max(roomBelow, Theme.dropdownRowHeight * 2)
      }
    }
    launcher.paramDropdown.maxHeight = Math.max(height, Theme.dropdownRowHeight)
    const x = Math.max(0, Math.min(below.x,
      reference.width - launcher.paramDropdown.width - margin))
    launcher.paramDropdown.x = x
    launcher.paramDropdown.y = y
  }
}
