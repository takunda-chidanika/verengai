# Verengai — Architecture

Companion to [../Verengai_BRD.md](../Verengai_BRD.md) and [TRACKER.md](TRACKER.md).

**Target:** Android only. Flutter 3.47.5 / Dart 3.13.4, AGP 9.1.0, Kotlin 2.4.0, Gradle 9.3.1, Java 17, `minSdk 24`.

---

## 1. Stack

### 1.1 PDF engine — `pdfrx` (MIT)

The BRD requires in-document text search and text-selection highlights while §17 forbids modifying the
source PDF. That combination rules out most of the field.

| Candidate | Text search | Selection geometry | Overlay painting | Licence | Verdict |
|---|---|---|---|---|---|
| **pdfrx** | `PdfTextSearcher` | `getSelectedTextRanges()` | `pagePaintCallbacks` | MIT | **Chosen** |
| syncfusion_flutter_pdfviewer | yes | yes | writes into the PDF model | commercial, key required | Rejected |
| pdfx | no | no | n/a | MIT | Rejected — image-only renderer |
| flutter_pdfview | no | no | n/a — native platform view | MIT | Rejected |

Syncfusion's Community Licence would mean registering, embedding a licence key, renewing annually and
disclosing the dependency in the dissertation, in exchange for features pdfrx already has. Its
annotation API also writes into the document model, which contradicts the BRD.

Capability map:

| Requirement | API |
|---|---|
| Open | `PdfViewer.file(path, controller:, params:, initialPageNumber:, passwordProvider:)` |
| Jump | `PdfViewerController.goToPage`, `.goToPosition`, `.goTo(Matrix4)` |
| Read position | `.pageNumber`, `.currentZoom`, `.visibleRect`, `.layout.pageLayouts`, `.viewSize` |
| Ready hook | `PdfViewerParams.onViewerReady(PdfDocument, PdfViewerController)` |
| Taps | `PdfViewerParams.onGeneralTap` |
| Search | `PdfTextSearcher`: `startTextSearch`, `matches`, `goToMatchOfIndex`, `pageTextMatchPaintCallback` |
| Selection | `PdfTextSelectionParams.onTextSelectionChange` -> `PdfTextSelection.getSelectedTextRanges()` |
| Selection geometry | `PdfPageTextRange.bounds`, `.enumerateFragmentBoundingRects()` -> `PdfRect` in PDF points |
| Rect to screen | `PdfRectExt.toRectInDocument(page:, pageRect:)` |
| **Highlights** | `PdfViewerParams.pagePaintCallbacks` — raw `Canvas` over the rendered page, file untouched |
| Single-page layout | `PdfViewerParams.layoutPages` -> `PdfPageLayout` |
| Memory cap | `maxImageBytesCachedOnMemory`, `horizontalCacheExtent`, `verticalCacheExtent` |

pdfrx 2.5+ draws its selection handles with `package:material_ui`. We add it, disable the built-in
context menu (`showContextMenuAutomatically: false`) because we draw our own toolbar, and wrap the
viewer in `mui.Theme` so handles pick up the gold accent. The app itself stays on
`package:flutter/material.dart`.

### 1.2 Everything else

`flutter_riverpod` + `riverpod_annotation` (codegen), `drift` + `drift_flutter`, `pdfrx`,
`material_ui`, `path_provider`, `path`, `crypto`, `file_picker`, `share_plus`, `wakelock_plus`,
`screen_brightness`, `go_router`.

Notable exclusions and why:

- **`sqlite3_flutter_libs` is not used** — it is end-of-life (`0.6.0+eol`). `drift_flutter` bundles the
  sqlite3 native library itself.
- **No `freezed`** — drift's generated row classes are the domain models. The few non-row value objects
  are hand-written with `copyWith`. One generator fewer.
- **No `shared_preferences`** — a drift `Preferences` key/value table keeps one storage engine.
- **No `intl`** — two date formatters in `core/utils/date_format.dart`.
- **No share-intent package.** `receive_sharing_intent` has an open bug on exactly our case (ACTION_VIEW
  "Open with" of `content://` PDFs) and requires a newer AGP than the project uses; `flutter_sharing_intent`
  is stale. Both wrap the same three Android calls, so we own ~90 lines of Kotlin instead and remove the
  flakiest dependency in the stack.

