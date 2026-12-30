.pragma library

function gutterDebug(gutter, scroll) {
  const g = gutter.mapToItem(null, 0, 0)
  return {
    x: g.x,
    y: g.y,
    w: gutter.width,
    h: gutter.height,
    visible: gutter.visible,
    enabled: gutter.hitEnabled(),
    engaged: gutter.engaged,
    maxScroll: scroll.maxScroll
  }
}

function testScrollTo(scroll, position) {
  scroll.snap()
  scroll.moveTo(Math.max(0, Math.min(scroll.maxScroll, position)))
}

function testScrollState(panel, list, scroll, gutter) {
  let topIndex = -1
  for (let y = 1; y < 48 && topIndex < 0; y += 4) {
    topIndex = list.indexAt(0, list.contentY + y)
  }
  const first = list.itemAtIndex(0)
  const last = list.itemAtIndex(list.count - 1)
  let heightMismatches = 0
  for (let i = 0; i < list.count; i++) {
    const item = list.itemAtIndex(i)
    if (item && !item.closing && item.implicitHeight !== panel.cardHeights[i]) {
      heightMismatches += 1
    }
  }
  return {
    position: scroll.position(),
    contentLength: scroll.contentLength,
    heightMismatches: heightMismatches,
    contentY: list.contentY,
    contentHeight: list.contentHeight,
    viewportHeight: list.height,
    count: list.count,
    maxScroll: scroll.maxScroll,
    thumbY: scroll.thumbY,
    thumbHeight: scroll.thumbHeight,
    dragIndex: scroll.dragIndex,
    gutter: gutterDebug(gutter, scroll),
    topIndex: topIndex,
    firstCardY: first ? first.y : null,
    lastEnd: last ? last.y + last.height : null
  }
}
