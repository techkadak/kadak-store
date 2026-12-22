# Firebase setup — Kadak Store

Abhi Firebase project Kadak Store se juda NAHI hai. Isliye Google/Email
login asal mein nahi chalta; app nakli login nahi dikhata, Guest mode
(local session) pura chalta hai. Config values invent nahi ki gayi hain.

## Console steps (Rohit / admin)
1. https://console.firebase.google.com par naya project banao
   (naam: Kadak Store), Google Analytics chaaho toh on karo.
2. Android app jodo: package name `com.techkadak.kadakstore`.
3. `google-services.json` download karke `android/app/` mein rakho
   (ye file repo mein commit mat karna bina soche — public repo hai,
   API key restrictions Console mein lagana).
4. Authentication → Sign-in method: Anonymous, Google, Email/Password
   teeno enable karo.
5. Firestore Database banao (production mode), rules neeche wale lagao.
6. Project settings → SHA-1/SHA-256 fingerprint jodo (Google login ke
   liye zaroori) — signing key wali fingerprint.
7. FlutterFire CLI: `dart pub global activate flutterfire_cli` phir
   `flutterfire configure` — `lib/firebase_options.dart` banega.
8. Packages jodo: `firebase_core`, `firebase_auth`, `cloud_firestore`,
   `google_sign_in` (versions Flutter ke hisaab se check karke).
9. Uske baad `lib/features/auth/` mein FirebaseAuthService jodo:
   guest anonymous UID ko Google/Email credential se link karo taaki
   bookmarks/collections/preferences na khoyein.

## Firestore structure
`users/{uid}`: uid, displayName, email, photoURL, accountType,
createdAt, lastLoginAt, isAnonymous, preferences, notificationPreferences.
Bookmarks/collections/activity alag subcollections mein.

## Security rules (shuruaat)
```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{uid}/{document=**} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
    }
  }
}
```
Admin role client se kabhi nahi milega; service-account credentials
app code mein kabhi nahi.
