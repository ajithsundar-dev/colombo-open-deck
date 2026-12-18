# Setup guide

Follow these steps in order. Steps marked **(you)** need your own Google/Firebase/Vercel account.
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
4. In the Firestore **Rules** tab, paste the contents of [`backend/firestore.rules`](../backend/firestore.rules) and click **Publish**.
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
npm test         # 17 API tests (in-memory, no Firebase needed)
```

## 5. Run the app on the emulator (you)

1. Android Studio > **Open** > the `mobile` folder.
2. **Device Manager > Create device > Pixel 7 > API 35** (any recent image), then start it.
3. In the terminal: `flutter pub get`, then press **Run** (or `flutter run`).
4. Tap **Create account** and register. By default the app uses the live API
   `https://colombo-open-deck.vercel.app/api/v1`, so your PC backend does not need to be running.
5. To use the backend on your PC instead: `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1`
   (`10.0.2.2` is your PC as seen from the emulator), or change it in **Profile > Server address**.

Automated tests: `flutter test` (28 tests) and `flutter analyze` (no issues).

### Showing offline mode in the demo

1. Open a few stops and bookmark one (Explore tab). Open **Tickets** once.
2. Turn on **Airplane mode** in the emulator (swipe down from the top).
3. Show: tickets and QR codes still open; saved stops still readable; the orange "Offline" badge.
4. Make a booking and add a note while offline. They appear with "Pending sync".
5. Turn Airplane mode off. Within a few seconds the badge shows **Syncing… > Synced**, the booking gets its ticket code and QR.

## 6. Put the API online with Vercel (you, free, no card)

1. Go to https://vercel.com/signup and choose **Continue with GitHub** (Hobby plan).
2. **Add New... > Project**, find `colombo-open-deck`, click **Import**.
3. **Root Directory**: click **Edit**, choose `backend`, **Continue**. Framework Preset: **Other**.
4. Open **Environment Variables** and add:
   - `FIREBASE_SERVICE_ACCOUNT` = the whole contents of `serviceAccountKey.json`
     (PowerShell: `Get-Content C:\dev\colombo-open-deck\backend\serviceAccountKey.json -Raw | Set-Clipboard`, then Ctrl+V)
   - `ADMIN_EMAILS` = your email
5. Click **Deploy**. When it finishes, open the domain shown with `/health` and `/api/v1/routes` on the end.
   `/health` shows `"firebaseCredentials":"ok"` when the key was read correctly.
6. If you change an environment variable later: **Deployments > ⋯ > Redeploy**, or it is not picked up.

Live API for this project: **https://colombo-open-deck.vercel.app** (pushing to `main` redeploys it automatically).

(`backend/api/index.js` and `backend/vercel.json` make this work.)

## 7. Build the release APK (you)

```bash
cd mobile
flutter build apk --release
```

The live Vercel address is built in. For a different backend add
`--dart-define=API_BASE_URL=https://<other-host>/api/v1`.

The APK is at `mobile/build/app/outputs/flutter-apk/app-release.apk`.

The brief requires it on **Google Drive**: upload it, then **Share > General access > Anyone with the link > Viewer**,
and put that link in report Appendix B. Do the same for the demo video (Appendix A) and the slides (Appendix D).
Install the APK on a real phone or a fresh emulator once to check it opens and talks to the Vercel API.

## 8. Postman

1. Import `backend/postman/ColomboOpenDeck.postman_collection.json`.
2. Click the collection > **Variables**: set `baseUrl` (local or Vercel), `firebaseApiKey`
   (Firebase console > Project settings > General > Web API key), `email`, `password`.
3. Run **0. Sign in** first; it stores the ID token. Then every other request works.
   Admin requests (create/update/delete routes, stops, schedules) need your email in `ADMIN_EMAILS`.

## Troubleshooting

| Problem | Fix |
| --- | --- |
| App shows "Firebase setup needed" | Step 2 not done, or rebuild after running `flutterfire configure` |
| "You appear to be offline" | Live API: check https://colombo-open-deck.vercel.app/health. Local API: is `npm run dev` running and the server address `http://10.0.2.2:3000/api/v1`? |
| `/api/v1/...` returns 500 on Vercel | Open `/health`: `firebaseCredentials` must be `ok`. Otherwise fix the env var and Redeploy |
| 401 errors | Sign out and in again; check backend credentials (step 3) |
| `npm run seed` says credentials missing | `.env` must be in `backend/` and point to the key file |
| Gradle / material_ui errors | Run `flutter upgrade`, then `flutter clean && flutter pub get` |
