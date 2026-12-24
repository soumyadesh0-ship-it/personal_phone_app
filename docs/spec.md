# Personal Phone App: Product Brief (v1)

Owner: Soumya | Status: final draft for build (v3) | Source: two photos of handwritten notes | December 2026

> Copied verbatim from the 28-page PDF **Personal Phone App: Product Brief (v1)** as the primary source of truth.

---

## Final draft v3 (read this first)

Status: final draft for build. Sections 1 to 30 still apply unless this section conflicts with them. Where they conflict, this section and section 31 win. Section 30.4 (the old weekly template) is replaced by section 31.

Purpose: one personal Android app that plans and tracks study, DSA practice, internships and hackathons, creative posting, drawing and hardware, health and screen time, and shows each week whether it fits.

### Scope for the first release (must have)

- Capture: voice, text and paper photo (section 8.1).
- Today: screen time against a limit, refocus tiles, Redirect button, deadlines, three priorities (section 26).
- Tasks and time blocks with Google Calendar sync (section 8.2), and the evening review (section 8.3).
- Academics: IITM BS deadlines, PCCOE tasks, Apna Sigma modules with a pace estimate, clash check, CGPA planner (sections 27.1 and 27.2).
- Semester setup: syllabus and weightage mapping (section 29).
- DSA and LeetCode log: problems, topics, language, time taken, solved without help (section 31.5).
- GitHub and LinkedIn log: commits, repositories, posts, profile updates (section 31.5). Logged by hand in v1; no API.
- Creative: YouTube and Instagram posting plan (one to two posts a week each), post log, metrics (sections 27.6 and 31.5).
- Career: internship and fellowship pipeline, application log, hackathon filter, ideas log (sections 27.3 to 27.5).
- Projects: Open Terminal prototype tracker, personal app build, hardware projects (section 31.6).
- Workout system and monthly tests (section 20). Analysis tab with the capacity report (section 19). Lock (section 8.6).

### Should have (after the first release)

Android screen-time reading; AI observations; weekly AI summary; AI syllabus parsing.

### Not in v1

iOS; multiple users; Play Store release; hard blocking of apps; medical coaching; automatic scheduling without your confirmation; automatic posting to YouTube or Instagram; LinkedIn or GitHub API integration.

### Capacity engine (new in v3)

Every routine and project has a weekly budget in hours (section 31.1). The app adds the budgets and compares the total with the hours your schedule actually has. Green means the total fits. Amber means up to 10% over. Red means more than 10% over. Three modes exist: Full (about 28.5 hours of budget), Core (about 21.75) and Minimum (about 9). The app suggests a mode from the deadlines in the next seven days, and you confirm it.

### Priority order when time runs out

1. College and IITM deadlines.
2. Apna Sigma modules (paid, certificate, DSA).
3. LeetCode: at least one problem a day.
4. Open Terminal prototype, until its shortlisting (time-boxed).
5. Internship applications (January to March peak).
6. YouTube and Instagram: at least one post a week each.
7. GitHub commit and LinkedIn post: at least one a week.
8. Workout: at least two sessions a week.
9. Personal app build.
10. Hardware projects.
11. Drawing: at least 15 minutes a day, as the screen-time redirect.

Rule: never drop a routine to zero. Projects (items 4, 9 and 10) may pause in Minimum mode.

---

## 1. Summary

A private Android app for one person (you) that captures thoughts by voice, text or a photo of a paper page, shows where time actually goes, plans the day with time blocks linked to Google Calendar, and closes each day with a short, neutral review.

## 2. Why this exists

Your notes describe five needs: capture thoughts ("yap" voice notes and handwriting) and get value from them; see how time is spent and judge how productive a day was; get insight from your own thinking, including how you approach problems and handle people; put time on better things, with 2027 health and career goals behind it; and lock the app with fingerprint or face.

## 3. Problem

Thoughts, plans and time use live in separate places: voice notes, paper and the calendar. Nothing connects them, so there is no daily review and no pattern to learn from.

## 4. Goals for v1

1. Capture any thought in under 30 seconds, in any format.
2. Plan each day with time blocks that match your calendar.
3. Complete a five-minute evening review on most days.
4. Track daily exercise against 2027 targets.
5. Get observations from your own writing, not verdicts about yourself.

## 5. Success measures (after 4 weeks)

- At least one capture on 20 of 28 days.
- Evening review completed on 15 of 28 days.
- Captures on low days, not only good ones.
- At least one decision changed because of a review.

## 6. Users

v1 has one user: you. One device, no accounts, no sharing. A later business version may reuse the data model, but that is out of scope now.

## 7. Scope

### Must have (v1)

1. Capture: voice (transcribed), text, and a photo of a paper page (text extracted, you confirm).
2. Entries: every capture saved with time, type and tags.
3. Tasks and time blocks, with two-way Google Calendar sync.
4. One-tap block status: done, partial, skipped.
5. Evening review: planned vs done, time by category, one question.
6. Goals: 2027 health and career milestones.
7. Lock: fingerprint or face on open.
8. Privacy: data stored on the phone by default.

### Should have (after must-haves are done)

9. Screen-time summary (Android only).
10. AI observations on entries, on request.
11. Weekly trend summary.

### Not in v1

- iOS version
- Multiple users, sharing or community features
- Play Store release
- Medical, fitness-coaching, diet or body tracking
- Personality typing or psychological labels
- Automatic scheduling without your confirmation
- Business or analytics dashboards
- Wearables

## 8. Feature specifications

### 8.1 Capture

