.pragma library

function focusProcFilter(root, card) {
  card.focusFilter()
  root.ensureVisibleItem(card.filterBox)
}

function releaseProcFilter(root, card) {
  card.releaseFilterFocus()
  root.focusKeyCatcher()
}

function testProcFilter(card, text) {
  card.setFilterText(text)
  card.setFilterCursor(0)
  return true
}

function testMemPage(root, page) {
  if (page !== 0 && page !== 1) {
    return false
  }
  root.memPage = page
  return true
}

function testProcSlash(root, card, keyCode) {
  root.keyPressed({
    key: keyCode,
    accepted: false
  })
  return card.filterActive
}

function testProcEscape(root, card) {
  root.releaseProcFilter()
  return !card.filterActive
}

function testProcFilterState(card) {
  return {
    focus: card.filterActive,
    keys: card.windowFocused(),
    text: card.filterText,
    cursor: card.filterCursor
  }
}

function testProcRows(model) {
  const rows = []
  for (let i = 0; i < model.count; i++) {
    const it = model.get(i)
    rows.push({
      kind: it.kind,
      key: it.key,
      name: it.name,
      count: it.count
    })
  }
  return rows
}

function testProcMenu(root, card, model, row) {
  if (row < 0 || row >= model.count) {
    return false
  }
  const item = card.itemAt(row)
  if (!item) {
    return false
  }
  const p = item.mapToItem(null, item.width / 2, item.height / 2)
  root.procMenuOpen(root.rowToModel(model.get(row)), p.x, p.y)
  return true
}

function testProcMenuState(root, menu) {
  if (!menu.opened) {
    return {
      open: false
    }
  }
  const out = []
  for (let i = 0; i < menu.entries.length; i++) {
    const e = menu.entries[i]
    out.push({
      label: e.separator === true ? "-" : e.labelFn !== undefined ? e.labelFn() : e.label,
      danger: e.danger === true,
      confirm: e.confirm === true
    })
  }
  return {
    open: true,
    kind: root.procMenuKind,
    key: root.procMenuKey,
    name: root.procMenuName,
    x: menu.x,
    y: menu.y,
    width: menu.width,
    height: menu.height,
    entries: out
  }
}

function testProcMenuInvoke(menu, index) {
  if (!menu.opened || index < 0 || index >= menu.entries.length) {
    return ""
  }
  return menu.invoke(index)
}

function testProcMenuClose(menu) {
  if (menu.opened) {
    menu.close()
  }
  return true
}

function testProcRowRect(card, row) {
  const item = card.itemAt(row)
  if (!item) {
    return null
  }
  return item.mapToItem(null, 0, 0, item.width, item.height)
}
