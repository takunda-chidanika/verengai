# Verengai — Business Requirements Document (BRD)

**Project:** Verengai  
**Product Type:** Mobile PDF Reader & Reading Management Application  
**Platform:** Android initially  
**Technology:** Flutter / Dart  
**Document Version:** 1.0  
**Status:** Product Definition  

---

## 1. Executive Summary

**Verengai** is a simple, clean and offline-first mobile PDF reader designed for students, researchers and professionals who regularly read PDF-based books, notes, research papers and other documents.

The application addresses a common problem: existing PDF readers can be cluttered, ad-supported, subscription-driven or poor at preserving a user's reading state.

Verengai focuses on one thing:

> **Making PDF reading simple, comfortable and continuous.**

The application will retain the user's reading position and preferences, allowing them to return to a document and continue reading exactly where they stopped.

Verengai will not attempt to become an AI research assistant, cloud document platform or social reading network. Its strength will be **simplicity, reliability and a distraction-free reading experience.**

---

## 2. Product Vision

> **To become a simple and reliable reading companion that makes digital PDF reading feel effortless.**

### Product philosophy

**Open → Read → Close → Continue**

The user should not have to think about managing the reader.

---

## 3. Problem Statement

Students and researchers increasingly receive academic material in PDF format, including:

- textbooks
- lecture notes
- research papers
- journal articles
- dissertations
- reports
- course materials

However, reading these documents on mobile devices can be frustrating because:

- advertisements interrupt reading;
- useful features may be restricted to paid versions;
- applications contain unnecessary functionality;
- reading position may not be reliably preserved;
- zoom and display settings may be lost;
- users struggle to organise large collections of PDFs;
- returning to a document does not always provide a seamless continuation experience.

Users therefore need a **simple, reliable and distraction-free PDF reading application**.

---

## 4. Proposed Solution

Verengai will provide a dedicated environment for managing and reading PDF documents.

The application will allow users to:

1. Import PDF documents.
2. Organise documents into folders.
3. Open and read PDFs.
4. Navigate pages easily.
5. Zoom and adjust reading preferences.
6. Automatically save reading position.
7. Automatically save document-specific reading settings.
8. Bookmark important pages.
9. Add notes.
10. Highlight text.
11. Search within documents.
12. Track reading progress.
13. View recently opened documents.
14. Continue reading from the exact previous position.
15. Use the application offline.

---

## 5. Target Users

### Primary users

University students, particularly:

- undergraduate students
- postgraduate students
- Master's students
- PhD students

### Secondary users

- researchers
- lecturers
- professionals
- consultants
- people who regularly read digital books and documents

---

## 6. Primary User Persona

### Postgraduate Student

The user has dozens or hundreds of PDFs relating to their studies and reads many of them on a mobile phone.

### Current behaviour

```text
Download PDF
      ↓
Open with PDF reader
      ↓
Read
      ↓
Close
      ↓
Forget page/settings
      ↓
Search for document again
      ↓
Try to remember where they stopped
```

### Desired behaviour

```text
Receive PDF
      ↓
Open in Verengai
      ↓
Read
      ↓
Close
      ↓
Return later
      ↓
Continue exactly where they stopped
```

---

## 7. Product Scope

### In scope

#### Document management

- PDF import
- PDF library
- folders
- document search
- sorting
- filtering
- favourites
- recent documents
- document metadata
- rename
- move
- delete
- share

#### PDF reading

- PDF rendering
- page navigation
- continuous scrolling
- single-page mode
- horizontal/vertical navigation
- pinch-to-zoom
- double-tap zoom
- fit-to-width
- fit-to-page
- full-screen reading

#### Reading persistence

- current page
- scroll position
- zoom level
- page layout
- theme
- brightness
- orientation
- reading mode

#### Reading productivity

- bookmarks
- notes
- highlights
- document search
- reading progress

#### Reading statistics

- reading time
- pages read
- documents completed
- reading history
- reading streak

#### Platform

- Android
- offline operation

---

## 8. Out of Scope

The following are deliberately excluded from the initial product:

- AI chatbot
- AI document summarisation
- Chat with PDF
- cloud document storage
- social networking
- user-to-user sharing
- collaboration
- recommendation engine
- subscription system
- advertisements
- complex authentication
- citation management
- reference management
- web application
- desktop application
- EPUB support

These may be considered in future versions but are not part of the core Verengai product.

---

## 9. Product Requirements

### 9.1 Home Dashboard

The home screen shall provide immediate access to the user's reading activity.

#### Components

**Continue Reading**

Shows recently opened documents.

```text
Continue Reading

Strategy & Innovation
Page 47 of 73
64%

Research Methodology
Page 28 of 87
32%
```