- Voice: up to 10 minutes per entry. Transcribe on the phone where supported, otherwise in the cloud, controlled by a setting. Show the transcript for editing before saving.
- Text: plain text box.
- Photo: take or pick a photo, extract text, and show the result for correction before saving. Keep the original photo. Handwriting accuracy is not guaranteed.
- Tags: the app suggests from Health, Career, Study, Personal, Business and Thoughts. You confirm.
- People: names you mention stay on the phone. They are not sent to any AI unless you choose.
- Raw audio is deleted after 30 days by default. Transcripts stay unless you delete them.

### 8.2 Tasks and time blocks

- Task: title, category, estimate in minutes, optional due date, status.
- Block: start, end, optional linked task, category, status (planned, done, partial, skipped), one-line note.
- Google Calendar: read events to show busy time; write blocks as events prefixed "[Block]".
- Each morning the app suggests up to three priorities and their blocks. You confirm each one. Nothing is rescheduled silently.

### 8.3 Daily review

- One notification at your chosen time (default 9:30 pm).
- Shows: blocks planned vs done, minutes by category, number of captures, one neutral observation, and one question you can answer by voice or text.
- No single productivity score in v1. The review shows numbers and facts. A score can be added later, but a judged score is easy to make harsh.
- A missed review is marked not done. Nothing resets and nothing is penalised.

### 8.4 AI observations

- Runs only when you tap Analyse on an entry or on the review, and only for entries whose AI switch is on.
- Up to three observations per entry, each tied to your own words.
- Questions over labels. Example: "You broke the problem into three steps before picking one. What made you choose the second?"
- For entries about people: describes what was said, what options came up, and what you could try. It does not judge the other person or guess their motives.
- Never diagnoses, labels or personality types.
- Crisis safeguard: if an entry shows signs of self-harm or crisis, the app shows a support message with Tele-MANAS (14416, free, India) and does not analyse that entry.

### 8.5 Goals

- Health 2027: log daily exercise sessions. Monthly test day with self-entered numbers for push-ups, split progress and handstand hold. Milestones are checkboxes. No streak penalties.
- Career: patent, business ideas, content creation (knowledge hub), source of income. Each has milestones and a list of linked entries.
- Side quests: kept as an unsorted list until you decide where they belong.
- Internship: crossed out in your notes, so excluded. *(Note: superseded by Final draft v3 and section 27.3, where internships and fellowships are included.)*

### 8.6 Lock and privacy

- Fingerprint or face to open; auto-lock after one minute in the background.
- Encrypted local database. No server in v1.
- Only text you choose to analyse leaves the phone, one entry at a time, with a monthly spending cap on the AI account.
- Backups are off by default; if turned on, they are encrypted.
- No ads and no third-party analytics.
- One-button export of all your data.

## 9. Platform constraints (verify before building)

- Android: reading per-app usage time needs the Usage Access permission. Google Play treats this as sensitive data. A published app needs a declaration form, a demo video and review. A development build installed directly on your phone avoids Play review. Your notes say "download and run as developer", which I read as this.
- iOS: third-party apps cannot read per-app usage time. Screen Time data appears only inside Apple's sandboxed views. Fallback on iOS: upload a screenshot of the Screen Time summary; the app reads it and you confirm the numbers.
- Google Calendar: standard OAuth access. Personal use needs no review.

## 10. Screens

Bottom navigation has five tabs: Today, Capture, Journal, Analysis and Workout. Review, Calendar, Goals and Settings open from Today.

| # | Screen | Purpose |
|---|--------|---------|
| 1 | Lock | Fingerprint or face to open |
| 2 | Today | Priorities, blocks, capture button |
| 3 | Capture | Voice, text, photo |
| 4 | Journal | Entries, search, tags, observations |
| 5 | Analysis | Time by category, plan vs done, screen time, themes, goal progress, summary |
| 6 | Workout | Today's session, ladders, monthly tests, log |
| 7 | Review | Evening card |
| 8 | Calendar | Day and week blocks |
| 9 | Goals | Health and career goals and milestones |
| 10 | Settings | Review time, AI switch and cap, calendar, screen time, lock, export |

## 11. User flows

- Morning: unlock, open Today, choose up to three priorities, confirm blocks.
- Thought: capture, speak, check transcript, save.
- Paper page: camera, photo, check extracted text, save.
- Block done: tap block, choose done, partial or skipped, optional note.
- Evening: notification, review card, optional answer, close.

## 12. Data model (high level)

- `Entry`: `id`, `created_at`, `type`, `media_path`, `transcript`, `tags`, `people` (local), `ai_allowed`
- `Task`: `id`, `title`, `category`, `estimate_min`, `due`, `status`
- `Block`: `id`, `task_id`, `start`, `end`, `category`, `status`, `note`, `calendar_event_id`
- `Review`: `date`, `planned`, `done`, `minutes_by_category`, `observation`, `answer`
- `Goal`: `id`, `area`, `title`, `milestones`, `progress`
- `UsageDay` (Android, later): `date`, `app`, `minutes`

All IDs are UUIDs, so a multi-user version later won't need a rewrite.

## 13. Technical approach (recommendation, to confirm)

- Platform: Android only, built in Android Studio with Flutter (Dart).
- Local storage: drift (SQLite) with encryption through SQLCipher. *(Implementation note: modern drift >= 2.32 + sqlite3 uses build hooks with `sqlite3mc`, SQLCipher-compatible; confirm before implementing M1.)*
- Speech: `speech_to_text`, on-device where the phone supports it.
- OCR: `google_mlkit_text_recognition`, on-device.
- Lock: `local_auth` (fingerprint or face).
- Calendar: `googleapis` with `google_sign_in`.
- Charts on the Analysis tab: `fl_chart`.
- Notifications: `flutter_local_notifications`.
- Secure key storage: `flutter_secure_storage`.
- Screen time (M7): a small Kotlin platform channel that reads `UsageStatsManager`.
- AI: every call goes through `ai_client.dart`.
- No backend in v1. Check package versions on pub.dev before installing.

