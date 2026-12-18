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

- **Offline first:** every read is cached in Hive. Writes made offline go into a persistent queue,
  shown by the sync badge, and are replayed in order when connectivity returns. A `clientRef` on each
  queued create stops duplicates if a retry happens.
- **Error handling:** Dio errors become typed `NetworkException` / `ApiException` with friendly messages and
  per-field validation errors; screens show retry views or "Offline: showing saved data" banners.
- **Backend:** `/routes`, `/stops`, `/schedules` (public read, admin write) and `/bookings`, `/reviews`
  (signed-in users, own data), each with GET/POST/PUT/DELETE, Firebase token verification, validation,
  seat-clash detection (409) and JSON errors.

## Repository layout

| Folder | What it holds |
| --- | --- |
| [`backend/`](backend) | Node.js + Express API, Firestore, seed data, tests, Postman collection |
| [`mobile/`](mobile) | Flutter app |
| [`docs/SETUP.md`](docs/SETUP.md) | Step-by-step setup: Firebase, emulator, Vercel, release APK |

## Quick start

See **[docs/SETUP.md](docs/SETUP.md)**.

```bash
cd backend && npm install && npm test          # 14 API tests
cd mobile && flutter pub get && flutter test   # 28 app tests
```

## Tech stack

Flutter, Provider, Dio, Hive, connectivity_plus, Firebase Auth, qr_flutter, intl ·
Node.js, Express, firebase-admin, Cloud Firestore · Vercel
