# Releasing Twofold on the App Store and Google Play

Signing keys, store text and images, and the release scripts live outside the repo in `~/twofold-signing/`
(its `README.md` lists every file). Back that folder up somewhere private: the Android upload key can't be
downloaded again.

| | |
|---|---|
| Apple team | Pavan Kota, Team ID `PDBY98SCNB`, automatic signing with the team App Store Connect API key (`~/civix-signing/secrets/`) |
| iOS bundle IDs | `com.webappslab.twofold` (app), `com.webappslab.twofold.widgets` (widget extension) |
| App Group | `group.com.webappslab.twofold` (shares only due dates and readiness counts with the widgets) |
| Android package | `com.webappslab.twofold`, Play App Signing, upload key in `~/twofold-signing/android/` |
| Version | `app/pubspec.yaml` `version: x.y.z+build`. Raise the build number for every upload to either store |
| Support / privacy | https://twofold.webappslab.com/support.html, https://twofold.webappslab.com/privacy.html, pavan@webappslab.com |

## Before every release

1. `cd app && flutter analyze && flutter test`
2. Simulator end-to-end test on iPhone and iPad:
   `flutter drive --driver=test_driver/integration_test.dart --target=integration_test/app_test.dart -d <device>`
3. Walk through the screens: `scripts/screenshot_tour.sh <out-dir> <device> light|dark`
4. Widgets: `scripts/widget_snapshots.sh <out-dir>` (renders them in the booted simulator)

## iOS

```sh
~/twofold-signing/tools/ios-upload.sh               # archive, sign and upload to App Store Connect
~/twofold-signing/tools/ios-upload.sh --export-only # archive and export the .ipa only
```

The archive includes the widget extension. Automatic signing registers the bundle IDs, the App Group and the
profiles on first use.

**App Store Connect settings (1.0):**

- Name "Twofold: Family Vault", subtitle "Private records for families"; categories Productivity, Lifestyle; free.
- Age rating 4+ (nothing applies).
- App Privacy: **Data Not Collected**. Twofold has no servers, analytics or ads.
- Export compliance: `ITSAppUsesNonExemptEncryption = false` (standard encryption used only to protect the
  user's own data). **France is excluded** from availability until the French encryption declaration is filed;
  **China mainland** is excluded (needs ICP filing).
- Google Drive backup is hidden in iOS 1.0 (no iOS OAuth client yet); iPhones back up to an encrypted file in
  iCloud Drive or Files.
- Review notes:
  > No account or sign-in is needed. Tap **Create a family vault**, enter any name and a password of 10 or more
  > characters, type the last group of the recovery key to continue, then explore: add items from the + button,
  > open an item (Call / Open / Copy), Coming up, Family readiness, Settings. Family pairing needs two devices on
  > the same Wi-Fi: Family → Add a family member shows the QR pairing flow. Sync is device-to-device over the local
  > network (Bonjour); there are no servers. The app includes Home Screen and Lock Screen widgets, a Control Center
  > button and a Siri shortcut ("Show what's coming up in Twofold") that only show due dates and counts.

## Android

```sh
~/twofold-signing/tools/android-build.sh                                  # Drive backup hidden
GOOGLE_SERVER_CLIENT_ID=<web-client-id> ~/twofold-signing/tools/android-build.sh   # Drive backup on
```

The bundle lands in `~/twofold-signing/android/releases/`. `android/key.properties` is written only for the build.

**Google Drive backup on Android** shows up only in builds made with `GOOGLE_SERVER_CLIENT_ID`. To turn it on:
create the Play app first (so Play App Signing exists), then in Google Cloud enable the Drive API, configure the
OAuth consent screen (scope `drive.appdata`, privacy URL above), and create an Android OAuth client with the SHA-1 of
both the Play app signing key and the upload key, plus a Web client whose ID you pass as `GOOGLE_SERVER_CLIENT_ID`.

**Play Console (1.0):**

- Data safety: no data collected or shared (Drive backup, when on, goes to the user's own Drive app folder;
  encrypted in transit).
- Permissions: `CAMERA` (pairing codes, document scans), `POST_NOTIFICATIONS` (renewal reminders without private
  details), `USE_BIOMETRIC` (optional unlock), `CHANGE_WIFI_MULTICAST_STATE` (finding paired phones on Wi-Fi).
- Content rating: all "no"; target audience 18+; no ads.
- Check 16 KB page alignment of the native libraries (libsodium, mobile_scanner, printing) in App Bundle Explorer.

## Real-device checklist

- [ ] Cold launch shows the navy splash and the new icon (and the Android themed icon).
- [ ] Onboarding → recovery kit print / save PDF → lock → unlock with password, then with the recovery key.
- [ ] Face ID / fingerprint unlock; re-enrolling biometrics shows the invalidation notice.
- [ ] Camera permission denied shows the friendly fallback.
- [ ] Copied password clears after 30 seconds (also after backgrounding).
- [ ] iPad: split view, "Save a backup file" and "Share a copy" popovers.
- [ ] Two devices pair, then sync edits and attachments on the same Wi-Fi, also after background and resume.
- [ ] Widgets: add Coming Up to the Home Screen and Lock Screen; the Control Center button and Siri phrase open
      Coming up.
