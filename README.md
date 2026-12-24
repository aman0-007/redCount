<p align="center">
  <img src="docs/images/social-preview.png" alt="RedCount connects blood donors, patients and blood banks" width="100%">
</p>

<p align="center">
  <a href="https://github.com/aman0-007/redCount/actions/workflows/android-apk.yml"><img src="https://github.com/aman0-007/redCount/actions/workflows/android-apk.yml/badge.svg?branch=master" alt="Tests and APK build"></a>
  <a href="https://github.com/aman0-007/redCount/releases/latest"><img src="https://img.shields.io/github/v/release/aman0-007/redCount?label=Download&color=C8233B" alt="Download the latest release"></a>
  <img src="https://img.shields.io/badge/Android-12%20or%20newer-3DDC84?logo=android&logoColor=white" alt="Android 12 or newer">
  <img src="https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white" alt="Flutter 3.50">
  <img src="https://img.shields.io/badge/Firebase-free%20plan-DD2C00?logo=firebase&logoColor=white" alt="Firebase, free plan">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-blue" alt="MIT license"></a>
</p>

**[Website with a working demo](https://aman0-007.github.io/redCount/)**

RedCount is an Android app for finding blood quickly. Patients post what they need, nearby
donors with a matching blood group accept, and hospitals run donation camps. One app serves
donors, hospitals and admins, and it runs on Firebase's free plan.

> [!IMPORTANT]
> This is a portfolio project. Its medical rules have not been reviewed by a professional.
> In an emergency, contact a hospital or blood bank.

## Screenshots

<table>
  <tr>
    <td align="center"><img src="docs/images/home.png" width="200" alt="Home page with eligibility, shortcuts and statistics"><br><b>Home</b></td>
    <td align="center"><img src="docs/images/requests.png" width="200" alt="List of blood requests"><br><b>Blood requests</b></td>
    <td align="center"><img src="docs/images/find-donors.png" width="200" alt="Donors near the user, filtered by blood group"><br><b>Find donors</b></td>
    <td align="center"><img src="docs/images/blood-banks-map.png" width="200" alt="Map with blood banks"><br><b>Blood banks</b></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/images/camps.png" width="200" alt="List of donation camps"><br><b>Donation camps</b></td>
    <td align="center"><img src="docs/images/location-picker.png" width="200" alt="Choosing a place on the map, with an offer to turn on location"><br><b>Choose a place</b></td>
    <td align="center"><img src="docs/images/camp-applicants.png" width="200" alt="Donors who applied to a hospital's camp"><br><b>Hospital: applicants</b></td>
    <td align="center"><img src="docs/images/admin-dashboard.png" width="200" alt="Admin dashboard"><br><b>Admin dashboard</b></td>
  </tr>
</table>

<sub>All names, numbers and hospitals shown are made up. Maps: OpenFreeMap © OpenMapTiles, data from OpenStreetMap.</sub>

## Features

**Donors and patients**
- Post a blood request, and see who accepted it
- See requests that match your blood group nearby, most urgent first
- Search donors, blood banks and camps, in a list or on a map, with directions
- Self-check before donating, once a week, and the date of your next possible donation
- Apply to donation camps and follow your donation history

**Hospitals and blood banks**
- Plan camps, screen applicants, and add walk-in donors
- Keep records and export them to Excel

**Admins**
- Approve hospitals, handle reported requests, and block users
- See and export all donors and camps

**Privacy and safety**
- A patient's name, phone number and address are shown only to donors who accept
- Other users see where a donor is to about one kilometre
- Confirmed emails, a daily limit on requests, and reporting against misuse
- Accounts and their data can be deleted in the app

## Install the app

You need a 64-bit phone with Android 12 or newer.

1. Download the APK from the [latest release](https://github.com/aman0-007/redCount/releases/latest).
2. Open the file on your phone and allow the installation when Android asks.

## Built with

| Part | Technology |
|---|---|
| App | [Flutter](https://flutter.dev) and Dart, with `provider` and a small shared-state layer |
| Data and sign-in | Cloud Firestore and Firebase Authentication (email and Google) |
| Protection | Firestore security rules, tested against the Firebase emulator |
| Maps | [MapLibre](https://maplibre.org) with free [OpenFreeMap](https://openfreemap.org) data |
| Crash reports | Firebase Crashlytics |
| Tests and builds | GitHub Actions: every push is tested; app changes on `master` are published as a release |

```mermaid
flowchart LR
  A["Android app<br/>donors, hospitals, admins"] -->|sign in| B[Firebase Authentication]
  A -->|read and write| C{Security rules}
  C -->|allowed| D[(Cloud Firestore)]
  A -->|map| E[OpenFreeMap]
  F["Admin command<br/>on a computer"] --> D
```

There is no server of our own: the security rules check every read and write.
[How it works](docs/architecture.md) explains the design, the data and who can see what.

## Run it yourself

You need [Flutter 3.50](https://docs.flutter.dev/get-started/install), Node 22 and Java 21. This
uses local emulators, so no Firebase account is needed.

```sh
git clone https://github.com/aman0-007/redCount.git
cd redCount/backend
npm install
npm run emulators
```

In a second terminal, with an Android emulator running:

```sh
cd redCount/frontend
flutter pub get
flutter run --dart-define=EMULATOR_HOST=10.0.2.2
```

To use your own Firebase project, publish the rules, add an admin or sign the APK, follow the
[setup guide](docs/setup.md).

## Project structure

```
frontend/             the Android app
  lib/app/              start-up and choosing the first screen
  lib/core/             shared code: location, state, medical rules, theme, widgets
  lib/features/         one folder per feature, with data/ and presentation/
  packages/app_map/     the map, as a package that other apps can use too
backend/              Firestore rules and indexes, the admin command, and their tests
website/              the landing page, published with GitHub Pages
docs/                 guides and images
.github/              tests, APK build and templates
```

## Tests

```sh
cd backend && npm test
cd frontend && flutter analyze && flutter test
cd frontend/packages/app_map && flutter test
cd website && npm ci && npm test
```

There is also an end-to-end test; see the [setup guide](docs/setup.md#end-to-end-test).

## Contributing

Bug reports and ideas are welcome. Please read [CONTRIBUTING.md](CONTRIBUTING.md) first, and
report security problems as described in [SECURITY.md](SECURITY.md).

## License

[MIT](LICENSE). See also the app's [privacy policy](frontend/assets/legal/privacy.md) and
[terms of use](frontend/assets/legal/terms.md).
