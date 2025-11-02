# Ephesians Journey — Architecture Notes for Midterm Blueprint

This document explains how the existing Flutter/Dart code under `lib/` powers the Ephesians Journey experience and sketches the backend/API layers that would support the accompanying marketing or companion website described in `index.html`.

## 1. Frontend Stack (Flutter)

| Layer | Responsibilities | Key Files |
| ----- | ---------------- | --------- |
| App shell & theming | Provides color scheme, adaptive navigation (mobile NavigationBar, desktop toolbar), and high-level routing. | `lib/app/journey_app.dart`, `lib/app/shell.dart` |
| Feature screens | Map hub, scroll narrative, study library, quizzes, inventory, progress dashboards. | `lib/screens/**` |
| Data models | Hard-coded chapter intros, study content, quiz bank, color palettes for each chapter. | `lib/data/chapter_data.dart`, `lib/data/quiz_questions.dart`, `lib/utils/chapter_palette.dart` |
| State services | `GameState` (progress/tokens), `SettingsController` (music/effects), `Sfx` (ambient loop and one-shot audio). | `lib/providers`, `lib/services` |
| UI utilities | Color blending helpers, animation packages (`flutter_animate`), confetti overlays, responsive layout logic. | `lib/utils/color_utils.dart`, `lib/screens/map/widgets/**` |

### Widget Tree Snapshot

```
main.dart
└── JourneyApp (MaterialApp)
    └── Shell (StatefulWidget)
        ├── MapHubScreen  (interactive level navigation)
        ├── InventoryScreen (virtue tokens)
        ├── StudyScreen (chapter cards → ChapterStudyScreen)
        └── ProgressScreen (stats + reset)
```

- `ScrollScene` swaps between study detail and `QuizScene`, using `PageRouteBuilder` transitions and `flutter_animate` effects.
- `MapHubScreen` listens to `GameState` and replays confetti when `unlockedLevel` increases.
- `SettingsSheet` listens to `SettingsController` to toggle `Sfx` music/effect playback; settings persist via `SharedPreferences`.

### Persistence & Media

| Service | Purpose | Storage / Assets |
| ------- | ------- | ---------------- |
| `GameState` | Saves unlocked levels, scores, and awarded tokens. | `SharedPreferences` keys `ephesians_unlocked_level`, `ephesians_scores`, `ephesians_tokens`. |
| `SettingsController` | Persists background music & effects toggles. | `SharedPreferences` keys `ephesians_settings_music_enabled`, `ephesians_settings_effects_enabled`. |
| `Sfx` | Streams ambient loop + five SFX clips, recovers from player errors, honours settings toggles. | `assets/audio/*.mp3`, `just_audio`, `audio_session`. |

## 2. Proposed Companion Backend (for Web/Marketing Site)

While the Flutter build stores data locally, a companion website or multi-device sync would benefit from a lightweight API. The following architecture keeps parity with the app while enabling analytics and cohort management.

### Suggested Tech Stack

- **Backend**: Python Flask (or FastAPI) with JWT-secured endpoints.
- **Database**: PostgreSQL storing chapter metadata, leader accounts, quiz results, and resource downloads.
- **Caching**: Redis for leaderboard stats and download counts.
- **Storage**: S3 (or GCS) bucket for media kits, artwork, and downloadable study packets.

### Database Sketch

| Table | Columns (abridged) | Notes |
| ----- | ------------------ | ----- |
| `chapters` | `id`, `slug`, `title`, `key_verse`, `excerpt`, `theme_color` | Mirrors `ChapterIntro` data for server-driven content. |
| `chapter_study_sections` | `id`, `chapter_id`, `scripture`, `themes[]`, `application` | Allows multi-language study notes. |
| `quiz_questions` | `id`, `chapter_id`, `prompt`, `choices[]`, `correct_index`, `explanation` | Seeds both Flutter app and web front-end. |
| `players` | `id`, `email`, `display_name`, `church_role`, `created_at` | Optional when syncing progress to the cloud. |
| `progress` | `player_id`, `chapter_id`, `score`, `unlocked_at`, `token_awarded` | Enables analytics dashboards. |
| `settings` | `player_id`, `music_enabled`, `effects_enabled`, `updated_at` | Surface cross-device preferences. |
| `resources` | `id`, `title`, `chapter_id`, `file_url`, `resource_type` | Powers downloads CTA within marketing site. |

### API Routes

| Route | Method | Description | Consumed by |
| ----- | ------ | ----------- | ----------- |
| `/api/v1/chapters` | GET | Returns intros, palette colors, and study URLs. | Landing page map + study previews. |
| `/api/v1/chapters/<id>/study` | GET | Detailed study content, application points, virtue token info. | ScrollScene equivalents on web. |
| `/api/v1/chapters/<id>/quiz` | GET | Question bank + explanations. | Web quiz widgets; syncs with app updates. |
| `/api/v1/progress` | POST | Submits quiz scores/tokens for a player. | Flutter app when online; web quizzes. |
| `/api/v1/progress/<player>` | GET | Returns stats for dashboards and leaderboards. | Marketing site progress cards, admin CMS. |
| `/api/v1/settings` | GET/PUT | Load or save music/effect preferences. | Cross-device sync with `SettingsController`. |
| `/api/v1/resources` | GET | Lists downloadable art packs, lesson PDFs, media kits. | Download CTA + footer digest. |
| `/api/v1/campaigns/current` | GET | Surface seasonal banner text, countdown, asset bundles. | Landing hero/campaign modules. |

- `progress` updates would trigger notifications or analytics events (e.g., to Segment/GA) to measure chapter completion.
- Rate limiting and CSRF protections should wrap form endpoints, particularly `/progress` and `/settings`.

## 3. Deployment & Testing Notes

- **Flutter targets**: iOS, Android, macOS/Windows desktop, and Flutter Web (Chromium-based browsers). Ambient audio is fully supported on Android/iOS; Web will rely on user interaction before playback (per browser policies).
- **Web marketing page**: host the static HTML/CSS/JS on a CDN or static site host; consume the API to surface live stats and resources.
- **Testing**:
  - Unit tests for `GameState` and `SettingsController` validating persistence behaviour.
  - Golden tests for major widgets (Map markers, Study cards, Quiz results).
  - Integration tests hitting mocked API responses to ensure compatibility if network sync is added.
  - Browser validation: Chrome, Firefox, Safari.

## 4. Mapping Features to Architecture

| Feature (HTML table) | Flutter Component | Backend Support |
| -------------------- | ----------------- | ----------------|
| Parchment Map Hub | `MapHubScreen`, `AncientMapPainter`, `LevelMarker` | `/api/v1/chapters` for dynamic markers |
| Scroll Scene Narrative | `ScrollScene`, `ChapterIntro`, `ChapterStudyScreen` | `/api/v1/chapters/<id>/study` |
| Study Library | `StudyScreen`, `chapter_data` | Same as above; optionally CMS managed |
| Quiz Engine | `QuizScene`, `QuizCompleteDialog`, `quiz_questions.dart` | `/api/v1/chapters/<id>/quiz`, `/api/v1/progress` |
| Inventory & Progress | `InventoryScreen`, `ProgressScreen`, `GameState` | `/api/v1/progress/<player>` |
| Audio & Settings | `Sfx`, `SettingsController`, `SettingsSheet` | `/api/v1/settings` for sync, CDN for assets |

This alignment keeps the midterm report grounded in the current Flutter implementation while demonstrating how a companion website or REST API would extend the journey to the web.
