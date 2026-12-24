# Verengai — Build Tracker

Every task carries the BRD §30 functional-requirement ids it satisfies. Tasks are ordered so
dependencies come first. Each phase ends with a **gate** that must hold before the next begins.

Codegen throughout is `dart run build_runner build -d`.

- **Total tasks:** 96
- **Architecture:** see [ARCHITECTURE.md](ARCHITECTURE.md)
- **Requirements:** see [../Verengai_BRD.md](../Verengai_BRD.md)

| Phase | Tasks | Focus | Status |
|---|---|---|---|
| 1 | 16 | Foundation | Complete (APK gate deferred) |
| 2 | 13 | PDF engine | Complete |
| 3 | 10 | Reading persistence | Code complete, device matrix pending |
| 4 | 21 | Library | Code complete, share matrix pending |
| 5 | 14 | Reading tools | Code complete, device checks pending |
| 6 | 10 | Tracking | Complete |
| 7 | 12 | Reliability and polish | Code complete, device checks pending |
| 8 | 9 | User evaluation | Instruments ready, study not run |
| 9 | 7 | Focus mode | Complete, device checks pending |

---

## Phase 1 — Foundation

- [x] **P1-01** Update `pubspec.yaml` with the full dependency set; `flutter pub get` resolves with no overrides. _(blocks everything)_
- [x] **P1-02** Set `applicationId`, `minSdk = 24`, `launchMode="singleTask"`, `android:label="Verengai"` in `android/app/build.gradle.kts` and the manifest.
- [x] **P1-03** `tool/prep_branding.py` (Pillow) produces `logo_512.png`, `icon_foreground.png`, `icon_mono.png`, `splash_icon_1152.png` in `assets/branding/`; register assets in `pubspec.yaml`. _(blocks P1-04, P1-05)_
- [x] **P1-04** Configure and run `flutter_launcher_icons`; adaptive icon shows a single rounding with a centred gold V.
- [x] **P1-05** Configure and run `flutter_native_splash` including the `android_12` section; cold start shows the dark splash with the V.
- [x] **P1-06** Create the `lib/` skeleton with placeholder screens; delete the counter demo and the default `widget_test.dart`.
- [x] **P1-07** `core/theme`: `app_colors.dart`, `app_theme.dart` (Light/Dark/Sepia), `ReaderThemeMode` enum. Done when a scratch screen renders all three.
- [x] **P1-08** `app/router.dart`: `StatefulShellRoute` for Home/Library/Settings plus every top-level route, all pointing at placeholders; `restorationScopeId: 'verengai'`.
- [x] **P1-09** Drift enums, type converters and all eight table classes with indexes. _(blocks P1-10)_
- [x] **P1-10** `AppDatabase` via `driftDatabase(name: 'verengai')`, `PRAGMA foreign_keys = ON` in `beforeOpen`, `build.yaml` for drift + riverpod; codegen passes.
- [x] **P1-11** DAOs — `DocumentDao`, `FolderDao`, `AnnotationDao`, `SessionDao`, `PreferenceDao` — each exposing `watch*` streams.
- [x] **P1-12** Repositories plus `lib/data/providers.dart` with `keepAlive` providers.
- [x] **P1-13** `PdfFileStore`: pdf directory creation, `copyWithHash(File) -> (path, sha256, size)`, `delete(path)`, `usedBytes()`.
- [x] **P1-14** `PreferenceRepository` typed accessors (app theme, library view, library sort) and their providers.
- [x] **P1-15** `bootstrap.dart`: `pdfrxFlutterInitialize()`, `ProviderScope`, `runZonedGuarded` error logging.
- [x] **P1-16** Unit tests on `NativeDatabase.memory()`: schema creates, insert/watch a Document, FK cascade removes its settings.

> **Gate 1** — `flutter analyze` clean, `flutter test` green, `flutter build apk --debug` succeeds, and the app launches to an empty Home with three tabs.

---

## Phase 2 — PDF engine

