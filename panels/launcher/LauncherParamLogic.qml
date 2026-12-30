import QtQuick
import "../../services"

QtObject {
  id: root

  function providerParams(launcher) {
    return Providers.paramsOf(launcher.currentProvider)
  }

  function findParam(launcher, key) {
    return Providers.paramOf(launcher.currentProvider, key)
  }

  function labelOfParam(launcher, key) {
    const param = launcher.findParam(key)
    return param ? (param.label || param.key) : key
  }

  function paramState(launcher, key) {
    return launcher.paramValues[key] ? launcher.paramValues[key] : null
  }

  function paramValueOf(launcher, key) {
    const state = launcher.paramState(key)
    if (!state || state.value === undefined || state.value === null) {
      return ""
    }
    return String(state.value)
  }

  function errorTextOf(launcher, key) {
    const state = launcher.paramState(key)
    if (state && state.error && state.error.length > 0) {
      return state.error
    }
    const clash = launcher.paramClashes[key]
    if (clash) {
      return "same as " + clash
    }
    return ""
  }

  function paramStateWithError(launcher, key) {
    const state = launcher.paramState(key)
    if (!state) {
      return null
    }
    const error = launcher.errorTextOf(key)
    if (error === state.error) {
      return state
    }
    return {
      value: state.value,
      text: state.text,
      error: error,
      set: state.set
    }
  }

  function conflictingValues(launcher, param) {
    const out = []
    const keys = Providers.distinctOf(param)
    for (let i = 0; i < keys.length; i++) {
      const value = launcher.paramValueOf(keys[i])
      if (value.length > 0) {
        out.push(value)
      }
    }
    return out
  }

  function missingParams(launcher) {
    const params = launcher.providerParams()
    const out = []
    for (let i = 0; i < params.length; i++) {
      const state = launcher.paramState(params[i].key)
      const empty = !state || state.value === undefined
        || state.value === "" || state.value === null
      if (params[i].required === true
          && (empty || launcher.errorTextOf(params[i].key).length > 0)) {
        out.push(params[i])
      }
    }
    return out
  }

  function invalidParams(launcher) {
    const params = launcher.providerParams()
    const out = []
    for (let i = 0; i < params.length; i++) {
      const state = launcher.paramState(params[i].key)
      const empty = !state || state.value === undefined
        || state.value === "" || state.value === null
      const failed = launcher.errorTextOf(params[i].key).length > 0
      if (failed || (params[i].required === true && empty)) {
        out.push(params[i])
      }
    }
    return out
  }

  function focusInvalidParam(launcher) {
    const invalid = launcher.invalidParams()
    if (invalid.length === 0) {
      return false
    }
    const key = invalid[0].key
    if (launcher.paramClashes[key]) {
      launcher.focusParam(key)
      return true
    }
    const before = launcher.paramState(key)
    const message = before && before.error && before.error.length > 0 ? before.error : "required"
    launcher.focusParam(key)
    const after = launcher.paramState(key)
    if (after) {
      launcher.writeParam(key, after.value, after.text, message, after.set)
    }
    return true
  }

  function clashingParams(launcher) {
    const params = launcher.providerParams()
    const out = []
    for (let i = 0; i < params.length; i++) {
      if (launcher.paramClashes[params[i].key]) {
        out.push(params[i])
      }
    }
    return out
  }

  function paramsReady(launcher) {
    return launcher.invalidParams().length === 0 && launcher.clashingParams().length === 0
  }

  function missingLabel(launcher) {
    const missing = launcher.missingParams()
    if (missing.length === 0) {
      return launcher.currentProvider ? launcher.currentProvider.name : ""
    }
    const names = []
    for (let i = 0; i < missing.length; i++) {
      names.push(missing[i].label || missing[i].key)
    }
    return "Set " + names.join(" / ")
  }

  function missingHint(launcher) {
    const missing = launcher.missingParams()
    if (missing.length === 0) {
      return ""
    }
    const names = []
    for (let i = 0; i < missing.length; i++) {
      names.push(missing[i].desc || missing[i].key)
    }
    return "Tab to choose the " + names.join(" and ")
  }

  function providerCardTitle(launcher) {
    if (!launcher.providerMode) {
      return ""
    }
    if (launcher.providerCard === "params") {
      return launcher.missingLabel()
    }
    return launcher.currentProvider.cardTitle(launcher.providerCtx())
  }

  function providerCardHint(launcher) {
    if (launcher.paramError.length > 0) {
      return launcher.paramError
    }
    if (!launcher.providerMode) {
      return ""
    }
    if (launcher.providerCard === "params") {
      return launcher.missingHint()
    }
    return launcher.currentProvider.cardHint(launcher.providerCtx())
  }

  function setProviderTerm(launcher, text) {
    if (!launcher.providerMode) {
      return false
    }
    const raw = String(text === undefined || text === null ? "" : text)
    launcher.syncingTerm = true
    launcher.query = "@" + launcher.activeProviderKey + " " + raw
    launcher.syncingTerm = false
    return true
  }

  function setParams(launcher, map) {
    if (!map) {
      return false
    }
    const values = {}
    const existing = Object.keys(launcher.paramValues)
    for (let i = 0; i < existing.length; i++) {
      values[existing[i]] = launcher.paramValues[existing[i]]
    }
    const keys = Object.keys(map)
    for (let i = 0; i < keys.length; i++) {
      const key = keys[i]
      if (!launcher.findParam(key)) {
        continue
      }
      const val = String(map[key])
      values[key] = {
        value: val,
        text: val,
        error: "",
        set: true
      }
    }
    launcher.paramValues = values
    return true
  }

  function paramKeyAt(launcher, index) {
    const params = launcher.providerParams()
    if (index < 0 || index >= params.length) {
      return ""
    }
    return params[index].key
  }

  function jumpToParam(launcher, index) {
    const key = launcher.paramKeyAt(index - 1)
    if (key.length === 0) {
      return false
    }
    launcher.focusParam(key)
    return true
  }

  function paramCandidateLabels(launcher) {
    const out = []
    for (let i = 0; i < launcher.paramCandidates.length; i++) {
      out.push(Providers.labelOf(launcher.paramCandidates[i]))
    }
    return out
  }

  function computeParamError(launcher) {
    const params = launcher.providerParams()
    for (let i = 0; i < params.length; i++) {
      const clash = launcher.paramClashes[params[i].key]
      if (clash) {
        return launcher.labelOfParam(params[i].key) + " and "
          + launcher.labelOfParam(clash) + " must differ"
      }
    }
    for (let i = 0; i < params.length; i++) {
      const text = launcher.errorTextOf(params[i].key)
      if (text.length > 0) {
        return (params[i].label || params[i].key) + ": " + text
      }
    }
    return ""
  }

  function computeParamClashes(launcher) {
    const out = {}
    const params = launcher.providerParams()
    for (let i = 0; i < params.length; i++) {
      const value = launcher.paramValueOf(params[i].key)
      if (value.length === 0) {
        continue
      }
      const keys = Providers.distinctOf(params[i])
      for (let j = 0; j < keys.length; j++) {
        if (launcher.paramValueOf(keys[j]) === value) {
          out[params[i].key] = keys[j]
        }
      }
    }
    return out
  }
}
