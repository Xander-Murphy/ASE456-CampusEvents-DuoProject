---
marp: true
theme: default
paginate: true
---

<!-- _class: lead -->

# Campus Event Planner

### Final Project Presentation

### Xander Murphy & Joseph Gallucci
Team - Ethical Cross Contamination
ASE 456 – Cross-Platform Development

<!--
Speaker: Xander
Time plan (15 min): Overview 1.5 · Accomplishments 1.5 · LIVE DEMO 6 · Technical 3 · Testing 1.5 · Challenges 1 · Team 0.5
Before starting: emulator running, app open on Home, a few sample events already added (see demo slide).
-->

---

<style scoped>section { font-size: 23px; }</style>

# Project Recap

**Problem:** students juggle classes, assignments, club meetings and campus events across several apps and calendars.

**Our app:** one simple planner that keeps all of it in one place, on the phone.

**Intended users:** college students with busy class schedules who are involved in clubs and campus life.

### Major features

- Create, edit and delete events with start/end times, category, location and notes
- Upcoming list, month calendar with event dots, search & filters
- Pick a location on a map (search a place or drop a pin)
- Events complete themselves after they're over
- Light, Dark, or System theme, chosen in Settings
- Everything is stored on the device: no account, no backend

**Platform:** Android (single Flutter/Dart codebase)

<!-- Speaker: Xander. Keep this under 1.5 minutes; the demo is 35% of the grade. -->

---

<style scoped>table { font-size: 21px; }</style>

# Proposal vs. Final Product

| Proposed feature (PPP) | Final status |
|---|---|
| Calendar & event list | **Done** – `table_calendar` month view with colored dots |
| Create / edit / delete events | **Done** – own form screen, Delete button, swipe-to-delete with **Undo** |
| Search & filter | **Done** – text search + multi-category + status, combinable |
| Event categories | **Done** – Class · Assignment · Club · Campus Event · Personal |
| Location & description | **Done** – plus a **map picker** with place search |
| Completed events | **Done** – manual tick **and** automatic completion |
| Local data storage | **Done** – upgraded to a **SQLite** database |
| Unit tests | **Done** – 63 automated tests, run on every push |
| Reminders / notifications *(future)* | **Not done** – shown as "Coming soon" in Settings |

<!-- Speaker: Joseph -->

---

<style scoped>section { font-size: 24px; }</style>

# New Since the Mid-Project Presentation

- **Architecture refactor:** one `EventProvider` owns the event list; screens rebuild automatically
- **Storage upgrade:** SharedPreferences → **sqflite** database, with automatic migration of old data
- **Calendar markers:** colored dots per category on days that have events
- **Event form rewrite:** end times, title validation, Delete button
- **Swipe-to-delete with Undo**, Material 3 theme, new navigation bar
- **Theme setting:** System / Light / Dark in Settings, saved between launches
- **Auto-complete:** classes, clubs and campus events mark themselves done 1 hour after they end
- **Map location picker:** OpenStreetMap search or drop a pin; preview map on the form
- **Testing + CI:** 63 unit/widget tests, GitHub Actions on every push

<!-- Speaker: Joseph. These were all items from our "Remaining work" slide at mid-project, plus the map. -->

---

<!-- _class: lead -->

# Live Demo

### Android emulator

<!--
Demo script (~6 min). Both of us drive part of it.
Prep: emulator running; app has "Database Class" (Class, today, already ended >1 h ago),
"Robotics Club" (Club, tomorrow) and "Essay Draft" (Assignment, in 3 days).

Xander (UI, forms, map):
 1. Home tab – today's summary and Upcoming Events, sorted by date
 2. Point out "Database Class" already moved to completed on its own (auto-complete)
 3. Tap + → New Event: "Hackathon Kickoff", Campus Event, date, start + end time
 4. Tap Location → search "library" (or campus building) → pick result / drop a pin → Save
    → small map preview shows on the form → Save event
 5. Try saving with an empty title → validation message
 6. Calendar tab → colored dots on days with events → tap a day → that day's list
 7. Rotate the emulator → layout adapts