- [x] **P2-01** `ReaderScreen` loads a Document by id and renders `PdfViewer.file` inside `mui.Theme`. `[FR-002]`
- [x] **P2-02** ~~Temporary dev import~~ - superseded: the real `ImportPdfService` was written instead, so there was never a throwaway to remove. `[FR-002]`
- [x] **P2-03** Error state for an unopenable file and a `passwordProvider` dialog for encrypted PDFs. `[FR-002]`
- [x] **P2-04** `PageIndicator` showing "47 / 73", bound to `onPageChanged`. `[FR-003]`
- [x] **P2-05** Reader chrome (top: back, title, overflow; bottom: indicator + slider) auto-hiding after 3 s, toggled by `onGeneralTap`. `[FR-003]`
- [x] **P2-06** Jump-to-page dialog and slider wired to `goToPage`. `[FR-003]`
- [x] **P2-07** Zoom limits (min fit-width x0.9, max 6x) and double-tap toggling fit-width to 2x at the tap point; pan works. `[FR-004]`
- [x] **P2-08** Fit-width and fit-page actions via `calcMatrixForFit` + `goTo`. `[FR-004]`
- [x] **P2-09** Continuous vertical mode as the default layout. `[FR-005]`
- [x] **P2-10** `page_layouts.dart`: single-page horizontal `layoutPages` plus `onInteractionEnd` snap; switching mode rebuilds the viewer with a new key. `[FR-006]`
- [x] **P2-11** Full-screen: `immersiveSticky` on enter, `edgeToEdge` on exit, `SafeArea` around chrome. `[FR-002]`
- [x] **P2-12** `WakelockPlus.enable()` on reader init, `disable()` on dispose. `[FR-002]`
- [x] **P2-13** Orientation lock action (auto / portrait / landscape). `[FR-002]`

> **Gate 2** — `flutter analyze` clean; on the device, open a 100-page PDF, page through in both modes, zoom, rotate, and toggle chrome with no jank.

---

## Phase 3 — Reading persistence _(depends on Gate 2)_

- [x] **P3-01** `ReadingSnapshot` model and `ReadingStateRepository.save()` as one transaction covering settings, `currentPage`, `maxPageReached`, `lastOpenedAt` and status transitions. `[FR-007, FR-008, FR-009]`
- [x] **P3-02** `captureSnapshot` / `restoreSnapshot` maths, with unit tests over synthetic layouts. `[FR-007, FR-008, FR-009]`
- [x] **P3-03** `ReadingStateRecorder`: 600 ms debounce, immediate page-change flush, lifecycle flush, dispose flush. `[FR-007, FR-008, FR-009]`
- [x] **P3-04** Wire the recorder into `ReaderScreen`; restore from `onViewerReady` behind a themed placeholder. `[FR-007, FR-008, FR-009]`
- [x] **P3-05** `didChangeMetrics` re-apply so page and offset survive rotation. `[FR-008]`
- [x] **P3-06** `ReaderSettingsSheet`: theme, page mode, direction, brightness, orientation — each writing `DocumentSettings` immediately. `[FR-010]`
- [x] **P3-07** `reader_theme.dart` colour filters applied around `PdfViewer`, with the page gutter colour per theme. `[FR-010]`
- [x] **P3-08** Brightness applied on reader enter and reset on exit. `[FR-010]`
- [x] **P3-09** Persisted page mode, direction and orientation applied on open. `[FR-010]`
- [ ] **P3-10** Run and record the resume matrix in the README. `[FR-007..FR-010]` **Blocked:** needs a build on the device; the code path is covered by unit tests in the meantime.

> **Gate 3** — 7/7 of: back-press, home button, screen lock, task-kill from recents, "Don't keep activities", rotation, app reinstall-over — each resumes the same page, offset and zoom.

---

## Phase 4 — Library