#### Recent documents

Display recently opened PDFs.

#### Quick actions

- Open Library
- Import PDF
- Search

---

## 10. Library Management

Verengai shall provide a central PDF library.

### Library views

- List
- Grid

### Categories

```text
All
Reading
Unread
Completed
Favourites
```

### Sorting

Users shall be able to sort by:

- recently opened
- recently added
- name
- progress
- last read

---

## 11. Folder Management

Users shall be able to create folders.

Example:

```text
My Library

📁 MTech
   ├── Strategy
   ├── Innovation
   ├── Research Methods
   └── Dissertation

📁 Books

📁 Research Papers

📁 Personal Notes
```

Users shall be able to:

- create folders
- rename folders
- delete folders
- move documents
- move documents between folders

---

## 12. PDF Import

Verengai shall support importing PDFs through the Android sharing/file system.

Users should be able to open PDFs from:

- Files
- Downloads
- WhatsApp
- Gmail
- Browser
- other supported applications

Example:

> **Share → Open with Verengai**

The application shall add the document to the user's library.

---

## 13. PDF Reader

The PDF reader is the core component of Verengai.

### Required functionality

- render PDF pages
- page navigation
- page number display
- zoom
- pan
- continuous scrolling
- single-page mode
- fit width
- fit page
- full-screen mode
- orientation support
- screen wake lock while reading

---

## 14. Reading Interface

The reader interface should be deliberately minimal.

```text
┌─────────────────────────────┐
│ ←                     ⋮     │
│                             │
│                             │
│          PDF PAGE           │
│                             │
│                             │
│                             │
│                             │
├─────────────────────────────┤
│          47 / 73            │
└─────────────────────────────┘
```

Controls should automatically hide while reading.

Tapping the screen should reveal them.

The objective is:

> **Maximum reading area with minimum interface interference.**

---

## 15. Reading State Persistence

This is one of Verengai's most important requirements.

The application shall automatically persist the user's reading state.

Example:

```text
Document:
Strategy & Innovation.pdf

Page:
47

Scroll:
68%

Zoom:
125%

Theme:
Sepia

Page mode:
Continuous

Orientation:
Portrait
```

When the user reopens the document, Verengai shall restore the saved state.

### Requirement

> The user should be able to close Verengai and return later without manually finding their previous reading position.

---

## 16. Document-Specific Settings

Reading preferences should be stored per document where applicable.

Example:

```text
Research Paper A
Zoom: 100%
Theme: Light

Book B
Zoom: 125%
Theme: Sepia

Lecture Notes
Zoom: 110%
Theme: Dark
```

This prevents changing one document from unintentionally changing another.

---

## 17. Reading Themes

Verengai shall support:

### Light

White background with dark text.

### Dark

Dark interface with reduced brightness.

### Sepia

Warm reading background.

The PDF itself remains in its original format.

> **Verengai does not modify the source PDF.**

---

## 18. Bookmarks

Users shall be able to bookmark pages.

Example:

```text
Bookmarks

Page 12
Introduction

Page 37
Innovation Framework

Page 64
Case Study
```

Selecting a bookmark shall navigate directly to the relevant page.

---

## 19. Notes

Users shall be able to attach notes to a specific page.

Example:

```text
Page 47

My Note
────────────────
Important argument for
my literature review.

Created:
20 September 2026
```

Notes shall remain associated with the document.

---

## 20. Highlights

Users shall be able to highlight selected text where supported by the PDF.

Supported actions:

- highlight
- underline
- remove highlight

Users should be able to view all highlights associated with a document.

---

## 21. PDF Search

Users shall be able to search text within a PDF.

Example:

```text
Search: innovation

12 results

Page 7
Page 14
Page 22
Page 31
...
```

Selecting a result should take the user directly to the relevant page/location.

---

## 22. Reading Progress

Verengai shall calculate document progress.

Example:

```text
47 / 73 pages

64% complete
```

Statuses:

### Unread

Document has not been started.

### Reading

Document has been opened and partially read.

### Completed

User has completed the document or manually marked it as completed.

---

## 23. Reading History

Verengai shall maintain a local reading history.

Example:

```text
Today

Strategy & Innovation
18:42

Research Methods
15:20

Yesterday

Digital Transformation
21:03
```

This allows users to quickly return to recently accessed documents.

---

## 24. Reading Statistics

The application shall provide simple statistics.

Example:

```text
Reading Statistics

This Week

Reading time
4h 32m

Pages read
184

Documents completed
3

Reading streak
5 days
```

Statistics should remain focused on reading rather than becoming a complex productivity system.

---

## 25. Document Actions

