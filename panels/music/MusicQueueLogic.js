.pragma library

function queueRowHeight(panel, model, i) {
  const row = model.get(i)
  if (!row || !panel.matchesSearch(row.title, row.artist)) {
    return 0
  }
  return panel.s(44) + panel.s(4)
}

function queueMatchCount(panel, model) {
  let n = 0
  for (let i = 0; i < model.count; i++) {
    if (panel.queueRowHeight(i) > 0) {
      n += 1
    }
  }
  return n
}

function queueStops(panel, model) {
  const out = []
  let y = 0
  for (let i = 0; i < model.count; i++) {
    const h = panel.queueRowHeight(i)
    if (h > 0) {
      out.push(y)
      y += h
    }
  }
  return out
}

function testQueueState(panel, model, list, scroll, mpd) {
  const rows = []
  for (let i = 0; i < model.count; i++) {
    const q = model.get(i)
    const del = list.itemAtIndex(i)
    rows.push({
      qid: q.qid,
      pos: q.pos,
      title: q.title,
      revealed: del ? !!del.rowCard.revealed : false
    })
  }
  return {
    open: panel.open,
    currentId: mpd.song ? mpd.song.id : -1,
    scrollY: Math.round(list.contentY),
    maxScrollY: Math.round(Math.max(0, list.contentHeight - list.height)),
    viewportY: Math.round(list.mapToItem(null, 0, 0).y),
    viewportHeight: Math.round(list.height),
    ss: {
      maxScroll: Math.round(scroll.maxScroll),
      pendingPx: scroll.pendingPx,
      vel: scroll.vel,
      animTarget: scroll.animTarget,
      stepRunning: scroll.stepRunning(),
      thumbY: scroll.thumbY,
      hint: scroll.hintOpacity,
      target: scroll.target === list
    },
    rows: rows
  }
}

function testQueueDragHold(list, model, dragger, from, to) {
  if (from < 0 || from >= model.count || to < 0 || to >= model.count || from === to) {
    return {
      reason: "bad args"
    }
  }
  const fromItem = list.itemAtIndex(from)
  const toItem = list.itemAtIndex(to)
  if (!fromItem || !toItem) {
    return {
      reason: "no item"
    }
  }
  const y1 = fromItem.mapToItem(null, 0, fromItem.height / 2).y
  const y2 = toItem.mapToItem(null, 0, toItem.height / 2).y
  dragger.begin(fromItem.dragKey, y1)
  dragger.update(y1 + (y2 - y1) / 2)
  dragger.update(y2)
  return {
    key: fromItem.dragKey,
    y1: y1,
    y2: y2,
    dragFrom: dragger.dragFrom,
    dragTarget: dragger.dragTarget,
    rawTarget: dragger.rowIndexAt(y2)
  }
}

function testQueueDrag(list, model, dragger, from, to) {
  const diag = testQueueDragHold(list, model, dragger, from, to)
  if (diag.dragFrom !== undefined) {
    dragger.end()
  }
  return diag
}

function testQueueDrop(dragger) {
  dragger.end()
}

function testQueueDragEdge(list, dragger, edge) {
  const top = list.mapToItem(null, 0, 0).y
  if (edge === "top") {
    dragger.update(top + 5)
  } else {
    dragger.update(top + list.height - 5)
  }
}

function testQueueDragUpdate(dragger, y) {
  dragger.update(y)
}

function testQueueCancel(scroll, dragger, list) {
  scroll.snap()
  dragger.cancel()
  list.contentY = 0
}

function testControlRects(list, index) {
  const del = list.itemAtIndex(index === undefined ? 0 : index)
  if (!del) {
    return null
  }
  function find(item, name) {
    for (let i = 0; i < item.children.length; i++) {
      const c = item.children[i]
      if (c.objectName === name) {
        return c
      }
      const deep = find(c, name)
      if (deep) {
        return deep
      }
    }
    return null
  }
  const out = {}
  const names = ["queueGrip"]
  for (let i = 0; i < names.length; i++) {
    const it = find(del, names[i])
    if (!it || !it.visible) {
      out[names[i]] = null
      continue
    }
    const p = it.mapToItem(null, it.width / 2, it.height / 2)
    out[names[i]] = {
      x: Math.round(p.x),
      y: Math.round(p.y)
    }
  }
  return out
}

function syncQueueModel(model, items) {
  const present = {}
  for (let j = 0; j < items.length; j++) {
    present[items[j].id] = true
  }
  const stale = []
  for (let i = model.count - 1; i >= 0; i--) {
    if (!present[model.get(i).qid]) {
      stale.push(i)
    }
  }
  if (stale.length === model.count) {
    model.clear()
  } else {
    stale.forEach(i => model.remove(i))
  }
  const order = []
  for (let i = 0; i < model.count; i++) {
    order.push(model.get(i).qid)
  }
  const known = new Set(order)
  let j = 0
  while (j < items.length) {
    const q = items[j]
    if (!known.has(q.id)) {
      let end = j + 1
      while (end < items.length && !known.has(items[end].id)) {
        end += 1
      }
      const added = items.slice(j, end)
      model.insert(j, added.map(a => ({
            qid: a.id,
            pos: a.pos,
            file: a.file,
            title: a.title,
            artist: a.artist,
            duration: a.duration
          })))
      order.splice(j, 0, ...added.map(a => a.id))
      j = end
      continue
    }
    if (order[j] !== q.id) {
      const i = order.indexOf(q.id, j + 1)
      model.move(i, j, 1)
      order.splice(i, 1)
      order.splice(j, 0, q.id)
    }
    const row = model.get(j)
    if (row.pos !== q.pos) {
      model.setProperty(j, "pos", q.pos)
    }
    if (row.file !== q.file) {
      model.setProperty(j, "file", q.file)
    }
    if (row.title !== q.title) {
      model.setProperty(j, "title", q.title)
    }
    if (row.artist !== q.artist) {
      model.setProperty(j, "artist", q.artist)
    }
    if (row.duration !== q.duration) {
      model.setProperty(j, "duration", q.duration)
    }
    j += 1
  }
}

function testSwipe(list, index, offset, release) {
  const del = list.itemAtIndex(index)
  if (!del) {
    return null
  }
  const row = del.rowCard
  if (!row.gestureActive) {
    row.gesturePress(0)
  }
  row.gestureMove(offset)
  if (release) {
    row.gestureRelease()
  }
  return {
    swipeX: Math.round(row.swipeX),
    active: row.gestureActive,
    revealed: row.revealed
  }
}

function testSwipeRelease(list) {
  const del = list.itemAtIndex(0)
  if (!del) {
    return null
  }
  const row = del.rowCard
  const wasActive = row.gestureActive
  row.gestureRelease()
  return {
    wasActive: wasActive,
    revealed: row.revealed,
    swipeX: Math.round(row.swipeX)
  }
}

function resetReveals(model, list) {
  for (let i = 0; i < model.count; i++) {
    const del = list.itemAtIndex(i)
    if (del) {
      del.rowCard.gestureActive = false
      del.rowCard.wasGesture = false
      del.rowCard.revealed = false
      del.rowCard.swipeX = 0
    }
  }
}