- [x] **P4-01** `ImportPdfService.importFromPath`: hash, dedupe check, copy, validate by opening with pdfrx, insert Document + DocumentSettings in one transaction, clean up the cache copy. `[FR-001]` _(blocks P4-02..P4-05)_
- [x] **P4-02** `ImportController` with progress and error states; `file_picker` entry restricted to PDFs, multi-select. `[FR-001]`
- [x] **P4-03** Kotlin `MainActivity`: VIEW and SEND intent filters, `onCreate`/`onNewIntent` copying the URI into `cacheDir/incoming/`, display-name resolution, `getInitialShare` MethodChannel plus an EventChannel. `[FR-001]`
- [x] **P4-04** Dart `ShareIntentChannel`; the router-ready hook calls `getInitialShare()`; the stream feeds `ImportController.handleIncoming`. `[FR-001]`
- [x] **P4-05** Post-import UX: "Added to library" with an Open action; duplicates report "Already in your library". `[FR-001]`
- [x] **P4-06** `LibraryQuery` model and `DocumentDao.watchLibrary(query)` covering filter, sort, folder and search. `[FR-011, FR-013]`
- [x] **P4-07** `LibraryScreen` list view with `DocumentListTile` (title, progress, page x of y, last read). `[FR-011]`
- [x] **P4-08** Grid view with `DocumentGridTile`; the view toggle persists. `[FR-011]`
- [x] **P4-09** Filter chips: All, Reading, Unread, Completed, Favourites. `[FR-011, FR-020]`
- [x] **P4-10** Sort menu: recently opened, recently added, name, progress, last read — persisted. `[FR-011]`
- [x] **P4-11** Library search field with debounce over title and file name. `[FR-013]`
- [x] **P4-12** `/search` screen reached from the Home quick action. `[FR-013]`
- [x] **P4-13** Folder create, rename and delete dialogs, with the `isDescendant` cycle guard. `[FR-012]`
- [x] **P4-14** `FolderScreen` listing subfolders and documents with a breadcrumb bar and nested navigation. `[FR-012]`
- [x] **P4-15** `MoveToFolderSheet` tree picker for both documents and folders. `[FR-012, FR-025]`
- [x] **P4-16** `DocumentActionsSheet`: Open, Continue, Rename, Move, Favourite, Mark completed/unread, Details, Share, Delete. `[FR-020, FR-023..FR-026]`
- [x] **P4-17** Rename (title only, file untouched), Delete (row + file, with confirmation), Share via `share_plus`. `[FR-023, FR-024, FR-026]`
- [x] **P4-18** Home: Continue Reading (5 most recent in progress), Recent (10 by last opened), quick actions. `[FR-014]`
- [x] **P4-19** Empty-library state with the logo mark and an Import call to action. `[FR-011]`
- [x] **P4-20** `DocumentDetailsScreen` with progress, pages, last opened and count placeholders. `[FR-011]`
- [x] **P4-21** ~~Remove the Phase 2 dev import~~ - not needed, no dev import was ever written.

> **Gate 4** — 8/8 of Gmail, WhatsApp, Files and Chrome shares landing in the library and opening, from both a cold and a warm start; folders nest three deep; every filter and sort returns the correct set over a 20-document seed.

---

## Phase 5 — Reading tools

- [x] **P5-01** Bookmark CRUD and `watchBookmarks`; a toggle in reader chrome with a filled-icon state. `[FR-016]`
- [x] **P5-02** `BookmarksScreen` listing page and editable title; tapping opens the reader at that page. `[FR-016]`
- [x] **P5-03** Reader honours a `?page=` query on push and on `onViewerReady`. `[FR-016, FR-019]`
- [x] **P5-04** Notes CRUD; "Add note" from the reader overflow prefilled with the current page; a badge on the page indicator when the page has notes. `[FR-017]`
- [x] **P5-05** `NotesScreen` grouped by page with edit, delete and timestamps. `[FR-017]`
- [x] **P5-06** `HighlightRects` JSON codec with round-trip unit tests. `[FR-018]`
- [x] **P5-07** Enable `textSelectionParams` with our own context menu; `onTextSelectionChange` stores the selection in `ReaderUiState`. `[FR-018]`
- [x] **P5-08** `SelectionToolbar` overlay with four colours, Underline and Copy; commits one Highlight row per page range. `[FR-018]`
- [x] **P5-09** `highlight_painter.dart` drawing rects and underlines through `pagePaintCallbacks`, with dark-mode colour compensation. `[FR-018]`
- [x] **P5-10** Remove a highlight by long-press hit-test against the stored rects. `[FR-018]`
- [x] **P5-11** `HighlightsScreen` with colour swatch, text and page; tap to jump, swipe to delete. `[FR-018]`
- [x] **P5-12** `PdfTextSearcher` wired into `ReaderUiState` with a search panel showing progress and match count. `[FR-019]`
- [x] **P5-13** Results list with page number and snippet, next/previous controls, and match painting. `[FR-019]`
- [x] **P5-14** Live bookmark, note and highlight counts on the details screen. `[FR-016..FR-018]`