Each document shall support:

```text
Open
Continue Reading
Rename
Move
Favourite
View Details
Delete
Share
```

---

## 26. Document Details

Example:

```text
Strategy & Innovation

64% complete

47 / 73 pages

Last opened:
20 September 2026

Reading time:
2h 18m

Bookmarks:
5

Notes:
7

Highlights:
12
```

---

## 27. Offline Requirements

Verengai shall operate without an internet connection.

The following should work offline:

- PDF reading
- library management
- bookmarks
- notes
- highlights
- reading progress
- reading statistics
- search
- settings

No account should be required for the core application.

---

## 28. Privacy Requirements

User documents should remain local by default.

Verengai shall not upload PDFs to a remote server for normal operation.

The application shall not require users to create an account merely to read PDFs.

This is important because academic documents may contain:

- unpublished research
- personal notes
- paid materials
- confidential work documents

---

## 29. Advertising

### Product requirement

> **Verengai shall not display advertisements within the reading experience.**

The reader should remain completely distraction-free.

---

## 30. Functional Requirements Summary

| ID | Requirement | Priority |
|---|---|---|
| FR-001 | Import PDF | Must |
| FR-002 | Open PDF | Must |
| FR-003 | Navigate pages | Must |
| FR-004 | Zoom/pan | Must |
| FR-005 | Continuous reading | Must |
| FR-006 | Single-page mode | Must |
| FR-007 | Save current page | Must |
| FR-008 | Save scroll position | Must |
| FR-009 | Save zoom | Must |
| FR-010 | Save reading settings | Must |
| FR-011 | Library | Must |
| FR-012 | Folders | Must |
| FR-013 | Search library | Must |
| FR-014 | Recent documents | Must |
| FR-015 | Reading progress | Must |
| FR-016 | Bookmarks | Must |
| FR-017 | Notes | Must |
| FR-018 | Highlights | Must |
| FR-019 | Search PDF | Must |
| FR-020 | Favourites | Should |
| FR-021 | Reading statistics | Should |
| FR-022 | Reading history | Should |
| FR-023 | Share PDF | Should |
| FR-024 | Rename PDF | Should |
| FR-025 | Move PDF | Should |
| FR-026 | Delete PDF | Should |

---

## 31. Non-Functional Requirements

### Performance

Verengai should:

- launch quickly;
- open normal PDFs without noticeable delay;
- remain responsive during page navigation;
- avoid unnecessary memory consumption;
- handle large documents gracefully.

### Reliability

Reading state should not be lost when:

- the application is closed;
- the user switches applications;
- the phone locks;
- the application is suspended;
- the application is restarted.

### Usability

A new user should be able to:

> Import → Open → Read

without requiring instructions.

### Security

User documents should remain locally stored unless the user explicitly shares them.

**Amended during development.** Documents were originally kept in app-private storage, on the
grounds that academic PDFs may contain unpublished research, personal notes, paid materials and
confidential work. They now live in a `Verengai` folder on shared storage instead, so that the user
can organise, back up and keep them independently of the application, and so that uninstalling does
not destroy them.

The trade is explicit: files in shared storage are readable by any application holding storage
access, where app-private files were not. The judgement is that documents the user cannot see,
move or keep are not meaningfully theirs, and that a reader which silently owns your library is a
worse failure than one that puts it somewhere you control. This requires All files access, so the
claim elsewhere in this document that the application requests no permissions no longer holds.

### Availability

Core reading functionality should not depend on internet connectivity.

---

## 32. Technical Architecture

```text
                    VERENGAI
                       │
              ┌────────┴────────┐
              │                 │
          Presentation       Application
              │                 │
          Flutter UI        Use Cases
              │                 │
              └────────┬────────┘
                       │
                    Domain
                       │
              ┌────────┴────────┐
              │                 │
          PDF Engine        Data Layer
                                │
                       ┌────────┴────────┐
                       │                 │
                    SQLite          File Storage
```

### Recommended technology stack

| Component | Technology |
|---|---|
| Mobile | Flutter |
| Language | Dart |
| State Management | Riverpod |
| Database | SQLite |
| ORM | Drift |
| PDF Rendering | Mature Flutter PDF library |
| Storage | Android local storage |
| Architecture | Layered/Clean Architecture |
| Version Control | Git/GitHub |

---

## 33. Core Database Entities

### Document

```text
id
title
filePath
folderId
status
isFavourite
totalPages
currentPage
progress
lastOpenedAt
createdAt
```

### DocumentSettings

```text
id
documentId
zoom
scrollPosition
pageMode
readingDirection
theme
brightness
orientation
```

### Folder

```text
id
name
parentId
createdAt
```