## 14. Time and milestones

Capacity: about one hour every other day, roughly 15 hours a month. Estimated effort (to validate): core v1 60 to 70 hours; AI and photos 20 to 30 hours; screen time 15 to 20 hours. At your current pace the core takes about four months. A helper shortens this.

| Milestone | Weeks | Done when |
|-----------|-------|-----------|
| M1 Foundation | 1 to 2 | Lock works; 10 entries saved on the phone |
| M2 Tasks and calendar | 3 to 5 | A full week planned, blocks visible in Google Calendar |
| M3 Daily review | 6 to 8 | 14 reviews completed using numbers only |
| M4 AI and photos | 9 to 11 | One paper page captured and analysed on request |
| M5 Goals and screen time | 12 to 16 | Goals tracked for one month; screen time on Android if M1 to M4 are done |

At each milestone: keep, change or cut. Milestones can slip; scope doesn't grow to cover the slip.

Section 25 replaces this table with the updated milestones, which include the Analysis tab and the workout system.

## 15. Kill and change rules

- Captures on fewer than three days in a week after week 6: remove the photo path first.
- Review skipped on more than four of 14 days: cut the review to three fixed questions.
- AI observations judged unhelpful in three of five tries: keep the numbers, drop the AI.
- Any feature running more than two sessions over its estimate: stop and reassess.

## 16. Behaviour rules built into the app

- Any entry counts. No minimum length.
- Missed days reset nothing.
- At most two notifications a day.
- Defaults are the smallest version of each feature.
- No feature exists only to track the app itself.

## 17. Risks

- Scope creep. The notes list more than ten ideas. The must-have list is fixed until M3 is done.
- Time. At current capacity, the full scope takes six to nine months.
- Sensitive content. Entries can contain health or emotional details. They are stored locally, with the crisis safeguard.
- Recognition errors. Handwriting and speech need confirmation before saving.
- AI cost and quality. Monthly cap and per-entry switch.
- Platform. Screen time is Android-only.
- Publishing. A Play Store release later needs declarations for usage access.

## 18. Decisions needed

1. Phone: Android. Decided.
2. Build: Android Studio with Flutter. Decided.
3. AI: one pay-as-you-go API key with a monthly cap, starting on a free tier. Provider not yet chosen: Gemini (default for the free tier) or Claude (section 21).
4. Audio retention: 30 days (default; change if you want).
5. Review time: 9:30 pm (default).
6. Side quests: an unsorted list until you decide (default).
7. Business link: open. Decide after the first two milestones whether the data model becomes the planner product.

## 19. Analysis tab

The Analysis tab shows where your time and attention went, using numbers the app computes on the phone.

A period switch at the top (Day, Week, Month) changes all six sections below.

1. Time by category: minutes from completed and partial blocks, grouped as Health, Career, Study, Personal and Business. Shown as a bar chart. Unlogged time appears separately.
2. Plan vs done: planned, done, partial and skipped blocks per day, as a stacked bar chart.
3. Screen time (Android, when enabled): the top five apps by minutes and the total. You choose which apps count as distraction; their total is shown on its own line.
4. Themes: capture counts by tag, plus the ten most repeated content words from your entries (stop words removed).
5. Observations: AI observations you have analysed, newest first, each linked to its entry.
6. Goal progress: workout sessions completed against target each week, and monthly test results for push-ups, split distance and handstand hold.

Rules:

- Every count is computed on the phone, not by AI.
- The AI writes one summary per period, only when you tap Summarise, using prompt P3 from section 23 and the computed numbers only.
- No productivity score in v1.
- Nothing on this tab leaves the phone except the summary text, and only when you request it.

## 20. Workout system (2027 health goal)

The workout system turns your 2027 goals into fixed progression ladders, monthly tests and a daily session the app can show without any AI.

### 20.1 Goals and default targets

Editable in the app:

- Daily exercise: at least five training sessions a week, 25 to 35 minutes each, plus a 10-minute movement minimum on rest days.
- Push-ups: 30 consecutive full push-ups with good form.
- Splits: front split with both hips on the floor, measured as hips-to-floor distance in cm.
- Handstand: a 30-second freestanding hold.

### 20.2 Monthly tests

Run on the first Sunday of each month, and only when you are not sore. Rest 3 minutes between tests.

- Push-ups: maximum consecutive reps with good form. Good form means a straight line from head to heels, chest reaching just above the floor, and arms fully straight at the top. Stop when form breaks.
- Front split: hips-to-floor gap in cm for each leg, recorded separately.
- Handstand: wall-supported hold in seconds (best of two tries), then freestanding attempts in seconds (0 if none).
- Pike push-ups: maximum reps, a handstand prerequisite.

### 20.3 Progression ladders

Move up one level after you reach the top of the rep range in two sessions in a row. Move down one level if form breaks in two sessions in a row.

Push-up ladder:

| Level | Exercise | Sets × reps | Rest |
|-------|----------|-------------|------|
| P1 | Incline push-up, hands on a sturdy table | 3 × 8 to 12 | 60 s |
| P2 | Knee push-up | 3 × 8 to 12 | 60 s |
| P3 | Full push-up | 3 × 6 to 10 | 75 s |
| P4 | Full push-up, 3-second lowering | 3 × 6 to 8 | 75 s |
| P5 | Feet-elevated push-up, feet on a chair | 3 × 6 to 10 | 90 s |
| P6 | Pike push-up | 3 × 6 to 10 | 90 s |

