# Admin App Setup Guide

## Quick Start

### Step 1: Install Dependencies
```bash
cd admin_app
flutter pub get
```

### Step 2: Firebase Setup

1. **Create Firebase Project**
   - Go to https://console.firebase.google.com/
   - Click "Add Project"
   - Name it "MessageAdmin" or similar
   - Enable Google Analytics (optional)

2. **Enable Firestore**
   - In Firebase Console, go to "Firestore Database"
   - Click "Create Database"
   - Start in **test mode** (for development)
   - Choose a location

3. **Enable Authentication**
   - Go to "Authentication"
   - Click "Get Started"
   - Enable "Email/Password" sign-in method

4. **Add Android App**
   - Click "Add App" → Android
   - Package name: `com.example.message_admin`
   - Download `google-services.json`
   - Place in: `admin_app/android/app/google-services.json`

5. **Update Android Build Files**
   - The build files are already configured
   - Just add `google-services.json` file

### Step 3: Firestore Security Rules

Go to Firestore → Rules and paste:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /platforms/{platformId} {
      allow read: if true;
      allow write: if request.auth != null;
    }
    match /contacts/{contactId} {
      allow read: if true;
      allow write: if request.auth != null;
    }
    match /features/{featureId} {
      allow read: if true;
      allow write: if request.auth != null;
    }
    match /analytics/{document=**} {
      allow read: if request.auth != null;
      allow write: if true;
    }
  }
}
```

### Step 4: Run the App

```bash
flutter run
```

## First Time Login

1. Open the app
2. Enter any email (e.g., `admin@example.com`)
3. Enter any password (e.g., `admin123`)
4. Click Login
5. You'll see the dashboard

## Creating Your First Platform

1. Go to **Platforms** tab
2. Tap **+** button
3. Fill in:
   - Name: `WhatsApp`
   - Icon: `chat`
   - Color: `#25D366`
   - Contact Type: `phone`
   - Enable: ON
4. Tap **Add Platform**

## Adding Contacts

1. Go to **Contacts** tab
2. Tap **+** button
3. Select platform (e.g., WhatsApp)
4. Enter:
   - Name: `John Doe`
   - Value: `1234567890`
   - Notes: `Friend` (optional)
5. Tap **Add Contact**

## Features

### Dashboard
- View statistics
- Quick actions
- Recent activity

### Platforms
- Add new platforms
- Edit existing platforms
- Delete platforms
- Enable/disable platforms

### Contacts
- Add contacts
- Edit contacts
- Delete contacts
- Search and filter
- Filter by platform

### Features
- Add features
- Edit features
- Enable/disable features
- Delete features

### Analytics
- View platform statistics
- View contact counts
- View message statistics

### Settings
- App information
- Account management
- Logout

## Troubleshooting

### App won't build
- Make sure `google-services.json` is in `android/app/`
- Run `flutter clean`
- Run `flutter pub get`
- Rebuild

### Firebase errors
- Check internet connection
- Verify Firebase project is active
- Check Firestore rules
- Verify `google-services.json` is correct

### No data showing
- Check Firestore database has data
- Verify security rules allow read
- Check app is connected to correct Firebase project

## Next Steps

1. ✅ Setup Firebase
2. ✅ Add `google-services.json`
3. ✅ Configure Firestore rules
4. ✅ Run the app
5. ✅ Add platforms
6. ✅ Add contacts
7. ✅ Connect main app to read from Firestore

## Integration with Main App

To connect your main app:

1. Use the same Firebase project
2. Read from same Firestore collections
3. Use streams for real-time updates:

```dart
Stream<List<PlatformModel>> getPlatforms() {
  return FirebaseFirestore.instance
      .collection('platforms')
      .where('enabled', isEqualTo: true)
      .snapshots()
      .map((snapshot) => snapshot.docs
          .map((doc) => PlatformModel.fromMap(doc.data(), doc.id))
          .toList());
}
```

That's it! Your admin app is ready to use! 🎉
