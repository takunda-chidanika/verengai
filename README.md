# Verengai

**Read. Remember. Continue.**

Verengai is a free, open-source PDF reader for Android that always remembers where you stopped.

## Architecture

Everything runs on the phone. There is no server and no account: Verengai receives PDFs from other
apps, keeps them in its own folder in phone storage, and can silence notifications while you read if
you allow it.

<p align="center">
  <a href="docs/c4/01-context.png"><img src="docs/c4/01-context.gif" width="640" alt="C4 system context diagram: a reader uses Verengai, which exchanges PDFs with other Android apps, keeps PDFs and a copy of the reading data in phone storage, and silences notifications through Android Do Not Disturb"></a>
  <br><sub>C4 level 1, system context. Select it for the full-size version.</sub>
</p>

[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) covers the internal design in detail.

## About

Long PDFs are hard to read on a phone. You lose your place, the files scatter across downloads and
chats, and many readers get in the way with adverts, accounts and clutter.

Verengai is built around one promise: **close a book, come back days later, and carry on from the
same page, scroll position, zoom and theme.** Around that it gives you a tidy library, comfortable
themes that open in warm sepia by default, and simple tools for marking up what you read.

- **Private.** Your documents stay on your device. Nothing is uploaded and there is no account.
- **Offline.** Everything works without a connection.
- **Distraction-free.** No adverts, and the controls stay hidden until you tap.
- **Yours.** Documents live in an ordinary folder you can open, and your PDFs are never modified.

It is made for students, researchers and anyone else who reads books, papers or notes on a phone.

The requirements are in [Verengai_BRD.md](Verengai_BRD.md), the design in
[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) and the build progress in
[docs/TRACKER.md](docs/TRACKER.md).

## Screenshots

<table>
  <tr>
    <td width="50%"><img src="screenshots/reader-sepia.jpeg" alt="A book open in the Sepia theme, full screen"><br><sub>A book open in the Sepia theme, full screen</sub></td>
    <td width="50%"><img src="screenshots/reader-menu.jpeg" alt="Reader menu: fit page, fit width, go to page, notes"><br><sub>Reader menu: fit page, fit width, go to page, notes</sub></td>
  </tr>
  <tr>
    <td width="50%"><img src="screenshots/reading-theme.jpeg" alt="Reading themes, set per document"><br><sub>Reading themes, set per document</sub></td>
    <td width="50%"><img src="screenshots/layout-and-screen.jpeg" alt="Page layout, brightness and orientation"><br><sub>Page layout, brightness and orientation</sub></td>
  </tr>
  <tr>
    <td width="50%"><img src="screenshots/settings-storage.jpeg" alt="Documents stay in a folder on the device"><br><sub>Documents stay in a folder on the device</sub></td>
    <td width="50%"><img src="screenshots/settings-backup.jpeg" alt="Export and restore reading data"><br><sub>Export and restore reading data</sub></td>
  </tr>
</table>

## What it does

- **Import** PDFs from the file picker or straight from another app's share sheet - WhatsApp,
  Gmail, Files, a browser - via "Open with Verengai".
- **Read** with continuous or single-page layout, pinch and double-tap zoom,
  fit width and fit page, light, dark, sepia and night themes, full screen, and controls that get out of the way until you tap.
- **Resume** exactly: page, scroll offset, zoom, theme, page mode and orientation, per document.
- **Organise** into nested folders, with five shelves, five sort orders and search.
- **Mark up** with bookmarks, page notes, and highlights or underlines in eight colours.
- **Search inside** a document, with a result list that jumps straight to the match.
- **Track** progress, reading time, pages read, documents completed and a reading streak.
- **Silence notifications** while a document is open, if you turn it on and grant the access.

## Building

Requires Flutter 3.47 or newer and the Android SDK.

```bash
git clone https://github.com/takunda-chidanika/verengai.git
cd verengai
flutter pub get
dart run build_runner build      # drift's generated database code
flutter run
```

The **first** Gradle build downloads the PDFium native libraries, so it needs a network connection
and takes noticeably longer than later ones. Afterwards everything is cached in `~/.gradle`.

### Release builds

`flutter build apk --release` works on a fresh clone, signed with the debug key. To sign properly,
copy `android/key.properties.example` to `android/key.properties` and point it at a keystore. That
file and the keystore are gitignored and must stay that way - losing the keystore means never being
able to update an installed copy again.

