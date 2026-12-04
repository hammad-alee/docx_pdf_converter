# Docx to PDF Converter

A Flutter app for Android and iOS that converts Word documents (`.docx`) to PDF, entirely on the device.

1. Pick a `.docx` file with the system file picker.
2. Check its text before converting.
3. Convert it, with live progress and the option to cancel.
4. Preview, share or save the PDF.

The document is read and the PDF is drawn by native code: Kotlin on Android and Swift on iOS. The app uses no cloud service, remote API or paid SDK.

## Build and run

**Requirements**

| | Version used |
|---|---|
| Flutter | 3.50.0 (Dart 3.14) |
| Android | JDK 17 or newer, Android SDK 37; runs on Android 7.0 (API 24) and later |
| iOS | Xcode 27.2; runs on iOS 15.0 and later |

**Set up**

```bash
git clone https://github.com/hammad-alee/docx_pdf_converter.git
cd docx_pdf_converter
flutter pub get
dart run build_runner build --delete-conflicting-outputs
```

The last command generates `lib/core/di/di.config.dart`, the dependency injection code. It is not in the repository, so the app doesn't compile without this step.

**Run on Android**

```bash
flutter run --release -d <device id>
```

**Run on iOS**

```bash
flutter run -d <simulator id>            # simulator (debug only)
flutter run --release -d <device id>     # iPhone or iPad
```

For a real iPhone, first open `ios/Runner.xcworkspace` in Xcode and choose your team under *Signing & Capabilities*. There are no CocoaPods to install; the plugins use Swift Package Manager.

`flutter devices` lists the device ids. Use a release build to judge the speed.

## Architecture

```
Screen → Provider → Use case → Repository → Data source → Platform channel → Kotlin / Swift
```

| Folder | Content |
|---|---|
| `lib/modules/` | One folder per feature (splash, home, preview), each with its screens, providers and use cases |
| `lib/core/` | Shared code: repository, data source, platform channels, models, errors, routes, theme |
| `android/app/src/main/kotlin/…/document/`, `ios/Runner/Document/` | Read the `.docx` file |
| `android/app/src/main/kotlin/…/pdf/`, `ios/Runner/Pdf/` | Lay out the text, draw the PDF, render pages for the preview |

State is handled with `provider`, dependencies with `get_it` and `injectable`, and routes with `go_router`. `file_picker` and `share_plus` open the system's own file and share screens.

Flutter talks to both platforms through the same three channels:

| Channel | Type | Purpose |
|---|---|---|
| `…/document` | Method | Returns the text of a document |
| `…/conversion` | Event | Converts a document and reports progress. Cancelling the stream stops the conversion |
| `…/pdf_pages` | Method | Returns one PDF page as an image |

The native code reports errors as codes, such as `invalid_document` or `write_failed`. Dart turns them into messages for the user. There are separate messages for damaged files, password-protected files, old `.doc` files, missing files and a full device. A half-written PDF is deleted when a conversion fails or is cancelled.

## How the conversion works

Neither platform has an API that converts Word documents to PDF with their layout intact. A `.docx` file is a ZIP archive of XML files, so the app reads it directly and draws the pages itself. Both platforms follow the same steps:

1. **Read:** stream the XML and build a simple model of paragraphs, tables and pictures, with their styles already worked out.
2. **Layout:** break the text into lines with the platform's own text engine.
3. **Draw:** place the lines, table rows and pictures on pages, and start a new page when one is full.

| Step | Android | iOS |
|---|---|---|
| Open the ZIP | `ZipFile` | A small reader in `ZipArchive.swift`, because iOS has no public API for it |
| Read the XML | `XmlPullParser` | `libxml2`, which is part of iOS |
| Layout text | `StaticLayout` | Core Text |
| Write the PDF | `PdfDocument` | Core Graphics |
| Show PDF pages | `PdfRenderer` | `CGPDFDocument` |

### Why not something simpler?

- **A web view (`WKWebView`) on iOS** can open `.docx` files and print them to PDF. I tried this first with a 500-page document. It took about 5-10 seconds in the simulator, but it blocked the main thread, ignored page breaks (601 pages instead of 500), and lost most table borders, colours and highlights.
- **Android** has no built-in way to open a Word document at all.
- **Cloud services and commercial SDKs** were not allowed.

The cost of this approach is more code, and two versions of it. The Kotlin and Swift files have the same names and structure where possible, so a change on one side is easy to repeat on the other.

### What is supported

- Headings and styles, bold, italic, underline, strikethrough, text size, colour and highlight
- Alignment, indents, line and paragraph spacing
- Bulleted and numbered lists, also nested
- Tables with borders, shading, merged cells, nested tables and repeated header rows
- Pictures, including cropped ones
- Page size, margins and page breaks

### Fonts

A `.docx` file names its fonts but usually doesn't contain them, and Microsoft's fonts can't be shipped with an app. The app includes free fonts whose letters have the same widths, so lines break in nearly the same places: Carlito for Calibri and Caladea for Cambria. On Android it also includes Liberation Sans, Serif and Mono for Arial, Times New Roman and Courier New, which iOS already has. The licences are next to the font files.

## Performance

**How it stays fast and responsive**

- Reading and converting run on native background threads, never on the UI thread.
- The XML is streamed instead of being loaded as a tree.
- Pictures are scaled down to at most 150 pixels per inch before they are drawn.
- Progress is only sent when the percentage changes.
- The text preview and the PDF preview only build the parts that are on screen.

**How it was measured**

The app times each conversion, from the tap on *Convert to PDF* until the PDF is saved, and shows the result in the dialog. This includes reading the document. Each time below is the middle one of three runs in a release build.

| Device | Document | Time |
|---|---|---|
| POCO Pad (Android 16) | 500 pages, text and headings, 295 KB | **Under 10 seconds** |
| iPhone 18 Pro simulator (iOS 27) | 500 pages, text and headings, 295 KB | **Under 12-15 seconds** |

The target was 500 pages in less than a minute.

## Assumptions and limitations

**Assumptions**

- Only `.docx` is supported. The old `.doc` format and password-protected files are rejected with a message.
- The preview before converting shows the text with headings, bold, italic and list labels. The full layout is visible in the PDF preview.
- Word calculates pages each time it opens a file and doesn't store them exactly. The PDF can therefore have slightly different page breaks than Word. The text preview uses the page breaks Word last saved, so its page numbers can differ from the PDF.

**Not supported**

- Headers, footers and page numbers
- Different page sizes or orientations in one document: the settings of the last section are used for every page
- Charts, shapes and EMF/WMF pictures (an unreadable picture becomes a grey box)
- Text flowing around a picture: floating pictures are placed in the line of text
- Custom tab stops and paragraph borders
- Dashed and double table borders, which are drawn as single lines
- Fonts other than the ones above or on the device, such as Aptos: a default font is used, so lines can break differently

The app is portrait only.

## Use of AI

I used Claude Code (Anthropic) throughout this project:

- **Planning:** comparing ways to convert the document on each platform, and testing the `WKWebView` option.
- **Code:** it wrote most of the native Kotlin and Swift code.
- **Testing:** it created the sample Word documents, compared the output of both platforms and ran the app in simulators.
- **Documentation:** it drafted this README.

I set up the project's architecture, decided what to build and in which order, wrote most of the flutter part including screens, providers, usecases, repository, data source, platform channels, utility codes, reviewed the native code and adjusted the code and organize files, tested on a real Android tablet and handle all commits, PRs and other git part.
