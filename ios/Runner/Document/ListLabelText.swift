/// Writes a number in one of Word's number formats. Formats of other languages become normal digits.
func formatNumber(_ number: Int, _ format: String) -> String {
  switch format {
  case "none": return ""
  case "decimalZero": return number < 10 ? "0\(number)" : "\(number)"
  case "lowerLetter": return toLetters(number)
  case "upperLetter": return toLetters(number).uppercased()
  case "lowerRoman": return toRoman(number).lowercased()
  case "upperRoman": return toRoman(number)
  case "ordinal": return "\(number)\(ordinalSuffix(number))"
  default: return "\(number)"
  }
}

/// After "z" come "aa", "bb" and so on.
private func toLetters(_ number: Int) -> String {
  guard numbersInLetters.contains(number) else { return "\(number)" }
  let letters = Array("abcdefghijklmnopqrstuvwxyz")
  let index = number - 1
  return String(repeating: letters[index % letters.count], count: index / letters.count + 1)
}

private func toRoman(_ number: Int) -> String {
  guard numbersInLetters.contains(number) else { return "\(number)" }
  var rest = number
  var text = ""
  for (value, numeral) in romanNumerals {
    while rest >= value {
      text += numeral
      rest -= value
    }
  }
  return text
}

private func ordinalSuffix(_ number: Int) -> String {
  if (11...13).contains(number % 100) { return "th" }
  switch number % 10 {
  case 1: return "st"
  case 2: return "nd"
  case 3: return "rd"
  default: return "th"
  }
}

/// Word takes its bullets from the fonts Symbol and Wingdings, which iOS doesn't have. Their characters
/// are in a range without a fixed meaning, so they are replaced by normal characters that look the same.
func replaceSymbols(_ text: String) -> String {
  String(text.map { ("\u{F000}"..."\u{F0FF}").contains($0) ? symbols[$0] ?? "•" : $0 })
}

/// There is no letter for zero, and no Roman numeral above 3999.
private let numbersInLetters = 1...3999

private let romanNumerals = [
  (1000, "M"), (900, "CM"), (500, "D"), (400, "CD"), (100, "C"), (90, "XC"),
  (50, "L"), (40, "XL"), (10, "X"), (9, "IX"), (5, "V"), (4, "IV"), (1, "I"),
]

private let symbols: [Character: Character] = [
  "\u{F02D}": "–",
  "\u{F076}": "❖",
  "\u{F0A7}": "▪",
  "\u{F0A8}": "□",
  "\u{F0D8}": "➢",
  "\u{F0E0}": "→",
  "\u{F0FC}": "✓",
]
