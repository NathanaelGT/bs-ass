.pragma library

function outputSinks(audio) {
  const out = []
  const nodes = audio.nodes
  for (let i = 0; i < nodes.length; i++) {
    if (audio.mediaClass(nodes[i]) === "Audio/Sink") {
      out.push(nodes[i])
    }
  }
  return out
}

function routeTargetName(mpd, audio) {
  const stream = mpd.streamNode
  if (!stream) {
    return ""
  }
  const props = stream.properties ? stream.properties : {}
  const direct = props["target.object"] !== undefined
    ? props["target.object"]
    : props["node.target"]
  if (direct !== undefined && direct !== null && String(direct) !== "") {
    return String(direct)
  }
  return audio.streamTargetName(stream)
}

function targetLabel(aliases, node) {
  return node ? aliases.displayName(node) : "Default"
}

function routeRows(panel, audio) {
  const rows = [
    {
      node: null,
      separator: false
    }
  ]
  const sinks = outputSinks(audio)
  if (sinks.length > 0) {
    rows.push({
      node: null,
      separator: true
    })
  }
  for (let i = 0; i < sinks.length; i++) {
    rows.push({
      node: sinks[i],
      separator: false
    })
  }
  return rows
}

function openRoute(panel, popup, anchor, scale) {
  if (popup.opened) {
    closeRoute(panel, popup)
    return
  }
  if (Date.now() - panel.routeDismissedAt < 250) {
    return
  }
  panel.routeDismissedAt = 0
  const offset = Math.round(4 * scale)
  const reference = popup.parent
  const anchorX = anchor.width - popup.width
  const anchorY = -popup.height - offset
  const point = reference
    ? anchor.mapToItem(reference, anchorX, anchorY)
    : anchor.mapToItem(null, anchorX, anchorY)
  popup.x = point.x
  popup.y = point.y
  popup.open()
}

function closeRoute(panel, popup) {
  panel.routeDismissedAt = popup.opened ? Date.now() : 0
  popup.close()
}

function testRouteState(panel, mpd, popup, audio, aliases) {
  const target = routeTargetName(mpd, audio)
  const rows = [
    {
      name: "",
      label: "Default",
      current: target === ""
    }
  ]
  const sinks = outputSinks(audio)
  for (let i = 0; i < sinks.length; i++) {
    rows.push({
      name: sinks[i].name,
      label: aliases.displayName(sinks[i]),
      current: target === sinks[i].name
    })
  }
  return {
    open: panel.open,
    popup: popup.opened,
    stream: mpd.streamNode ? String(mpd.streamNode.id) : "",
    target: target,
    rows: rows
  }
}

function testRouteOpen(panel, popup, volumeRow, scale) {
  panel.routeDismissedAt = 0
  openRoute(panel, popup, volumeRow.routeAnchor(), scale)
  return popup.opened
}

function testRouteTo(panel, mpd, popup, audio, aliases, name) {
  if (name === "") {
    panel.setRoute(null)
    return true
  }
  const sinks = outputSinks(audio)
  for (let i = 0; i < sinks.length; i++) {
    if (sinks[i].name === name || aliases.displayName(sinks[i]) === name) {
      panel.setRoute(sinks[i])
      return true
    }
  }
  return false
}
