# CampusFind

Mobile Computing • Air University Islamabad, Main Campus • Department of Computer Science

Abdul Rafay Madni (2501312), Muhammad Haseeb (2501390), Ahmed Hassan (2501327)  
Instructor Ms. Sara Mishal

## Run on Android

The project uses Flutter 3.50.3, Dart 3.14, Android SDK 36 and NDK 28.2.13676358. Open this directory in Android Studio or VS Code with the Flutter plugin. Android 7.0 or later is required.

1. Enable developer options and USB debugging on the phone. Connect a data cable and accept the computer's RSA fingerprint prompt on the phone.
2. Run the following commands here. If multiple targets appear, replace DEVICE_ID with the Android identifier from the list.

```powershell
flutter pub get
flutter devices
flutter run -d DEVICE_ID
```

For a standalone classroom APK, run `flutter build apk --release`. The result is in `build/app/outputs/flutter-apk/app-release.apk`. This project uses the local debug signing key for installable course builds. Configure a private upload key before store publication. An APK built on another computer may have a different signature. Preserve pending reports before removing an installation.

If the SDK Manager wrapper splits package names in PowerShell, use the Android CLI directly.

```powershell
& "$env:ANDROID_HOME\cmdline-tools\latest\bin\android.exe" sdk install "platforms;android-36" "ndk;28.2.13676358"
```

## Three-minute classroom walkthrough

1. Select **Explore offline demo**. The Ali and Sara roles are local examples. The reset icon restores four example reports and removes demo changes only.
2. As Ali, search for calculator. Open the Lab 3 report and answer the question with fx-991EX. The answer is reviewed by a person.
3. Go back and choose **Switch to Sara**. Open **My reports**, then the calculator. Approve the response and show the sample email. The matching report now leaves Discover.
4. Switch back to Ali and check **My claims**. Open the approved response to see the other email. Switch to Sara again to mark the calculator returned.
5. Create a new Lost report for a calculator in Lab 3 after resetting the examples. Open the new report to show possible matches. Title and location scores are explained in the report.

## Live demonstration

Create two accounts with different, accessible email addresses. Either use two phones or sign out and sign back in on the same phone. First sign-in needs internet. Use fictitious items and avoid private identifiers in public fields.

After signing in, turn on airplane mode and submit a report with a photo. Reopen the app and check My reports. Restore connectivity and keep the app open. The queue retries every 15 seconds and supports manual sync. Use the other account to respond. Keep both parties online during decisions. A timed-out Firestore write may still reach the server, so refresh before retrying.

## Project map

- lib/main.dart contains the sign-in page, discovery board, report form and item details.
- lib/domain.dart contains search, ranking and claim status functions.
- lib/data.dart manages per-account SQLite records, upload retries, Firestore listeners and write batches.
- lib/config.dart holds the Firebase client configuration for edu.campusfind.campusfind_app. No service account is needed on the phone.
- firestore.rules controls cfReports, cfClaims, cfReportMail and cfClaimMail on campusfind-68a83. Rules have already been deployed.
- test contains domain, widget and SQLite persistence tests. Run `flutter analyze` and `flutter test`. To regenerate the embedded report images in the sibling Report folder, run `flutter test --dart-define=CAPTURE=true`.

## Deployment limits

This is a classroom prototype. Email registration is open. Email ownership and campus affiliation are not verified by the app. Treat local copies on shared devices as sensitive. Sign-out separates accounts in the UI but does not erase the device database. Public item descriptions and photos must exclude contact details. The feed currently loads the whole collection and should be paginated for larger deployments.

The existing Firebase project also has a users collection outside CampusFind. Its previous temporary public access policy expires 23 January 2027 UTC. Review and restrict that legacy access with the collection owner before entering real personal data. Do not reuse this legacy exception in another project. Keep the rules in sync with Firebase before any further deployment.
