# RedCount

Connects blood donors, people who need blood, and blood banks. Runs on Firebase's
free Spark plan.

| Folder | What it is |
|---|---|
| [`frontend/`](frontend) | Android app (Flutter) for donors, hospitals and admins |
| [`backend/`](backend) | Firestore security rules and indexes, the command to add admins, the data migration, and their tests |

## How it fits together

- There is no server. The app reads and writes Firestore directly, because Cloud
  Functions need the paid Blaze plan.
- `backend/firestore.rules` protects the data: it checks who is asking and every
  value they send. Anyone can call Firestore without the app, so **a check that
  is only in the app does not protect anything.**
- Medical rules are in `frontend/lib/core/medical/medical_policy.dart` and,
  enforced, in `firestore.rules`. Change both together. **They have not been
  reviewed by a medical professional.** Do that before real use.
- Donors can do the self-check once in 7 days. The rules enforce it with
  `eligibilityCheckedAt` and the server's clock.
- Donors must pass the self-check before they can accept a request or apply to a
  camp.
- Donors report their own eligibility answers, so treat them as a first filter.
  The screening at the camp is what counts.

```
frontend/lib/
  app/        start-up, dependency setup, choosing the first screen
  core/       shared code: shared state, Firestore writes, medical rules, theme, widgets
  features/   one folder per feature: data/ (models, repository), presentation/ (screens)
    session/    everything the signed-in user's screens show, loaded once
    account/    account page and account deletion
    legal/      privacy policy, terms and the consent box
    admin/      approving hospitals, reports, all donors and camps, Excel export
  main.dart
frontend/packages/
  app_map/    the map, as a separate package that any screen or app can use

backend/
  firestore.rules   who can read and write what
  admin/            adds and removes admins
  scripts/          copies data from the old app
  tests/            tests for the rules, the migration and the admin command
```

## State and loading

`features/session/session.dart` holds the data that screens share. Each piece is a
`SharedValue`:

- `SharedValue.live` listens to Firestore. It loads once, and afterwards only
  changes are sent.
- `SharedValue.cached` loads once and keeps the result for 10 minutes, or until the
  user presses refresh.

Screens show them with `SharedView` or `SharedListView` and never load from a
repository themselves, so opening a page again costs no reads. Changes are made
through the repositories. Everything is forgotten when another user signs in.

## Location

`Session.position` holds the phone's position, or why it is unknown (`LocationProblem`).
Lists never ask for anything by themselves: `LocationBanner` shows a button. The map
picker does ask, because the user has just opened it. Both use `Session.locate()`,
which shows Android's own "turn on location" dialog. Without a position, distances
are measured from the saved place.

## Accounts

Everyone uses the same app and login page. After login, `auth_gate.dart` opens the
screens that match the document which exists for the account:

| Account | How it is created | Document |
|---|---|---|
| Donor | "Register as a donor" | `donors/{uid}` |
| Hospital | "Register a hospital". Waits until an admin approves it | `hospitals/{uid}` with `status` |
| Admin | `npm run admins -- add <email>` in `backend`. Nobody can register as one | `admins/{uid}` |

An admin always gets the admin screens, even if the account also has a donor or
hospital profile. Use a separate account to donate.

## Privacy and safety

- **Consent:** new accounts accept the [privacy policy](frontend/assets/legal/privacy.md)
  and [terms](frontend/assets/legal/terms.md). The app shows the same files. Keep them
  true when you change what is stored, and have a lawyer check them before a real launch.
- **Patients:** a request shows the blood group, units, date and place to about 1 km.
  The name, phone number and address are visible only to donors who accept.
- **Confirmed email:** needed to post or accept a request, apply to a camp, register
  a hospital or send a report.
- **Limit:** three new requests in 24 hours per donor (`requestSlots`).
- **Reports:** users can report a request. Admins see reports on the dashboard, and
  can remove the request or block the user.
- **Deleting an account:** in the app under **Account**. It removes the profile first;
  the rules then let the account delete the rest of its data, and nothing else.
- **Crash reports:** released apps send crashes to Firebase Crashlytics, without
  names, emails or user ids.

## Data

Admins can also read donors, hospitals, camps, applicants, responses and reports. They
can approve and reject hospitals, cancel requests, close reports and block users.

| Path | Who can read it |
|---|---|
| `admins/{uid}` | That admin. Only the command in `backend/admin` can change it |
| `donors/{uid}` and its `requestSlots` | That donor |
| `donorDirectory/{uid}`: name, blood group, location to about 1 km | Signed-in users |
| `hospitals/{uid}` | That hospital; everyone signed in once approved |
| `hospitals/{uid}/camps/{id}` | Signed-in users |
| `.../camps/{id}/applicants/{uid}` | That hospital and that donor |
| `bloodRequests/{id}` | Signed-in users |
| `bloodRequests/{id}/private/contact`: who the patient is | The requester and donors who accepted |
| `bloodRequests/{id}/responses/{uid}` | The requester and that donor |
| `reports/{id}`, `blockedUsers/{uid}` | Admins only |

