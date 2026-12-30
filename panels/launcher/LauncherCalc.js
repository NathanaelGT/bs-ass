.pragma library

function formatNumber(v) {
  return String(Number(v.toPrecision(12)))
}

function formatDisplay(v) {
  const raw = formatNumber(v)
  const negative = raw.charAt(0) === "-";
  const digits = negative ? raw.slice(1) : raw
  const dot = digits.indexOf(".")
  const head = dot < 0 ? digits : digits.slice(0, dot)
  const tail = dot < 0 ? "" : digits.slice(dot + 1)
  if (!/^\d+$/.test(head) || (tail.length > 0 && !/^\d+$/.test(tail))) {
    return raw
  }
  let grouped = ""
  for (let i = 0; i < head.length; i++) {
    if (i > 0 && (head.length - i) % 3 === 0) {
      grouped += "."
    }
    grouped += head.charAt(i)
  }
  return (negative ? "-" : "") + grouped + (tail.length > 0 ? "," + tail : "")
}

function balanceParens(text) {
  let opens = 0
  let closes = 0
  for (let i = 0; i < text.length; i++) {
    const c = text.charAt(i)
    if (c === "(") {
      opens += 1
    } else if (c === ")") {
      closes += 1
    }
  }
  if (closes > opens) {
    return "(".repeat(closes - opens) + text
  }
  if (opens > closes) {
    return text + ")".repeat(opens - closes)
  }
  return text
}

function insertProducts(text) {
  const out = []
  let prev = ""
  for (let i = 0; i < text.length; i++) {
    const c = text.charAt(i)
    let insert = false
    if (prev === ")") {
      insert = c === "(" || /[0-9.]/.test(c)
    } else if (/[0-9.]/.test(prev) && c === "(") {
      insert = true
    }
    if (insert) {
      out.push("*")
    }
    out.push(c)
    if (/\S/.test(c)) {
      prev = c
    }
  }
  return out.join("")
}

function evaluate(input) {
  const raw = (input === undefined || input === null ? "" : String(input)).trim()
  if (
    /^[+-]?(\d+(\.\d*)?|\.\d+)$/.test(raw)
    || raw.length === 0
    || !/^[0-9.+\-*/^%()\s]*$/.test(raw)
  ) {
    return null
  }
  const expression = insertProducts(balanceParens(raw))
  let pos = 0

  function skip() {
    while (pos < expression.length && /\s/.test(expression.charAt(pos))) {
      pos += 1
    }
  }

  function peek() {
    skip()
    return pos < expression.length ? expression.charAt(pos) : ""
  }

  function isPrimaryStart(c) {
    return /[0-9.]/.test(c) || c === "("
  }

  function parseNumber() {
    skip()
    const start = pos
    while (pos < expression.length && /[0-9.]/.test(expression.charAt(pos))) {
      pos += 1
    }
    if (pos === start) {
      throw new Error("number")
    }
    const value = Number(expression.slice(start, pos))
    if (!isFinite(value)) {
      throw new Error("number")
    }
    return value
  }

  function parsePrimary() {
    skip()
    if (expression.charAt(pos) === "(") {
      pos += 1
      const value = parseExpression()
      skip()
      if (expression.charAt(pos) !== ")") {
        throw new Error("paren")
      }
      pos += 1
      return value
    }
    return parseNumber()
  }

  function parsePostfix() {
    let value = parsePrimary()
    while (peek() === "%") {
      let j = pos + 1
      while (j < expression.length && /\s/.test(expression.charAt(j))) {
        j += 1
      }
      const next = j < expression.length ? expression.charAt(j) : ""
      if (isPrimaryStart(next)) {
        break
      }
      pos += 1
      value = value / 100
    }
    return value
  }

  function parsePower() {
    const base = parsePostfix()
    if (peek() === "^") {
      pos += 1
      return Math.pow(base, parseUnary())
    }
    return base
  }

  function parseUnary() {
    const c = peek()
    if (c === "+") {
      pos += 1
      return parseUnary()
    }
    if (c === "-") {
      pos += 1
      return -parseUnary()
    }
    return parsePower()
  }

  function parseTerm() {
    let value = parseUnary()
    for (; ; ) {
      const c = peek()
      if (c !== "*" && c !== "/" && c !== "%") {
        break
      }
      pos += 1
      const rhs = parseUnary()
      if (c === "*") {
        value = value * rhs
      } else if (c === "/") {
        value = value / rhs
      } else {
        value = value % rhs
      }
    }
    return value
  }

  function parseExpression() {
    let value = parseTerm()
    for (; ; ) {
      const c = peek()
      if (c !== "+" && c !== "-") {
        break
      }
      pos += 1
      const rhs = parseTerm()
      value = c === "+" ? value + rhs : value - rhs
    }
    return value
  }

  try {
    const value = parseExpression()
    skip()
    if (pos !== expression.length) {
      throw new Error("trailing")
    }
    if (!isFinite(value)) {
      return null
    }
    return {
      value: value,
      expression: expression,
      error: null
    }
  } catch (error) {
    const at = Math.max(0, Math.min(pos, expression.length - 1))
    return {
      value: null,
      expression: expression,
      error: {
        start: at,
        end: at + 1
      }
    }
  }
}
