import QtQuick
import Quickshell
import "../../theme"
import "../../components"
import "../../components/provider"

ProviderView {
  id: root

  property int rememberedCategoryIndex: 0

  readonly property int resultValueSize: Math.round(26 * Theme.scale)
  readonly property int resultUnitSize: Math.round(18 * Theme.scale)
  readonly property bool showBrowse: root.trimmedInput.length === 0
  readonly property var categories: root.provider && root.provider.categories
    ? root.provider.categories
    : []
  readonly property var activeCategoryData: {
    if (root.categories.length === 0) {
      return null
    }
    if (root.rememberedCategoryIndex >= 0
      && root.rememberedCategoryIndex < root.categories.length) {
      return root.categories[root.rememberedCategoryIndex]
    }
    return root.categories[0]
  }
  readonly property string activeCategoryId: root.activeCategoryData
    ? String(root.activeCategoryData.id)
    : ""
  readonly property var parsed: {
    if (!root.provider || root.trimmedInput.length === 0) {
      return null
    }
    const hit = root.provider.parseTerm(root.trimmedInput, root.activeCategoryId)
    return hit && hit.ok ? hit : null
  }
  readonly property var selectedResult: {
    if (!root.showResults) {
      return null
    }
    if (root.selectedIndex >= 0 && root.selectedIndex < root.results.length) {
      return root.results[root.selectedIndex]
    }
    return root.results[0]
  }
  readonly property var selectedCategoryData: {
    if (!root.showBrowse || root.categories.length === 0) {
      return null
    }
    if (root.selectedIndex >= 0 && root.selectedIndex < root.categories.length) {
      return root.categories[root.selectedIndex]
    }
    return root.categories[0]
  }
  readonly property var selectedUnits: root.selectedCategoryData
    ? root.unitsFor(root.selectedCategoryData)
    : []

  items: root.showBrowse ? root.categories : root.results
  itemDots: true
  itemTitle: function (item) {
    if (!item) {
      return ""
    }
    return root.showBrowse ? root.categoryTitle(item) : String(item.value)
  }
  itemTrailing: function (item) {
    if (!item) {
      return ""
    }
    return root.showBrowse ? String(root.unitsFor(item).length) : root.targetSymbol(item)
  }
  itemColor: function (item) {
    return item && item.color ? item.color : ""
  }
  searchPlaceholder: "Enter a value"
  searchIconName: "arrows-exchange"
  errorBorder: true
  debouncedSearch: false
  listHeader: root.showBrowse ? "Categories" : "Conversions"
  listEmptyText: "Conversions appear here"
  listSearchingText: "Conversions appear here"
  listErrorText: "No conversions"
  listNoItemsText: "Conversions appear here"
  errorHint: "Try 5, 5 km, 100 °F, or 2 GiB"
  showRetry: false
  noResultsNoun: "conversions"
  noResultsHint: "Type a value or unit, for example 5 or 5 km"
  showNoResultsIcon: false
  idleStatus: "browse"
  emptyStatus: "empty"
  enterCopyTarget: "result"
  shortcutCopyTarget: "result"
  parseContext: ({
      category: root.activeCategoryId
    })
  preferredSelectedIndex: function () {
    return root.showBrowse ? root.rememberedCategoryIndex : 0
  }
  footerHint: root.showResults ? "Enter copies result" : "Click a unit to convert 1 of it"
  footerActions: root.showResults ? [
    {
      key: "result",
      label: "Copy result",
      glyph: "copy"
    }
  ] : []
  extraState: function () {
    const items = []
    for (let i = 0; i < root.results.length; i++) {
      const item = root.results[i]
      items.push({
        key: String(item.key),
        value: String(item.value),
        label: String(item.label),
        sub: String(item.sub || ""),
        badge: String(item.badge || ""),
        copy: String(item.copy || "")
      })
    }
    const cats = []
    for (let i = 0; i < root.categories.length; i++) {
      cats.push(String(root.categories[i].id))
    }
    const units = []
    for (let i = 0; i < root.selectedUnits.length; i++) {
      units.push(String(root.selectedUnits[i].s))
    }
    const selected = root.selectedResult
    return {
      results: items,
      selectedValue: selected ? String(selected.value) : "",
      selectedLabel: selected ? String(selected.label) : "",
      selectedSub: selected ? String(selected.sub || "") : "",
      selectedSymbol: selected ? root.targetSymbol(selected) : "",
      selectedName: selected ? root.targetName(selected) : "",
      selectedCopy: selected ? String(selected.copy || "") : "",
      categoryCount: root.categories.length,
      categories: cats,
      selectedCategory: root.selectedCategoryData ? String(root.selectedCategoryData.id) : "",
      activeCategory: root.activeCategoryId,
      selectedCategoryUnits: units,
      sideScrollY: root.listScrollY
    }
  }

  function categoryTitle(cat) {
    if (!cat) {
      return ""
    }
    const id = String(cat.id)
    return id.charAt(0).toUpperCase() + id.slice(1)
  }

  function unitsFor(cat) {
    if (!root.provider || !cat) {
      return []
    }
    return root.provider.unitsOf(cat)
  }

  function targetSymbol(item) {
    if (!item) {
      return ""
    }
    if (item.badge && String(item.badge).length > 0) {
      return String(item.badge)
    }
    return String(item.label)
  }

  function targetName(item) {
    const symbol = root.targetSymbol(item)
    if (!root.provider || symbol.length === 0) {
      return ""
    }
    const hit = root.provider.findUnit(symbol)
    if (!hit || !hit.unit) {
      return ""
    }
    return String(hit.unit.n || "")
  }

  function sourceText() {
    if (!root.parsed) {
      return root.trimmedInput
    }
    const amount = root.provider
      ? root.provider.formatValue(root.parsed.amount)
      : String(root.parsed.amount)
    return amount + " " + String(root.parsed.unit.s)
  }

  function copyResult() {
    if (!root.selectedResult) {
      return
    }
    Quickshell.clipboardText = String(root.selectedResult.copy)
    root.flashCopied("result")
  }

  function pickUnit(symbol) {
    const next = "1 " + String(symbol)
    root.setInputText(next)
    if (root.launcher) {
      root.launcher.setProviderTerm(next)
    }
    root.focusInput()
  }

  onCopyRequested: target => {
    if (target === "result") {
      root.copyResult()
    }
  }

  onItemSelected: index => {
    if (root.showBrowse && index >= 0 && index < root.categories.length) {
      root.rememberedCategoryIndex = index
    }
  }

  Column {
    id: browseDetail

    width: parent.width
    spacing: Math.round(8 * Theme.scale)
    visible: root.showBrowse

    Item {
      width: parent.width
      height: browseHeader.implicitHeight

      Row {
        id: browseHeader

        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Math.round(7 * Theme.scale)

        Rectangle {
          anchors.verticalCenter: parent.verticalCenter
          width: Math.round(9 * Theme.scale)
          height: width
          radius: width / 2
          color: root.selectedCategoryData ? root.selectedCategoryData.color : Theme.overlay
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: root.selectedCategoryData ? root.categoryTitle(root.selectedCategoryData) : ""
          color: Theme.text
          font.family: Theme.fontFamily
          font.pixelSize: Math.round(18 * Theme.scale)
          font.weight: Font.Medium
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: root.selectedCategoryData
            ? root.unitsFor(root.selectedCategoryData).length + " units"
            : ""
          color: Theme.overlay
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontSizeSmall
        }
      }
    }

    Text {
      width: parent.width
      visible: text.length > 0
      text: root.selectedCategoryData && root.selectedCategoryData.desc
        ? String(root.selectedCategoryData.desc)
        : ""
      color: Theme.subtext
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontSize
      wrapMode: Text.Wrap
    }

    Column {
      width: parent.width
      spacing: Math.round(6 * Theme.scale)
      visible: root.selectedUnits.length > 0

      SectionLabel {
        label: "Units"
      }

      Flow {
        width: parent.width
        height: implicitHeight
        spacing: Theme.chipGap

        Repeater {
          model: root.selectedUnits

          delegate: UnitChip {
            required property var modelData

            symbol: String(modelData.s)
            unitLabel: String(modelData.n)
            onClicked: root.pickUnit(modelData.s)
          }
        }
      }
    }
  }

  UnitResultDetail {
    showResults: root.showResults
    selectedResult: root.selectedResult
    parsed: root.parsed
    resultValueSize: root.resultValueSize
    resultUnitSize: root.resultUnitSize
    categoryTitleHandler: function (cat) {
      return root.categoryTitle(cat)
    }
    targetSymbolHandler: function (item) {
      return root.targetSymbol(item)
    }
    targetNameHandler: function (item) {
      return root.targetName(item)
    }
    sourceTextHandler: function () {
      return root.sourceText()
    }
  }
}
