# Colombo Open Deck API

Node.js + Express REST API over Firebase Firestore. All responses are JSON:
`{ "data": ... }` on success, `{ "error": { "code", "message", "details?" } }` on failure.

## Run locally

```bash
cd backend
npm install
cp .env.example .env          # then fill in credentials
npm run seed                  # loads Colombo stops, routes and timetable into Firestore
npm run dev
```

No Firebase yet? `DATA_STORE=memory npm start` runs with in-memory demo data (reads work; writes need a token).

`npm test` runs the automated API tests (in-memory, no Firebase needed).

## Endpoints (`/api/v1`)

| Resource | GET | POST / PUT / DELETE | Notes |
| --- | --- | --- | --- |
| `/routes` | public | admin | `?search=` also matches stop names; `GET /routes/:id` includes stops and departures |
| `/stops` | public | admin | `?category=`, `?search=` |
| `/schedules` | public | admin | `?routeId=`; `GET /schedules/:id/availability?date=YYYY-MM-DD` |
| `/bookings` | signed in (own) | signed in (own) | seat clash returns 409; `clientRef` makes offline retries safe |
| `/reviews` | signed in | signed in (own) | `?stopId=`, `?mine=true`; private notes only visible to the author |

Auth: send `Authorization: Bearer <Firebase ID token>`. Admins are emails in `ADMIN_EMAILS`
or users with the `admin: true` custom claim.

Status codes: 200, 201, 204, 400 (bad JSON), 401 (no/invalid token), 403 (not admin/owner),
404, 409 (seat taken), 422 (validation, with per-field `details`), 500.

Import `postman/ColomboOpenDeck.postman_collection.json` into Postman to try every endpoint.
