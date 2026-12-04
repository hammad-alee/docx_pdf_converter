import Foundation

/// Reads files from a ZIP archive, because iOS has no public API for that.
///
/// A ZIP ends with a list of its files (the "central directory"), which says where the data of each file is.
struct ZipArchive {
  private let data: Data
  private var entries: [String: Entry] = [:]

  private struct Entry {
    let method: Int
    let compressedSize: Int
    let headerOffset: Int
  }

  init(url: URL) throws {
    // Mapping the file means that only the parts that are used take up memory.
    data = try Data(contentsOf: url, options: .mappedIfSafe)
    try readDirectory()
  }

  /// Returns the content of a file, or nil if the archive doesn't contain it.
  func read(_ name: String) throws -> Data? {
    guard let entry = entries[name] else { return nil }

    // The name and extra fields in front of the data can differ in length from those in the directory.
    let nameLength = try number(at: entry.headerOffset + 26, bytes: 2)
    let extraLength = try number(at: entry.headerOffset + 28, bytes: 2)
    let start = entry.headerOffset + 30 + nameLength + extraLength
    guard start + entry.compressedSize <= data.count else { throw DocxError.invalidDocument }
    let content = data.subdata(in: start..<start + entry.compressedSize)

    switch entry.method {
    case Self.stored: return content
    case Self.deflated: return try (content as NSData).decompressed(using: .zlib) as Data
    default: throw DocxError.invalidDocument
    }
  }

  private mutating func readDirectory() throws {
    // The end record is the last thing in the file, but a comment can follow it.
    let searchStart = max(0, data.count - Self.endRecordSize - Self.maxCommentSize)
    guard let end = data.range(of: Self.endRecordSignature, options: .backwards, in: searchStart..<data.count) else {
      throw DocxError.invalidDocument
    }
    let entryCount = try number(at: end.lowerBound + 10, bytes: 2)
    var position = try number(at: end.lowerBound + 16, bytes: 4)

    for _ in 0..<entryCount {
      let nameLength = try number(at: position + 28, bytes: 2)
      let extraLength = try number(at: position + 30, bytes: 2)
      let commentLength = try number(at: position + 32, bytes: 2)
      let nameStart = position + Self.directoryEntrySize
      guard nameStart + nameLength <= data.count else { throw DocxError.invalidDocument }

      let name = String(decoding: data[nameStart..<nameStart + nameLength], as: UTF8.self)
      entries[name] = Entry(
        method: try number(at: position + 10, bytes: 2),
        compressedSize: try number(at: position + 20, bytes: 4),
        headerOffset: try number(at: position + 42, bytes: 4)
      )
      position = nameStart + nameLength + extraLength + commentLength
    }
  }

  /// Numbers in a ZIP start with their lowest byte.
  private func number(at offset: Int, bytes: Int) throws -> Int {
    guard offset + bytes <= data.count else { throw DocxError.invalidDocument }
    return (0..<bytes).reduce(0) { $0 | Int(data[offset + $1]) << (8 * $1) }
  }

  private static let stored = 0
  private static let deflated = 8
  private static let endRecordSignature = Data([0x50, 0x4B, 0x05, 0x06])
  private static let endRecordSize = 22
  private static let maxCommentSize = 65_535
  private static let directoryEntrySize = 46
}
