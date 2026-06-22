# Firebase Setup Guide for Admin App

## 🔥 Quick Setup (Recommended)

### Option 1: Using FlutterFire CLI (Easiest)

1. **Install FlutterFire CLI**:
   ```bash
   dart pub global activate flutterfire_cli
   ```

2. **Login to Firebase**:
   ```bash
   firebase login
   ```

3. **Configure Firebase** (from admin_app directory):
   ```bash
   cd admin_app
   flutterfire configure
   ```

4. **Select your platforms**: Choose Android, iOS, Web as needed

5. **Select Firebase project**: Choose existing or create new

6. **Done!** The CLI will automatically:
   - Create `firebase_options.dart`
   - Add `google-services.json` for Android
   - Add `GoogleService-Info.plist` for iOS
   - Update `main.dart` automatically

---

## 📱 Manual Setup

### Step 1: Create Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click **"Add project"**
3. Enter project name: `message-admin` (or your choice)
4. Disable Google Analytics (optional)
5. Click **"Create project"**

### Step 2: Add Android App

1. In Firebase Console, click **"Add app"** → **Android**
2. **Package name**: `com.example.message_admin`
   - Check `android/app/build.gradle.kts` for `applicationId`
3. **App nickname**: `Message Admin Android` (optional)
4. **Download** `google-services.json`
5. Place it in: `admin_app/android/app/google-services.json`

### Step 3: Add iOS App (if needed)

1. In Firebase Console, click **"Add app"** → **iOS**
2. **Bundle ID**: `com.example.messageAdmin`
3. **Download** `GoogleService-Info.plist`
4. Place it in: `admin_app/ios/Runner/GoogleService-Info.plist`

### Step 4: Add Web App (if needed)

1. In Firebase Console, click **"Add app"** → **Web**
2. **App nickname**: `Message Admin Web`
3. Copy the Firebase config object

### Step 5: Update Android Configuration

**File**: `admin_app/android/app/build.gradle.kts`

Add at the top:
```kotlin
plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services") // Add this
}
```

Add at the bottom:
```kotlin
dependencies {
    implementation(platform("com.google.firebase:firebase-bom:32.7.0"))
}
```

**File**: `admin_app/android/build.gradle.kts`

Add:
```kotlin
buildscript {
    dependencies {
        classpath("com.google.gms:google-services:4.4.0")
    }
}
```

### Step 6: Update main.dart

**File**: `admin_app/lib/main.dart`

Replace Firebase initialization with:

```dart
import 'firebase_options.dart'; // Add this import

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    print('✅ Firebase initialized successfully');
  } catch (e) {
    print('⚠️ Firebase initialization error: $e');
  }
  
  runApp(const MessageAdminApp());
}
```

### Step 7: Create firebase_options.dart

**File**: `admin_app/lib/firebase_options.dart`

Create this file with your Firebase config:

```dart
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'YOUR_WEB_API_KEY',
    appId: 'YOUR_WEB_APP_ID',
    messagingSenderId: 'YOUR_SENDER_ID',
    projectId: 'YOUR_PROJECT_ID',
    authDomain: 'YOUR_PROJECT_ID.firebaseapp.com',
    storageBucket: 'YOUR_PROJECT_ID.appspot.com',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'YOUR_ANDROID_API_KEY',
    appId: 'YOUR_ANDROID_APP_ID',
    messagingSenderId: 'YOUR_SENDER_ID',
    projectId: 'YOUR_PROJECT_ID',
    storageBucket: 'YOUR_PROJECT_ID.appspot.com',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'YOUR_IOS_API_KEY',
    appId: 'YOUR_IOS_APP_ID',
    messagingSenderId: 'YOUR_SENDER_ID',
    projectId: 'YOUR_PROJECT_ID',
    storageBucket: 'YOUR_PROJECT_ID.appspot.com',
    iosBundleId: 'com.example.messageAdmin',
  );
}
```

**Get your values from**:
- Firebase Console → Project Settings → Your apps → Config

---

## 🔐 Enable Firestore Database

1. Go to Firebase Console → **Firestore Database**
2. Click **"Create database"**
3. Choose **"Start in test mode"** (for development)
4. Select location (closest to you)
5. Click **"Enable"**

### Set up Firestore Security Rules (Important!)

Go to **Firestore Database** → **Rules** tab:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Allow read/write access to authenticated users only
    match /{document=**} {
      allow read, write: if request.auth != null;
    }
    
    // Or for development (less secure):
    // match /{document=**} {
    //   allow read, write: if true;
    // }
  }
}
```

Click **"Publish"**

---

## ✅ Verify Setup

1. **Run the app**:
   ```bash
   cd admin_app
   flutter run
   ```

2. **Check console**: Should see `✅ Firebase initialized successfully`

3. **Test features**:
   - Add a platform
   - Add a contact
   - Check if data appears in Firestore Console

---

## 🚨 Troubleshooting

### Error: "Firebase not initialized"
- ✅ Check `google-services.json` is in correct location
- ✅ Check `firebase_options.dart` exists
- ✅ Check package name matches Firebase project

### Error: "MissingPluginException"
- ✅ Run `flutter clean`
- ✅ Run `flutter pub get`
- ✅ Rebuild: `flutter run`

### Error: "PlatformException"
- ✅ Check Firestore is enabled in Firebase Console
- ✅ Check security rules allow access

### Error: "Build failed"
- ✅ Check Android SDK is installed
- ✅ Check `google-services.json` is valid JSON
- ✅ Check `build.gradle.kts` has correct plugins

---

## 📝 Current Status

**Without Firebase**: ✅ App works in demo mode (shows empty data)
**With Firebase**: ✅ Full CRUD functionality, real-time sync

---

## 🎯 Next Steps After Setup

1. ✅ Test adding platforms
2. ✅ Test adding contacts
3. ✅ Test adding features
4. ✅ Check Firestore Console for data
5. ✅ Set up proper security rules for production

---

**Need help?** Check Firebase documentation: https://firebase.google.com/docs/flutter/setup