Split ladder (daily flexibility, 10 to 15 minutes; hold each stretch without bouncing, breathing slowly):

| Level | Stretch | Hold | Repeats |
|-------|---------|------|---------|
| S1 | Seated hamstring stretch | 45 s | 2 per leg |
| S2 | Low lunge, hip flexor stretch | 45 s | 2 per side |
| S3 | Butterfly | 60 s | 2 |
| S4 | Front split, hands on two stacked books | 30 s | 3 per leg |
| S5 | Front split, hands on one block | 30 s | 3 per leg |
| S6 | Front split, hands on the floor | 60 s | 2 per leg |

When you hold a level comfortably for 60 seconds, move to the next one.

Handstand ladder (3 to 4 times a week, 10 to 15 minutes after strength work):

| Level | Drill | Sets × time |
|-------|-------|-------------|
| H1 | Wall-facing hold, hands 30 cm from the wall, chest to the wall | 3 × 10 s |
| H2 | Chest-to-wall handstand, back to the wall, arms straight | 3 × 15 to 20 s |
| H3 | Wall walks, feet up then hands in | 3 × 5 reps |
| H4 | Wall handstand facing away from the wall | 3 × 20 to 30 s |
| H5 | Kick-up to a wall handstand, with a spotter or mat | 5 attempts |
| H6 | Freestanding hold, with a mat and a spotter nearby | 3 attempts, record the best |

Core block (every training session, about 8 minutes): plank 3 × 30 to 45 s; dead bug 2 × 8 per side; hollow hold 2 × 20 s.

### 20.4 Weekly plan (default)

| Day | Focus | Length |
|-----|-------|--------|
| Mon | Push-up ladder and core | 30 min |
| Tue | Handstand ladder, pike push-ups and core | 30 min |
| Wed | Split ladder and core | 25 min |
| Thu | Rest: 20-minute walk and 10-minute stretch | 30 min |
| Fri | Push-up ladder and core | 30 min |
| Sat | Handstand ladder and split ladder | 35 min |
| Sun | Rest, or monthly test on the first Sunday | 0 to 20 min |

Five training days and two rest days. The 10-minute movement minimum still applies on rest days.

### 20.5 Session template

1. Warm-up, 5 min: jumping jacks 60 s; arm circles 30 s each way; wrist rocks 30 s; cat-cow 60 s; inchworms 5 reps.
2. Focus block: the ladder level the app shows for each exercise.
3. Core block: section 20.3.
4. Cool-down, 5 min: stretch the muscles you trained, 30 s each.

Each exercise shows its name, level, sets, reps or seconds, rest and one form cue. The numbers come from the ladder. The AI changes them only when you ask.

### 20.6 How goals are given to the app

The goal profile holds: goal name, target, target date, current level (from tests), days per week, minutes per session, equipment (none, wall, chair, bench, blocks or mat), limitations (free text), and AI adjustment on or off.

- Current goals: the four in section 20.1.
- New goal: type it in, for example "pull-ups" or "5 km run". The AI proposes a ladder (prompt P7). You approve or edit it before the app uses it.
- Adjust today: the AI returns one session (prompt P1). The app checks every exercise against the ladder library and rejects any exercise not in it.

### 20.7 Safety rules (built into the app and the prompts)

- Stop on sharp pain, joint pain, dizziness or chest discomfort.
- Wrist or shoulder pain: drop to the level below and reduce reps.
- Monthly tests only once a month, never on a sore day.
- Two rest days a week, always.
- This is not medical advice. Check with a doctor before starting if you have a heart, joint or back condition, or an injury that has not healed. The app shows this note once at setup.

## 21. AI provider and cost

Use one pay-as-you-go API key with a monthly spending cap. Chat subscriptions do not include API access.

- Start on a free tier while you build. Google's Gemini API offers a free tier for Flash models with rate limits. One source puts the daily limit at about 1,000 requests, but limits change, so check the rate limits when you set up (Gigabit, Gemini API pricing). Google removed Pro models from the free tier on April 1, 2026.
- Paid price for the cheapest current Flash-Lite model: $0.30 per million input tokens and $2.50 per million output tokens, as of December 18, 2026 (Maxim, Gemini Flash Lite pricing). Sources disagree on newer models, so confirm on Google AI Studio pricing before you set a cap.
- Alternative: the Claude API, pay-as-you-go, using the model string `claude-haiku-5-5` (the fastest model in the current lineup). Check its pricing page before choosing.
- Keep all AI calls in one file, `ai_client.dart`. Switching providers then changes one file.
- Set the monthly cap in the provider console before you test. Check usage weekly during the first month.
- Store the key with `flutter_secure_storage` and never commit it to Git. Anyone who extracts the key from an installed app can use it, so this setup is for your own phone only. A public release needs a backend that holds the key.
- Estimate usage only after two weeks of real use.

Figures here come from search results dated 21 December 2026, not from Google's pricing page. Confirm them before setting a cap.

## 22. Flutter and Android Studio setup

Set up Android Studio and Flutter once, then build and run the app on your own phone over USB.

1. Install Android Studio (latest stable) and the Flutter SDK from flutter.dev. Dart comes with Flutter.
2. Run `flutter doctor` and fix every item marked with a cross. Accept Android licences with `flutter doctor --android-licenses`.
3. On your phone, turn on Developer options and USB debugging, connect by cable, and approve the computer.
4. Create the project: `flutter create --platforms=android personal_phone_app`
5. Run `flutter run` and choose your phone. The first build takes several minutes.
6. Add the packages from section 13 with `flutter pub add`. Check current versions on pub.dev first.
7. Keep this document as `docs/spec.md`, and the prompts as text files in `prompts/`, so an AI coding assistant can read them.

