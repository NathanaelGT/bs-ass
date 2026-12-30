import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import "../../theme"
import "../../services"
import "../../services/audio"
import "../../services/music"

QtObject {
  id: root

  property var panel: null
  function streamKind(stream) {
    return panel.mediaClass(stream) === "Stream/Input/Audio" ? "input" : "output"
  }
  function streamProps(stream) {
    return stream && stream.properties ? stream.properties : {}
  }
  function streamFingerprint(stream) {
    const props = panel.streamProps(stream)
    const app = props["application.name"] ? props["application.name"] : stream.name
    return [app, props["media.name"] ? props["media.name"] : "", panel.streamKind(stream)].join("|")
  }
  function streamKey(stream) {
    const props = panel.streamProps(stream)
    return panel.streamFingerprint(stream) + "|"
      + (props["object.serial"] ? props["object.serial"] : stream.id)
  }
  function routeTargets(kind) {
    return kind === "output" ? panel.sinks : panel.sources
  }
  function streamTarget(stream) {
    const name = panel.streamRouteTarget(stream)
    if (!name) {
      return null
    }
    const list = panel.routeTargets(panel.streamKind(stream))
    for (let i = 0; i < list.length; i++) {
      if (panel.routeTargetMatches(list[i], name)) {
        return list[i]
      }
    }
    return null
  }
  function targetLabel(node) {
    const raw = panel.streamRouteTarget(node)
    if (!raw) {
      return "Default"
    }
    const list = panel.routeTargets(panel.streamKind(node))
    for (let i = 0; i < list.length; i++) {
      if (panel.routeTargetMatches(list[i], raw)) {
        return Aliases.displayName(list[i])
      }
    }
    return Aliases.aliasFor(raw) || raw
  }
  function targetName(node) {
    return node ? Aliases.displayName(node) : "Default"
  }
  function streamName(stream) {
    if (!stream) {
      return ""
    }
    const media = panel.streamProps(stream)["media.name"]
    return media && media.length > 0 ? media : stream.name
  }
  function appName(stream) {
    const app = stream ? panel.streamProps(stream)["application.name"] : ""
    return app && app.length > 0 ? app : stream.name
  }
  function iconCandidates(stream) {
    const props = panel.streamProps(stream)
    const cls = Hypr.classFor([
      panel.appName(stream),
      props["application.icon-name"],
      props["application.process.binary"],
      stream.name
    ])
    const icon = String(props["application.icon-name"]
      ? props["application.icon-name"]
      : "").replace(/-symbolic$/, "")
    return [cls, icon, props["application.process.binary"], panel.appName(stream)]
  }
  function resolveIcon(value) {
    if (!value) {
      return ""
    }
    const kept = panel.iconCache[value]
    if (kept !== undefined) {
      return kept
    }
    const resolved = AppIcons.resolve(value)
    if (!resolved) {
      return ""
    }
    if (resolved !== value) {
      panel.iconCache[value] = resolved
      return resolved
    }
    const good = Quickshell.iconPath(resolved, "") !== "" ? resolved : ""
    if (good !== "") {
      panel.iconCache[value] = good
    }
    return good
  }
  function streamIcon(stream) {
    const candidates = panel.iconCandidates(stream)
    for (let i = 0; i < candidates.length; i++) {
      const good = panel.resolveIcon(candidates[i])
      if (good) {
        return good
      }
    }
    for (let i = 0; i < candidates.length; i++) {
      if (candidates[i]) {
        return candidates[i]
      }
    }
    return "application-x-executable"
  }
  function effectiveExpanded(name) {
    const override = panel.appOverrides[name]
    return override === undefined ? panel.appExpanded : override
  }
  function toggleApp(name) {
    const next = !panel.effectiveExpanded(name)
    const map = {}
    for (const key in panel.appOverrides) {
      map[key] = panel.appOverrides[key]
    }
    if (next === panel.appExpanded) {
      delete map[name]
    } else {
      map[name] = next
    }
    panel.appOverrides = map
  }
  function toggleAppPin(name) {
    const wasPinned = Pins.isAppPinned(name)
    Pins.toggleApp(name)
    if (wasPinned) {
      AppIconCache.forget(name)
    }
  }
  function hasVisibleAppCards() {
    for (let i = 0; i < panel.appSnapshot.length; i++) {
      const group = panel.appSnapshot[i]
      if (!group) {
        continue
      }
      if ((group.totalCount || 0) === 0) {
        if (panel.appExpanded && Pins.isAppPinned(group.name)) {
          return true
        }
        continue
      }
      if (panel.effectiveExpanded(group.name)) {
        return true
      }
      if (Pins.isAppPinned(group.name)) {
        return true
      }
      if ((group.pinnedCount || 0) > 0) {
        return true
      }
      if ((group.activeCount || 0) > 0) {
        return true
      }
    }
    return false
  }
  function activeCount(list) {
    let count = 0
    for (let i = 0; i < list.length; i++) {
      if (Audio.streamActive(list[i].node)) {
        count += 1
      }
    }
    return count
  }
  function pinnedCount(list) {
    let count = 0
    for (let i = 0; i < list.length; i++) {
      if (Pins.isStreamPinned(list[i].key)) {
        count += 1
      }
    }
    return count
  }
  function sortStreamRows(list) {
    list.sort((a, b) => {
      const aPinned = Pins.isStreamPinned(a.key) ? 0 : 1
      const bPinned = Pins.isStreamPinned(b.key) ? 0 : 1
      if (aPinned !== bPinned) {
        return aPinned - bPinned
      }
      const aActive = Audio.streamActive(a.node) ? 0 : 1
      const bActive = Audio.streamActive(b.node) ? 0 : 1
      if (aActive !== bActive) {
        return aActive - bActive
      }
      if (aActive === 1) {
        const aLast = Audio.lastActiveMs(a.node)
        const bLast = Audio.lastActiveMs(b.node)
        if (aLast !== bLast) {
          return bLast - aLast
        }
      }
      const aAge = Number(panel.streamSerial(a.node))
      const bAge = Number(panel.streamSerial(b.node))
      if (aAge !== bAge) {
        return aAge - bAge
      }
      return a.name < b.name ? -1 : a.name > b.name ? 1 : 0
    })
  }
  function assignViewKeys(list) {
    for (let i = 0; i < list.length; i++) {
      list[i].viewKey = panel.streamSerial(list[i].node)
    }
  }
  function hiddenStream(stream) {
    return panel.streamProps(stream)["node.name"] === Mpd.streamName
  }
  function computeActiveSig() {
    const parts = []
    for (let i = 0; i < panel.streams.length; i++) {
      const stream = panel.streams[i]
      if (panel.hiddenStream(stream)) {
        continue
      }
      const key = panel.streamKey(stream)
      parts.push(key + "=" + (Audio.streamActive(stream) ? "1" : "0")
        + (Pins.isStreamPinned(key) ? "p" : "")
        + panel.streamIcon(stream) + "|" + panel.streamName(stream))
    }
    parts.sort()
    return parts.join(";")
  }
  function streamSerial(stream) {
    const props = panel.streamProps(stream)
    return props["object.serial"] ? String(props["object.serial"]) : String(stream.id)
  }
  function genericStreamName(name, stream) {
    if (!name) {
      return true
    }
    if (name === "AudioStream" || name === "Playback Stream"
      || name === "Capture Stream" || name === "Record Stream") {
      return true
    }
    return name === stream.name
  }
  function streamDisplayName(stream, names) {
    const live = panel.streamName(stream)
    const serial = panel.streamSerial(stream)
    if (!panel.genericStreamName(live, stream)) {
      names[serial] = live
      return live
    }
    const kept = names[serial] !== undefined ? names[serial] : panel.streamNameCache[serial]
    if (kept) {
      names[serial] = kept
      return kept
    }
    return live
  }
  function streamIsLive(stream) {
    const serial = Audio.streamSerial(stream)
    for (let i = 0; i < panel.streams.length; i++) {
      if (Audio.streamSerial(panel.streams[i]) === serial) {
        return true
      }
    }
    return false
  }
}