Joseph (data, search, storage):
 8. Events tab → type "club" → only Robotics Club
 9. Add category filters (Class + Assignment) and status filter → combined results → Clear
10. Swipe an event away → Undo brings it back
11. Tick an event completed by hand → it leaves Upcoming and stays the way we set it
12. Fully close the app and reopen → everything is still there (SQLite)
13. Settings → Theme: tap Dark, then Light, then System (app follows the phone) → close/reopen keeps the choice
14. Settings → saved count, clear completed, "Coming soon: reminders"
-->

---

# Technical Implementation

<style scoped>table { font-size: 22px; }</style>

| Area | What we use |
|---|---|
| Framework / language | Flutter, Dart 3, Material 3 |
| State management | `provider` – `ChangeNotifier` + `MultiProvider` |
| Database | `sqflite` (SQLite) + `path`; `shared_preferences` kept only for migration |
| Calendar | `table_calendar` |
| Maps | `flutter_map` + `latlong2`, OpenStreetMap tiles |
| Place search API | OpenStreetMap **Nominatim** via `http` (no API key) |
| Dates | `intl` |
| Testing / CI | `flutter_test`, `sqflite_common_ffi`, GitHub Actions |
| Tools | VS Code / Android Studio, Android emulator, Git & GitHub |

---

# Architecture

```text
 main.dart ── builds SqfliteEventRepository (migrates old SharedPreferences data)
    │
    ▼
 CampusEventPlannerApp ── MultiProvider
    ├── SettingsProvider (theme) ──► SettingsRepository (interface)
    ├── EventProvider (ChangeNotifier) ──► EventRepository (interface)
    │        │                                ├── SqfliteEventRepository   (app)
    │        │                                ├── SharedPreferencesEventRepository (old)
    │        │                                └── InMemoryEventRepository  (tests)
    │        └── EventFilter objects (search, category, status, date range)
    └── PlaceSearchService (interface) ──► NominatimPlaceSearch / fake in tests
    │
    ▼
 MainShell (NavigationBar + IndexedStack)
    Home · Calendar · Events · Settings ── EventFormScreen ── LocationPickerScreen
```

`lib/`: **models · providers · services · screens · widgets · utils**

<!-- Speaker: Xander. Screens never touch storage directly; they call EventProvider and rebuild on notifyListeners(). -->

---

<style scoped>section { font-size: 22px; }</style>

# OOP & SOLID in the Code

- **Abstraction / Dependency Inversion:** `EventRepository` and `PlaceSearchService` are interfaces; the app is handed a concrete one in `main.dart`
- **Liskov Substitution:** SQLite, SharedPreferences and in-memory repositories are interchangeable
- **Polymorphism + Composition:** each filter overrides `matches()`; `AllOfFilter` combines them
- **Open/Closed:** a new filter or a new tab is a new class / one list entry
- **Encapsulation:** `CampusEvent` is immutable (`copyWith`); the provider exposes an `UnmodifiableListView`
- **Single Responsibility:** provider = state, repository = saving, filter = selecting

```dart
EventFilter get _filter => AllOfFilter([
  SearchFilter(_searchController.text),
  CategoryFilter(_categories),
  CompletionFilter(_status),
]);
```

---

# Interesting Implementations

**Auto-complete** – rule lives on the model, provider applies it on load and every minute

```dart
bool shouldAutoComplete(DateTime now) =>
    !isCompleted && !changedByUser && category.autoCompletes &&
    now.isAfter((end ?? start).add(autoCompleteDelay)); // 1 hour
```

**Database versioning** – `onUpgrade` adds columns (v2 `changed_by_user`, v3 lat/long) without losing events; saves run in one **transaction**

**Data migration** – first launch copies old SharedPreferences events into SQLite, then empties the old store

**Enhanced enum** – each `EventCategory` carries its label, icon, color and auto-complete rule

---

<style scoped>section { font-size: 26px; }</style>

# Cross-Platform Approach

