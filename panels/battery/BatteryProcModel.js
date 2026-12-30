.pragma library

function rowToModel(r, fallbackAccent) {
  return {
    kind: r.kind,
    key: r.key,
    name: r.name,
    icon: r.icon !== undefined ? r.icon : "",
    letter: r.letter !== undefined ? r.letter : "",
    accent: r.accent !== undefined ? r.accent : fallbackAccent,
    count: r.count !== undefined ? r.count : 1,
    expanded: r.expanded === true,
    cpu: r.cpu,
    mem: r.mem,
    disk: r.disk,
    net: r.net,
    dgpu: r.dgpu,
    dvram: r.dvram,
    igpu: r.igpu,
    ivram: r.ivram
  }
}

function fillProcModel(root, model, menu, fallbackAccent) {
  const end = Math.min(model.count + root.procFillStep, root.procFill.length)
  if (model.count === end) {
    root.procFill = null
    syncProcModel(root, model, menu, fallbackAccent)
    return
  }
  for (let i = model.count; i < end; i++) {
    model.append(rowToModel(root.procFill[i], fallbackAccent))
  }
}

function syncProcModel(root, model, menu, fallbackAccent) {
  const target = root.procTarget
  if (root.cardMoving && model.count === 0 && target.length > 0) {
    root.procFill = target
  }
  if (root.procFill !== null) {
    return
  }
  const order = []
  for (let i = 0; i < model.count; i++) {
    const it = model.get(i)
    order.push(it.kind + ":" + it.key)
  }
  const wanted = {}
  for (let i = 0; i < target.length; i++) {
    wanted[target[i].kind + ":" + target[i].key] = true
  }
  for (let i = order.length - 1; i >= 0; i--) {
    if (!wanted[order[i]]) {
      const it = model.get(i)
      if (menu.opened && it.kind === root.procMenuKind && it.key === root.procMenuKey) {
        menu.close()
      }
      model.remove(i, 1)
      order.splice(i, 1)
    }
  }
  const present = {}
  for (const k of order) {
    present[k] = true
  }
  for (let i = 0; i < target.length; i++) {
    const k = target[i].kind + ":" + target[i].key
    if (!present[k]) {
      model.insert(i, rowToModel(target[i], fallbackAccent))
      order.splice(i, 0, k)
      present[k] = true
    } else if (order[i] !== k) {
      const j = order.indexOf(k)
      model.move(j, i, 1)
      order.splice(j, 1)
      order.splice(i, 0, k)
    }
  }
  for (let i = 0; i < target.length; i++) {
    model.set(i, rowToModel(target[i], fallbackAccent))
  }
}

function syncBodyHeight(root, procBody, bodyAnim, model) {
  bodyAnim.stop()
  if (!root.procFilled || procBody.bodyHeight <= 0 || root.procRaw.length === 0) {
    procBody.bodyHeight = procBody.targetHeight
    root.procFilled = model.count > 0 || root.procFill !== null
    return
  }
  bodyAnim.to = procBody.targetHeight
  bodyAnim.start()
}
