# Personal Knowledge Tree — Mobile App

A personal, offline-first mobile application built with Flutter & Dart for personal knowledge management and active recall practice.

Users can create hierarchical trees of topics and subtopics, add questions to individual topics, and practice questions from a selected topic or its entire subtree through self-assessment and active recall.

---

## Features

- **Offline-First & Local Storage**: Powered by SQLite via [Drift](https://drift.simonbinder.eu/), providing persistent, reliable, and type-safe relational storage with automatic foreign key cascading.
- **Hierarchical Topic Tree**:
  - Create root topics and nested subtopics at arbitrary depths.
  - Interactive hierarchical tree navigator with expand/collapse branch controls.
  - View topic details, child topics, and direct questions.
  - Rename, edit, and safely delete topics with confirmation warnings.
  - Move a topic and its entire subtree to another parent, with automated circular-hierarchy prevention.
- **Two Question Types**:
  - **Bidirectional Card (`BIDIRECTIONAL`)**: e.g., English ↔ Russian, Term ↔ Definition. Supports practice in Forward (Prompt → Answer), Reverse (Answer → Prompt), or Random direction.
  - **Open-Ended Question (`OPEN_ENDED`)**: e.g., conceptual questions. Prompts user to recall independently before revealing the reference answer.
- **Practice Modes**:
  - **Topic Only**: Practice questions directly belonging to the selected topic.
  - **Topic & Descendants**: Recursively gathers questions from the selected topic and all its nested subtopics across any depth.
  - **Mixed Practice**: Automatically shuffles questions within the selected scope.
  - **Session Summary & Retry**: Displays total reviewed, counts for `KNOWN`, `PARTIAL`, and `AGAIN`, and a one-tap retry for missed questions.
- **Self-Assessment & Progress Tracking**:
  - Three recall ratings: **Again** (could not recall), **Partial** (recalled some details), **Known** (recalled well).
  - Individual question attempt counts and latest rating indicators.
  - Clear visual distinction between unpracticed and practiced material.
  - Overview of recent practice performance on the Home screen.
- **Settings & Appearance**:
  - Full support for **Light**, **Dark**, and **System** themes with Material 3 styling.
  - Persistent theme selection across application restarts.
  - Quick theme toggle directly in the Home screen app bar.
  - Minimalist distraction-free settings screen with theme mode selector.
  - Inspect application version.
  - Clear practice history or clear all data with double confirmation.

---

## Architecture & Technology Stack

- **Framework**: Flutter 3 (Material 3 design conventions, supporting light and dark themes).
- **Language**: Dart (SDK ^3.13.4).
- **Database**: SQLite with `drift` & `drift_flutter` for code-generated, type-safe DAOs and migrations.
- **State Management**: `flutter_riverpod` (clean separation between data access, domain models, and presentation widgets).
- **Navigation**: `go_router` (declarative routing with deep linking).

### Directory Structure

```
lib/
├── core/
│   ├── database/
│   │   ├── app_database.dart       # Drift database configuration
│   │   ├── database_provider.dart  # Riverpod DB provider
│   │   ├── sample_data.dart        # Sample dataset (English vocabulary & US History tree)
│   │   └── tables.dart             # Drift table definitions (DbTopic, DbQuestion, DbPracticeResult)
│   ├── theme/
│   │   ├── app_theme.dart          # Light and dark Material 3 themes
│   │   └── theme_provider.dart     # Riverpod theme mode state & persistence
│   └── utils/
│       └── date_utils.dart         # Formatting utilities
├── features/
│   ├── topics/
│   │   ├── data/                   # Topic DAO and Repository
│   │   ├── domain/                 # Topic model & TopicTreeNode forest logic
│   │   └── presentation/           # Home, TopicTree, TopicDetail, TopicForm, MoveTopicDialog
│   ├── questions/
│   │   ├── data/                   # Question DAO and Repository
│   │   ├── domain/                 # Question model, QuestionType, PracticeDirection
│   │   └── presentation/           # QuestionFormScreen & QuestionProviders
│   ├── practice/
│   │   ├── data/                   # PracticeResult DAO and Repository
│   │   ├── domain/                 # PracticeSession, PracticeItem, PracticeResult, QuestionStats
│   │   └── presentation/           # PracticeConfigScreen, PracticeScreen, SessionSummaryScreen
│   └── settings/
│       └── presentation/           # SettingsScreen with clear data actions
├── shared/
│   └── widgets/                    # ConfirmDialog, EmptyState, ErrorMessage
├── app.dart                        # Root MaterialApp.router
├── main.dart                       # App entry point with ProviderScope
└── router.dart                     # Declarative GoRouter configuration
```

---

## Getting Started

### Prerequisites

- Flutter SDK (3.13+ / 3.47+ supported)
- Android SDK & emulator or physical Android device

### Setup & Run

1. Clone or navigate to the repository:
   ```bash
   cd PersonalKnowledgeTree
   ```

2. Install dependencies:
   ```bash
   flutter pub get
   ```

3. (Optional) Re-run code generator if database tables are modified:
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```

4. Run the application:
   ```bash
   flutter run
   ```

5. Run test suite:
   ```bash
   flutter test
   ```

---

## Testing

The project includes unit tests and widget tests covering:
- **Topic-Tree Traversal**: Forest building, subtree ID collection, and cycle/ancestor detection for moves (`test/topic_tree_test.dart`).
- **Question Scope Selection**: Topic-only scope, full recursive subtree scope, empty topic handling, and tree structure alterations (`test/question_scope_test.dart`).
- **Practice Sessions**: Queue generation, bidirectional direction handling (Forward, Reverse, Random), session progression, and retry queue extraction (`test/practice_session_test.dart`).
- **Data Models & Direction Handling**: Database value round-tripping for enums and domain result snapshots (`test/bidirectional_direction_test.dart`).
- **Theme & Persistence**: Light/Dark brightness, persistence via SharedPreferences, toggle logic, and dynamic UI theme changes (`test/theme_test.dart`).
- **Sample Data**: Verification of pre-configured English vocabulary cards and hierarchical US History tree (`test/sample_data_test.dart`).
- **UI Smoke Test**: Provider overriding and widget rendering (`test/widget_test.dart`).
