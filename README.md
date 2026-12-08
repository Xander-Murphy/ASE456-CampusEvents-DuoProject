# Campus Event Planner

**ASE 456 – Cross-Platform Development · Team Project**
Xander Murphy & Joseph Gallucci

A Flutter app for Android that puts a college student's classes, assignments, club meetings, campus events and personal plans in one simple planner. Everything is stored on the device — no account or backend needed.

---

## Features

- **Events** – create, edit and delete events with a title, start/end time, category, location and description
- **Categories** – Class, Assignment, Club, Campus Event, Personal (each with its own color and icon)
- **Home** – today's summary and upcoming events, soonest first
- **Calendar** – month view with colored dots on days that have events; tap a day to see its events
- **Events** – text search plus category and status filters that can be combined
- **Swipe to delete** with an **Undo** button
- **Completed events** – tick events off by hand; classes, club meetings and campus events also mark themselves completed one hour after they end (assignments and personal events never do, and a manual choice is never overridden)
- **Map location picker** – search for a place (OpenStreetMap) or drop a pin; the form shows a small map preview
- **Settings** – theme choice, saved event count, clear completed, delete all
- **Light and dark mode** (Material 3) – choose Light, Dark, or System (follows the phone's setting) in Settings; the choice is saved

## Screens

| Tab | What it shows |
|---|---|
| Home | Today's summary and upcoming events |
| Calendar | Month calendar with event markers and the selected day's events |
| Events | All events with search and filters |
| Settings | Theme (System / Light / Dark), storage actions and app info |

<!-- Optional: add screenshots, e.g. ![Home](docs/screenshots/home.png) -->

## Tech stack

| Area | Package / tool |
|---|---|
| Framework | Flutter (Dart SDK ^3.13.4), Material 3 |
| State management | [`provider`](https://pub.dev/packages/provider) (`ChangeNotifier`) |
| Local database | [`sqflite`](https://pub.dev/packages/sqflite), [`path`](https://pub.dev/packages/path) |
| Small preferences (theme) and legacy event storage | [`shared_preferences`](https://pub.dev/packages/shared_preferences) |
| Calendar | [`table_calendar`](https://pub.dev/packages/table_calendar) |
| Maps | [`flutter_map`](https://pub.dev/packages/flutter_map), [`latlong2`](https://pub.dev/packages/latlong2), OpenStreetMap tiles |
| Place search | OpenStreetMap Nominatim via [`http`](https://pub.dev/packages/http) (no API key) |
| Date formatting | [`intl`](https://pub.dev/packages/intl) |
| Testing | `flutter_test`, [`sqflite_common_ffi`](https://pub.dev/packages/sqflite_common_ffi) |
| CI | GitHub Actions (`.github/workflows/flutter_ci.yml`) |

## Getting started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (stable channel, Dart 3.13 or newer)
- Android Studio with an Android emulator, or an Android phone with USB debugging on
- Run `flutter doctor` and fix anything it reports for Android

### Run the app

```bash
git clone https://github.com/Xander-Murphy/ASE456-CampusEvents-DuoProject.git
cd ASE456-CampusEvents-DuoProject
flutter pub get
flutter run
```

### Build an APK

```bash
flutter build apk --release
# output: build/app/outputs/flutter-apk/app-release.apk
flutter install   # installs on the connected device/emulator
```

An internet connection is only needed for map tiles and place search; everything else works offline.

## Project structure

```text
lib/
├── main.dart                  # App entry, theme, providers, bottom navigation
├── models/
│   ├── event.dart             # CampusEvent (immutable) and EventCategory
│   ├── event_filter.dart      # Search / category / status / date filters
│   └── geo_point.dart         # Latitude–longitude value type
├── providers/
│   ├── event_providers.dart   # EventProvider: owns the event list, CRUD, auto-complete
│   └── settings_provider.dart # SettingsProvider: theme choice
├── services/
│   ├── storage_service.dart          # EventRepository interface + SharedPreferences & in-memory versions
│   ├── sqflite_event_repository.dart # SQLite storage, schema versions, migration
│   ├── place_search_service.dart     # Place search interface + Nominatim implementation
│   └── settings_repository.dart      # Preferences interface + SharedPreferences & in-memory versions
├── screens/                   # Home, Calendar, Events, Settings, event form, location picker
├── widgets/                   # Event card, event list, category chip, map preview
└── utils/
    └── date_formatting.dart
test/                          # Mirrors lib/: models, providers, services, widget tests
docs/                          # Proposal (PPP), mid-project and final presentations
```

## Architecture

- **`EventProvider`** is the single owner of the event list. Screens read from it and call its methods; it calls `notifyListeners()` so every screen updates automatically.
- **`EventRepository`** is an interface. The app uses `SqfliteEventRepository`; tests use `InMemoryEventRepository`. On first launch, events saved by the older SharedPreferences version are copied into SQLite.
- **`EventFilter`** subclasses (`SearchFilter`, `CategoryFilter`, `CompletionFilter`, `DateRangeFilter`) each decide whether an event matches; `AllOfFilter` combines them.
- **`PlaceSearchService`** is an interface, implemented by `NominatimPlaceSearch`, so the map screen can be tested with a fake.
- **`SettingsProvider`** holds the theme choice and saves it through the `SettingsRepository` interface; `MaterialApp` rebuilds with the new `themeMode` as soon as it changes.

The design follows OOP and SOLID principles: abstraction and dependency inversion (repository and search interfaces injected in `main.dart`), polymorphism and composition (filters), encapsulation (immutable `CampusEvent`, read-only event list), and single responsibility (state, storage and filtering in separate classes).

## Testing

```bash
flutter test       # 63 unit and widget tests
flutter analyze    # static analysis
```

| Area | Tests |
|---|---|
| Event model (validation, JSON, auto-complete, coordinates) | 19 |
| Filters | 8 |
| EventProvider (CRUD, undo, auto-complete) | 12 |
| SQLite repository (save/load, migration, schema upgrade) | 5 |
| Place search (parsing, errors) | 6 |
| Settings (theme provider and storage) | 8 |
| Widget tests (whole app, incl. theme switching) | 5 |

GitHub Actions runs `flutter analyze` and `flutter test` on every push and pull request.

## Known limitations

- Event reminders/notifications are not implemented yet (shown as "Coming soon" in Settings)
- Map tiles and place search need an internet connection
- Only the Android platform is set up and tested
- No sync between devices; data is lost if the app is uninstalled
- Not published to the Play Store

## Future work

- Event reminders and notifications
- Import from Canvas and Google Calendar
- Recurring events (e.g. weekly classes)
- iOS build

## Team

| Member | Contributions |
|---|---|
| Xander Murphy | Repo setup and structure; UI and navigation (all tabs, event form, cards, theme); provider refactor, filters, SQLite storage, calendar markers, auto-complete, map picker; tests and CI; presentations |
| Joseph Gallucci | Original event data model; SharedPreferences local storage; *TODO: add final-phase contributions* |

## Documentation

- [Project proposal (PPP)](docs/PPP.md)
- [Mid-project presentation](docs/Midproject.md)
- [Final presentation](docs/FinalProject.md)