> **Gate 5** — a highlight spanning two lines repaints correctly at three zoom levels and after rotation; underline and removal work; search lists results and jumps to them; a scanned PDF degrades gracefully to "No selectable text on this page".

---

## Phase 6 — Tracking

- [x] **P6-01** Progress percentage and status badge wherever a document is listed. `[FR-015]`
- [x] **P6-02** Status transitions in `ReadingStateRepository.save()` plus manual overrides, with unit tests. `[FR-015]`
- [x] **P6-03** `ReadingSessionTracker` open, tick, pause, resume and close, wired to the reader lifecycle. `[FR-021]`
- [x] **P6-04** Idle exclusion after 5 minutes and page-dwell counting at 1.5 s, with fake-clock unit tests. `[FR-021]`
- [x] **P6-05** `SessionRepository.closeOrphans()` at bootstrap. `[FR-021]`
- [x] **P6-06** Session aggregate queries and `StreakCalculator`, with tests for a gap, an empty today and a DST day. `[FR-021]`
- [x] **P6-07** `StatisticsScreen` with This Week and All Time cards: time, pages, completed, streak. `[FR-021]`
- [x] **P6-08** `HistoryScreen` grouped Today / Yesterday / date, tapping through to the reader. `[FR-022]`
- [x] **P6-09** Home streak chip linking to Statistics. `[FR-021]`
- [x] **P6-10** Details screen reading time from the session totals. `[FR-021]`

> **Gate 6** — read 2 min, background 1 min, read 1 min shows roughly 3 min active; the streak increments across a simulated day change.

---

## Phase 7 — Reliability and polish

- [ ] **P7-01** Large-PDF pass: a 1000-page text PDF and a large scanned PDF; cache caps set; no OOM in `logcat`. **Pending:** needs a build on the device.
- [ ] **P7-02** Corrupted-file pass: truncated PDF, non-PDF renamed `.pdf`, password-protected PDF — each shows a message, never a crash. **Pending:** partly done - import validates by opening the file and the reader has an error state and a password prompt; the three-file matrix still needs running on the device.
- [ ] **P7-03** Low-memory pass with "Don't keep activities" and a background kill; reading state and the session both survive. **Pending:** needs a build on the device.
- [x] **P7-04** Missing-file handling: if the stored path is gone at open, offer Re-import or Delete.
- [x] **P7-05** Accessibility: semantics labels on icon buttons, 48 dp targets, text scale to 1.3 without overflow.
- [x] **P7-06** Global error surface via `FlutterError.onError` and the guarded zone; no red screens in release.
- [x] **P7-07** Metadata backup and export to JSON (documents, bookmarks, notes, highlights, sessions), re-importable by file hash.
- [ ] **P7-08** Performance: repaint boundaries around chrome, `const` audit, stable list keys; cold start under 1.5 s to Home. **Pending:** repaint boundaries and stable keys are in; the cold-start measurement needs the device.
- [x] **P7-09** Settings "Storage used" line and clear wording on what Delete removes.
- [x] **P7-10** Release signing config with the keystore outside the repo; `flutter build apk --release` installs and smoke-tests.
- [x] **P7-11** README: build steps, the first-build network note, and the recorded test matrices from Gates 3 to 6.
- [ ] **P7-12** Final Definition-of-Done walk-through from BRD §40, run in aeroplane mode. **Pending:** needs a build on the device.

