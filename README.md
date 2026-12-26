# AI Mock Interview System

> **Practice Smart. Crack Interviews.**

A full-stack Flutter application that helps candidates practice realistic mock interviews across multiple industries, receive AI-powered answer evaluations, track their progress over time, and resume unfinished sessions seamlessly.

---

## Table of Contents

- [Overview](#overview)
- [Key Features](#key-features)
- [Tech Stack](#tech-stack)
- [Project Architecture & Folder Structure](#project-architecture--folder-structure)
- [Screens & Navigation Routes](#screens--navigation-routes)
- [Supported Interview Sectors](#supported-interview-sectors)
- [AI Interview Pipeline](#ai-interview-pipeline)
- [Firebase & Firestore Schema](#firebase--firestore-schema)
- [Getting Started](#getting-started)
- [Running Tests](#running-tests)
- [Troubleshooting (macOS / External Drive)](#troubleshooting-macos--external-drive)

---

## Overview

**AI Mock Interview System** (`ai_mock_interview`) is built with **Flutter**, **Firebase**, and **Gemini AI (via Firebase AI Logic)**. Users sign up with email/password, choose a sector and job role (from 29 built-in preset roles or custom user-defined roles), configure interview type and difficulty, and answer AI-generated questions via text or voice.

Every answer is evaluated semantically (meaning, reasoning, relevance, technical/domain correctness, and completeness — not just keyword matching), scored on a `0.0–10.0` scale, and stored in Cloud Firestore alongside an ideal answer, strengths, weaknesses, and actionable suggestions.

---

## Key Features

- **Authentication & Route Guards:** Email/password Sign Up & Login via Firebase Auth with automatic session restoration and `go_router` redirect guards.
- **8 Sectors & 29+ Job Roles:** Pre-seeded preset job roles across 8 major industries, plus support for creating custom roles per user.
- **Customizable Interview Setup:** Choose sector, role, interview type (`HR / Behavioral`, `Technical / Domain`, `Mixed`), difficulty level, and question count (`1–20` questions).
- **AI Question Generation & Evaluation:** Uses **Gemini** via **Firebase AI Logic** (`firebase_ai`) with structured JSON output — no hardcoded API keys in the client.
- **Automatic Offline/Mock Fallback:** If Firebase AI Logic is unreachable or times out (25s), `InterviewAiCoordinator` transparently falls back to `MockInterviewAiService` with a visible mock-mode notice so interviews never crash.
- **Speech-to-Text Input:** Answer questions hands-free using `speech_to_text`.
- **Save & Resume Sessions:** In-progress sessions, draft answers, and completed evaluations are persisted locally with `shared_preferences` (`InterviewSessionStorage`) so users can exit and resume right where they left off.
- **Detailed Results & Feedback:** View overall session score (computed accurately from per-question floating-point mean), strengths, weaknesses, improvement tips, and per-question breakdown with ideal answers.
- **Interview History & Analytics:** Browse past sessions, inspect full result bundles, and delete old sessions.
- **Profile Management:** View account details, edit profile information, and access Privacy & Help pages.

---

## Tech Stack

| Layer | Technology | Purpose |
| --- | --- | --- |
| **Framework** | Flutter (Dart `^3.12.2`) | Cross-platform UI (Android & Web configured) |
| **State Management** | `provider` (`^6.1.6`) | Reactive app state (`AuthProvider`, `InterviewHistoryProvider`, `InterviewSetupProvider`, `LiveInterviewProvider`) |
| **Navigation** | `go_router` (`^17.5.0`) | Declarative routing, bottom nav `StatefulShellRoute`, auth guards |
| **Backend / Auth** | `firebase_core`, `firebase_auth` | Project initialization & Email/Password authentication |
| **Database** | `cloud_firestore` (`^7.3.0`) | Enterprise Firestore (`ai-mock-interview` DB, `asia-south1` region) |
| **AI Engine** | `firebase_ai` (`^5.3.0`) | Gemini via Firebase AI Logic (configurable model, default `gemini-helium`) |
| **Voice Input** | `speech_to_text` (`^7.5.0`) | Microphone speech recognition for spoken answers |
| **Local Storage** | `shared_preferences` (`^2.5.6`) | Local snapshot persistence for unfinished interview sessions |
| **Utilities** | `intl` (`^0.20.3`), `cupertino_icons` | Date formatting & UI icons |
| **Testing** | `flutter_test`, `flutter_lints` | Unit & widget testing, static linting |

---

## Project Architecture & Folder Structure

The codebase follows a **feature-first architecture** with shared core utilities, typed Firestore models, and centralized services:

```text
mock_interviews_system-main/
├── android/                        # Android project & Gradle build config
│   └── app/google-services.json    # Firebase Android config
├── ios/ macos/ linux/ windows/ web/# Multi-platform Flutter targets (Firebase configured for Android & Web)
├── firebase.json                   # Firestore Enterprise DB, location & Auth config
├── .firebaserc                     # Default Firebase project: ai-mock-interview-sys26
├── firestore.rules                 # Security rules for all 7 Firestore collections
├── firestore.indexes.json          # Composite & single-field Firestore indexes
├── pubspec.yaml                    # Dependencies & SDK constraints
├── lib/
│   ├── main.dart                   # App entry point, Firebase init, MultiProvider & MaterialApp.router
│   ├── firebase_options.dart       # Platform Firebase options (Web & Android)
│   ├── core/
│   │   ├── constants/app_constants.dart   # App metadata, Gemini model config, 8 sector definitions
│   │   ├── routes/app_router.dart         # GoRouter config, auth guards & bottom nav shell
│   │   ├── theme/app_theme.dart           # Material light theme configuration
│   │   └── utils/
│   │       ├── date_formatter.dart        # Date/time formatting helpers
│   │       ├── score_utils.dart           # Score parsing & mean computation (0–10 scale)
│   │       └── validators.dart            # Form & answer input validation
│   ├── data/
│   │   └── preset_job_roles.dart          # 29 built-in preset roles across 8 sectors
│   ├── models/                            # Typed data models & Firestore converters
│   │   ├── user_model.dart
│   │   ├── job_role_model.dart
│   │   ├── interview_session_model.dart
│   │   ├── interview_question_model.dart
│   │   ├── user_answer_model.dart
│   │   ├── ai_feedback_model.dart
│   │   ├── interview_history_model.dart
│   │   ├── interview_result_bundle.dart
│   │   ├── firestore_converters.dart
│   │   └── models.dart                    # Barrel export
│   ├── services/
│   │   ├── firestore_collections.dart     # Typed CollectionReference accessors (DB: ai-mock-interview)
│   │   ├── firestore_service.dart         # CRUD operations, role seeding, history & cascade delete
│   │   └── interview_session_storage.dart # Local save/resume snapshots via SharedPreferences
│   ├── shared/widgets/                    # Reusable UI components
│   │   ├── app_bottom_nav.dart
│   │   ├── app_logo.dart
│   │   ├── app_text_field.dart
│   │   ├── category_pill.dart
│   │   ├── primary_button.dart
│   │   ├── score_badge.dart
│   │   └── state_views.dart
│   └── features/
│       ├── authentication/
│       │   ├── providers/auth_provider.dart
│       │   ├── services/auth_service.dart
│       │   └── screens/ (splash, login, signup)
│       ├── home/
│       │   ├── providers/interview_history_provider.dart
│       │   └── screens/home_dashboard_screen.dart
│       ├── interview_setup/
│       │   ├── providers/interview_setup_provider.dart
│       │   └── screens/interview_setup_screen.dart
│       ├── live_interview/
│       │   ├── providers/live_interview_provider.dart
│       │   ├── services/ai_interview_service.dart
│       │   └── screens/live_interview_screen.dart
│       ├── interview_result/
│       │   └── screens/interview_result_screen.dart
│       ├── interview_history/
│       │   └── screens/interview_history_screen.dart
│       └── profile/
│           └── screens/ (profile, edit_profile, account_details, privacy_help)
└── test/
    ├── interview_session_storage_test.dart
    ├── models_test.dart
    ├── services_and_validators_test.dart
    └── widget_test.dart
```

---

## Screens & Navigation Routes

Configured in [app_router.dart](lib/core/routes/app_router.dart) using `GoRouter` with automatic auth redirect guards:

| Route | Screen | Access | Description |
| --- | --- | --- | --- |
| `/` | `SplashScreen` | Public | Initial loading & auth check |
| `/login` | `LoginScreen` | Unauthenticated | Email/password sign in |
| `/signup` | `SignUpScreen` | Unauthenticated | New user registration |
| `/home` | `HomeDashboardScreen` | Auth (Tab 1) | Overview, quick start, resume saved interviews |
| `/history` | `InterviewHistoryScreen` | Auth (Tab 2) | Past interview sessions & scores |
| `/profile` | `ProfileScreen` | Auth (Tab 3) | User profile & settings menu |
| `/setup` | `InterviewSetupScreen` | Authenticated | Sector, role, type, difficulty & question count setup |
| `/live-interview` | `LiveInterviewScreen` | Authenticated | Active Q&A with text/voice input & save/exit |
| `/result/:sessionId` | `InterviewResultScreen` | Authenticated | Final score, summary, strengths/weaknesses & Q&A feedback |
| `/profile/edit` | `EditProfileScreen` | Authenticated | Update user profile details |
| `/profile/account` | `AccountDetailsScreen` | Authenticated | View account metadata |
| `/profile/privacy-help` | `PrivacyHelpScreen` | Authenticated | Privacy info & help guide |

---

## Supported Interview Sectors

Defined in [app_constants.dart](lib/core/constants/app_constants.dart), matching the Interview Setup grid:

1. **IT & Engineering** (`IT & Tech`) — e.g. Flutter, Android, Web, Full Stack, Backend, Software Engineer, Data Analyst, AI/ML, Cybersecurity
2. **Management & HR** (`Management`)
3. **Government & Public** (`Gov & Public`)
4. **Banking & Finance** (`Banking & Finance`)
5. **Healthcare & Pharma** (`Healthcare`)
6. **Sales & Marketing** (`Sales & Mktg`)
7. **Law & Legal** (`Law & Legal`)
8. **Education & Teaching** (`Education`)

Users can also create **custom job roles** with their own keywords/topics, which are stored privately under their user ID.

---

## AI Interview Pipeline

Implemented in [ai_interview_service.dart](lib/features/live_interview/services/ai_interview_service.dart):

```text
LiveInterviewProvider
        │
        ▼
InterviewAiCoordinator (25s timeout + graceful fallback)
        ├──► FirebaseAiInterviewService  (Live Gemini via Firebase AI Logic)
        │        • Model: GEMINI_MODEL dart-define (default: gemini-helium)
        │        • responseMimeType: application/json
        │        • ThinkingLevel.low for fast structured responses
        │
        └──► MockInterviewAiService      (Offline fallback if AI Logic fails/unavailable)
                 • Role- & sector-aware question pool
                 • Heuristic scoring + feedback
                 • Explicitly tagged with isMock = true
```

Core AI operations:
1. **`generateQuestions()`** — Produces `totalQuestions` distinct, non-repetitive interview questions tailored to sector, role, keywords, difficulty, and interview type.
2. **`evaluateAnswer()`** — Scores each response from `0.0` to `10.0` (`isCorrect` when `score >= 6.0`) and returns `relevance`, `technicalCorrectness`, `completeness`, `strengths`, `weaknesses`, `idealAnswer`, and `suggestions`.
3. **`generateOverallSummary()`** — Generates a concise session summary, strengths, weaknesses, and improvement tips. The `overallScore` is always calculated from the exact floating-point mean of evaluated questions (`ScoreUtils.computeAverageScore`) to avoid LLM arithmetic drift.

---

## Firebase & Firestore Schema

- **Project ID:** `ai-mock-interview-sys26`
- **Database:** `ai-mock-interview` (Enterprise Edition, `asia-south1`)
- **Auth Provider:** Email/Password

The app uses **7 typed Firestore collections** ([firestore_collections.dart](lib/services/firestore_collections.dart)):

| Collection | Purpose | Indexed Fields (`firestore.indexes.json`) |
| --- | --- | --- |
| `users` | User profiles & metadata | `email` |
| `job_roles` | Preset & user-created custom roles | `(is_custom, is_active, sector_name)` & `(is_custom, created_by, is_active)` |
| `interview_sessions` | Active & completed interview metadata | `(user_id, started_at DESC)` |
| `interview_questions` | AI-generated questions per session | `(session_id, question_number ASC)` |
| `user_answers` | Candidate text/voice answers | `question_id` |
| `ai_feedback` | Per-question scores, ideal answers & tips | `(session_id, created_at ASC)` |
| `interview_history` | Completed session summary snapshots | `session_id` |

Security rules are defined in [firestore.rules](firestore.rules).

> **Platform note:** [firebase_options.dart](lib/firebase_options.dart) currently configures **Android** and **Web**. To run on **iOS**, **macOS**, **Windows**, or **Linux**, register those apps in Firebase and re-run `flutterfire configure`.

---

## Getting Started

### Prerequisites

- **Flutter SDK** (Dart `^3.12.2`)
- **Android Studio / Android SDK + Emulator** (for Android) or **Google Chrome** (for Web)
- Firebase project access (already configured in `firebase_options.dart` and `android/app/google-services.json`)

### 1. Install Dependencies

```bash
flutter pub get
```

### 2. Run on Android Emulator

List and launch an emulator:

```bash
flutter emulators
flutter emulators --launch <emulator_id>
```

Run the app on the emulator:

```bash
flutter run -d <device_id>
```

> If your Flutter SDK warns that Gradle `9.1.0` is below its minimum (`9.3.1`), either upgrade `android/gradle/wrapper/gradle-wrapper.properties` or pass `--android-skip-build-dependency-validation`:
> ```bash
> flutter run -d emulator-5554 --android-skip-build-dependency-validation
> ```

### 3. Run on Web (Chrome)

```bash
flutter run -d chrome
```

### 4. Override the Gemini Model (Optional)

By default, the app uses `gemini-helium` ([app_constants.dart](lib/core/constants/app_constants.dart)). Override it at run/build time:

```bash
flutter run -d emulator-5554 --dart-define=GEMINI_MODEL=<model-name>
```

---

## Running Tests

Run the unit and widget tests under `test/`:

```bash
flutter test
```

Run static analysis:

```bash
flutter analyze
```

---

## Troubleshooting (macOS / External Drive)

If you develop on macOS using an external **exFAT** drive (such as `/Volumes/T7 Shield`), you may hit these issues:

1. **`ANDROID_USER_HOME` pointing to an unmounted volume:**
   If Gradle fails referencing `/Volumes/AndroidAVD`, override it to your local home folder and stop stale daemons:
   ```bash
   ./android/gradlew -p android --stop
   export ANDROID_USER_HOME="$HOME/.android"
   export ANDROID_AVD_HOME="$HOME/.android/avd"
   ```
2. **macOS AppleDouble (`._*`) metadata files breaking Gradle:**
   macOS creates `._*` files next to resources and compiled `.class` files on exFAT volumes, causing `parseDebugLocalResources` or `ClasspathEntrySnapshotTransform` failures inside `classes.jar`.
   - Remove stale metadata files:
     ```bash
     find android/app/src build -name '._*' -delete
     ```
   - [android/build.gradle.kts](android/build.gradle.kts) is configured to place Gradle build intermediates on the internal APFS filesystem (`~/.gradle/flutter-builds/mock_interviews_system-main`) and copy the finished APK back to `build/app/outputs/flutter-apk/` so Android builds stay clean and fast.
3. **Gradle version check (`9.1.0` vs `9.3.1`):**
   Pass `--android-skip-build-dependency-validation` when running with newer Flutter versions, or update `distributionUrl` in `android/gradle/wrapper/gradle-wrapper.properties`.

---

*Built with Flutter, Cloud Firestore, Firebase Auth, and Gemini (Firebase AI Logic).*