**Android permissions: none.** The SAF picker, transient URI grants from the share sheet, and copying
into app-private storage between them need no permission on any supported Android version. Nothing in the
manifest touches external storage.

---

## 2. Layering

Feature-first inside a thin clean-architecture shell. Deliberate simplifications for a solo build, stated
rather than hidden:

- **No use-case classes for CRUD.** Widgets call `ref.read(xRepositoryProvider).method()` for toggles,
  renames and deletes. A use case that only forwards a call earns nothing.
- **Domain services only where logic spans repositories or owns a lifecycle** — import, reading-state
  recording, session tracking, streak arithmetic.
- **Drift row classes are the domain models.** No mapping layer. Hand-written models exist only for things
  that are not rows: `ReadingSnapshot`, `HighlightRects`, `LibraryQuery`, `StatsSummary`, enums.
- **Repositories return streams** (`drift.watch()`), so Riverpod stream providers are one-liners.

```
lib/
  main.dart
  app/
    bootstrap.dart        pdfrx init, ProviderScope, guarded zone
    app.dart              MaterialApp.router + theme wiring
    router.dart           GoRouter table
  core/
    constants.dart
    theme/                app_colors.dart  app_theme.dart  reader_theme.dart
    utils/                date_format.dart  debouncer.dart  pdf_geometry.dart
    platform/             share_intent_channel.dart
    widgets/              verengai_logo.dart  empty_state.dart  confirm_dialog.dart  progress_ring.dart
  data/
    db/
      app_database.dart
      tables/             documents  document_settings  folders  bookmarks
                          notes  highlights  reading_sessions  preferences
      daos/               document_dao  folder_dao  annotation_dao  session_dao  preference_dao
      converters.dart
    files/                pdf_file_store.dart
    repositories/         document  folder  reading_state  annotation  session  preference
    providers.dart
  domain/
    models/               enums  reading_snapshot  highlight_rects  library_query  stats_summary
    services/             import_pdf_service  reading_state_recorder
                          reading_session_tracker  streak_calculator
  features/
    home/  library/  import/  reader/  document/  statistics/  settings/
      presentation/  widgets/  providers/
```

**Layer rule.** A *provider* does wiring, caching, UI state and stream exposure. A *repository* owns every
SQL and file call and never imports Flutter. A *service* orchestrates across repositories or owns a
lifecycle. Widgets never touch drift directly.

Repository providers live together in `lib/data/providers.dart` and are `keepAlive`. Feature providers live
under `features/<x>/providers/` and are `autoDispose` (the codegen default).

Riverpod 3 notes: `StateProvider` is legacy — use `Notifier`. `Ref` subclasses no longer exist; handlers
take a plain `Ref`.

---

## 3. Data

Eight tables. All foreign keys cascade except `Documents.folderId`, which sets null so deleting a folder
never deletes books. `PRAGMA foreign_keys = ON` is set in `beforeOpen`. Enums are stored with
`textEnum<T>()` so rows stay readable in the `sqlite3` CLI.

| Table | Notes |
|---|---|
| `Documents` | `fileHash` unique (SHA-256) for import dedupe; `maxPageReached` for statistics; `completedAt` |
| `DocumentSettings` | 1:1 with `Documents`, primary key **is** the foreign key |
| `Folders` | adjacency list, `parentId` cascade |
| `Bookmarks` | unique on `(documentId, pageNumber)` |
| `Notes` | created and updated timestamps |
| `Highlights` | `startIndex`/`endIndex` into the page text, `rectsJson`, ARGB colour, style enum |
| `ReadingSessions` | `endedAt` null means in progress or crashed; `activeSeconds`, `pagesRead` |
| `Preferences` | key/value, app-level settings |

Indexes: `Documents(folderId)`, `(status)`, `(lastOpenedAt desc)`, `(isFavourite)`, `(title collate nocase)`;
`Folders(parentId)`; `(documentId, pageNumber)` on the three annotation tables; `ReadingSessions(documentId)`
and `(startedAt)`.