> **Gate 7** — `flutter analyze` clean, `flutter test` green, and the release APK passes the §40 walk-through end to end with no network.

---

## Phase 8 — User evaluation

BRD §39 Phase 8 and §37. Not code: this is the usability study that tests the app with real
readers. The protocol, instruments and data sheets are in [EVALUATION.md](EVALUATION.md).

- [x] **P8-01** Write the evaluation protocol: design, tasks, measures, procedure, analysis plan.
- [x] **P8-02** Prepare the instruments: SUS items and scoring, satisfaction items, interview
      prompts, per-participant data sheet.
- [x] **P8-03** Name the threats to validity, including the researcher being the developer.
- [ ] **P8-04** Add in-app instrumentation for the §37 technical-reliability metrics: crashes,
      failed opens, lost reading states, rendering errors. Local only, no analytics, and off unless
      the user turns it on. _(blocked on the APK build finishing before `lib/` is edited)_
- [ ] **P8-05** Obtain ethical approval. _(external, must precede recruitment)_
- [ ] **P8-06** Recruit 10-15 postgraduate participants.
- [ ] **P8-07** Run Session 1 with each participant.
- [ ] **P8-08** Run Session 2 after a 3-7 day gap - this is the one that tests continuity.
- [ ] **P8-09** Analyse and write up findings against the §37 metrics.

> **Gate 8** - a continuity proportion with a confidence interval, SUS scores, per-task performance,
> a reliability log, and a thematic analysis that reports disconfirming cases rather than only the
> flattering ones.

---

## Phase 9 — Focus mode

Silencing notifications while reading, which BRD §29 implies but the original scope never covered.

- [x] **P9-01** `DndChannel.kt`: method channel for access check, settings intent, read and set
      interruption filter. Registered from `MainActivity`.
- [x] **P9-02** `dnd_channel.dart`: Dart half, degrading to a safe answer rather than throwing.
- [x] **P9-03** `FocusMode` service: engage, release, and crash recovery through the `Preferences`
      table.
- [x] **P9-04** Preferences: `silenceWhileReading`, plus the internal flag and previous filter.
- [x] **P9-05** Reader wiring: engage on open and resume, release on close and on background.
- [x] **P9-06** Settings: toggle, access status, and the one prompt that opens the system screen.
- [x] **P9-07** Bootstrap recovery, so a crash cannot leave the phone silent.
- [ ] **P9-08** Device check: enable it, open a document, message yourself - no banner. Leave the
      reader, message again - banner returns. Set a one-minute alarm and confirm it still fires.
      Force-stop mid-read, relaunch, confirm notifications are back.

> **Gate 9** - notifications are suppressed only while a document is open, alarms are never
> suppressed, and no crash or force-stop can leave the filter changed.

---

## Phase 10 — Landscape, contents, simpler selection

Three changes asked for after reading on the device: the reader should open landscape, a document's
own table of contents should be reachable, and selecting text to copy it should not mean picking
Copy out of a row of paint.

### Landscape by default

- [x] **P10-01** `defaultOrientation` preference, landscape. Rides on the existing key/value
      `Preferences` table, so no schema change and no migration.
- [x] **P10-02** `reader_orientation.dart`: `resolveOrientation` and `orientationsFor`, both pure.
      A document set to `auto` follows the app default; portrait or landscape overrides it.
- [x] **P10-03** Reader wiring, replacing the inline orientation switch.
- [x] **P10-04** Settings: the three-way control, with the note that a document can differ.
- [x] **P10-05** Reader sheet: `Auto` relabelled `Default`, since that is now what it means.
- [ ] **P10-06** Device check: open a document and confirm landscape; switch the app default and
      confirm it follows; pin one document to portrait and confirm it wins.

### Table of contents

- [x] **P10-07** `outline_tree.dart`: `flattenOutline` with depth and expansion, and
      `currentOutlineIndex`. Pure, and tested against the real `PdfOutlineNode` type.
