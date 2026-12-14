# Setup guide

Follow these steps in order. Steps marked **(you)** need your own Google/Firebase/Render account.
Total time: about 45 minutes.

## 0. Tools

| Tool | Check | Install |
| --- | --- | --- |
| Flutter **3.50 or newer** | `flutter --version` | `flutter upgrade` (the app uses `package:material_ui`, introduced in recent Flutter) |
| Android Studio + Flutter & Dart plugins | | Settings > Plugins |
| Node.js 20+ | `node -v` | https://nodejs.org |
| Firebase CLI | `firebase --version` | `npm install -g firebase-tools` |
| FlutterFire CLI | `flutterfire --version` | `dart pub global activate flutterfire_cli` |

Clone the repo: `git clone https://github.com/ajithsundar-dev/colombo-open-deck.git`

## 1. Create the Firebase project (you)

1. Go to https://console.firebase.google.com and click **Create a project**. Name it `colombo-open-deck`. Google Analytics is optional.
2. **Build > Authentication > Get started > Sign-in method > Email/Password > Enable > Save.**
3. **Build > Firestore Database > Create database.** Pick location `asia-south1 (Mumbai)`, start in **production mode**.
4. In the Firestore **Rules** tab, paste the contents of [`firestore.rules`](../firestore.rules) and click **Publish**.
   (The app only talks to the API, never to Firestore directly.)

## 2. Connect the Flutter app to Firebase (you)

```bash
firebase login
cd mobile
flutterfire configure --project=<your-project-id> --platforms=android
```

This replaces `mobile/lib/firebase_options.dart` and creates `mobile/android/app/google-services.json`.
Commit both files (they hold public identifiers, not secrets):

```bash
git add lib/firebase_options.dart android/app/google-services.json android/
git commit -m "Configure Firebase for Android"
```

## 3. Service account for the backend (you)

1. Firebase console > gear icon > **Project settings > Service accounts > Generate new private key**.
2. Save the downloaded file as `backend/serviceAccountKey.json`. It is in `.gitignore`; **never commit it**.

## 4. Run the backend locally

```bash
cd backend
npm install
cp .env.example .env
```

Edit `.env`: keep `GOOGLE_APPLICATION_CREDENTIALS=./serviceAccountKey.json` and set `ADMIN_EMAILS` to the email you will register with.

```bash
npm run seed     # loads 12 Colombo stops, 3 routes and 10 departures into Firestore
npm run dev      # http://localhost:3000/health should say {"status":"ok"}
npm test         # 13 API tests (in-memory, no Firebase needed)
```

## 5. Run the app on the emulator (you)

1. Android Studio > **Open** > the `mobile` folder.
2. **Device Manager > Create device > Pixel 7 > API 35** (any recent image), then start it.
3. In the terminal: `flutter pub get`, then press **Run** (or `flutter run`).
4. Tap **Create account** and register. The app uses `http://10.0.2.2:3000/api/v1`, which is your computer's
   `localhost` as seen from the emulator, so the local backend from step 4 just works.
5. Change the server any time from **Profile > Server address**.

Automated tests: `flutter test` (28 tests) and `flutter analyze` (no issues).

### Showing offline mode in the demo

1. Open a few stops and bookmark one (Explore tab). Open **Tickets** once.
2. Turn on **Airplane mode** in the emulator (swipe down from the top).
3. Show: tickets and QR codes still open; saved stops still readable; the orange "Offline" badge.
4. Make a booking and add a note while offline. They appear with "Pending sync".
5. Turn Airplane mode off. Within a few seconds the badge shows **Syncing… > Synced**, the booking gets its ticket code and QR.

## 6. Deploy the API to Render (you)

1. Push the repo to GitHub (already done).
2. https://dashboard.render.com > **New > Blueprint** > connect GitHub > pick `colombo-open-deck`. Render reads [`render.yaml`](../render.yaml).
3. When asked for environment variables:
   - `FIREBASE_SERVICE_ACCOUNT`: open `serviceAccountKey.json`, copy **all** of it and paste. (Render accepts multi-line values.)
   - `ADMIN_EMAILS`: your email.
4. Wait for "Live", then open `https://<your-service>.onrender.com/health`.
5. Free Render services sleep after 15 minutes idle; the first request can take ~50 seconds. Open `/health` in a browser just before your demo.

## 7. Build the release APK (you)

```bash
cd mobile
flutter build apk --release --dart-define=API_BASE_URL=https://<your-service>.onrender.com/api/v1
```

The APK is at `mobile/build/app/outputs/flutter-apk/app-release.apk`.

The brief requires it on **Google Drive**: upload it, then **Share > General access > Anyone with the link > Viewer**,
and put that link in report Appendix B. Do the same for the demo video (Appendix A) and the slides (Appendix D).
Install the APK on a real phone or a fresh emulator once to check it opens and talks to the Render API.

## 8. Postman

1. Import `backend/postman/ColomboOpenDeck.postman_collection.json`.
2. Click the collection > **Variables**: set `baseUrl` (local or Render), `firebaseApiKey`
   (Firebase console > Project settings > General > Web API key), `email`, `password`.
3. Run **0. Sign in** first; it stores the ID token. Then every other request works.
   Admin requests (create/update/delete routes, stops, schedules) need your email in `ADMIN_EMAILS`.

## Troubleshooting

| Problem | Fix |
| --- | --- |
| App shows "Firebase setup needed" | Step 2 not done, or rebuild after running `flutterfire configure` |
| "You appear to be offline" on emulator with local API | Is `npm run dev` running? Is the server address `http://10.0.2.2:3000/api/v1`? |
| 401 errors | Sign out and in again; check backend credentials (step 3) |
| `npm run seed` says credentials missing | `.env` must be in `backend/` and point to the key file |
| Gradle / material_ui errors | Run `flutter upgrade`, then `flutter clean && flutter pub get` |
