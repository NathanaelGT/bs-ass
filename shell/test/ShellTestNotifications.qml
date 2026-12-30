import QtQuick
import Quickshell
import "../../services"
import "../../services/notifications"

QtObject {
  id: root

  function notifScrollState(screen: string): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const panel = TestDriver.panel("notifications", screen && screen.length > 0 ? screen : "eDP-1")
    if (!panel || !panel.open) {
      return JSON.stringify({
        enabled: true,
        open: false
      })
    }
    return JSON.stringify(Object.assign({
      enabled: true,
      open: true
    }, panel.testScrollState()))
  }

  function notifScrollTo(position: real, screen: string): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel("notifications", screen && screen.length > 0 ? screen : "eDP-1")
    if (!panel || !panel.open) {
      return false
    }
    panel.testScrollTo(position)
    return true
  }

  function notifState(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const model = Notifs.active
    const vals = model && model.values ? model.values : []
    const act = []
    for (let i = 0; i < vals.length; i++) {
      const n = vals[i]
      act.push({
        id: n.id,
        app: n.appName,
        summary: n.summary,
        body: n.body,
        urgency: n.urgency,
        sticky: Notifs.isSticky(n),
        remaining: Notifs.remainingFor(n),
        hoverPause: Notifs.hoverPaused(n)
      })
    }
    const recs = []
    for (let i = 0; i < Notifs.records.length; i++) {
      recs.push({
        body: Notifs.records[i].snap.body,
        remaining: Math.round(Notifs.records[i].remaining),
        sticky: Notifs.records[i].sticky
      })
    }
    return JSON.stringify({
      enabled: true,
      dnd: Notifs.dnd,
      idle: Notifs.idle,
      locked: Notifs.locked,
      lastError: Notifs.lastError,
      recordCount: Notifs.records.length,
      records: recs,
      activeCount: act.length,
      active: act,
      unread: NotifStore.unreadCount,
      lastSeen: NotifStore.lastSeen,
      ready: NotifStore.ready,
      exhausted: NotifStore.exhausted,
      historyCount: NotifStore.history.length
    })
  }

  function bannerState(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const b = Notifs.bannerSelected
    const rows = []
    for (let i = 0; i < Notifs.bannerRows.length; i++) {
      const r = Notifs.bannerRows[i]
      rows.push({
        app: r.snap.appName,
        summary: r.snap.summary,
        urgency: r.snap.urgency
      })
    }
    const base = {
      enabled: true,
      present: Notifs.bannerVisible,
      pending: Notifs.bannerPending,
      screen: Notifs.bannerScreen,
      phase: Notifs.bannerPhase,
      count: Notifs.bannerCount,
      more: Notifs.bannerMore,
      rows: rows,
      selectedIndex: Notifs.selectedIndex(),
      critical: Notifs.bannerCritical,
      criticalRemaining: Math.round(Notifs.bannerCriticalRemaining),
      remaining: Math.round(Notifs.bannerRemaining),
      suppressed: Notifs.bannerSuppressed(),
      deferred: Notifs.bannerDeferred,
      acknowledged: Notifs.bannerAcknowledged,
      hover: Notifs.bannerHover,
      unread: NotifStore.unreadCount
    }
    const panel = TestDriver.panel(
      "banner", Notifs.bannerScreen.length > 0 ? Notifs.bannerScreen : "eDP-1"
    )
    if (panel) {
      base.metrics = panel.testMetrics()
    }
    if (!b) {
      return JSON.stringify(base)
    }
    const acts = []
    for (let j = 0; j < b.snap.actions.length; j++) {
      acts.push(b.snap.actions[j])
    }
    base.app = b.snap.appName
    base.summary = b.snap.summary
    base.body = b.snap.body
    base.urgency = b.snap.urgency
    base.actions = acts
    base.hasImage = String(b.snap.image || "").length > 0
    return JSON.stringify(base)
  }

  function bannerShot(): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    const screen = Notifs.bannerScreen.length > 0 ? Notifs.bannerScreen : "eDP-1"
    const rect = TestDriver.panelRect("banner", screen)
    if (!rect) {
      return JSON.stringify({
        enabled: true,
        found: false
      })
    }
    const shot = TestDriver.runShot(rect)
    shot.enabled = true
    shot.found = true
    shot.screen = screen
    return JSON.stringify(shot)
  }

  function bannerDismiss(): bool {
    if (!TestDriver.active) {
      return false
    }
    return Notifs.dismissBannerSelected()
  }

  function bannerSelect(index: int): bool {
    if (!TestDriver.active) {
      return false
    }
    return Notifs.selectBannerIndex(index)
  }

  function bannerSelectRow(index: int): bool {
    if (!TestDriver.active) {
      return false
    }
    return Notifs.selectBannerRow(index)
  }

  function bannerDismissRow(index: int): bool {
    if (!TestDriver.active) {
      return false
    }
    return Notifs.dismissBannerRow(index)
  }

  function bannerInvoke(zone: string): bool {
    if (!TestDriver.active) {
      return false
    }
    const panel = TestDriver.panel(
      "banner", Notifs.bannerScreen.length > 0 ? Notifs.bannerScreen : "eDP-1"
    )
    if (!panel || !panel.open) {
      return false
    }
    return panel.testInvoke(zone)
  }

  function bannerHold(enabled: bool): bool {
    if (!TestDriver.active) {
      return false
    }
    Notifs.setBannerHold(enabled)
    return Notifs.bannerHold
  }

  function bannerHover(enabled: bool): bool {
    if (!TestDriver.active) {
      return false
    }
    Notifs.setBannerHover(enabled)
    return Notifs.bannerHover
  }

  function bannerAdvance(ms: int): bool {
    if (!TestDriver.active) {
      return false
    }
    Notifs.advanceBanner(ms)
    return true
  }

  function bannerDismissAll(): bool {
    if (!TestDriver.active) {
      return false
    }
    Notifs.dismissAll()
    return true
  }

  function notifQuery(sql: string): bool {
    if (!TestDriver.active) {
      return false
    }
    NotifStore.runRaw(sql)
    return true
  }

  function notifDnd(enabled: bool): bool {
    if (!TestDriver.active) {
      return false
    }
    Notifs.dnd = enabled
    return Notifs.dnd
  }

  function notifRaw(): string {
    if (!TestDriver.active) {
      return "{}"
    }
    return JSON.stringify({
      seq: NotifStore.rawSeq,
      code: NotifStore.rawCode,
      out: NotifStore.lastRaw
    })
  }

  function notifStacks(payload: string): string {
    if (!TestDriver.active) {
      return "{\"enabled\":false}"
    }
    let parsed = null
    if (payload && payload.length > 0) {
      try {
        parsed = JSON.parse(payload)
      } catch (e) {
        return JSON.stringify({
          enabled: true,
          error: String(e)
        })
      }
    }
    if (!parsed || !parsed.entries) {
      const panel = TestDriver.panel(
        "notifications", parsed && parsed.screen ? parsed.screen : "eDP-1"
      )
      if (!panel || !panel.open) {
        return JSON.stringify({
          enabled: true,
          open: false
        })
      }
      const stacks = []
      for (let i = 0; i < panel.displayItems.length; i++) {
        const item = panel.displayItems[i]
        const members = []
        for (let j = 0; j < item.members.length; j++) {
          members.push({
            body: item.members[j].body,
            ts: item.members[j].ts,
            day: item.members[j].day,
            active: item.members[j].active
          })
        }
        stacks.push({
          key: item.key,
          appName: item.appName,
          summary: item.summary,
          count: item.count,
          day: item.day,
          active: item.active,
          members: members
        })
      }
      return JSON.stringify({
        enabled: true,
        open: true,
        closingCount: panel.closingCount,
        frozen: panel.modelFrozen,
        stacks: stacks
      })
    }
    const entries = []
    const list = parsed.entries
    for (let i = 0; i < list.length; i++) {
      const e = list[i]
      const ts = Math.round(e.ts)
      if (!Number.isFinite(ts)) {
        return JSON.stringify({
          enabled: true,
          error: "entry " + i + " needs a numeric ts"
        })
      }
      entries.push({
        appName: e.app || "",
        summary: e.summary || "",
        body: e.body || "",
        ts: ts,
        urgency: e.urgency === undefined ? 1 : e.urgency,
        transient: e.transient === true,
        active: e.active !== false,
        sortId: e.sortId === undefined ? 0 : e.sortId,
        day: NotifStore.dayLabel(ts)
      })
    }
    return JSON.stringify({
      enabled: true,
      inputCount: entries.length,
      stacks: NotifStacks.stacksFor(entries)
    })
  }
}