Folder layout:

```text
lib/
  core/       database, ai_client, lock
  features/   capture, tasks, review, analysis, workout, goals, settings
  prompts/    one .txt file per prompt in section 23
android/      Kotlin platform channel for usage stats (M7)
docs/         spec.md (this document)
```

## 23. Prompt pack for the app

These prompts run inside the app. Variables in `{braces}` are filled by the app. The app sends only the fields a prompt lists.

Every prompt starts with this shared line: `You are not a doctor or therapist. Never diagnose. Use only the data given. Reply in the requested format only.`

### P1 Workout session (JSON)

System:

> You plan one workout session for one adult, using only exercises from this library: {library_names}. Use the ladder levels given. Change a level only if pain_reported is true. If pain_reported is true, return a mobility-only session with pain_reported set to true. Respond with JSON only, with the keys session_name, total_minutes, pain_reported, exercises (each item has name, level, sets, reps_or_seconds, rest_seconds, cue) and notes. Each cue is one form cue, under 12 words.

User:

> Goal: {goal}. Current levels: {levels}. Log for the last 14 days: {log_summary}. Minutes available: {minutes}. Equipment: {equipment}. Limitations: {limitations}. Pain reported today: {pain}.

### P2 Entry observations (JSON)

System:

> You help one person reflect on their own note. Use only what the person wrote. Give at most three observations. Each observation is a statement about what they wrote, or a question. Do not label personality, diagnose, or judge the person or anyone they mention. Do not guess anyone's motives. If the note shows signs of self-harm, suicide or crisis, reply with only the word CRISIS. Otherwise respond with JSON only, with the key observations (a list; each item has text and quote). The quote is a short phrase copied exactly from the note.

User:

> Tags: {tags}. Note: {transcript}

### P3 Period summary (plain text)

System:

> Write a summary of one period from the numbers given. Do not invent numbers. Do not give a productivity score. Write at most five sentences: the largest category by minutes; planned vs done; one pattern in the numbers; one neutral question for the person.

User:

> Period: {period}. Minutes by category: {category_minutes}. Blocks: planned {planned}, done {done}, partial {partial}, skipped {skipped}. Captures: {capture_count}. Top screen-time apps: {apps}.

### P4 Evening question (plain text)

System:

> Write one reflective question about the day's data below. Keep it under 20 words. It must not judge the person. Output the question only.

User:

> Done blocks: {done_titles}. Skipped blocks: {skipped_titles}. Captures today: {captures}.

### P5 Handwriting cleanup (plain text)

System:

> The text came from OCR of a handwritten page. Fix obvious OCR errors only. Do not add or remove content. Mark any uncertain word as [?word?]. Output plain text only.

User:

> {ocr_text}

### P6 Weekly patterns (plain text)

System:

> From the captures below, name up to three recurring topics and how often each appears. Use only the counts and short quotes given. No judgments.

User:

> Captures for the week, each with tags and transcript: {captures}

### P7 New goal ladder (JSON)

System:

> The person wants to train a new goal: {new_goal}. Propose a ladder of four to six levels. Each level has one concrete exercise, sets and reps or seconds, and a rule to move up. Keep it conservative. Respond with JSON only, with the keys goal, levels (each item has level, exercise, sets_reps_or_seconds, move_up_rule) and safety_notes.

User:

> Current level: {current}. Equipment: {equipment}. Limitations: {limitations}.

### Crisis pre-check

Before P2 or P3 runs, the app checks the text on the device against a short list of self-harm and crisis phrases, kept in one file. If a phrase matches, the app skips the AI, shows the support message from section 8.4, and offers Tele-MANAS (14416). The check in P2 is a second layer, not the first.

## 24. Build prompts for AI coding help

Use these with an AI coding assistant, one milestone at a time. Paste the shared header first, and attach the section of this document that the milestone names.

Shared header:

> I am building an Android-only personal app with Flutter in Android Studio. Stack: drift (encrypted SQLite), local_auth, speech_to_text, google_mlkit_text_recognition, googleapis with google_sign_in, fl_chart, flutter_local_notifications, flutter_secure_storage. No backend. Follow the attached spec section {section}. Write small files, one concern each, and explain each file in one sentence. Then give me the test steps to run on my phone.

- M1 Lock and entries (sections 8.6 and 12): Build the lock screen with `local_auth`, requiring fingerprint or face on open and locking again after 60 seconds in the background. Then build the Capture screen with a text box and a save button, stored in an encrypted drift table called `entries` with the fields in section 12.
- M2 Tasks and calendar (section 8.2): Build the task and block tables from section 12, and a Today screen listing up to three priorities. Connect Google Calendar read-only first. Write blocks only after I confirm each one.
- M3 Evening review (section 8.3): Build the Review screen showing planned vs done and minutes by category, computed from the tables, with no score. Schedule one daily notification at the time set in Settings.
- M4 AI and photos (sections 8.1, 8.4 and 21): Add `ai_client.dart` as the only file that calls the AI provider. Add voice capture with `speech_to_text`, and photo capture with `google_mlkit_text_recognition` plus a confirm step. Use prompts P2 and P5 from section 23, loaded from `prompts/` as text files.
- M5 Analysis tab (section 19): Build the Analysis tab with `fl_chart`. Compute every count in Dart from the tables. Add the Summarise button, which sends only the computed numbers to prompt P3.
- M6 Workout system (section 20): Store the ladders as a Dart map. The Today workout shows the exact sets from the ladder. Add the monthly test screen with the standards in section 20.2. Add Adjust today, which calls prompt P1 and rejects any exercise name not in the library.
- M7 Screen time, Android (section 19, item 3): Add a Kotlin platform channel that reads `UsageStatsManager` totals per app for today and the last seven days. Ask for Usage Access from Settings. Return totals only, never per-session data.

