import Foundation

/// Creates the labels of list items, such as "•" or "2.1".
///
/// Word doesn't store these labels. It only stores which list a paragraph belongs to, so the items have
/// to be counted in reading order.
final class ListNumbering {
  /// How the items of one level of a list look.
  struct Level {
    var start = 1
    var numberFormat = "decimal"
    var text = ""
    var usesDigitsOnly = false
    var alignment = TextAlignment.start
    var separator = LabelSeparator.tab
    var paragraph = ParagraphProperties()
    var run = RunProperties()
  }

  /// Lists made from the same template continue each other's numbers, except for the `restartedLevels`.
  private struct List {
    var templateId = ""
    var levels: [Int: Level] = [:]
    var restartedLevels: Set<Int> = []
  }

  private struct Template {
    var levels: [Int: Level] = [:]
    var definedListStyle: String?
    var usedListStyle: String?
  }

  private var templates: [String: Template] = [:]
  private var lists: [String: List] = [:]

  /// The last number used for each level, for each template.
  private var counts: [String: [Int: Int]] = [:]
  private var startedLists: Set<String> = []

  init() {}

  /// Reads word/numbering.xml.
  init(_ reader: XmlReader) {
    reader.moveToRoot()
    reader.forEachChild {
      switch reader.name {
      case "abstractNum": templates[reader.attribute("abstractNumId") ?? ""] = readTemplate(reader)
      // Word always writes the templates before the lists that use them.
      case "num": lists[reader.attribute("numId") ?? ""] = readList(reader)
      default: break
      }
    }
  }

  func level(of paragraph: ParagraphProperties) -> Level? {
    paragraph.listId.flatMap { lists[$0] }?.levels[paragraph.listLevel ?? 0]
  }

  /// A list decides the indents of its items, unless they are set in the same place as the list itself.
  func addListIndents(to paragraph: ParagraphProperties) -> ParagraphProperties {
    level(of: paragraph).map { paragraph.inheriting($0.paragraph) } ?? paragraph
  }

  /// Counts `paragraph` as the next item of its list and returns its label, or nil if it has none.
  func nextLabel(for paragraph: ParagraphProperties) -> String? {
    guard let listId = paragraph.listId, let list = lists[listId], let level = level(of: paragraph) else { return nil }
    let levelIndex = paragraph.listLevel ?? 0

    var numbers = counts[list.templateId] ?? [:]
    if startedLists.insert(listId).inserted {
      list.restartedLevels.forEach { numbers[$0] = nil }
    }
    numbers[levelIndex] = numbers[levelIndex].map { $0 + 1 } ?? level.start
    numbers = numbers.filter { $0.key <= levelIndex } // The levels below start again under each item.
    counts[list.templateId] = numbers

    // "%1.%2" stands for the numbers of the first and second level.
    var label = level.text
    for index in 0..<9 where label.contains("%\(index + 1)") {
      let number = list.levels[index].map {
        formatNumber(numbers[index] ?? $0.start, level.usesDigitsOnly ? "decimal" : $0.numberFormat)
      }
      label = label.replacingOccurrences(of: "%\(index + 1)", with: number ?? "")
    }
    return label.isEmpty ? nil : label
  }

  private func readTemplate(_ reader: XmlReader) -> Template {
    var template = Template()
    reader.forEachChild {
      switch reader.name {
      case "lvl": template.levels[reader.number("ilvl") ?? 0] = readLevel(reader)
      case "styleLink": template.definedListStyle = reader.attribute("val")
      case "numStyleLink": template.usedListStyle = reader.attribute("val")
      default: break
      }
    }
    return template
  }

  private func readList(_ reader: XmlReader) -> List {
    var list = List()
    reader.forEachChild {
      switch reader.name {
      case "abstractNumId":
        list.templateId = reader.attribute("val") ?? ""
        list.levels = levels(ofTemplate: list.templateId)
      case "lvlOverride":
        let index = reader.number("ilvl") ?? 0
        var start: Int?
        reader.forEachChild {
          switch reader.name {
          case "startOverride": start = reader.number("val")
          case "lvl": list.levels[index] = readLevel(reader)
          default: break
          }
        }
        if let start {
          list.levels[index, default: Level()].start = start
          list.restartedLevels.insert(index)
        }
      default: break
      }
    }
    return list
  }

  /// A template can be empty and refer to a list style, whose levels are in another template.
  private func levels(ofTemplate id: String) -> [Int: Level] {
    guard let template = templates[id] else { return [:] }
    let source = template.usedListStyle.flatMap { style in templates.values.first { $0.definedListStyle == style } }
    return (source ?? template).levels
  }

  private func readLevel(_ reader: XmlReader) -> Level {
    var level = Level()
    reader.forEachChild {
      switch reader.name {
      case "start": level.start = reader.number("val") ?? level.start
      case "numFmt": level.numberFormat = reader.attribute("val") ?? ""
      case "lvlText": level.text = replaceSymbols(reader.attribute("val") ?? "")
      case "isLgl": level.usesDigitsOnly = reader.isOn
      case "lvlJc": level.alignment = TextAlignment(reader.attribute("val"))
      case "suff":
        switch reader.attribute("val") {
        case "space": level.separator = .space
        case "nothing": level.separator = .nothing
        default: level.separator = .tab
        }
      case "pPr": level.paragraph = ParagraphProperties(reader)
      case "rPr": level.run = RunProperties(reader)
      default: break
      }
    }
    return level
  }
}
