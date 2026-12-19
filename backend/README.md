# Colombo Open Deck API

Node.js + Express REST API over Firebase Firestore, deployed on Vercel at
**https://colombo-open-deck.vercel.app** (`/health`, `/api/v1/...`). All responses are JSON:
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

`npm test` runs the 17 automated API tests (in-memory, no Firebase needed).

## Folder map

```
backend/
├── api/index.js          Vercel serverless entry (exports the Express app)
├── src/
│   ├── index.js          local server (npm start / npm run dev)
│   ├── app.js            Express setup, /health, /api/v1 router, error handling
│   ├── config/           firebase-admin initialisation
│   ├── routes/           URL → controller wiring, auth rules per resource
│   ├── controllers/      request handling for routes, stops, schedules, bookings, reviews
│   ├── repositories/     Firestore data access (+ in-memory version for tests)
│   ├── middleware/       Firebase token check, admin check, JSON error handler
│   ├── validators/       request body schemas
│   └── utils/            ApiError, async wrapper
├── seed/                 Colombo stops, routes, timetable + loader (npm run seed)
├── tests/                node:test + supertest
├── postman/              Postman collection
├── firestore.rules       deny-all rules (clients go through this API)
└── vercel.json           sends every request to api/index.js
```

## Deploy (Vercel)

Root directory `backend`, framework preset **Other**, environment variables
`FIREBASE_SERVICE_ACCOUNT` (whole service-account JSON) and `ADMIN_EMAILS`. See `../docs/SETUP.md` step 6.

## Endpoints (`/api/v1`)

| Resource     | GET             | POST / PUT / DELETE | Notes                                                                               |
| ------------ | --------------- | ------------------- | ----------------------------------------------------------------------------------- |
| `/routes`    | public          | admin               | `?search=` also matches stop names; `GET /routes/:id` includes stops and departures |
| `/stops`     | public          | admin               | `?category=`, `?search=`                                                            |
| `/schedules` | public          | admin               | `?routeId=`; `GET /schedules/:id/availability?date=YYYY-MM-DD`                      |
| `/bookings`  | signed in (own) | signed in (own)     | seat clash returns 409; `clientRef` makes offline retries safe                      |
| `/reviews`   | signed in       | signed in (own)     | `?stopId=`, `?mine=true`; private notes only visible to the author                  |

Auth: send `Authorization: Bearer <Firebase ID token>`. Admins are emails in `ADMIN_EMAILS`
or users with the `admin: true` custom claim.

Status codes: 200, 201, 204, 400 (bad JSON), 401 (no/invalid token), 403 (not admin/owner),
404, 409 (seat taken), 422 (validation, with per-field `details`), 500.

Import `postman/ColomboOpenDeck.postman_collection.json` into Postman to try every endpoint.
