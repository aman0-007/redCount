# Contributing

Thank you for helping. For anything bigger than a small fix, please open an issue first, so that
we can agree on it before you spend time.

1. Fork the repository and create a branch.
2. Follow [Run it yourself](README.md#run-it-yourself). Use the local emulators, never the
   production Firebase project.
3. Make your change, with a test when it changes behaviour.
4. Run the checks below and open a pull request.

```sh
cd backend && npm test
cd frontend && dart format lib test integration_test packages && flutter analyze && flutter test
cd frontend/packages/app_map && flutter test
cd website && npm ci && npm test
```

## Good to know

- A check that is only in the app protects nothing. Put it in `backend/firestore.rules` too, and
  test it there.
- Medical rules are in `medical_policy.dart`, `firestore.rules` and the website's `blood.js`. Change all, and
  say in the pull request where the new rule comes from.
- When you change what is stored, update `frontend/assets/legal/privacy.md`.
- Screens read shared data from `Session`, not from the repositories. See
  [How it works](docs/architecture.md).
- Never add real names, phone numbers, keys or passwords, also not in tests and screenshots.

Please also follow the [code of conduct](CODE_OF_CONDUCT.md).
