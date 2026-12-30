pragma Singleton
import Quickshell
import "../../theme"
import "TranslateLanguages.js" as Languages

Singleton {
  id: root

  readonly property string key: "tr"
  readonly property string name: "Translate"
  readonly property string desc: "Translate words and sentences"
  readonly property url logo: "../assets/google-translate.svg"
  readonly property url view: Qt.resolvedUrl("TranslateView.qml")
  readonly property int viewWidth: Math.round(620 * Theme.scale)
  readonly property bool viewOwnsInput: true
  readonly property var params: [
    {
      key: "from",
      label: "from",
      type: "enum",
      required: false,
      default: "auto",
      list: root.sourceLanguages,
      hiddenList: root.otherLanguages,
      size: 5,
      desc: "source language",
      codeWidth: 2,
      distinct: ["to"]
    },
    {
      key: "to",
      label: "to",
      type: "enum",
      required: true,
      default: "en",
      list: root.targetLanguages,
      hiddenList: root.otherLanguages,
      size: 5,
      desc: "target language",
      codeWidth: 2,
      distinct: ["from"]
    }
  ]
  readonly property string errorText: "Translation failed"

  readonly property var sourceLanguages: Languages.sourceLanguages
  readonly property var targetLanguages: Languages.targetLanguages
  readonly property var otherLanguages: Languages.otherLanguages

  function languageName(code) {
    const c = String(code === undefined || code === null ? "" : code).trim().toLowerCase()
    if (c === "auto") {
      return "Detect language"
    }
    const lists = [root.sourceLanguages, root.otherLanguages]
    for (let i = 0; i < lists.length; i++) {
      const list = lists[i]
      for (let j = 0; j < list.length; j++) {
        if (list[j].value === c) {
          if (list[j].name && list[j].name.length > 0) {
            return list[j].name
          }
          if (list[j].label && list[j].label.length > 0) {
            return list[j].label
          }
          return c
        }
      }
    }
    return c
  }

  function buildUrl(ctx) {
    return "https://translate.googleapis.com/translate_a/single?client=gtx&sl="
      + ctx.values.from + "&tl=" + ctx.values.to + "&dt=t&q="
      + encodeURIComponent(ctx.term)
  }

  function requestArgs(url) {
    return ["curl", "-s", "--max-time", "10", "-A", "Mozilla/5.0", "--tls-max", "1.2", url]
  }

  function parse(text) {
    let data = null
    try {
      data = JSON.parse(text)
    } catch (e) {
      data = null
    }
    const translation = root.mapTranslation(data)
    if (translation.length === 0) {
      return {
        results: [],
        error: root.errorText
      }
    }
    return {
      results: [translation],
      error: "",
      meta: {
        detectedLang: root.mapDetectedLang(data)
      }
    }
  }

  function mock(payload) {
    let data = null
    try {
      data = JSON.parse(payload)
    } catch (e) {
      data = null
    }
    let detected = ""
    if (data && typeof data.detectedLang === "string") {
      detected = data.detectedLang.trim().toLowerCase()
    } else {
      detected = root.mapDetectedLang(data)
    }
    if (data && typeof data.translation === "string") {
      data = data.translation
    }
    const translation = root.mapTranslation(data)
    if (translation.length === 0) {
      return {
        results: [],
        error: root.errorText
      }
    }
    return {
      results: [translation],
      error: "",
      meta: {
        detectedLang: detected
      }
    }
  }

  function rows(ctx) {
    if (ctx.error.length > 0) {
      return [root.errorRow()]
    }
    const results = ctx.results || []
    if (results.length === 0) {
      return []
    }
    return [
      {
        key: "tr:0",
        title: results[0],
        titleRich: false,
        titleColor: Theme.text,
        subtitle: ctx.term,
        subtitleRich: false,
        subtitleColor: Theme.overlay,
        glyph: "world",
        image: "",
        badge: "",
        badgeColor: Theme.surfaceHigh,
        action: "copy",
        copyText: results[0]
      }
    ]
  }

  function cardTitle(ctx) {
    if (ctx.state === "loading") {
      return "Translating..."
    }
    if (ctx.state === "search") {
      return "Translate \"" + ctx.term + "\""
    }
    return root.name
  }

  function cardHint(ctx) {
    if (ctx.state === "loading") {
      return ctx.term
    }
    if (ctx.state === "search") {
      return "Press Enter to translate (" + ctx.values.from + " → " + ctx.values.to + ")"
    }
    return "Type a phrase · Tab to change the language"
  }

  function errorRow() {
    return {
      key: "tr:error",
      title: root.errorText,
      titleRich: false,
      titleColor: Theme.text,
      subtitle: "Press Enter to retry",
      subtitleRich: false,
      subtitleColor: Theme.overlay,
      glyph: "search",
      image: "",
      badge: "",
      badgeColor: Theme.surfaceHigh,
      action: "search",
      copyText: ""
    }
  }

  function mapDetectedLang(data) {
    if (!data || typeof data.length !== "number" || data.length <= 2) {
      return ""
    }
    return typeof data[2] === "string" ? data[2].trim().toLowerCase() : ""
  }

  function mapTranslation(data) {
    if (typeof data === "string") {
      return data.trim()
    }
    if (!data || typeof data.length !== "number" || data.length === 0) {
      return ""
    }
    const segments = data[0]
    if (!segments || typeof segments.length !== "number") {
      return ""
    }
    const parts = []
    for (let i = 0; i < segments.length; i++) {
      if (segments[i] && typeof segments[i][0] === "string") {
        parts.push(segments[i][0])
      }
    }
    return parts.join("").trim()
  }
}
