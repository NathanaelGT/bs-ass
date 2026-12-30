import QtQuick

QtObject {
  id: root

  function runProviderSearch(launcher) {
    launcher.commitParam()
    const provider = launcher.currentProvider
    if (!provider || launcher.providerTerm.length === 0
        || launcher.providerSession.loading) {
      return false
    }
    if (!launcher.paramsReady()) {
      return false
    }
    if (!launcher.providerDirty && launcher.providerSession.results.length > 0) {
      return false
    }
    const key = launcher.activeProviderKey
    const ctx = launcher.providerCtx()
    launcher.updateSession(key, {
      searchedTerm: launcher.providerTerm,
      searchedValues: launcher.providerValuesKey,
      loading: true,
      error: "",
      results: [],
      meta: ({})
    })
    const proc = launcher.providerProc(key)
    launcher.armProviderWatchdog(key)
    if (!proc) {
      return false
    }
    if (proc.running) {
      launcher.markProcStale(key, true)
      proc.running = false
    }
    proc.command = provider.requestArgs(provider.buildUrl(ctx))
    proc.running = true
    return true
  }

  function handleProviderOutput(launcher, key, text) {
    if (launcher.procStale(key)) {
      return
    }
    launcher.disarmProviderWatchdog(key)
    const session = launcher.sessionFor(key)
    if (!session.loading) {
      return
    }
    const provider = launcher.providerForKey(key)
    if (!provider) {
      return
    }
    const parsed = provider.parse(text)
    launcher.updateSession(key, {
      loading: false,
      error: parsed.error,
      results: parsed.results,
      meta: parsed.meta ? parsed.meta : ({})
    })
  }

  function handleProviderExit(launcher, key, code) {
    if (launcher.procStale(key)) {
      launcher.markProcStale(key, false)
      return
    }
    launcher.disarmProviderWatchdog(key)
    if (code === 0) {
      return
    }
    const provider = launcher.providerForKey(key)
    launcher.updateSession(key, {
      loading: false,
      error: provider ? provider.errorText : "",
      results: [],
      meta: ({})
    })
  }

  function testProviderMock(launcher, key, payload) {
    if (key !== launcher.activeProviderKey) {
      return false
    }
    const provider = launcher.providerForKey(key)
    if (!provider) {
      return false
    }
    const parsed = provider.mock(payload)
    if (!parsed || parsed.error.length > 0) {
      return false
    }
    const proc = launcher.providerProc(key)
    if (proc && proc.running) {
      launcher.markProcStale(key, true)
      proc.running = false
    }
    launcher.disarmProviderWatchdog(key)
    launcher.updateSession(key, {
      searchedTerm: launcher.providerTerm,
      searchedValues: launcher.providerValuesKey,
      loading: false,
      error: "",
      results: parsed.results,
      meta: parsed.meta ? parsed.meta : ({})
    })
    return true
  }

  function providerUrl(launcher, key) {
    if (key !== launcher.activeProviderKey) {
      return ""
    }
    const provider = launcher.currentProvider
    if (!provider || !provider.buildUrl) {
      return ""
    }
    return provider.buildUrl(launcher.providerCtx())
  }

  function providerProc(launcher, key) {
    const proc = launcher.providerProcs[String(key)]
    return proc ? proc : null
  }

  function registerProviderProc(launcher, key, proc) {
    const procs = {}
    const keys = Object.keys(launcher.providerProcs)
    for (let i = 0; i < keys.length; i++) {
      procs[keys[i]] = launcher.providerProcs[keys[i]]
    }
    procs[String(key)] = proc
    launcher.providerProcs = procs
  }

  function procStale(launcher, key) {
    return launcher.providerStaleRuns[String(key)] === true
  }

  function markProcStale(launcher, key, stale) {
    const k = String(key)
    const next = {}
    const keys = Object.keys(launcher.providerStaleRuns)
    for (let i = 0; i < keys.length; i++) {
      next[keys[i]] = launcher.providerStaleRuns[keys[i]]
    }
    if (stale) {
      next[k] = true
    } else {
      delete next[k]
    }
    launcher.providerStaleRuns = next
  }

  function armProviderWatchdog(launcher, key) {
    launcher.providerWatchdogKey = String(key)
    launcher.providerWatchdogItem.restart()
  }

  function disarmProviderWatchdog(launcher, key) {
    if (launcher.providerWatchdogKey === String(key)) {
      launcher.providerWatchdogKey = ""
      launcher.providerWatchdogItem.stop()
    }
  }

  function providerWatchdogFired(launcher) {
    const key = launcher.providerWatchdogKey
    launcher.providerWatchdogKey = ""
    if (key.length === 0) {
      return
    }
    const session = launcher.sessionFor(key)
    if (!session.loading) {
      return
    }
    const provider = launcher.providerForKey(key)
    launcher.updateSession(key, {
      loading: false,
      error: provider ? provider.errorText : "",
      results: []
    })
  }
}