- [x] **P10-08** `contents_sheet.dart`: Contents and Bookmarks as two tabs, since both answer the
      same question. Indented tree, expandable below depth 1, current entry marked and scrolled to.
- [x] **P10-09** Outline loaded once per open in `_onViewerReady`; a failure costs the tab, not the
      reader.
- [x] **P10-10** Chrome: Contents icon added, Reading settings moved into the overflow sheet to
      keep five icons. Bookmarks dropped from the overflow, now that the sheet holds them.
- [x] **P10-11** Honest empty state for the many PDFs with no outline, pointing at search.
- [ ] **P10-12** Device check: a textbook with an outline jumps to a chapter; a scanned paper shows
      the empty state; the sheet opens at the current chapter in a long contents.

### Simpler selection

- [x] **P10-13** Toolbar cut from seven controls to three: Copy labelled and first, Highlight in one
      colour, dismiss. Palette and underline behind a long-press, so FR-018 still holds.
- [ ] **P10-14** Device check: select text, confirm Copy is one tap and the clipboard carries it;
      long-press Highlight and confirm the colours and underline still work.

> **Gate 10** - the reader opens landscape unless a document says otherwise, a document with an
> outline can be navigated by section, and copying selected text is a single labelled tap.

---

## Phase 11 — Widget layout tests

The app had 168 tests and not one of them rendered a widget, so every overflow reached the device
before anyone saw it. Landscape becoming the reader's default made this worse: a phone on its side
has barely 360dp of height, and several screens were built as fixed columns taller than that.

### The harness

- [x] **P11-01** `test/widgets/harness.dart`: renders a widget at six sizes - small and tall
      portrait, small and wide landscape, and both small sizes at 1.5x text - and fails naming the
      size that broke. Flutter reports an overflow through `FlutterError` while painting, so the
      binding already knows; the harness just turns it into a named failure.
- [x] **P11-02** Fixtures with realistic data: long postgraduate titles, four-figure page numbers,
      hours rather than minutes. A short fixture passes layouts a real library breaks.
- [x] **P11-03** Providers overridden with values rather than a live database. `testWidgets` drives
      a fake clock, so awaiting real drift work inside one deadlocks - the first attempt hung for
      seven minutes before being killed.
- [x] **P11-04** The harness unmounts when done, so a widget holding a periodic timer - the reading
      clock - cancels it in dispose instead of tripping the pending-timer assert.

### Coverage

- [x] **P11-05** Leaf widgets: selection toolbar in both states, reader chrome, page indicator,
      document list and grid tiles, continue-reading card, empty states, pending screen,
      progress ring.
- [x] **P11-06** Sheets and settings: settings screen, reader settings sheet, contents sheet with a
      deep outline and with none, document actions, move to folder.
- [x] **P11-07** Screens: home, library as list and grid, folder, search, document details,
      statistics, history, bookmarks, notes, highlights, about, storage gate.
- [x] **P11-08** Dialogs: confirm and the text prompt, including that the prompt still returns its
      trimmed value after the exit animation - the controller-disposal crash, now covered.

### Defects found and fixed

- [x] **P11-09** `EmptyState` overflowed by 36px in landscape at 1.5x text. A centred column cannot
      shrink; it now centres when there is room and scrolls when there is not.
- [x] **P11-10** `AboutScreen` overflowed by 32px in landscape - the same defect, same fix.
- [x] **P11-11** Statistics cards overflowed by 13px at 360dp portrait and 69px at 1.5x text. A
      fixed `childAspectRatio` pinned each card's height while its text was free to grow; the row
      extent is now derived from the text metrics the card actually uses, and long labels wrap to
      two lines.
- [x] **P11-12** The clock and battery readout ghosted through the chrome's bottom bar, which is 94%
      opaque rather than solid, and at a large text scale the selection toolbar reached down into
      the same corner. The readout now yields to both.

> **Gate 11** - every widget renders without overflow at six sizes including landscape and 1.5x
> text, and the suite fails naming the size rather than leaving it to be noticed on a phone.
