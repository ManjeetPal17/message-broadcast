# Admin App Structure & Flow

## App Navigation Flow

```
Login Screen
    │
    ├─> [Login] ──> Main Screen (Bottom Navigation)
    │                   │
    │                   ├─> Dashboard Tab
    │                   │   ├─> Statistics Cards
    │                   │   ├─> Quick Actions
    │                   │   └─> [Tap Card] ──> Navigate to respective screen
    │                   │
    │                   ├─> Platforms Tab
    │                   │   ├─> List of Platforms
    │                   │   ├─> [Edit] ──> Add/Edit Platform Screen
    │                   │   ├─> [Delete] ──> Confirm & Delete
    │                   │   └─> [+ Button] ──> Add/Edit Platform Screen
    │                   │
    │                   ├─> Contacts Tab
    │                   │   ├─> Search Bar
    │                   │   ├─> Platform Filter
    │                   │   ├─> List of Contacts
    │                   │   ├─> [Edit] ──> Add/Edit Contact Screen
    │                   │   ├─> [Delete] ──> Confirm & Delete
    │                   │   └─> [+ Button] ──> Add/Edit Contact Screen
    │                   │
    │                   ├─> Features Tab
    │                   │   ├─> List of Features
    │                   │   ├─> [Edit] ──> Add/Edit Feature Screen
    │                   │   ├─> [Delete] ──> Confirm & Delete
    │                   │   └─> [+ Button] ──> Add/Edit Feature Screen
    │                   │
    │                   ├─> Analytics Tab
    │                   │   ├─> Statistics Cards
    │                   │   ├─> Contacts by Platform
    │                   │   └─> Messages by Platform
    │                   │
    │                   └─> Settings Tab
    │                       ├─> App Info
    │                       ├─> Account Info
    │                       └─> [Logout] ──> Login Screen
```

## Screen Details

### 1. Login Screen
- Email input
- Password input
- Login button
- Demo mode (any email/password works)

### 2. Dashboard Screen
- **Statistics Cards**:
  - Platforms count
  - Contacts count
  - Features count
  - Analytics link
- **Quick Actions**:
  - Add Platform
  - Add Contacts
  - Manage Features

### 3. Platforms Screen
- List of all platforms
- Each platform shows:
  - Icon
  - Name
  - Contact type
  - Active/Inactive status
- Actions:
  - Edit button
  - Delete button
- Floating Action Button: Add Platform

### 4. Add/Edit Platform Screen
- Platform name input
- Icon selector (dropdown)
- Color picker (hex input)
- Contact type selector (phone/email/username)
- Enable/disable toggle
- Save button

### 5. Contacts Screen
- Search bar (filters by name/value)
- Platform filter dropdown
- List of contacts
- Each contact shows:
  - Avatar (first letter)
  - Name
  - Value
  - Notes (if any)
- Actions:
  - Edit button
  - Delete button
- Floating Action Button: Add Contact

### 6. Add/Edit Contact Screen
- Platform selector (dropdown)
- Contact name input
- Contact value input
- Notes input (optional)
- Save button

### 7. Features Screen
- List of all features
- Each feature shows:
  - Icon
  - Name
  - Description
  - Enabled/Disabled status
- Actions:
  - Edit button
  - Delete button
- Floating Action Button: Add Feature

### 8. Add/Edit Feature Screen
- Feature name input
- Description input
- Icon selector (dropdown)
- Enable/disable toggle
- Save button

### 9. Analytics Screen
- Statistics cards:
  - Total platforms
  - Total contacts
  - Total messages
- Contacts by platform list
- Messages by platform list

### 10. Settings Screen
- App information
- Account information
- Help & Support
- Logout button

## Data Flow

### Reading Data
```
UI Screen
    │
    └─> StreamBuilder
            │
            └─> FirebaseService.getXXXStream()
                    │
                    └─> Firestore.snapshots()
                            │
                            └─> Real-time updates
```

### Writing Data
```
User Action (Add/Edit/Delete)
    │
    └─> FirebaseService.addXXX() / updateXXX() / deleteXXX()
            │
            └─> Firestore.add() / update() / delete()
                    │
                    └─> Database updated
                            │
                            └─> Stream updates automatically
                                    │
                                    └─> UI refreshes
```

## Key Features

### Real-time Updates
- All screens use `StreamBuilder`
- Changes reflect immediately
- No manual refresh needed

### Search & Filter
- Contacts screen has search
- Filter by platform
- Real-time filtering

### Confirmation Dialogs
- Delete operations require confirmation
- Prevents accidental deletions

### Error Handling
- Try-catch blocks
- User-friendly error messages
- Success notifications

### Loading States
- Loading indicators during operations
- Disabled buttons during processing

## Firebase Collections

### platforms/
```
{
  name: "WhatsApp",
  icon: "chat",
  color: "#25D366",
  contactType: "phone",
  enabled: true,
  createdAt: timestamp,
  updatedAt: timestamp
}
```

### contacts/
```
{
  name: "John Doe",
  value: "1234567890",
  platformId: "platform_id",
  notes: "Friend",
  createdAt: timestamp,
  updatedAt: timestamp
}
```

### features/
```
{
  name: "File Attachments",
  description: "Allow users to attach files",
  icon: "attach_file",
  enabled: true,
  createdAt: timestamp,
  updatedAt: timestamp
}
```

## State Management

- Uses **Provider** for FirebaseService
- **StreamBuilder** for real-time data
- **StatefulWidget** for forms
- Local state for UI (search, filters)

## UI Components

- **Cards** - For displaying items
- **ListTiles** - For lists
- **Dialogs** - For confirmations
- **SnackBars** - For notifications
- **Bottom Navigation** - For main navigation
- **Floating Action Buttons** - For quick add actions

---

**Everything is ready!** The admin app is fully functional and ready to use! 🎉