`schemaVersion = 2`. Snapshots are committed under `drift_schemas/`; v1 was captured from the
untouched source before the storage change, which is what makes the upgrade testable. v2 gives every
document a folder - `folderId` is NOT NULL with `ON DELETE RESTRICT`, so deleting a folder row
cannot take the user's files with it as a side effect - and adds a sibling-name unique index. A
plain `UNIQUE(name, parent_id)` would not work, because SQLite treats NULLs as distinct and two
top-level folders of the same name would both pass.

### The six decisions that matter

**1. Documents live in a folder the user owns**, at `<shared storage>/Verengai`, arranged into real
directories mirroring the app's folders. Imports *move* rather than copy, so there is one copy of
each file. The folder is the truth and the database is reconciled against it: a file dropped in is
adopted, a file moved is recognised by its hash so the row and its annotations survive, and a file
deleted marks the row missing rather than removing it. Watching the folder is best effort - shared
storage is a FUSE mount where inotify does not reliably report other processes' writes - so the scan
on launch and resume is the guarantee. This needs All files access; see §10.

**1a. Previously:** PDFs were copied into `getApplicationDocumentsDirectory()/pdfs/<sha256>.pdf`.
Share-sheet `content://` URIs from Gmail and WhatsApp are transient grants that die when the receiving
activity finishes. Persistable SAF permissions only come from `ACTION_OPEN_DOCUMENT` and are revoked when
the source app clears data or the file moves. `file_picker` already copies to cache, so referencing the
original was never zero-copy. App-private storage needs no permission and is removed with the app, which
matches the privacy requirement in BRD §28. The cost is duplicate bytes, paid down by SHA-256 dedupe and a
"Storage used" line in Settings.

**2. Scroll position is fractional.** Stored as `pageNumber` plus `(pageOffsetX, pageOffsetY)` — the
viewport's top-left relative to that page's own width and height — plus `zoomRelative = currentZoom / fitWidthZoom`.
Absolute layout coordinates shift with orientation, page mode and viewer margins; *"34% down page 47 at
1.25x fit-width"* is meaningful in every configuration, and it renders the BRD's "Zoom: 125%" display
directly.

**3. Highlight geometry is stored in PDF page points.** `rectsJson` holds `[[l,t,r,b], ...]`, one entry per
line fragment from `enumerateFragmentBoundingRects()`. `PdfRect` has its origin bottom-left and is intrinsic
to the page, so the rectangles are invariant under zoom, rotation and layout changes. Repainting is a single
`toRectInDocument` call inside the paint callback — no text re-extraction. The character indices are kept
alongside so removal can match by range.

**4. Folders are an adjacency list.** The tree is tens of nodes, so walking `parentId` in memory is free,
and rename or move never rewrites descendants the way a materialised path would. Moving a document is one
`UPDATE`. Moving a folder runs an `isDescendant` check first to forbid cycles.

**5. Progress is derived, status is stored.** `currentPage / totalPages` is a getter — one source of truth.
`status` persists because "Completed" can be set by hand and must survive the user reopening the book at
page 1. Transitions happen inside `ReadingStateRepository.save()`: unread becomes reading on first save;
reading becomes completed when the last page is reached; manual overrides win, and manually marking unread
resets the position.

**6. Reader themes are a screen-space filter.** The PDF is never edited.

- **Sepia** — `ColorFilter.mode(#F4ECD8, BlendMode.multiply)`. Multiply maps white to the paper colour and
  leaves black at black, so text contrast survives and figures keep their hue.
- **Dark** — an inversion matrix followed by a multiply pass that brings inverted white down to a
  comfortable off-white. A per-document "Invert page colours" toggle falls back to a plain dim for
  image-heavy papers.
- **Light** — no filter.

Highlights are drawn inside the filtered subtree, so in inverted mode the painter pre-compensates its colour
and the user still sees the colour they picked. Highlights paint with `BlendMode.multiply` so they sit under
the glyphs like a marker pen rather than over them.

---

## 4. Reading-state persistence

The BRD's most important requirement (§15). Captured state is `ReadingSnapshot{documentId, pageNumber,
pageOffsetX, pageOffsetY, zoomRelative}`, written together with `currentPage`, `maxPageReached`,
`lastOpenedAt` and the status transition in a single transaction. Reading *settings* — theme, page mode,
direction, brightness, orientation — write immediately when changed, because they are deliberate intents
rather than scroll noise.

```dart
// capture: layout coordinates -> page-relative fractions
final pageRect = c.layout.pageLayouts[page - 1];
final vis = c.visibleRect;
final fitWidthZoom = c.viewSize.width / pageRect.width;
ReadingSnapshot(
  pageNumber  : page,
  pageOffsetX : (vis.left - pageRect.left) / pageRect.width,
  pageOffsetY : (vis.top  - pageRect.top ) / pageRect.height,
  zoomRelative: c.currentZoom / fitWidthZoom,
);

