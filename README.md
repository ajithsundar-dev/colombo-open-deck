# Colombo Open Deck

A mobile companion for Colombo's open-deck tourist city bus. Riders browse routes and the timetable,
read about stops and attractions, book upper or lower deck seats, carry QR tickets that work offline,
and keep notes and reviews for each stop.

Built for ESoft **CI6330 Mobile Application Development**, Coursework 2 (Travel & Tourism).

## Features

| Screen | What it does |
| --- | --- |
| Login / Register | Firebase email + password auth, password reset, form validation |
| Home dashboard | Live countdown to the next departure, upcoming trips, featured stops, routes |
| Routes & timetable | Search by route or stop name, fares, duration, today's departures, stop timeline |
| Explore stops | Story, opening hours, entry fee, tips; filter by category; bookmark to read offline |
| Book a seat | Route, date (only running days), departure, deck, passengers, live seat map, contact details; create, edit, cancel |
| My tickets | Upcoming and past tickets with on-device QR codes that work offline |
| Notes & reviews | Star rating, title, note, visit date, private notes; create, edit, delete per stop |
| Profile | My notes, sync status, server address, sign out |

Custom widgets: `BusRouteTimeline`, `DeckSeatPicker`, `TicketQRCard`, `SyncStatusBadge`.

## Architecture

```mermaid
flowchart LR
  subgraph App[Flutter app - MVVM]
    V[Views] --> VM[ViewModels<br/>ChangeNotifier + Provider]
    VM --> R[Repositories]
    R --> API[ApiService / Dio]
    R --> H[(Hive cache<br/>+ sync queue)]
    S[SyncService] --> R
    C[Connectivity] --> S
  end
  API -- HTTPS + Firebase ID token --> E[Express REST API<br/>Vercel serverless]
  E --> F[(Cloud Firestore)]
  App -- sign in --> A[Firebase Auth]
  E -- verify token --> A
```

### Layers and where they live

| Layer (MVVM / client-server) | Folder | Responsibility |
| --- | --- | --- |
| View | `mobile/lib/views/`, `mobile/lib/widgets/` | Draw the UI, forward user actions; no data access |
| ViewModel | `mobile/lib/viewmodels/` | Screen state (`ChangeNotifier`), validation, calls repositories |
| Repository | `mobile/lib/repositories/` | Single source of truth per feature: API when online, Hive when offline |
| Service | `mobile/lib/services/` | One external system each: REST (`api/`), Hive (`hive/`), Firebase Auth, connectivity, sync |
| Model | `mobile/lib/models/` | Plain data classes with JSON mapping |
| Core | `mobile/lib/core/` | Config, theme, error types, helpers |
| API routes | `backend/src/routes/` | URL → controller, auth rules |
| Controllers | `backend/src/controllers/` | Request handling and business rules |
| Data access | `backend/src/repositories/` | Firestore reads and writes |
| Cross-cutting | `backend/src/middleware/`, `validators/`, `utils/` | Auth, errors, validation |

Every source file starts with a short header naming its layer and purpose.
Naming: Dart files `snake_case.dart`, classes `PascalCase`; JS modules `camelCase.js`, class modules `PascalCase.js`.
Formatting: `dart format .` in `mobile/` (official Dart style) and `npm run format` in `backend/` (Prettier).
Lint: `flutter analyze` reports no issues.

- **Offline first:** every read is cached in Hive. Writes made offline go into a persistent queue,
  shown by the sync badge, and are replayed in order when connectivity returns. A `clientRef` on each
  queued create stops duplicates if a retry happens.
- **Error handling:** Dio errors become typed `NetworkException` / `ApiException` with friendly messages and
  per-field validation errors; screens show retry views or "Offline: showing saved data" banners.
- **Backend:** `/routes`, `/stops`, `/schedules` (public read, admin write) and `/bookings`, `/reviews`
  (signed-in users, own data), each with GET/POST/PUT/DELETE, Firebase token verification, validation,
  seat-clash detection (409) and JSON errors.

## Live backend

API: **https://colombo-open-deck.vercel.app**. Try [`/health`](https://colombo-open-deck.vercel.app/health)
and [`/api/v1/routes`](https://colombo-open-deck.vercel.app/api/v1/routes). Signed-in endpoints need a Firebase ID token.

## Repository layout

```
colombo-open-deck/
├── backend/        Node.js + Express REST API (Firestore), deployed on Vercel
│   ├── api/        Vercel entry point
│   ├── src/        app code: routes, controllers, repositories, middleware, validators
│   ├── seed/       Colombo stops, routes and timetable
│   ├── tests/      API tests
│   └── postman/    Postman collection
├── mobile/         Flutter app (MVVM + Provider)
│   ├── lib/
│   │   ├── core/          config, theme, errors, Colombo time
│   │   ├── models/        data classes
│   │   ├── services/      REST client, Hive storage, sync queue, auth, connectivity
│   │   ├── repositories/  online/offline data access per feature
│   │   ├── viewmodels/    screen state and rules
│   │   ├── views/         screens
│   │   └── widgets/       custom widgets
│   ├── test/       unit and widget tests
│   └── android/    Android project (Firebase config included; the app targets Android)
```

## Quick start

```bash
# Backend (needs backend/serviceAccountKey.json and backend/.env, see Setup below)
cd backend
npm install
npm run dev            # http://localhost:3000/health
npm test               # 17 API tests

# App (uses the live API by default)
cd mobile
flutter pub get
flutter run
flutter test           # 28 unit and widget tests

# Release APK -> mobile/build/app/outputs/flutter-apk/app-release.apk
flutter build apk --release
# Point at another backend, e.g. your PC from the emulator:
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1
```

## Setup

1. **Firebase:** create a project, enable Authentication (Email/Password) and Cloud Firestore,
   and publish the rules in `backend/firestore.rules`.
2. **App:** in `mobile/`, run `flutterfire configure --project=<project-id> --platforms=android`.
3. **Backend key:** Project settings > Service accounts > Generate new private key, saved as
   `backend/serviceAccountKey.json` (git-ignored, never commit it).
4. **Backend env:** copy `backend/.env.example` to `backend/.env` and set `ADMIN_EMAILS`. Then
   `npm run seed` loads 12 Colombo stops, 3 routes and 10 departures.
5. **Hosting (Vercel):** root directory `backend`, framework preset Other, environment variables
   `FIREBASE_SERVICE_ACCOUNT` (whole key JSON) and `ADMIN_EMAILS`. `/health` reports `firebaseCredentials: ok`.
6. **Postman:** import `backend/postman/ColomboOpenDeck.postman_collection.json`, set `baseUrl`,
   `firebaseApiKey`, `email`, `password`, and run **0. Sign in** first.

## Tech stack

Flutter, Provider, Dio, Hive, connectivity_plus, Firebase Auth, qr_flutter, intl ·
Node.js, Express, firebase-admin, Cloud Firestore · Vercel · Postman