## Run it locally

Needs Flutter 3.50, Node 22 and Java 21.

```sh
cd backend
npm install
npm run emulators      # Auth and Firestore

cd frontend            # in a second terminal
flutter pub get
flutter run --dart-define=EMULATOR_HOST=10.0.2.2   # Android emulator
```

Without `EMULATOR_HOST` the app uses the production Firebase project.

To try the admin screens, keep the emulators running and add an admin to them:

```sh
cd backend
export GCLOUD_PROJECT=liquidlove-8d454
export FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1:9099
npm run admins -- add you@gmail.com
```

Then press "Forgot password?" on the login page. The emulators send no email: the link to
choose a password appears in the terminal where they run. Unset the two `_HOST`
variables before you work with the real project.

## Tests

```sh
cd backend && npm test
cd frontend && flutter analyze && flutter test
cd frontend/packages/app_map && flutter test
```

`integration_test/` runs every write in the app against the real rules. Start the
emulators and an Android emulator, then in `frontend/`:

```sh
flutter test integration_test --dart-define=EMULATOR_HOST=10.0.2.2
```

## Android APK from GitHub

Every push runs the tests and then builds a release APK for Android 16 (API 36). On GitHub, open **Actions > Android APK**, click the
latest run and download the file under **Artifacts**. You need to be logged in.
It runs on 64-bit phones with Android 12 or newer.

Add a signing key, or each APK is signed with a different temporary key: you must
then uninstall the app before installing a newer one, and Google sign-in fails.

1. Create a key and keep a backup of the file and its password. You cannot update
   the app without them:

   ```sh
   keytool -genkeypair -v -keystore release.jks -alias release -keyalg RSA -keysize 2048 -validity 10000
   ```

2. In the repository, under **Settings > Secrets and variables > Actions**, add:
   - `ANDROID_KEYSTORE_BASE64`: the output of `base64 -w0 release.jks`
     (on a Mac: `base64 -i release.jks`)
   - `ANDROID_KEYSTORE_PASSWORD`: the password you chose
   - `ANDROID_KEY_ALIAS`: `release`
3. Add the key's SHA-1 to the Android app in Firebase. This shows it:
   `keytool -list -v -keystore release.jks`

## Going live

The new rules and the app must be released together: **the new rules stop the old
apps from working**, including the old separate admin app.

The migration and the `admins` command need access to the project: run `gcloud auth application-default login`, then
`export GCLOUD_PROJECT=liquidlove-8d454`.

1. Back up Firestore.
2. In `backend`, run `npm run migrate` to see what would be copied from
   the old collections, then `npm run migrate -- --commit`. Old data is not
   changed. Donors must retake the eligibility check, because the old results
   were wrong.
3. Run `npx firebase login`, then `npm run deploy`. If Firebase asks whether to
   delete indexes it does not know, check them first.
4. Add yourself as an admin (see below), then log in and approve the
   hospitals. Existing hospitals start as waiting too.
5. Release the app.
6. When everything works, delete the old collections: `users`, `hospital`,
   `notifications` and `Donation at VES`. They hold personal and health data.

### Admins

In `backend`:

```sh
npm run admins -- list
npm run admins -- add someone@gmail.com
npm run admins -- remove someone@gmail.com
```

Admins log in on the normal login page. New ones press "Forgot password?" there to
choose a password.
Their email address must be confirmed, which that link also does. Turn on
email/password sign-in in Firebase Authentication if it is off.

Admins see the personal details of every donor, so add only people who need them.
Before approving a hospital, check that it is real: approved hospitals see the
details of donors who apply.

### Free plan limits

Firestore's free quota is 50,000 reads, 20,000 writes and 1 GiB of storage, and
reads and writes start again each day. Every item shown in a list counts as a
read. Nearby donors are searched within 5 km first, then 15 and 50 km, so a search
rarely reads more than it needs. Opening the donor list as an admin reads every donor and donation once.
When a limit is reached the app stops loading until the next day; nothing
is charged. The Firebase console shows the usage.

Maps come from [OpenFreeMap](https://openfreemap.org), free and without a key or a
limit. It runs on donations and promises no uptime. To use another provider,
change the two addresses in `frontend/packages/app_map/lib/src/map_style.dart`.

### App settings

- **Google sign-in:** turn it on in Firebase Authentication, and add the SHA-1 of
  your signing key to the Android app there.
- **Old Maps key:** the app no longer uses it, but it is still in the Git history.
  Delete it in Google Cloud.
- **Android release signing:** create `frontend/android/key.properties` with
  `storeFile`, `storePassword`, `keyAlias` and `keyPassword`.
- **Logo:** `frontend/tool/appicon/logo.svg` is the original. The launcher icon in
  `android/app/src/main/res/drawable`, `assets/logo.png` and `playstore.png` (for the
  Play Store) are the same drawing, so change them together.
- **App id:** still `com.example.blood_donor`, which the Play Store refuses.
  Register a new id in Firebase, then run `flutterfire configure`.
