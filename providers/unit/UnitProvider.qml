pragma Singleton
import Quickshell
import "../../theme"

Singleton {
  id: root

  readonly property string key: "unit"
  readonly property string name: "Units"
  readonly property string desc: "Convert length, weight, temperature, volume, time and data size"
  readonly property url logo: "../assets/unit.svg"
  readonly property url view: Qt.resolvedUrl("UnitView.qml")
  readonly property int viewWidth: Math.round(620 * Theme.scale)
  readonly property bool viewOwnsInput: true
  readonly property var params: []
  readonly property string errorText: "Conversion failed"
  readonly property bool local: true
  readonly property bool listOnEmpty: true

  property UnitCategories unitData: UnitCategories {}

  readonly property var categories: root.unitData.categories

  function symbolKey(text) {
    return String(text === undefined || text === null ? "" : text)
      .replace(/[\s ]/g, "").replace(/°/g, "").replace(/³/g, "3")
      .replace(/²/g, "2").replace(/µ/g, "u").replace(/μ/g, "u")
  }

  function foldKey(text) {
    return root.symbolKey(text).toLowerCase()
  }

  function pluralize(word) {
    if (/(ch|sh|ss|x|z)$/.test(word)) {
      return word + "es"
    }
    if (/[^aeiou]y$/.test(word)) {
      return word.slice(0, -1) + "ies"
    }
    return word + "s"
  }

  function aliasesOf(unit) {
    const out = []
    out.push(unit.s)
    if (unit.n) {
      out.push(unit.n)
      const words = unit.n.split(" ")
      words[words.length - 1] = root.pluralize(words[words.length - 1])
      out.push(words.join(" "))
    }
    if (unit.a) {
      for (let i = 0; i < unit.a.length; i++) {
        out.push(unit.a[i])
      }
    }
    return out
  }

  function unitsOf(cat) {
    const out = []
    if (cat.units) {
      for (let i = 0; i < cat.units.length; i++) {
        out.push(cat.units[i])
      }
    }
    if (cat.bytes) {
      out.push(cat.bytes)
    }
    if (cat.tiers) {
      for (let i = 0; i < cat.tiers.length; i++) {
        out.push(cat.tiers[i].kibi)
        out.push(cat.tiers[i].kilo)
      }
    }
    return out
  }

  function categoryById(id) {
    const key = String(id === undefined || id === null ? "" : id).trim().toLowerCase()
    if (key.length === 0) {
      return null
    }
    for (let i = 0; i < root.categories.length; i++) {
      if (root.categories[i].id === key) {
        return root.categories[i]
      }
    }
    return null
  }

  function defaultUnitOf(cat) {
    if (!cat) {
      return null
    }
    if (cat.bytes) {
      return cat.bytes
    }
    const units = cat.units || []
    for (let i = 0; i < units.length; i++) {
      const offset = units[i].o === undefined ? 0 : units[i].o
      if (units[i].f === 1 && offset === 0) {
        return units[i]
      }
    }
    return units.length > 0 ? units[0] : null
  }

  function findUnit(text) {
    const symbol = root.symbolKey(text)
    for (let c = 0; c < root.categories.length; c++) {
      const cat = root.categories[c]
      const units = root.unitsOf(cat)
      for (let u = 0; u < units.length; u++) {
        if (root.symbolKey(units[u].s) === symbol) {
          return {
            cat: cat,
            unit: units[u]
          }
        }
      }
    }
    const folded = root.foldKey(text)
    for (let c = 0; c < root.categories.length; c++) {
      const cat = root.categories[c]
      const units = root.unitsOf(cat)
      for (let u = 0; u < units.length; u++) {
        const aliases = root.aliasesOf(units[u])
        for (let i = 0; i < aliases.length; i++) {
          if (root.foldKey(aliases[i]) === folded) {
            return {
              cat: cat,
              unit: units[u]
            }
          }
        }
      }
    }
    return null
  }

  function parseTerm(term, defaultCategoryId) {
    const match = term.match(/^([+-]?(?:\d+(?:[.,]\d+)?|[.,]\d+))?\s*(.*)$/)
    if (!match) {
      return {
        ok: false,
        message: "Could not read \"" + term + "\""
      }
    }
    const numberText = match[1]
    const unitText = match[2].trim()
    const amount = numberText === undefined ? 1 : Number(numberText.replace(",", "."))
    if (!isFinite(amount)) {
      return {
        ok: false,
        message: "Could not read the amount in \"" + term + "\""
      }
    }
    let hit = null
    let implicitUnit = false
    if (unitText.length === 0) {
      const cat = root.categoryById(defaultCategoryId)
      const unit = root.defaultUnitOf(cat)
      if (!cat || !unit) {
        return {
          ok: false,
          message: "Add a unit, for example 5 km"
        }
      }
      hit = {
        cat: cat,
        unit: unit
      }
      implicitUnit = true
    } else {
      hit = root.findUnit(unitText)
      if (!hit) {
        return {
          ok: false,
          message: "Unknown unit \"" + unitText + "\""
        }
      }
    }
    const offset = hit.unit.o === undefined ? 0 : hit.unit.o
    return {
      ok: true,
      amount: amount,
      cat: hit.cat,
      unit: hit.unit,
      implicitUnit: implicitUnit,
      base: (amount + offset) * hit.unit.f
    }
  }

  function trimExponential(text) {
    return String(text).replace(/(\.\d*?)0+e/, "$1e").replace(/\.e/, "e")
  }

  function trimZeros(text) {
    return String(text).replace(/(\.\d*?)0+$/, "$1").replace(/\.$/, "")
  }

  function formatValue(value) {
    if (!isFinite(value)) {
      return "-"
    }
    if (value === 0) {
      return "0"
    }
    const abs = Math.abs(value)
    if (abs >= 1e15) {
      return root.trimExponential(value.toExponential(6))
    }
    const rounded = Math.round(value)
    if (Math.abs(value - rounded) <= abs * 1e-12) {
      return String(rounded)
    }
    if (abs >= 0.0001) {
      return String(Number(value.toPrecision(Math.max(6, Math.floor(Math.log10(abs)) + 3))))
    }
    const plain = root.trimZeros(value.toFixed(12))
    if (plain.length <= 14 && Number(plain) !== 0) {
      return plain
    }
    return root.trimExponential(value.toExponential(5))
  }

  function richTitle(value, label) {
    return "<font color=\"" + Colors.hex(Theme.text) + "\">" + value
      + "</font> <font color=\"" + Colors.hex(Theme.overlay) + "\">"
      + label + "</font>"
  }

  function linearResults(parsed) {
    const out = []
    const units = parsed.cat.units
    for (let i = 0; i < units.length; i++) {
      const unit = units[i]
      if (unit.s === parsed.unit.s) {
        continue
      }
      const offset = unit.o === undefined ? 0 : unit.o
      const converted = parsed.base / unit.f - offset
      const text = root.formatValue(offset !== 0 && Math.abs(converted) < 1e-9 ? 0 : converted)
      out.push({
        key: parsed.cat.id + ":" + unit.s,
        value: text,
        label: unit.n,
        sub: "",
        badge: unit.b === undefined ? unit.s : unit.b,
        glyph: "",
        copy: text + " " + unit.s,
        color: parsed.cat.color
      })
    }
    return out
  }

  function dataResults(parsed) {
    const out = []
    const tiers = parsed.cat.tiers
    for (let i = 0; i < tiers.length; i++) {
      const tier = tiers[i]
      const kibi = root.formatValue(parsed.base / tier.kibi.f)
      const kilo = root.formatValue(parsed.base / tier.kilo.f)
      out.push({
        key: parsed.cat.id + ":" + tier.kibi.s,
        value: kibi,
        label: tier.kibi.s,
        sub: kilo + " " + tier.kilo.s,
        badge: "",
        glyph: "stack",
        copy: kibi + " " + tier.kibi.s,
        color: parsed.cat.color
      })
    }
    return out
  }

  function parse(text, ctx) {
    const term = String(text === undefined || text === null ? "" : text).trim()
    if (term.length === 0) {
      return {
        results: [],
        error: ""
      }
    }
    const categoryId = typeof ctx === "string" ? ctx : (ctx && ctx.category ? ctx.category : "")
    const parsed = root.parseTerm(term, categoryId)
    if (!parsed.ok) {
      return {
        results: [],
        error: parsed.message
      }
    }
    if (parsed.cat.kind === "data") {
      return {
        results: root.dataResults(parsed),
        error: ""
      }
    }
    return {
      results: root.linearResults(parsed),
      error: ""
    }
  }

  function mock(payload) {
    return root.parse(payload)
  }

  function rows(ctx) {
    if (ctx.error.length > 0) {
      return [root.errorRow(ctx.error)]
    }
    if (String(ctx.term === undefined || ctx.term === null ? "" : ctx.term).trim().length === 0) {
      const out = []
      for (let c = 0; c < root.categories.length; c++) {
        const cat = root.categories[c]
        const units = root.unitsOf(cat)
        const symbols = []
        for (let u = 0; u < units.length; u++) {
          symbols.push(units[u].s)
        }
        const name = String(cat.id).charAt(0).toUpperCase() + String(cat.id).slice(1)
        out.push({
          key: "unit:category:" + cat.id,
          title: name,
          titleRich: false,
          titleColor: cat.color,
          subtitle: symbols.join("  "),
          subtitleRich: false,
          subtitleColor: Theme.subtext,
          glyph: "",
          image: "",
          badge: String(units.length),
          badgeColor: cat.color,
          action: "",
          copyText: ""
        })
      }
      return out
    }
    const out = []
    const results = ctx.results || []
    for (let i = 0; i < results.length; i++) {
      const item = results[i]
      out.push({
        key: "unit:" + item.key,
        title: root.richTitle(item.value, item.label),
        titleRich: true,
        titleColor: Theme.text,
        subtitle: item.sub,
        subtitleRich: false,
        subtitleColor: Theme.subtext,
        glyph: item.glyph,
        image: "",
        badge: item.badge,
        badgeColor: item.color,
        action: "copy",
        copyText: item.copy
      })
    }
    return out
  }

  function errorRow(message) {
    return {
      key: "unit:error",
      title: String(message),
      titleRich: false,
      titleColor: Theme.text,
      subtitle: "Type a value and a unit, for example 5 km",
      subtitleRich: false,
      subtitleColor: Theme.overlay,
      glyph: "search",
      image: "",
      badge: "",
      badgeColor: Theme.surfaceHigh,
      action: "",
      copyText: ""
    }
  }

  function cardTitle(ctx) {
    return root.name
  }

  function cardHint(ctx) {
    return "Type @" + root.key + " 5 km to convert"
  }
}