- **One Dart codebase** – Flutter renders the same UI everywhere
- All packages used support Android **and** iOS (sqflite, flutter_map, provider, http, table_calendar)
- Only the **`android/`** platform folder is in the repo; `flutter create --platforms=ios .` would add iOS without changing `lib/`
- **Screen sizes:** scrolling lists, `NavigationBar`, and Material 3 theming adapt to phones, tablets, rotation and **light/dark mode** (user choice or system)
- Dependency injection lets the **whole app run on the desktop test runner** (in-memory storage, fake place search, SQLite via FFI)

---

<style scoped>section { font-size: 22px; } table { font-size: 17px; }</style>

# Testing

**63 automated tests** in `test/`, mirroring `lib/`:

| File | Tests | What's checked |
|---|---|---|
| `models/event_test.dart` | 19 | validation, `copyWith`, JSON round trip, old-format loading, auto-complete rules, coordinates |
| `models/event_filter_test.dart` | 8 | search, category, status, date range, `AllOfFilter` |
| `providers/event_provider_test.dart` | 12 | CRUD, sorting, undo, clear completed, auto-complete, read-only list |
| `services/sqflite_event_repository_test.dart` | 5 | save/load, migration from old storage, v1 → v3 upgrade |
| `services/place_search_service_test.dart` | 6 | parsing results, nearby search, server/network errors (fake HTTP) |
| `settings_provider` / `settings_repository` | 5 + 3 | theme default, save/load, bad data, storage errors |
| `widget_test.dart` | 5 | full app: home list, create, validation, theme switching |

**CI:** GitHub Actions runs `flutter analyze` + `flutter test` on every push and pull request
**Manual:** every feature walked through on the Android emulator (phone + rotation)

---

<style scoped>section { font-size: 23px; }</style>

# Deployment

- Built as an Android app: `flutter build apk --release`
- Installed on the emulator / a phone with `flutter install` or by side-loading the APK
- Needs Android **INTERNET** permission only for map tiles and place search
- No server to deploy: all data stays in `campus_events.db` on the device

### Known bugs & limitations

- **No reminders/notifications** (planned, not built)
- Map and place search need an internet connection; events themselves work offline
- Android only so far; iOS/web folders not generated or tested
- Not published to the Play Store (uses the default `com.example` package id)
- No sync between devices; uninstalling the app deletes the data
- No Canvas or Google Calendar import yet

<!-- Be transparent: the guidelines explicitly ask for this. -->

---

<style scoped>section { font-size: 22px; } table { font-size: 19px; }</style>

# Challenges & Lessons Learned

| Challenge | How we handled it |
|---|---|
| Nested Flutter project hiding inside the repo | Removed it and reset the structure to match our PPP |
| Screens out of sync after edits | Moved to one `EventProvider` + `ChangeNotifier` |
| Switching storage without losing users' events | Repository interface + one-time migration + DB versioning |
| Testing code that needs a phone (SQLite, network) | Dependency injection, in-memory repo, `sqflite_common_ffi`, fake HTTP |
| "Is it done?" for past events | Per-category rule, and never override a manual choice |

**Skills gained:** Flutter widgets & state, async Dart, SQLite, REST APIs, unit/widget testing, CI, applying SOLID

**With more time:** reminders, Canvas & Google Calendar import, iOS build, recurring events

---

<style scoped>section { font-size: 22px; }</style>

# Team Contributions

### Xander Murphy
- Repo setup, file structure, mid-project and final presentations
- UI & navigation: all four tabs, event form, event cards, theme
- Final-phase work: provider refactor, theme setting, calendar markers, auto-complete, map picker, tests & CI

### Joseph Gallucci
- Original event data model
- Local storage with SharedPreferences (data survives restarts)
- Converted data to use sqflite storage
- Enhanced Filtering


### Collaboration
- Shared GitHub repo, PPP → mid-project → final milestones; split UI vs. data as planned in the PPP

<!-- Edit this slide so it matches what each of you actually did. Every member must speak. -->

---

<!-- _class: lead -->

# Questions?

**Campus Event Planner**

github.com/Xander-Murphy/ASE456-CampusEvents-DuoProject