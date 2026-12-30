import QtQuick
import "../../services"

QtObject {
  id: root

  function sessionFor(launcher, key) {
    const k = String(key)
    const session = k.length > 0 ? launcher.providerSessions[k] : null
    return session ? session : {
      searchedTerm: "",
      searchedValues: "",
      loading: false,
      error: "",
      results: [],
      meta: ({})
    }
  }

  function localSession(launcher) {
    const stored = launcher.sessionFor(launcher.activeProviderKey)
    if (!launcher.currentProvider
        || (stored.results.length > 0 && stored.searchedTerm === launcher.providerTerm)) {
      return stored
    }
    const item = launcher.customViewLoader.item
    const viewCtx = item && item.parseContext !== undefined ? item.parseContext : null
    const parsed = launcher.currentProvider.parse(launcher.providerTerm, viewCtx)
    return {
      searchedTerm: launcher.providerTerm,
      searchedValues: launcher.providerValuesKey,
      loading: false,
      error: parsed.error,
      results: parsed.results,
      meta: parsed.meta ? parsed.meta : ({})
    }
  }

  function updateSession(launcher, key, patch) {
    const k = String(key)
    if (k.length === 0) {
      return
    }
    const current = launcher.sessionFor(k)
    const next = {
      searchedTerm: current.searchedTerm,
      searchedValues: current.searchedValues,
      loading: current.loading,
      error: current.error,
      results: current.results,
      meta: current.meta ? current.meta : ({})
    }
    for (let name in patch) {
      next[name] = patch[name]
    }
    const all = {}
    const keys = Object.keys(launcher.providerSessions)
    for (let i = 0; i < keys.length; i++) {
      all[keys[i]] = launcher.providerSessions[keys[i]]
    }
    all[k] = next
    launcher.providerSessions = all
  }

  function providerValuesFor(launcher, provider) {
    const out = {}
    const params = Providers.paramsOf(provider)
    for (let i = 0; i < params.length; i++) {
      out[params[i].key] = launcher.paramValueOf(params[i].key)
    }
    return out
  }

  function valuesKeyOf(values) {
    const keys = Object.keys(values)
    let out = ""
    for (let i = 0; i < keys.length; i++) {
      out += String(values[keys[i]]) + "\u0000"
    }
    return out
  }

  function providerCtx(launcher) {
    return {
      term: launcher.providerTerm,
      values: launcher.providerValues,
      results: launcher.providerSession.results,
      error: launcher.providerSession.error,
      state: launcher.providerCard
    }
  }

  function providerRowFor(launcher, itemKey) {
    const key = String(itemKey)
    for (let i = 0; i < launcher.providerRows.length; i++) {
      if (launcher.providerRows[i].key === key) {
        return launcher.providerRows[i]
      }
    }
    return null
  }

  function providerKeyOfQuery(query) {
    const t = String(query).trim().toLowerCase()
    for (let i = 0; i < Providers.providers.length; i++) {
      const key = Providers.providers[i].key
      if (t === "@" + key || t.indexOf("@" + key + " ") === 0) {
        return key
      }
    }
    return ""
  }

  function pillRemainderOf(query) {
    const m = String(query).match(/^\s*@[A-Za-z]+\s*/)
    if (!m) {
      return ""
    }
    return String(query).slice(m[0].length)
  }

  function computeProviderCard(launcher) {
    if (!launcher.providerMode) {
      return ""
    }
    if (!launcher.paramsReady()) {
      return "params"
    }
    if (launcher.providerTerm.length === 0
        && !(launcher.currentProvider && launcher.currentProvider.listOnEmpty === true)) {
      return "hint"
    }
    if (launcher.providerSession.loading) {
      return "loading"
    }
    if (launcher.providerDirty) {
      return "search"
    }
    return ""
  }

  function computeProviderRows(launcher) {
    if (!launcher.providerMode || launcher.providerCard.length > 0) {
      return []
    }
    return launcher.currentProvider.rows(launcher.providerCtx())
  }

  function onActiveProviderKeyChanged(launcher) {
    const provider = launcher.providerForKey(launcher.activeProviderKey)
    launcher.currentProvider = provider
    launcher.initParams(provider)
    launcher.focusTarget = "term"
    launcher.dropdownOpen = false
    if (launcher.customViewActive) {
      launcher.abortXfade()
    }
    if (!launcher.viewOwnsInput) {
      const params = Providers.paramsOf(provider)
      for (let i = 0; i < params.length; i++) {
        if (params[i].required === true) {
          launcher.focusParam(params[i].key)
          break
        }
      }
    }
  }
}
