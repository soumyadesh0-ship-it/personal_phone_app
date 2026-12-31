# Changelog

## 2026-12-29 — Unified Journal, Plan Hub, Exercise Plan JSON, CalendarContract & Capacity Engine

### Added
- **5-tab navigation:** `Today`, `Journal` (merged Capture + Journal), `Plan`, `Analysis`, `Workout`.
- **Exercise plan JSON (`assets/exercise_week.json`):** Monday–Saturday training sessions (60 min each, 360 min / 6.0 h weekly computed dynamically) and Sunday rest day. Wednesday's warm-up flags the assumed 1 min/item duration. Includes one-time disclaimer, §20.7 safety rules, per-session pain toggle (mobility-only handstand/splits), block logging (`done` / `partial` / `skipped`), and §20.2 monthly fitness tests.
- **Journal composer (day-by-day):** bottom 4-control bar (text field, hold-to-record mic, camera, gallery).
  - Voice: `speech_to_text` on-device transcription up to 10 min, editable review dialog, and rule-based command parser for the 4 exact commands (`Log LeetCode`, `Add task`, `Done`, `Note`) — nothing saves silently.
  - Audio retention helper (`AudioRetentionService`): removes raw audio older than 30 days while keeping transcripts.
  - Photo: `image_picker` camera/gallery, EXIF metadata stripped via `package:image`, stored in app-private `journal_photos/`, on-device ML Kit OCR (`google_mlkit_text_recognition`), editable extracted text, thumbnails on day cards, and searchable OCR text.
- **AI client & crisis safeguard:** single `lib/core/ai_client.dart` storing API key in `flutter_secure_storage`, gated by centralized `lib/core/ai/crisis_keywords.dart` / `CrisisChecker` showing Tele-MANAS (`14416`).
- **Additive Drift schema v11:** `planner_tasks`, `planner_blocks`, `apna_modules`, `academic_subjects`, `cgpa_semesters`, `leetcode_entries`, `career_items`, `ideas_log`, `projects_log`, `creative_logs`, `exercise_block_logs`, `monthly_fitness_tests`, `entry_photos`, `app_settings_kv`. Existing encrypted tables (`entries`, `workouts`, v3–v10) untouched.
- **Plan hub:** Academics (PCCOE, IITM BS, Apna Sigma as 3 separate tracks: Web Dev, DSA C++, DSA Java; clash check; weekday 6–7:30 pm suggestion; projected finish dates), Setup Wizard, credit-weighted CGPA planner, LeetCode log (C++/Java only, streak, weekly count, topics, Apna DSA module link), Career (4-rule hackathon filter + ideas), Creative, Projects, and Capacity Engine (Green/Amber/Red + Full/Core/Minimum confirmation).
- **Android `CalendarContract` (`CalendarContractHelper.kt`):** runtime `READ_CALENDAR` / `WRITE_CALENDAR` permissions, zero OAuth, reads busy events, writes confirmed `[Block] <task>` events to chosen calendar.
- **Today screen:** updated with screen time, refocus tiles, Redirect button, today's exercise blocks with exact minutes, deadlines, three priorities, and shortcut to Journal.
- **Settings:** optional AI API key entry (Keystore), Semester Setup shortcut, and one-button JSON export of all tables.
- **Tests:** `test/planner_and_parser_test.dart` (clash check, budget totals vs JSON, LeetCode streak, all 4 voice commands + malformed rejection, crisis check) and `test/journal_and_today_widget_test.dart` (Journal 4-control composer, Today exercise blocks).

### Earlier Milestones
- **M1:** Biometric lock + 60s auto-lock, encrypted Drift DB (`sqlite3mc`), Android Keystore key storage, Capture & Journal.
- **M2:** Design palette, Light/Dark/System themes with persistence, Today dashboard, Journal search/edit.
- **M3:** Analysis dashboard (`fl_chart`), Workout tracker/history/stats, Drift v2 migration.
- **M4 (prior commits):** Digital wellbeing / UsageStatsManager, screen time limits & reminders, encrypted audio recording, mood tracker, activity calendar, expenses, global search, local encrypted backup/restore.