Debug prompt:

> Error: {error_text}
> File: {file}
> Explain the cause in two sentences, then give the smallest code change that fixes it. Do not rewrite the whole file.

## 25. Updated milestones

| Milestone | Estimated hours | Done when |
|-----------|-----------------|-----------|
| M0 Paper baseline | 0 (no app needed) | Baseline tests written on paper; workout log started this week |
| M1 Foundation | 10 to 15 | Setup done; lock works; 10 entries saved on the phone |
| M2 Tasks and calendar | 15 to 20 | A full week planned, with blocks visible in Google Calendar |
| M3 Daily review | 10 to 15 | 14 reviews completed, numbers only |
| M4 AI and photos | 20 to 30 | One paper page captured and analysed; observations reviewed |
| M5 Analysis tab | 10 to 15 | All six Analysis sections show real data |
| M6 Workout system | 15 to 20 | Ladders, monthly test and Adjust today working |
| M7 Screen time (optional) | 15 to 20 | Android totals shown on the Analysis tab |

The full scope is about 95 to 135 hours. At 15 hours a month, that is roughly six to nine months. M0 costs nothing, so the workout log can start now.

## 26. Front page dashboard

The first screen shows whether today is going to plan, and gives one next step away from the phone.

The page shows, from top to bottom:

1. Screen time today against your daily limit, read from Android usage data. Distraction apps are counted on their own line.
2. Refocus minutes today, as tiles: drawing, hardware, Apna course, IITM study, PCCOE study, internship or hackathon work, and YouTube or Instagram work.
3. A Redirect button. It offers three options from your queue (for example a 25-minute drawing sprint, hardware bench time, or one Apna module) and starts a timer.
4. Deadlines in the next 7 days from the task list, with a CLASH flag where two tracks collide.
5. Today's priorities: up to three, from section 8.2.
6. A nudge when a distraction app runs longer than your set session length (default 30 minutes). The nudge offers the Redirect button. It does not block anything.

Rules:

- Blocking is out of v1. Hard blocking needs sensitive Android permissions and is harder to publish later.
- Refocus minimum per day, default 60 minutes. Editable in Settings.
- No streak penalties and no shame messages. A day over the limit gets a neutral note with the difference in minutes.

## 27. Career, creative and hackathon tracks

Until the app is ready, the spreadsheet `Study_Career_Tracker.xlsx` holds the same structure: Dashboard, Tasks, CGPA, Apna, Pipeline, Ideas, Daily_Log and Creator.

### 27.1 Academic tracks

- PCCOE B.E., IIT Madras BS Data Science, and the Apna College Sigma course, all in one task list with track, due date, status and hours.
- Clash check: flags open tasks due the same day in different tracks, so one of them can be moved before it is due.
- Apna: a module list with status, date last studied and a mini-project flag. The dashboard shows days since the last session.

### 27.2 CGPA planner

- Targets: 8.5 (minimum) and 9 (stretch), both editable.
- Enter credits and SGPA per semester. The planner shows current CGPA and the average SGPA needed in the remaining semesters.
- Assumes credit-weighted CGPA. Check the university rule before relying on it.

### 27.3 Internship and fellowship pipeline

- Each opportunity records: organiser, paid or unpaid, stipend, CGPA requirement, deadline, status and next action.
- CGPA gates seen in listings: many companies ask for 6.0 to 7.5; IIT research programmes list 8.5 (IIT Roorkee SPARK and DAAD WISE, per listings that may be out of date).
- The PCCOE magazine internship is logged as Current. It is paid and non-technical.

### 27.4 Hackathon filter

An event counts as a hackathon in the pipeline only if all four hold:

1. The organiser is an IIT, NIT, central government body or recognised company, confirmed on its official site.
2. The build or pitch runs longer than one night, with a shortlist or pitch round.
3. Prior winners or outcomes are published.
4. The idea can continue after the event through a prototype, pilot, incubation or follow-up pitch. Events that fail any rule stay in the Ideas list, not the pipeline.

### 27.5 Ideas log

Every idea is written down the moment it appears: the problem, who it is for, the track, three scores (problem is real, I can build it, I can reach users), and a status (parked, active, dropped or done). Review the list every two weeks. Only one idea is active at a time.

### 27.6 Creator tracking

- Monthly row: YouTube subscribers, long-form watch hours over 12 months, Shorts views over 90 days, and Instagram followers and posts.
- Current YouTube Partner Program rule: 1,000 subscribers plus 4,000 public watch hours in 12 months, or 10 million valid Shorts views in 90 days.
- From 1 February 2027, new applicants need 8,000 watch hours or 20 million Shorts views, according to YouTube's August 2026 announcement as reported in secondary sources. Creators already in the programme are not affected. Anyone who meets the current rule should apply before 31 January 2027. Verify on YouTube's eligibility page.

### 27.7 Refocus projects

- Drawing: a project list with hours and outputs (pieces, posts).
- Physical hardware: a project list with parts, hours and status.
- Both feed the refocus minutes on the dashboard.

## 28. Feature map: what the app covers

The bottom bar keeps five tabs: Today, Capture, Journal, Analysis and Workout. Plan, Academics, Career and Creative open from Today.

