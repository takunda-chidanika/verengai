# Verengai

**Read. Remember. Continue.**

A simple, private and distraction-free PDF reader for Android, built for students and researchers
who read on a phone. Its one defining promise is continuity: close the app, come back days later,
and land on the exact page, scroll position, zoom and theme you left.

Everything works offline. Nothing is uploaded, no account is required, and there are no adverts.

Built against [Verengai_BRD.md](Verengai_BRD.md). See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
for the design and [docs/TRACKER.md](docs/TRACKER.md) for build progress.

## What it does

- **Import** PDFs from the file picker or straight from another app's share sheet - WhatsApp,
  Gmail, Files, a browser - via "Open with Verengai".
- **Read** with continuous or single-page layout, vertical or sideways, pinch and double-tap zoom,
  fit width and fit page, full screen, and controls that get out of the way until you tap.
- **Resume** exactly: page, scroll offset, zoom, theme, page mode and orientation, per document.
- **Organise** into nested folders, with five shelves, five sort orders and search.
- **Mark up** with bookmarks, page notes, and highlights or underlines in four colours.
- **Search inside** a document, with a result list that jumps straight to the match.
- **Track** progress, reading time, pages read, documents completed and a reading streak.
- **Silence notifications** while a document is open, if you turn it on and grant the access.

## Building

Requires Flutter 3.47 or newer and the Android SDK.

```bash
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

## Design notes

Three decisions explain most of the codebase.

**One optional special access, and no permissions otherwise.** Importing, reading and everything
else need no Android permission at all - the picker, share sheet and app-private storage between
them cover it. The single exception is opt-in: silencing notifications while reading requires Do Not
Disturb access, granted once in system settings. It is off by default, the app is fully usable
without it, it sets priority mode rather than total silence so alarms still fire, and the previous
setting is restored when you leave the reader - including at the next launch if the app was killed
while holding it.

**Imported PDFs are copied, not referenced.** A share from Gmail or WhatsApp arrives as a
`content://` URI whose read permission dies with the receiving activity, and a document picked
through the system picker can vanish when its owning app clears data. Copying into app-private
storage also means no storage permission is needed on any Android version. Files are named by the
SHA-256 of their contents, which makes importing the same paper twice a no-op.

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

Built as an MTech project. Not currently licensed for redistribution.