// restore: once, from onViewerReady, behind a themed placeholder
await c.goToPosition(
  documentOffset: Offset(pageRect.left + s.pageOffsetX * pageRect.width,
                         pageRect.top  + s.pageOffsetY * pageRect.height),
  zoom: s.zoomRelative * (c.viewSize.width / pageRect.width),
  duration: Duration.zero,
);
```

**Write triggers, earliest first:**

1. Page crossing — immediate flush, never debounced.
2. 600 ms of scroll/zoom quiescence.
3. `AppLifecycleState.inactive` — Android's *first* signal, ahead of `paused`, on an incoming call, the
   recents switcher or a screen lock.
4. Widget dispose and route pop.

`didChangeMetrics` re-applies the last snapshot after a rotation relayout, guarded by a `_suspended` flag so
the transient mid-rotation frame is never written. `initialPageNumber` is also passed to `PdfViewer.file`, so
even if `goToPosition` throws — say the file was replaced with a shorter one — the user still lands on the
right page.

**Process death.** Android always delivers `onPause` before killing a backgrounded process, so trigger 3
covers it. Because state lives in SQLite rather than widget state, a cold start after process death reads the
identical row. `restorationScopeId: 'verengai'` returns the user to `/reader/:id` after a low-memory kill,
and the reader then restores from the database exactly as on any other open.

**Worst-case loss: the final 600 ms of scrolling within the current page, and only when the process dies with
no lifecycle callback at all — a native crash or a battery pull. Page changes are never lost.**

---

## 5. Sessions and statistics

One `ReadingSessionTracker` per open reader.

- **Open** on `onViewerReady` — insert a row with `startedAt`, `startPage`, `endedAt` null.
- **Tick** every 30 s, accumulating `activeSeconds`, `endPage` and `pagesRead`, so a crash costs at most 30 s.
- **Idle** after 5 minutes without interaction: stop accumulating until the next interaction.
- **Pause** on lifecycle `inactive`/`paused`/`hidden`, which is what a screen lock delivers — so time in a
  pocket is excluded — and resume on `resumed`.
- **Close** on dispose. Orphans (`endedAt IS NULL`) are repaired at bootstrap by
  `SessionRepository.closeOrphans()`.

**Pages read** counts only pages dwelled on for at least 1.5 s, so scrolling through forty pages counts zero.

**Streak** is the count of consecutive local dates with at least 60 s of reading, walked back from today — or
from yesterday when today has no reading yet, so the streak does not read as broken at 08:00.

Aggregates live in `SessionDao`. Drift stores `DateTime` as Unix seconds, which the
`date(started_at, 'unixepoch', 'localtime')` grouping relies on — do not enable
`store_date_time_values_as_text`.

---

## 6. Theming and branding

Seed colour `#C9A227`, the metallic amber of the logo's V. Near-black `#0E0E10` from its background.

| Token | Light | Dark | Sepia |
|---|---|---|---|
| primary | `#7A5C00` | `#E3B341` | `#8B6B1F` |
| surface | `#FDFCF8` | `#0E0E10` | `#F4ECD8` |
| surfaceContainer | `#F3F0E8` | `#1A1A1D` | `#EAE0C8` |
| onSurface | `#1C1B16` | `#EDE8DC` | `#5B4636` |
| onSurfaceVariant | `#4E4A3F` | `#B8B2A3` | `#6F5B48` |
| outline | `#807A6B` | `#5C5850` | `#9C876B` |
| reader gutter | `#E8E5DD` | `#000000` | `#E6DCC3` |

The app theme comes from `Preferences['appTheme']`, or Sepia until one is chosen; the reader uses
`DocumentSettings.theme` and falls back to it.

### Launcher icon and splash

