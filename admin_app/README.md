# Message Admin Application

Admin application for managing messaging app platforms, contacts, and features.

## Features

- ✅ **Platform Management**: Add, edit, delete platforms (WhatsApp, Instagram, Twitter, etc.)
- ✅ **Contact Management**: Add, edit, delete contacts for each platform
- ✅ **Feature Management**: Enable/disable app features
- ✅ **Analytics Dashboard**: View statistics and usage data
- ✅ **Real-time Sync**: Changes reflect immediately in main app
- ✅ **Search & Filter**: Easy to find platforms and contacts

## Setup Instructions

### 1. Install Dependencies

```bash
cd admin_app
flutter pub get
```

### 2. Firebase Setup (Required)

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Create a new project or use existing one
3. Enable **Firestore Database**
4. Enable **Firebase Authentication**
5. Add Android app:
   - Package name: `com.example.message_admin`
   - Download `google-services.json`
   - Place in `admin_app/android/app/`
6. Add iOS app (if needed):
   - Download `GoogleService-Info.plist`
   - Place in `admin_app/ios/Runner/`

### 3. Firestore Database Structure

The app will automatically create these collections:

```
firestore/
├── platforms/
│   └── {platformId}/
│       ├── name: string
│       ├── icon: string
│       ├── color: string
│       ├── contactType: string
│       ├── enabled: boolean
│       ├── createdAt: timestamp
│       └── updatedAt: timestamp
│
├── contacts/
│   └── {contactId}/
│       ├── name: string
│       ├── value: string
│       ├── platformId: string
│       ├── notes: string (optional)
│       ├── createdAt: timestamp
│       └── updatedAt: timestamp
│
├── features/
│   └── {featureId}/
│       ├── name: string
│       ├── description: string
│       ├── icon: string
│       ├── enabled: boolean
│       ├── createdAt: timestamp
│       └── updatedAt: timestamp
│
└── analytics/
    └── messages/
        └── {messageId}/
            ├── platformId: string
            ├── contactId: string
            ├── timestamp: timestamp
            └── hasAttachment: boolean
```

### 4. Firestore Security Rules

Add these rules in Firebase Console:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Platforms - read/write for authenticated users
    match /platforms/{platformId} {
      allow read: if true; // Allow read for main app
      allow write: if request.auth != null; // Only authenticated admins can write
    }
    
    // Contacts - read/write for authenticated users
    match /contacts/{contactId} {
      allow read: if true; // Allow read for main app
      allow write: if request.auth != null; // Only authenticated admins can write
    }
    
    // Features - read/write for authenticated users
    match /features/{featureId} {
      allow read: if true; // Allow read for main app
      allow write: if request.auth != null; // Only authenticated admins can write
    }
    
    // Analytics - read for admins, write for main app
    match /analytics/{document=**} {
      allow read: if request.auth != null; // Only admins can read
      allow write: if true; // Main app can write analytics
    }
  }
}
```

### 5. Run the App

```bash
flutter run
```

## Usage

### Login
- Use any email and password for demo (or setup Firebase Auth)
- After login, you'll see the dashboard

### Adding Platforms
1. Go to **Platforms** tab
2. Tap **+** button
3. Fill in:
   - Platform name (e.g., "Telegram")
   - Select icon
   - Choose color (hex code)
   - Select contact type (phone/email/username)
   - Enable/disable toggle
4. Tap **Add Platform**

### Adding Contacts
1. Go to **Contacts** tab
2. Tap **+** button
3. Select platform
4. Enter contact name and value
5. Add optional notes
6. Tap **Add Contact**

### Managing Features
1. Go to **Features** tab
2. Add new features or edit existing ones
3. Toggle enable/disable

### Viewing Analytics
1. Go to **Analytics** tab
2. View statistics:
   - Total platforms, contacts, messages
   - Contacts per platform
   - Messages per platform

## Integration with Main App

The main app should read from the same Firestore database:

```dart
// In main app, read platforms
Stream<List<PlatformModel>> getPlatformsStream() {
  return FirebaseFirestore.instance
      .collection('platforms')
      .where('enabled', isEqualTo: true)
      .snapshots()
      .map((snapshot) => snapshot.docs
          .map((doc) => PlatformModel.fromMap(doc.data(), doc.id))
          .toList());
}
```

## Troubleshooting

### Firebase not initialized
- Make sure `google-services.json` is in `android/app/`
- Run `flutter clean` and `flutter pub get`
- Rebuild the app

### No data showing
- Check Firestore security rules
- Verify Firebase project is connected
- Check internet connection

### Build errors
- Run `flutter clean`
- Delete `build/` folder
- Run `flutter pub get`
- Rebuild

## Project Structure

```
admin_app/
├── lib/
│   ├── main.dart
│   ├── models/
│   │   ├── platform_model.dart
│   │   ├── contact_model.dart
│   │   └── feature_model.dart
│   ├── screens/
│   │   ├── login_screen.dart
│   │   ├── dashboard_screen.dart
│   │   ├── platforms_screen.dart
│   │   ├── add_edit_platform_screen.dart
│   │   ├── contacts_screen.dart
│   │   ├── add_edit_contact_screen.dart
│   │   ├── features_screen.dart
│   │   ├── add_edit_feature_screen.dart
│   │   ├── analytics_screen.dart
│   │   └── settings_screen.dart
│   └── services/
│       └── firebase_service.dart
└── pubspec.yaml
```

## Notes

- Admin app is completely separate from main app
- Both apps share the same Firestore database
- Changes in admin app reflect immediately in main app (if using streams)
- For production, implement proper Firebase Auth with admin role
