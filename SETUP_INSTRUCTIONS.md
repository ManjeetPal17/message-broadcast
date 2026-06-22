# Setup Instructions - MongoDB + Python Backend

## Backend Setup

### 1. Install MongoDB
- Download and install MongoDB from: https://www.mongodb.com/try/download/community
- Or use Docker: `docker run -d -p 27017:27017 mongo`

### 2. Install Python Dependencies
```bash
cd backend
pip install -r requirements.txt
```

### 3. Configure Environment
```bash
cd backend
cp .env.example .env
# Edit .env if needed (default MongoDB connection should work)
```

### 4. Run Backend Server
```bash
cd backend
python app.py
```

The server will run on `http://localhost:5000`

## Flutter App Setup

### 1. Update Backend URL
Edit `lib/services/auth_service.dart` and update the `baseUrl`:

- **For Android Emulator**: `http://10.0.2.2:5000/api`
- **For iOS Simulator**: `http://localhost:5000/api`
- **For Physical Device**: Use your computer's IP address, e.g., `http://192.168.1.100:5000/api`

To find your IP:
- Windows: `ipconfig` (look for IPv4 Address)
- Mac/Linux: `ifconfig` or `ip addr`

### 2. Remove Firebase Dependencies (Optional)
You can remove Firebase from `pubspec.yaml` if you want:
```yaml
# Remove these lines:
# firebase_core: ^2.16.0
# firebase_auth: ^4.7.0
```

Then run:
```bash
flutter pub get
```

### 3. Run Flutter App
```bash
flutter run
```

## Testing

1. Start MongoDB
2. Start Python backend (`python backend/app.py`)
3. Run Flutter app
4. Enter phone number and request OTP
5. Check backend console for OTP (for testing - remove in production)
6. Enter OTP to verify

## Production Notes

1. **SMS Service**: Integrate with Twilio, AWS SNS, or similar to send real OTP via SMS
2. **Remove OTP from Response**: Don't return OTP in API response in production
3. **Use HTTPS**: Always use HTTPS in production
4. **JWT Tokens**: Replace simple session tokens with JWT
5. **Rate Limiting**: Add rate limiting to prevent abuse
6. **Environment Variables**: Never commit `.env` file

## WhatsApp Direct Send (no app open)

Messages can be sent **directly to WhatsApp** from the app without opening the WhatsApp app.

### 1. Get WhatsApp Cloud API credentials

1. Go to [Meta for Developers](https://developers.facebook.com/apps/) and create or select an app.
2. Add the **WhatsApp** product and follow **API Setup**.
3. Get your **Access Token** and **Phone number ID** (for the phone number you’ll send from).

### 2. Configure backend

In `backend/.env` add:

```
WHATSAPP_ACCESS_TOKEN=your_access_token_here
WHATSAPP_PHONE_NUMBER_ID=your_phone_number_id_here
```

Restart the backend after changing `.env`.

### 3. App behavior

- The app uses the backend URL (Android emulator: `http://10.0.2.2:5000` by default).
- To use another server (e.g. physical device), set `backend_base_url` in SharedPreferences to your server URL (e.g. `http://YOUR_IP:5000`).

When you tap **Send** for WhatsApp, the message is sent via the API and appears in the recipient’s WhatsApp; the WhatsApp app is not opened.

## API Endpoints

- `POST /api/send-otp` - Send OTP to phone number
- `POST /api/verify-otp` - Verify OTP and get session token
- `POST /api/verify-session` - Verify session token
- `POST /api/logout` - Logout user
- `GET /api/health` - Health check
- `POST /api/whatsapp/send` - Send text message to WhatsApp (body: `{"phone": "...", "message": "..."}`)