### Bookmark

```text
id
documentId
pageNumber
title
createdAt
```

### Note

```text
id
documentId
pageNumber
content
createdAt
updatedAt
```

### Highlight

```text
id
documentId
pageNumber
selectedText
colour
createdAt
```

### ReadingSession

```text
id
documentId
startedAt
endedAt
duration
startPage
endPage
```

---

## 34. Application Navigation

```text
                  Verengai
                     │
        ┌────────────┼────────────┐
        │            │            │
      Home        Library      Settings
        │
        ├── Continue Reading
        ├── Recent
        └── Statistics

Library
   │
   ├── All
   ├── Reading
   ├── Unread
   ├── Completed
   ├── Favourites
   └── Folders

Document
   │
   ├── Reader
   ├── Bookmarks
   ├── Notes
   ├── Highlights
   └── Details
```

---

## 35. User Journey

### First use

```text
Install Verengai
       ↓
Open application
       ↓
Empty library
       ↓
"Add PDF"
       ↓
Select PDF
       ↓
PDF appears in library
       ↓
Open
       ↓
Read
```

### Returning user

```text
Open Verengai
       ↓
Continue Reading
       ↓
Document opens
       ↓
Previous page restored
       ↓
Previous reading settings restored
       ↓
Continue reading
```

This should be the **signature Verengai experience**.

---

## 36. Design Principles

### 1. Simple

Every feature must justify its existence.

### 2. Distraction-free

Reading should dominate the screen.

### 3. Reliable

Never lose the user's reading state.

### 4. Offline-first

Internet should not be required for reading.

### 5. Private

Documents belong to the user.

### 6. Fast

Opening and continuing a document should require minimal interaction.

### 7. Familiar

Users should immediately understand how to use it.

---

## 37. Success Metrics

For the MTech evaluation, Verengai can be assessed using measurable indicators.

### Reading continuity

Percentage of sessions where users successfully resume from their previous position.

### Task completion

Measure how quickly users can:

- import a PDF;
- locate a PDF;
- resume reading;
- bookmark a page;
- search within a document.

### Usability

Use the **System Usability Scale (SUS)**.

### User satisfaction

Measure perceived:

- ease of use;
- reading comfort;
- reliability;
- organisation;
- usefulness.

### Technical reliability

Track:

- crashes;
- failed PDF openings;
- lost reading states;
- rendering errors.

---

## 38. MTech Research Opportunity

The software itself is only one component of the MTech project.

A stronger research framing would be:

> **Design and Evaluation of a Distraction-Free Mobile PDF Reading Application for Improving Academic Reading Continuity Among Postgraduate Students**

The research can investigate whether features such as **persistent reading state, simplified navigation and organised local document management** improve the user's experience of reading academic PDFs.

This gives the project:

**Problem → Design → Development → User Testing → Evaluation → Findings**

rather than simply:

> "I built a Flutter PDF reader."

---

## 39. Development Roadmap

### Phase 1 — Product foundation

- Flutter project
- architecture
- navigation
- theme
- local database
- file management

### Phase 2 — PDF engine

- PDF rendering
- page navigation
- zoom
- scrolling
- page modes
- full-screen mode

### Phase 3 — Reading persistence

- current page
- scroll position
- zoom
- reading mode
- theme
- orientation
- lifecycle handling

### Phase 4 — Library

- import
- folders
- search
- sorting
- filtering
- favourites
- recent documents

### Phase 5 — Reading tools

- bookmarks
- highlights
- notes
- PDF search

### Phase 6 — Tracking

- progress
- reading status
- reading history
- reading sessions
- statistics

### Phase 7 — Reliability & Polish

- large PDF testing
- corrupted PDF handling
- lifecycle testing
- low-memory testing
- performance optimisation
- accessibility
- error handling
- backup/export of application metadata

### Phase 8 — Research Evaluation

- recruit test users
- usability testing
- collect quantitative data
- collect qualitative feedback
- analyse findings
- document recommendations

---

## 40. Definition of Done

Verengai should be considered complete when a user can:

> **Import a PDF → organise it → open it → read it → zoom and navigate → bookmark/highlight/note → close the application → reopen it days later → resume at the exact previous location with their previous reading settings → search the document → track their progress → manage the document in their library.**

All core functionality should work **offline and without advertisements**.

---

## 41. Final Product Definition

# VERENGAI

### *Read. Remember. Continue.*

**Verengai is a simple, private and distraction-free mobile PDF reading application that helps users organise their PDF library, enjoy a comfortable reading experience and automatically resume exactly where they stopped.**

The key principle is:

> **Don't compete by adding more features. Compete by making reading simpler.**
