# Security

RedCount handles health and contact details, so reports are very welcome.

**Please do not open a public issue.** Use
[Report a vulnerability](https://github.com/aman0-007/redCount/security/advisories/new), which only
the maintainer can see. Describe the steps, what someone could do with it, and the app version.

- Only the newest version in `master` is supported.
- Test with the local emulators or your own Firebase project, not with other people's data.
- The Firebase keys in this repository are not secrets: every Android app contains them. The
  data is protected by `backend/firestore.rules`, so a way around those rules is what matters.
