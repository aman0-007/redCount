# Setup guide

- [Try the admin screens locally](#try-the-admin-screens-locally)
- [Use your own Firebase project](#use-your-own-firebase-project)
- [Publish the rules](#publish-the-rules)
- [Admins](#admins)
- [Signed APKs from GitHub](#signed-apks-from-github)
- [Releases](#releases)
- [Website](#website)
- [End-to-end test](#end-to-end-test)
- [Before a real launch](#before-a-real-launch)

To run the app with local emulators, see the [README](../README.md#run-it-yourself).

## Try the admin screens locally

Keep the emulators running and add an admin to them:

```sh
cd backend
export GCLOUD_PROJECT=liquidlove-8d454
export FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1:9099
npm run admins -- add you@example.com
```

Then press "Forgot password?" on the login page. The emulators send no email: the link to
choose a password appears in the terminal where they run. Unset the two `_HOST` variables
before you work with a real project.

## Use your own Firebase project

The repository points to the author's project, `liquidlove-8d454`. For your own copy:

1. Create a project in the [Firebase console](https://console.firebase.google.com). The free
   Spark plan is enough.
2. Turn on **Firestore Database** and **Authentication**, with email/password and Google.
3. Put your project's id in `backend/.firebaserc`.
4. In `frontend/`, run `flutterfire configure` for Android. It replaces
   `lib/firebase_options.dart` and `android/app/google-services.json`.
5. Add the SHA-1 of your signing key to the Android app in the Firebase project settings, or
   Google sign-in fails.
6. [Publish the rules](#publish-the-rules) and [add an admin](#admins).

Without `EMULATOR_HOST`, the app uses the project from step 4.

## Publish the rules

Do this whenever something in `backend/firestore.rules` or `backend/firestore.indexes.json`
changes, together with the app version that needs it.

```sh
cd backend
npm ci
npx firebase login
npm run deploy
```

It also works in [Google Cloud Shell](https://shell.cloud.google.com), without installing
anything. Clone the repository there and log in with `npx firebase login --no-localhost`.

New indexes take a few minutes. Until the console shows them as **Enabled**, nearby donors and
requests may not load. If Firebase asks whether to delete indexes it does not know, check
them first.

## Admins

```sh
cd backend
gcloud auth application-default login      # not needed in Cloud Shell
export GCLOUD_PROJECT=liquidlove-8d454

npm run admins -- list
npm run admins -- add someone@example.com
npm run admins -- remove someone@example.com
```

Admins log in on the normal login page. New ones press "Forgot password?" there to choose a
password, which also confirms their email address.

Admins see the personal details of every donor, so add only people who need them. Before
approving a hospital, check that it is real: approved hospitals see the details of donors
who apply.

## Signed APKs from GitHub

Every push is tested and built as an APK for Android 16 (API 36) that runs on Android 12 or
newer. Without your own signing key each APK has a different temporary key: you must then
uninstall the app before installing a newer one, and Google sign-in fails.

1. Create a key. Keep a backup of the file and its password; you cannot update the app
   without them:

   ```sh
   keytool -genkeypair -v -keystore release.jks -alias release -keyalg RSA -keysize 2048 -validity 10000
   ```

2. In the repository, under **Settings > Secrets and variables > Actions**, add:

   | Secret | Value |
   |---|---|
   | `ANDROID_KEYSTORE_BASE64` | The output of `base64 -w0 release.jks` (on a Mac: `base64 -i release.jks`) |
   | `ANDROID_KEYSTORE_PASSWORD` | The password you chose |
   | `ANDROID_KEY_ALIAS` | `release` |

3. Add the key's SHA-1 to the Android app in Firebase. This shows it:
   `keytool -list -v -keystore release.jks`

To build a signed APK on your computer, create `frontend/android/key.properties` with
`storeFile`, `storePassword`, `keyAlias` and `keyPassword`. Git ignores that file.

## Releases

When something in `frontend/` changed, a push to `master` that passes the tests is published under
**Releases**, with the APK. Changes to only the website, the guides or the backend make no
release. The version comes from `frontend/pubspec.yaml`; when it is already released, the last number goes up
by itself: 1.0.0, 1.0.1, 1.0.2. For a bigger step, change it there, for example to `1.1.0+1`.

Nothing is published without the signing key. Publish changed [rules](#publish-the-rules)
yourself, before the push: people may install the new app at once.

## Website

`website/` is the landing page at https://aman0-007.github.io/redCount/. To work on it:

```sh
cd website
npm install
npm run dev
```

Turn it on once under **Settings > Pages > Source: GitHub Actions**. After that, every push to
`master` publishes it, with or without a new release. The
download button always leads to the newest APK. The version, size and "What is new" are filled in
when the site is built. "What is new" lists the first line of each commit that changed the app, so
write those for people who use it.

In a fork, change the address in `website/vite.config.js` and the links to this repository.

## End-to-end test

`frontend/integration_test/` runs the app's writes against the real rules. Start the Firebase
emulators and an Android emulator, then:

```sh
cd frontend
flutter test integration_test --dart-define=EMULATOR_HOST=10.0.2.2
```

## Before a real launch

- **Medical rules:** have a professional review `frontend/lib/core/medical/medical_policy.dart`
  and the same rules in `backend/firestore.rules`.
- **Privacy policy and terms:** have a lawyer check the files in `frontend/assets/legal/`.
- **App id:** the Play Store refuses `com.example.blood_donor`. Register a new id in Firebase,
  then run `flutterfire configure`.
- **API keys:** restrict them in the Google Cloud console, and delete the ones you no longer
  use. Old ones are still in the Git history.
- **Logo:** `frontend/tool/appicon/logo.svg` is the original. The launcher icon in
  `frontend/android/app/src/main/res/drawable`, `frontend/assets/images/logo.png` and
  `playstore.png` are the same drawing, so change them together.