`tool/build_apk.sh` runs the release build and keeps a copy named after the `version:` in
`pubspec.yaml`, such as `dist/verengai-1.0.0-build1.apk`, so earlier builds are not overwritten.
Extra flags pass through to `flutter build apk`; `--split-per-abi` gives one APK per ABI. Bump the
version before each release. Android refuses to update an installed copy unless the build number
goes up.

## Repository

Runs on Android 7.0 (API 24) and newer. Written in Flutter, with
[pdfrx](https://pub.dev/packages/pdfrx) (PDFium) for rendering,
[drift](https://pub.dev/packages/drift) (SQLite) for storage,
[Riverpod](https://pub.dev/packages/flutter_riverpod) for state and
[go_router](https://pub.dev/packages/go_router) for navigation.

| Path | Contents |
|---|---|
| `lib/app` | App shell, startup and routes |
| `lib/core` | Themes, shared widgets, utilities and Android platform channels |
| `lib/data` | Database, file storage and repositories |
| `lib/domain` | Models and the reading, highlight, sync and backup logic |
| `lib/features` | Screens: home, library, import, document, reader, statistics, settings |
| `drift_schemas` | Exported database schemas, used by the migration tests |
| `test` | Unit and widget tests |
| `tool` | Release build and branding scripts |
| `docs` | [Architecture](docs/ARCHITECTURE.md), [evaluation](docs/EVALUATION.md) and [build tracker](docs/TRACKER.md) |

Found a bug or have a suggestion?
[Open an issue](https://github.com/takunda-chidanika/verengai/issues).

## Design notes

Three decisions explain most of the codebase.

**Your documents live in a folder you can open.** Everything sits in `Verengai` at the top of
internal storage, next to `Download` and `Documents`, arranged into the same folders you see in the
app. One copy of each file, under its own name. Drop a PDF in with a file manager and it appears in
the library; move one and the app follows it; delete one and the app says so rather than quietly
losing your notes. Uninstalling no longer takes your documents with it.

A top-level folder like that needs **All files access**, which Android grants on a system screen.
It is the app's one significant permission and it exists so the library is somewhere you control
rather than somewhere only the app can reach. The second, entirely optional, is Do Not Disturb
access for silencing notifications while reading - off by default, priority mode rather than total
silence so alarms still fire, and always restored when you leave the reader.

**Imports move rather than copy**, so there is only ever one copy of a file. A move verifies the
written file before removing the original, because that original may be the only copy you have.
Files are matched by the SHA-256 of their contents, which makes importing the same paper twice a
no-op and lets the app recognise a file you have moved or renamed yourself.

**Reading position is stored as a fraction, not an offset.** A page number plus a fraction of the
page, plus zoom as a multiple of fit-width. Absolute layout coordinates shift when the device
rotates or the page mode changes, so an absolute offset restores to the wrong place; "a third of the
way down page 47 at 1.25x fit-width" means the same thing on any screen.

**Highlights are painted, never written.** They are stored as rectangles in PDF user space, which is
intrinsic to the page and therefore unchanged by zoom or rotation, and drawn over the rendered page
on every frame. The source PDF is never modified.

## Tests

```bash
flutter test
```

The suite covers the parts where a bug is invisible in the UI: the capture and restore arithmetic
against synthetic layouts, highlight geometry and hit-testing, the reading-time accrual against a
fake clock, streak edge cases including a clock change, document status transitions, the folder
cycle guard, and the metadata backup round trip.

## On-device checks

Some behaviour can only be confirmed on hardware. These are outstanding:

| Check | Covers |
|---|---|
| Resume matrix: back, home, lock, task-kill, "Don't keep activities", rotation, reinstall | Gate 3 |
| Share matrix: Gmail, WhatsApp, Files, Chrome, each from a cold and a warm start | Gate 4 |
| Highlight repaint at three zoom levels and after rotation; selection gestures | Gate 5 |
| A 1000-page text PDF and a large scanned PDF; memory in `adb logcat` | Gate 7 |
| Truncated PDF, non-PDF renamed `.pdf`, password-protected PDF | Gate 7 |

## Licence

Released under the [MIT License](LICENSE).

The book cover visible in the screenshots belongs to its publisher and is not covered by it.