| Area | What it covers | Where it lives |
|------|----------------|----------------|
| Daily | Screen time, redirect, evening review | Today (front page, section 26), Review |
| Academics | PCCOE B.E., IITM BS, Apna Sigma: tasks, deadlines, modules, CGPA | Academics (sections 27.1 and 27.2) |
| Semester setup | Syllabus and weightage mapping at the start of each semester | Academics, Semester setup (section 29) |
| Career | Internship and fellowship pipeline, hackathon filter, applications | Career (sections 27.3 and 27.4) |
| Ideas | Every idea, scored, parked, activated or dropped | Career, Ideas (section 27.5) |
| Creative | Drawing and hardware projects, YouTube and Instagram metrics | Creative (sections 27.6 and 27.7) |
| Health | 2027 workout system and monthly tests | Workout (section 20) |
| Analysis | Time by category, plan vs done, refocus share, summaries | Analysis (section 19) |
| Planning | Active projects, weekly template, milestones | Plan (section 30) |

## 29. Semester setup: syllabus and weightage mapping

Run this at the start of every semester.

1. Upload the syllabus PDF, or paste its text. The app extracts course names, units or topics, and any marks table.
2. Confirm or type the weightage per unit or exam (internal, mid-semester, end-semester, assignments). Nothing is saved until you confirm.
3. Enter exam and assignment dates from the college calendar and the IITM schedule.
4. The app builds the plan:
   - Weekly hours per course = your weekly study hours × (course weight ÷ total weight), then adjusted upward as the next exam gets closer (rising from 1.0 to 2.0 in the last 30 days).
   - The total is normalised so it never exceeds your weekly hours.
   - One task per unit, due three days before the matching exam.
   - Clash check against IITM, Apna and other tasks.

Rules:

- Extraction and weightage parsing use prompt P8 (section 23) and return JSON. The allocation maths runs on the phone, not in the AI. *(Note: P8 is referenced here, but section 23 in the PDF currently ends at P7.)*
- A scanned or unclear syllabus: enter the weightage by hand.
- Each semester is archived on the phone, so past plans stay available.

## 30. Planning the build and the weekly schedule

### 30.1 Active projects: three at a time, maximum

1. Academics (must do): PCCOE and IITM deadlines.
2. Open Terminal prototype: until the offline rounds.
3. Personal app: one slow lane, milestones M1 to M3 first.

Paused until March, each kept as one small weekly slot: Apna (45 minutes), YouTube and Instagram (one batch session), hardware (one evening). Drawing stays as a daily 30-minute redirect.

### 30.2 Timeline (dates to verify on official sites)

- Late December: register for Open Terminal, activate Azure for Students, check the organiser, choose a track.
- January: start internship applications (summer programmes usually open between January and March); design the prototype; app M1.
- February: finish and submit the prototype before shortlisting; app M2; confirm the Imagine Cup deadline.
- March: offline round if shortlisted; app M3.
- April onwards: app M4 and M5; semester setup when the new semester starts.

### 30.3 Open Terminal checklist

- Organiser: listed under eleccio on the registration site. Confirm who runs it and whether the Microsoft venues are confirmed, since one listing says they are subject to approval.
- Format: shortlisting is on a working prototype, not a pitch deck. Offline rounds are 8 hours in one of five cities: Noida, Mumbai, Hyderabad, Bengaluru or Gurugram.
- Registration: one listing gives 28 February 2027 as the close. Others say registration opened in December 2026. Verify.
- Azure for Students gives USD 100 of Azure credit for one year, with no credit card needed, for full-time students aged 18 and over. Activate it before building.
- If shortlisted, budget travel to the venue city, and keep the offline date clear in the calendar.

### 30.4 Weekly template (college 9 am to 5 pm)

*(Superseded by section 31.)*

Weekdays (Monday to Friday):

- 5:30 to 6:00 pm: phone away; travel and a snack.
- 6:00 to 7:30 pm: Academics block. Monday and Wednesday: IITM. Tuesday and Thursday: PCCOE. Friday: catch-up and next week's tasks.
- 7:30 to 8:15 pm: Monday, Wednesday and Friday: Apna (45 minutes). Tuesday and Thursday: app build (45 minutes).
- 8:15 to 8:45 pm: redirect (drawing or hardware), phone away.
- 9:15 pm: five-minute evening review in the app.

Saturday:

- 10:00 am to 1:00 pm: Open Terminal prototype.
- 2:00 to 3:00 pm: app build or Apna.
- 4:00 to 6:00 pm: drawing and hardware.
- Evening: free.

Sunday:

- 10:00 am to 12:00 pm: IITM and PCCOE catch-up.
- 2:00 to 3:00 pm: weekly review: Analysis tab, Creator row, Apna status, next week's three priorities.
- After 4:00 pm: rest.

Total focused work is about 18 hours a week. If that feels too heavy by week three, drop the Apna slot first, then the app slot. Do not drop college or IITM deadlines.

### 30.5 Running it in the app

- Create a Project for each active item, with an end date and milestones.
- Each Sunday, the weekly review generates next week's blocks from this template. You confirm them before they go to the calendar.
- The Analysis tab shows planned against done. If the template isn't holding, the numbers show where.

## 31. Final weekly schedule and capacity engine

### 31.1 Weekly budgets (hours)

| Item | Full | Core | Minimum | Notes |
|------|------|------|---------|-------|
| IITM BS (lectures, assignments, exam prep) | 5 | 5 | 2 | Deadlines first |
| PCCOE coursework and exam prep | 2.5 | 2 | 1 | Most work happens in college hours |
| Apna Sigma (paid, certificate, DSA) | 3.75 | 3 | 1 | 45 minutes on weekdays in Full mode |
| LeetCode (DSA practice) | 2.5 | 2 | 1 | 30 minutes a day in Full mode; three problems at minimum |
| Workout (2027 plan) | 2.5 | 2.5 | 1 | Two sessions at minimum |
| YouTube and Instagram (one to two posts a week each) | 2 | 1.5 | 0.5 | Batch session on Sunday |
| GitHub and LinkedIn | 1.5 | 1 | 0.5 | At least one commit and one LinkedIn post a week |
| Internship applications | 1 | 1 | 0.25 | Up to 3 hours a week in January to March |
| Open Terminal prototype | 3 | 2 | 0 | Until shortlisting or 31 March |
| Personal app build | 2 | 0 | 0 | Paused in Core and Minimum |
| Hardware projects | 1 | 0 | 0 | One evening a week |
| Drawing (redirect) | 1.75 | 1.75 | 1.75 | 15 minutes a day, phone away |
| **Total** | **28.5** | **21.75** | **9** | |

