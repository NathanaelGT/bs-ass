.pragma library

function keywordsOf(app) {
  const raw = app.keywords
  if (typeof raw === "string") {
    return raw
  }
  if (raw && typeof raw.length === "number") {
    const parts = []
    for (let k = 0; k < raw.length; k++) {
      parts.push(String(raw[k]))
    }
    return parts.join(" ")
  }
  return raw ? String(raw) : ""
}

function appFields(app) {
  return {
    name: app.name ? app.name : "",
    keywords: keywordsOf(app),
    genericName: app.genericName ? app.genericName : "",
    comment: app.comment ? app.comment : ""
  }
}

function imageFields(image) {
  return {
    name: image.name,
    keywords: image.raw.replace(/[-_.]+/g, " "),
    genericName: "",
    comment: image.dir.replace(/[^a-zA-Z0-9]+/g, " ")
  }
}

function editDistance(a, b, limit) {
  if (Math.abs(a.length - b.length) > limit) {
    return limit + 1
  }
  let previous = []
  for (let j = 0; j <= b.length; j++) {
    previous.push(j)
  }
  for (let i = 1; i <= a.length; i++) {
    const current = [i]
    let rowMin = i
    for (let j = 1; j <= b.length; j++) {
      const cost = a.charAt(i - 1) === b.charAt(j - 1) ? 0 : 1
      const value = Math.min(previous[j] + 1, current[j - 1] + 1, previous[j - 1] + cost)
      current.push(value)
      if (value < rowMin) {
        rowMin = value
      }
    }
    if (rowMin > limit) {
      return limit + 1
    }
    previous = current
  }
  return previous[b.length]
}

function isSubsequence(token, word) {
  let at = 0
  for (let i = 0; i < word.length && at < token.length; i++) {
    if (word.charAt(i) === token.charAt(at)) {
      at += 1
    }
  }
  return at === token.length
}

function fieldMatchScore(token, field) {
  const text = String(field).toLowerCase()
  if (text.length === 0) {
    return 0
  }
  const words = text.split(/[^a-z0-9]+/).filter(function (word) {
    return word.length > 0
  })
  for (let i = 0; i < words.length; i++) {
    if (words[i] === token) {
      return 1
    }
  }
  if (text.indexOf(token) >= 0) {
    return 0.85
  }
  let best = 0
  for (let i = 0; i < words.length; i++) {
    const word = words[i]
    const limit = word.length <= 4 ? 1 : 2
    const distance = editDistance(token, word, limit)
    if (distance <= limit) {
      const score = 0.7 - 0.1 * distance
      if (score > best) {
        best = score
      }
    }
  }
  if (best > 0) {
    return best
  }
  for (let i = 0; i < words.length; i++) {
    if (words[i].length > 0 && isSubsequence(token, words[i])) {
      const score = 0.4 * (token.length / words[i].length)
      if (score > best) {
        best = score
      }
    }
  }
  return best
}

function scoreFields(tokens, fields, fieldWeights) {
  const keys = ["name", "keywords", "genericName", "comment"]
  if (tokens.length === 0) {
    return {
      score: 0,
      field: "none"
    }
  }
  const sums = {
    name: 0,
    keywords: 0,
    genericName: 0,
    comment: 0
  }
  for (let t = 0; t < tokens.length; t++) {
    let tokenBest = 0
    for (let k = 0; k < keys.length; k++) {
      const value = fieldMatchScore(tokens[t], fields[keys[k]])
      if (value > tokenBest) {
        tokenBest = value
      }
      sums[keys[k]] += value
    }
    if (tokenBest <= 0) {
      return null
    }
  }
  let total = 0
  let bestField = "name"
  let bestWeighted = -1
  for (let k = 0; k < keys.length; k++) {
    const weighted = fieldWeights[keys[k]] * (sums[keys[k]] / tokens.length)
    total += weighted
    if (weighted > bestWeighted) {
      bestWeighted = weighted
      bestField = keys[k]
    }
  }
  return {
    score: total,
    field: bestField
  }
}
