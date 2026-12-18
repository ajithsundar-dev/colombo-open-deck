# Submission checklist

## 1. Make sure your PC copy matches GitHub (PowerShell)

```
cd C:\dev\colombo-open-deck
git pull
git status
```

`git status` should say **nothing to commit, working tree clean**. If it lists files you changed, commit and push them
(`git add -A`, `git commit -m "..."`, `git push`) or ask before deleting anything.

## 2. Make a clean zip (recommended way)

This zips **only the files in Git**, so it automatically leaves out `node_modules`, `build`, `.dart_tool`,
`serviceAccountKey.json` and `.env`:

```
cd C:\dev\colombo-open-deck
git archive --format=zip -o C:\dev\colombo-open-deck-source.zip HEAD
```

Submit `C:\dev\colombo-open-deck-source.zip`. Open it once to check it has `backend`, `mobile`, `docs` and `README.md`.

## 3. If you zip the folder by hand instead

First clean the build output:

```
cd C:\dev\colombo-open-deck\mobile
flutter clean
```

Then **do not include** these when zipping:

| Leave out | Why |
| --- | --- |
| `backend\node_modules\` | downloaded libraries, rebuilt with `npm install` |
| `mobile\build\`, `mobile\.dart_tool\`, `mobile\android\.gradle\` | build output |
| `backend\serviceAccountKey.json` | **secret**: full admin access to your Firebase project |
| `backend\.env` | local settings, may contain secrets |
| `mobile\android\local.properties` | paths on your PC only |

Libraries are listed in `mobile\pubspec.yaml` and `backend\package.json`; `flutter pub get` and `npm install`
download them again.

## 4. Links for the report appendix

| Appendix | What | Where |
| --- | --- | --- |
| A | Demo video | Google Drive, Anyone with the link: Viewer |
| B | Release APK (`mobile\build\app\outputs\flutter-apk\app-release.apk`) | Google Drive, Anyone with the link: Viewer |
| C | Source code | https://github.com/ajithsundar-dev/colombo-open-deck |
| D | Presentation slides | Google Drive, Anyone with the link: Viewer |

Live API used by the APK: https://colombo-open-deck.vercel.app

Open each Drive link in a private/incognito window to check it works without signing in.