### 31.2 Full mode template (default)

Weekdays (Monday to Friday):

- 5:30 to 6:00 pm: phone away; travel and a snack.
- 6:00 to 7:30 pm: Academics. Monday and Wednesday: IITM. Tuesday and Thursday: PCCOE. Friday: IITM and PCCOE catch-up.
- 7:30 to 8:15 pm: Apna Sigma (45 minutes).
- 8:15 to 8:45 pm: LeetCode (30 minutes), in the same language as your Apna DSA module.
- 8:45 to 9:00 pm: phone away; drawing (15 minutes).
- 9:15 pm: five-minute review in the app and tomorrow's three priorities.
- 6:45 to 7:15 am, Monday, Wednesday and Friday: workout. If mornings don't work, move these to the weekend.

Saturday:

- 9:00 to 9:30 am: workout.
- 10:00 am to 1:00 pm: Open Terminal prototype. After it closes, the personal app.
- 2:00 to 4:00 pm: hardware or GitHub-linked project work, alternating weeks.
- 4:00 to 5:00 pm: longer drawing session (optional).

Sunday:

- 9:00 to 9:30 am: workout.
- 10:00 am to 12:00 pm: content batch. Plan, shoot, edit and schedule one YouTube and one Instagram post. Draft one LinkedIn post.
- 1:00 to 2:00 pm: internship applications (up to one hour outside January to March).
- 2:00 to 3:00 pm: weekly review: capacity report, Apna pace, LeetCode count, GitHub commits, posts, next week's mode and priorities.
- After 3:00 pm: rest.

Full mode fits about 26.5 hours of template time against 28.5 hours of budget. It therefore shows amber by design. Use Full mode for two weeks at most in a row.

### 31.3 Core mode

Same slots, shorter:

- Apna Sigma: 30 minutes on weekdays.
- LeetCode: four days a week.
- Saturday: Open Terminal prototype for two hours.
- No personal app build and no hardware.
- Workout: two weekend sessions and one weekday session.

Core mode fits about 20 hours of template time against 21.75 hours of budget.

### 31.4 Minimum mode

Use this for exam weeks or when energy is low. It keeps every routine alive:

- Weekdays: one 45-minute IITM or PCCOE block for the nearest deadline.
- LeetCode: three problems (Monday, Wednesday and Friday, 20 minutes each).
- Drawing: 15 minutes a day.
- Sunday: one 30-minute content session (one post), one GitHub commit, one LinkedIn post or comment.
- Workout: two sessions.
- Apna Sigma: one 30-minute session on Sunday.
- Internship applications and projects: paused.

Minimum mode fits about 9 hours.

### 31.5 Routines and their rules

- LeetCode: one problem a day at minimum. Log problem, topic, language, time taken and whether you solved it without help. Use the same language as your Apna DSA module (C++ or Java), so the course and the practice reinforce each other.
- GitHub: at least one commit a week. Each project gets its own repository and README.
- LinkedIn: one post a week (a project or learning log) and a profile update each month. Log each post.
- YouTube and Instagram: one post a week each by default; two a week only in Full mode when there is room. Log the topic, the date and the views after seven days. No automatic posting in v1.
- Drawing: 15 minutes a day at minimum, with a longer Saturday session. Log pieces completed.
- Workout: section 20.

### 31.6 Projects (time-boxed)

- Open Terminal prototype: start in January. Confirm the registration dates on the official page and activate Azure for Students before building. Stop date: the offline round or 31 March, whichever comes first.
- Personal app: milestones M1 to M3 are built on Saturdays after the prototype closes. Paused in Core and Minimum mode.
- Hardware projects: one evening a week in Full mode only.
- Internship applications: the Sunday slot from January to March. Log each application with its status and a follow-up date.

### 31.7 Capacity engine rules

- Available hours come from the template for the chosen mode. The app compares them with the budget total.
- Green: budget total within available hours. Amber: up to 10% over. Red: more than 10% over.
- Red for three weeks in a row: the app recommends pausing one project (never a routine) and shows which one.
- Apna pace: the app estimates a finish date from the modules left and the modules completed per week. If that date is more than six months away, the app shows the options: add time, accept the later date, or move another project out of the way.

### 31.8 Choosing the mode

- Core: an IITM or PCCOE deadline falls within the next seven days.
- Minimum: two or more deadlines fall within the same seven days, or you mark a bad week.
- Full: otherwise. The app suggests the mode; you confirm it.

### 31.9 Sleep and recovery

- Settings include a target bedtime (default 10:30 pm). The app does not schedule anything after 9:30 pm.
- If the schedule runs past 10:00 pm on two days in a week, the app shows a warning in the weekly review.

## 32. Glossary

- Yap: your word for a voice-note brain dump.
- Block: a fixed slot on the calendar for one task or category.
- Time boxing: giving a task a fixed time limit.
- Entry: any single capture (voice, text or photo).

## 33. Source note

Built from two photos of handwritten notes. Crossed-out items are excluded. I read the lock line as "face or fingerprint." The platform constraints come from developer forums, Google Play documentation and third-party reports, so verify them before building.
