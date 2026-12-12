# Colombo Open Deck

A mobile companion for Colombo's open-deck tourist city bus. Riders can browse routes and
timetables, read about stops and attractions, book upper or lower deck seats, carry QR tickets
that work offline, and keep notes and reviews for each stop.

Built for ESoft CI6330 Mobile Application Development, Coursework 2.

## Repository layout

| Folder | What it holds |
| --- | --- |
| `backend/` | Node.js + Express REST API backed by Firebase Firestore, secured with Firebase ID tokens |
| `mobile/` | Flutter app (MVVM + Provider, Hive offline cache, sync queue) |
| `docs/` | Setup guide and API notes |

Setup instructions are in [`docs/SETUP.md`](docs/SETUP.md).
