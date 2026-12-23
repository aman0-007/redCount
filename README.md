# Blood Help

Connects blood donors, people who need blood, and blood banks. Runs on Firebase's
free Spark plan.

| Folder | What it is |
|---|---|
| [`frontend/`](frontend) | Flutter app for donors and hospitals |
| [`backend/`](backend) | Firestore security rules and indexes, their tests, and the data migration |
| [`admin/frontend/`](admin/frontend) | Flutter app for admins: donors, hospitals, camps, Excel export |
| [`admin/backend/`](admin/backend) | Command to add and remove admins, and the tests for admin access |

## How it fits together

- There is no server. The app reads and writes Firestore directly, because Cloud
  Functions need the paid Blaze plan.
- `backend/firestore.rules` protects the data: it checks who is asking and every
  value they send. Anyone can call Firestore without the app, so **a check that
  is only in the app does not protect anything.**
- A Firebase project has only one set of rules, so what admins may do is also in
  `backend/firestore.rules`.
- Medical rules are in `frontend/lib/core/medical/medical_policy.dart` and,
  enforced, in `firestore.rules`. Change both together. **They have not been
  reviewed by a medical professional.** Do that before real use.
- Donors report their own eligibility answers, so treat them as a first filter.
  The screening at the camp is what counts.

```
frontend/lib/
  app/        start-up, dependency setup, choosing the first screen
  core/       shared code: Firestore writes, medical rules, location, theme, widgets
  features/   one folder per feature: data/ (models, repository), presentation/ (screens)
  main.dart

backend/
  firestore.rules   who can read and write what
  scripts/          copies data from the old app
  tests/            tests for the rules and the migration
```

## Accounts

Both apps use the same Firebase accounts. What an account can do depends on which
document exists for it:

| Account | How it is created | Document |
|---|---|---|
| Donor | "Register as a donor" in the main app | `donors/{uid}` |
| Hospital | "Register a hospital" in the main app. Waits until an admin approves it | `hospitals/{uid}` with `status` |
| Admin | `npm run admins -- add <email>` in `admin/backend`. Nobody can register as one | `admins/{uid}` |

Donors and hospitals share one login page: `auth_gate.dart` opens the right screens.

## Data

Admins can also read donors, hospitals, camps, applicants and responses. The only
thing they can change is a hospital's status.

| Path | Who can read it |
|---|---|
| `admins/{uid}` | That admin. Only `admin/backend` can change it |
| `donors/{uid}` | That donor |
| `donorDirectory/{uid}`: name, blood group, location to about 1 km | Signed-in users |
| `hospitals/{uid}` | That hospital; everyone signed in once approved |
| `hospitals/{uid}/camps/{id}` | Signed-in users |
| `.../camps/{id}/applicants/{uid}` | That hospital and that donor |
| `bloodRequests/{id}` | Signed-in users |
| `bloodRequests/{id}/private/contact` | The requester and donors who accepted |
| `bloodRequests/{id}/responses/{uid}` | The requester and that donor |

## Run it locally

Needs Flutter 3.24, Node 22 and Java 21.

```sh
cd backend
npm install
npm run emulators      # Auth and Firestore

cd frontend            # in a second terminal
flutter pub get
flutter run --dart-define=EMULATOR_HOST=10.0.2.2   # Android emulator
```

Use `localhost` instead of `10.0.2.2` for the iOS simulator or web. Without
`EMULATOR_HOST` the app uses the production Firebase project.

For the admin app, keep the emulators running and add an admin to them:

```sh
cd admin/backend
npm install
export GCLOUD_PROJECT=liquidlove-8d454
export FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1:9099
npm run admins -- add you@gmail.com

cd ../frontend
flutter pub get
flutter run --dart-define=EMULATOR_HOST=10.0.2.2
```

Press "Forgot password?" in the app. The emulators send no email: the link to
choose a password appears in the terminal where they run. Unset the two `_HOST`
variables before you work with the real project.

## Tests

```sh
cd backend && npm test
cd frontend && flutter analyze && flutter test
cd admin/backend && npm test
cd admin/frontend && flutter analyze && flutter test
```

`integration_test/` runs every write in the app against the real rules. Start the
emulators and an Android emulator, then in `frontend/`:

```sh
flutter test integration_test --dart-define=EMULATOR_HOST=10.0.2.2
```

## Going live

The new rules and both apps must be released together: **the new rules stop the old
apps from working**, the old admin app included.

The migration and the `admins` command need access to the project: run `gcloud auth application-default login`, then
`export GCLOUD_PROJECT=liquidlove-8d454`.

1. Back up Firestore.
2. In `backend`, run `npm run migrate` to see what would be copied from
   the old collections, then `npm run migrate -- --commit`. Old data is not
   changed. Donors must retake the eligibility check, because the old results
   were wrong.
3. Run `npx firebase login`, then `npm run deploy`. If Firebase asks whether to
   delete indexes it does not know, check them first.
4. Add yourself as an admin (see below), then approve the hospitals in the admin
   app. Existing hospitals start as waiting too.
5. Release the app.
6. When everything works, delete the old collections: `users`, `hospital`,
   `notifications` and `Donation at VES`. They hold personal and health data.

### Admins

In `admin/backend`:

```sh
npm run admins -- list
npm run admins -- add someone@gmail.com
npm run admins -- remove someone@gmail.com
```

New admins open the admin app and press "Forgot password?" to choose a password.
Their email address must be confirmed, which that link also does. Turn on
email/password sign-in in Firebase Authentication if it is off.

Admins see the personal details of every donor, so add only people who need them.
Before approving a hospital, check that it is real: approved hospitals see the
details of donors who apply.

### Free plan limits

Firestore's free quota is 50,000 reads, 20,000 writes and 1 GiB of storage, and
reads and writes start again each day. Every item shown in a list counts as a
read. Opening the donor list in the admin app reads every donor and donation once.
When a limit is reached the app stops loading until the next day; nothing
is charged. The Firebase console shows the usage.

Maps come from OpenStreetMap, free and without a key. Its shared server is meant
for light use, so if the app grows, change the address in
`frontend/lib/core/location/location_picker_page.dart` to a map provider.

### App settings

- **Google sign-in:** turn it on in Firebase Authentication, and add the SHA-1 of
  your signing key to the Android app there.
- **Old Maps key:** the app no longer uses it, but it is still in the Git history.
  Delete it in Google Cloud.
- **Android release signing:** create `frontend/android/key.properties` with
  `storeFile`, `storePassword`, `keyAlias` and `keyPassword`.
- **App id:** still `com.example.blood_donor`, which the Play Store refuses.
  Register a new id in Firebase, then run `flutterfire configure`.
  Also change it in `location_picker_page.dart`.
- **iOS:** Google sign-in needs the iOS URL scheme. The iOS build is untested.