`verengai-logo.png` is 1254x1254 and **already carries its own rounded-square background**. Handing it whole
to an adaptive icon would let the launcher mask a shape that is already masked — a doubled rounding with the
mark shrunken inside it. So `tool/prep_branding.py` (Pillow, since ImageMagick is not installed here)
extracts the gold V alone, trims it, and pads it onto transparent canvases:

| Asset | Purpose |
|---|---|
| `icon_foreground.png` | V at 66% of a 1024 canvas, over a flat `#0E0E10` adaptive background |
| `icon_mono.png` | white silhouette for Android 13 themed icons |
| `splash_icon_1152.png` | V within the 768 px safe circle of the Android 12+ splash |
| `logo_512.png` | full logo downscaled for in-app use — the 1.6 MB original is never bundled |

In-app the logo appears on the native splash (there is no second Flutter splash), as the mark on the
empty-library state, and as the full wordmark on the About screen beneath *"Read. Remember. Continue."*
The Home title is the word Verengai set in the gold primary, not an image.

---

## 7. Navigation

```
StatefulShellRoute.indexedStack        NavigationBar: Home / Library / Settings
  /home                                Continue Reading, Recent, quick actions
  /library                             ?filter= &sort= &view=
  /library/folder/:folderId            breadcrumbs, nested
  /settings                            /settings/about
Outside the shell, no bottom bar:
  /reader/:documentId                  full-screen, immersiveSticky, ?page= for jumps
  /document/:documentId                details
  /document/:documentId/bookmarks | /notes | /highlights
  /statistics   /history   /search
```

The reader is always reached with `push` so back returns where the user was. It sets `immersiveSticky` on
entry and restores `edgeToEdge` on exit. In-PDF search is a panel inside the reader, not a route; `/search`
is library-wide. The router is built inside a provider so it can read the import controller for a
cold-start share.

---

## 8. Risks

| Risk | Mitigation |
|---|---|
| Large or scanned PDFs exhaust memory | 64 MB image cache cap, reduced cache extents, progressive loading; tested with a very large scanned book in Phase 7 |
| Corrupted or encrypted PDFs | Import validates by opening inside `try`/`catch`; encrypted prompts for a password; corrupt is rejected with no row inserted; the reader has its own error state |
| Share-intent cold start drops the intent | Kotlin stores the copied path in `onCreate`; Dart calls `getInitialShare()` after the router is ready, not in `main`; warm starts use `onNewIntent` and an EventChannel; eight-case matrix at Gate 4 |
| No text layer on scanned PDFs | Highlights gated on `hasSelectedText`, with a clear "No selectable text on this page" |
| `material_ui` handles clash with the app theme | We own the context menu; fallback is a custom `buildSelectionHandle` |
| Single-page pinch-zoom fights page snapping | Snap only on `onInteractionEnd`; free pan unlocks above 1.05x zoom |
| Background process death loses state | Flush on `inactive`, immediate page-change writes, orphan-session repair, `restorationScopeId`; verified with "Don't keep activities" |
| First Gradle build needs the network for PDFium | Documented in the README; cached in `~/.gradle` afterwards |


---

## 9. Focus mode

BRD §29 asks for a reading experience that is "completely distraction-free". The immersive full
screen only removes the status bar; a message still slides a banner over the page. Stopping that
means moving Android's interruption filter, which requires Do Not Disturb policy access.

Three rules, all about not harming the user:

1. **Priority, never total silence.** `INTERRUPTION_FILTER_PRIORITY` honours the user's own Do Not
   Disturb rules, so alarms and starred contacts still get through. `NONE` would mean a PDF reader
   could make someone sleep through an alarm.
2. **It never outlives a reading session.** Released on reader exit and on
   `paused`/`hidden`/`detached`. A phone left silent by an app that is no longer in front of you is
   a bug with no visible cause.
3. **A crash must not leave it on.** The previous filter is written to `Preferences` *before* the
   change; `bootstrap()` restores it at the next launch if the flag is still set.

If the user is already in Do Not Disturb by their own choice, Verengai leaves it alone rather than
taking it over and handing back the wrong state later. Access can be revoked at any moment without
the app being told, so every operation re-checks and treats refusal as ordinary rather than as an
error.

`DndChannel.kt` only moves the filter. Deciding whether to, remembering what it was and putting it
back are Dart's job in `FocusMode`, because those decisions need the user's preference and have to
survive process death.
