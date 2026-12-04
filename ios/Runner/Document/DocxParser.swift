import Foundation

/// Reads the text of a .docx file, with its formatting.
///
/// A .docx is a ZIP of XML files ("parts").
struct DocxParser {
  /// Returns the content of the file, or throws a `DocxError`.
  func parse(_ url: URL) throws -> DocxDocument {
    guard FileManager.default.fileExists(atPath: url.path) else { throw DocxError.fileNotFound }
    do {
      if try isOleFile(url) { throw DocxError.protectedOrLegacy }
      return try readDocument(ZipArchive(url: url))
    } catch let error as DocxError {
      throw error
    } catch {
      throw DocxError.invalidDocument
    }
  }

  /// Password-protected documents and old .doc files are OLE containers instead of ZIPs.
  private func isOleFile(_ url: URL) throws -> Bool {
    let file = try FileHandle(forReadingFrom: url)
    defer { try? file.close() }
    return try file.read(upToCount: Self.oleSignature.count) == Self.oleSignature
  }

  private func readDocument(_ zip: ZipArchive) throws -> DocxDocument {
    guard let documentPart = try findPart(in: zip, relatedTo: Self.packageRoot, type: "officeDocument") else {
      throw DocxError.invalidDocument
    }
    func readRelated<T>(_ type: String, _ read: (XmlReader) -> T) throws -> T? {
      guard let part = try findPart(in: zip, relatedTo: documentPart, type: type) else { return nil }
      return try readXml(part, in: zip, read)
    }

    let numbering = try readRelated("numbering", ListNumbering.init) ?? ListNumbering()
    let themeFonts = try readRelated("theme", ThemeFonts.init) ?? ThemeFonts()
    let styles = try readRelated("styles") { DocxStyles($0, numbering: numbering, themeFonts: themeFonts) } ?? DocxStyles()
    let images = try relationships(of: documentPart, in: zip).filter { $0.type == "image" }
    let imageParts = Dictionary(images.compactMap { image in image.part.map { (image.id, $0) } }) { first, _ in first }

    let pages = PageCounter()
    let body = try readXml(documentPart, in: zip) { reader in
      let body = BodyReader(reader, styles: styles, numbering: numbering, pages: pages, imageParts: imageParts)
      try body.read()
      return body
    }
    guard let body else { throw DocxError.invalidDocument }

    // No page breaks can mean a single page, or an app that doesn't store them.
    let isPageCountKnown = try pages.page > 1 || readSavedPageCount(zip) == 1
    return DocxDocument(blocks: body.blocks, pageCount: isPageCountKnown ? pages.page : nil, pageSetup: body.pageSetup)
  }

  /// Reads the page count from the document's properties, where Word stores it when saving.
  private func readSavedPageCount(_ zip: ZipArchive) throws -> Int? {
    guard let part = try findPart(in: zip, relatedTo: Self.packageRoot, type: "extended-properties") else { return nil }
    let pageCount = try readXml(part, in: zip) { reader in
      var pageCount: Int?
      reader.moveToRoot()
      reader.forEachChild {
        if reader.name == "Pages" { pageCount = Int(reader.readText().trimmingCharacters(in: .whitespacesAndNewlines)) }
      }
      return pageCount
    }
    return pageCount ?? nil
  }

  /// A link from one part to another. `part` is nil if it leads outside the document, such as to a website.
  private struct Relationship {
    let id: String
    let type: String
    let part: String?
  }

  /// Finds the part that `sourcePart` links to with the given relationship type.
  ///
  /// Part names are not fixed (some apps write word/document2.xml), so they have to be looked up.
  private func findPart(in zip: ZipArchive, relatedTo sourcePart: String, type: String) throws -> String? {
    try relationships(of: sourcePart, in: zip).first { $0.type == type }?.part
  }

  private func relationships(of sourcePart: String, in zip: ZipArchive) throws -> [Relationship] {
    let source = URL(fileURLWithPath: "/" + sourcePart)
    let folder = sourcePart.isEmpty ? source : source.deletingLastPathComponent()
    let fileName = sourcePart.isEmpty ? "" : source.lastPathComponent
    let relationshipsPart = String(folder.appendingPathComponent("_rels/\(fileName).rels").path.dropFirst())

    let relationships = try readXml(relationshipsPart, in: zip) { reader in
      var relationships: [Relationship] = []
      reader.moveToRoot()
      reader.forEachChild {
        // Targets are relative to the folder of the source part, unless they start with a slash.
        let target = URL(fileURLWithPath: reader.attribute("Target") ?? "", relativeTo: folder).standardizedFileURL
        relationships.append(
          Relationship(
            id: reader.attribute("Id") ?? "",
            type: (reader.attribute("Type") ?? "").components(separatedBy: "/").last ?? "",
            part: reader.attribute("TargetMode") == "External" ? nil : String(target.path.dropFirst())
          )
        )
      }
      return relationships
    }
    return relationships ?? []
  }

  /// Runs `read` on the named part, or returns nil if the ZIP doesn't contain it.
  private func readXml<T>(_ part: String, in zip: ZipArchive, _ read: (XmlReader) throws -> T) throws -> T? {
    guard let data = try zip.read(part) else { return nil }
    let reader = XmlReader(data)
    let result = try read(reader)
    if reader.hasFailed { throw DocxError.invalidDocument }
    return result
  }

  private static let packageRoot = ""
  private static let oleSignature = Data([0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1])
}
