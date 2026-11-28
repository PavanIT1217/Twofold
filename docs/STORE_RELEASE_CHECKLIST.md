# Twofold — iOS & Android Store Release Checklist

This checklist covers the store-level assets, credentials, and disclosures required to publish Twofold (`com.webappslab.twofold`) on **Google Play** and the **Apple App Store**.

---

## 1. Pre-Release Owner Secrets & Placeholders

These items cannot be committed to a public repository and must be set up by the release owner:

1. **Real Support Email**
   - Replace `support@example.com` in `website/privacy.html`, `website/terms.html`, and `website/support.html` with a monitored email address (for example `support@webappslab.com`). Both Apple and Google reject placeholder domains.
2. **Android Upload Keystore**
   - Generate an upload keystore once and store it safely offline:
     ```sh
     keytool -genkey -v -keystore twofold-upload-keystore.jks \
       -keyalg RSA -keysize 2048 -validity 10000 -alias upload
     ```
   - Copy `app/android/key.properties.example` to `app/android/key.properties` (gitignored) and fill in the credentials.
   - Enroll in **Google Play App Signing** and upload the `.aab` built with:
     ```sh
     cd app
     flutter build appbundle --release \
       --dart-define=GOOGLE_SERVER_CLIENT_ID=<web-oauth-client-id>
     ```
3. **Google Cloud OAuth Clients (Google Drive `drive.appdata` Backup)**
   - In Google Cloud Console, enable **Google Drive API** and configure the OAuth consent screen (`https://twofold.webappslab.com/privacy.html`, scope `https://www.googleapis.com/auth/drive.appdata`).
   - **Android OAuth Client**: package `com.webappslab.twofold` + SHA-1 of both your **Play App Signing key** (from Play Console → Setup → App signing) and your local debug/upload key.
   - **Web OAuth Client**: pass via `--dart-define=GOOGLE_SERVER_CLIENT_ID=<web-client-id>` when building.
   - **iOS OAuth Client**: bundle ID `com.webappslab.twofold`. Add to `app/ios/Runner/Info.plist` before archiving for App Store:
     ```xml
     <key>GIDClientID</key>
     <string><IOS_CLIENT_ID></string>
     <key>CFBundleURLTypes</key>
     <array>
       <dict>
         <key>CFBundleTypeRole</key>
         <string>Editor</string>
         <key>CFBundleURLSchemes</key>
         <array>
           <string><REVERSED_IOS_CLIENT_ID></string>
         </array>
       </dict>
     </array>
     ```
4. **Apple Developer Signing**
   - Open `app/ios/Runner.xcworkspace` in Xcode, select the **Runner** target → **Signing & Capabilities**, choose your Apple Developer Team, and verify Automatic Signing for `com.webappslab.twofold`.

---

## 2. Google Play Console Disclosures

- **Data Safety Form**:
  - **Does your app collect or share any of the required user data types?** → **No.** (Twofold runs no backend servers, collects no analytics/telemetry, and only writes encrypted backups into the user's own Google Drive `appDataFolder` if the user explicitly enables it.)
  - **Is all user data encrypted in transit?** → **Yes** (mutual X25519 + XChaCha20-Poly1305 on LAN, HTTPS to Google Drive).
- **16 KB Page Size Verification**:
  - Before promoting to Production, inspect the `.aab` in Play Console's App Bundle Explorer to verify all bundled `.so` binaries (`libsodium`, `mobile_scanner`, `printing`) report 16 KB page-size alignment.
- **Permissions Justification**:
  - `CAMERA` — QR code pairing and scanning documents into the vault.
  - `POST_NOTIFICATIONS` — Local renewal reminders (no private titles shown on lock screen).
  - `USE_BIOMETRIC` — Optional hardware-backed fingerprint/face unlock.
  - `CHANGE_WIFI_MULTICAST_STATE` — Local Bonjour/mDNS discovery of paired family phones on home Wi-Fi.

---

## 3. Apple App Store Connect Disclosures

- **App Privacy Nutrition Label**: **Data Not Collected**.
- **Privacy Manifest**: Included at `app/ios/Runner/PrivacyInfo.xcprivacy` (declaring FileTimestamp `C617.1`, UserDefaults `CA92.1`, DiskSpace `E174.1`, SystemBootTime `35F9.1`, and `NSPrivacyTracking = false`).
- **Export Compliance**:
  - `ITSAppUsesNonExemptEncryption` is set to `false` in `Info.plist` because Twofold is publicly available open-source software using standard cryptographic algorithms (libsodium: Argon2id, X25519, XChaCha20-Poly1305) strictly for protecting user data. Verify whether you must submit the annual BIS self-classification notification or French encryption declaration for your distribution territories.
- **App Review Notes (Copy-Paste Template)**:
  > **Testing Twofold:**
  > 1. No account or login is required. Tap **Create a family vault**, enter any name and a 10+ character password, confirm the last 4 characters of the generated Recovery Kit, and explore the vault (add/edit items, attach photos/PDFs, test reminders, lock/unlock).
  > 2. **Google Drive Backup (Guideline 4.8):** Twofold does not use Google Sign-In for app authentication or user accounts. The optional toggle in Settings connects solely to the user's own hidden Google Drive `appDataFolder` (`drive.appdata` scope) to store an encrypted backup blob. Local encrypted file backups work with no sign-in at all.
  > 3. **Home Wi-Fi Sync:** Uses Bonjour (`_twofold._tcp`) and mutual X25519 encryption directly between two paired devices on the same Wi-Fi network, with a manual IP:port option if the network blocks mDNS.

---

## 4. Real-Device Release QA Checklist

Before submitting to production, verify a `--release` build on physical hardware (iPhone, iPad, and Android 13–15):
- [ ] Cold launch shows branded Twofold navy splash screen and app icon (including Android themed monochrome icon).
- [ ] Onboarding → Recovery Kit PDF print/save → Lock → Master password unlock → Recovery key unlock.
- [ ] Biometric unlock toggle works; enrolling a new fingerprint shows the clear invalidation notice.
- [ ] Camera permission denial shows the friendly fallback screen instead of a blank view.
- [ ] Copying a password hides plaintext in Android 13+ clipboard preview and clears after 30 seconds (including after backgrounding on iOS).
- [ ] iPad: "Save a backup file" and attachment "Share a copy" open the share popover cleanly without crashing.
- [ ] Google Drive backup uploads and restores a vault containing a >6 MB attachment.
- [ ] LAN sync transfers edits and attachments between two devices on the same Wi-Fi, and survives background/foreground resume.
