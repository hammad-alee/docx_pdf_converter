package com.aichsoft.docx_pdf_converter.document

/** Writes [number] in one of Word's number formats. Formats of other languages become normal digits. */
internal fun formatNumber(number: Int, format: String): String = when (format) {
    "none" -> ""
    "decimalZero" -> number.toString().padStart(2, '0')
    "lowerLetter" -> toLetters(number)
    "upperLetter" -> toLetters(number).uppercase()
    "lowerRoman" -> toRoman(number).lowercase()
    "upperRoman" -> toRoman(number)
    "ordinal" -> number.toString() + ordinalSuffix(number)
    else -> number.toString()
}

/** After "z" come "aa", "bb" and so on. */
private fun toLetters(number: Int): String {
    if (number !in NUMBERS_IN_LETTERS) return number.toString()
    val letter = 'a' + (number - 1) % LETTER_COUNT
    return letter.toString().repeat((number - 1) / LETTER_COUNT + 1)
}

private fun toRoman(number: Int): String {
    if (number !in NUMBERS_IN_LETTERS) return number.toString()
    return buildString {
        var rest = number
        ROMAN_NUMERALS.forEach { (value, numeral) ->
            while (rest >= value) {
                append(numeral)
                rest -= value
            }
        }
    }
}

private fun ordinalSuffix(number: Int): String = when {
    number % 100 in 11..13 -> "th"
    number % 10 == 1 -> "st"
    number % 10 == 2 -> "nd"
    number % 10 == 3 -> "rd"
    else -> "th"
}

/**
 * Word takes its bullets from the fonts Symbol and Wingdings, which Android doesn't have. Their characters
 * are in a range without a fixed meaning, so they are replaced by normal characters that look the same.
 */
internal fun replaceSymbols(text: String): String =
    text.map { if (it in SYMBOL_FONT_RANGE) SYMBOLS[it] ?: '•' else it }.joinToString("")

private const val LETTER_COUNT = 26

/** There is no letter for zero, and no Roman numeral above 3999. */
private val NUMBERS_IN_LETTERS = 1..3999

private val ROMAN_NUMERALS = listOf(
    1000 to "M", 900 to "CM", 500 to "D", 400 to "CD", 100 to "C", 90 to "XC",
    50 to "L", 40 to "XL", 10 to "X", 9 to "IX", 5 to "V", 4 to "IV", 1 to "I",
)

private val SYMBOL_FONT_RANGE = ''..''

private val SYMBOLS = mapOf(
    '' to '–',
    '' to '❖',
    '' to '▪',
    '' to '□',
    '' to '➢',
    '' to '→',
    '' to '✓',
)
