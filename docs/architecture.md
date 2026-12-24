# How RedCount works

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
  tests/            tests for the rules and the admin command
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

- **Consent:** new accounts accept the [privacy policy](../frontend/assets/legal/privacy.md)
  and [terms](../frontend/assets/legal/terms.md). The app shows the same files. Keep them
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

## Free plan limits

Firestore's free quota is 50,000 reads, 20,000 writes and 1 GiB of storage, and
reads and writes start again each day. Every item shown in a list counts as a
read. Nearby donors are searched within 5 km first, then 15 and 50 km, so a search
rarely reads more than it needs. Opening the donor list as an admin reads every donor and donation once.
When a limit is reached the app stops loading until the next day; nothing
is charged. The Firebase console shows the usage.

Maps come from [OpenFreeMap](https://openfreemap.org), free and without a key or a
limit. It runs on donations and promises no uptime. To use another provider,
change the two addresses in `frontend/packages/app_map/lib/src/map_style.dart`.
