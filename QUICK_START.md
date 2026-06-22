# Quick Start Guide

## Step 1: Start MongoDB

**Option A: Using Docker (Recommended)**
```bash
docker run -d -p 27017:27017 mongo
```

**Option B: Install MongoDB**
- Download from: https://www.mongodb.com/try/download/community
- Install and start MongoDB service

## Step 2: Start Python Backend

**Easy way (Windows):**
```bash
cd backend
start_server.bat
```

**Manual way:**
```bash
cd backend
pip install -r requirements.txt
python app.py
```

The server will start on `http://0.0.0.0:5000`

## Step 3: Configure Flutter App

The app is already configured to use IP `192.168.1.28` for physical devices.

If you need to change it:
1. Find your IP: Run `get_ip.bat` or `ipconfig` (Windows)
2. Edit `lib/services/auth_service.dart`
3. Change `_defaultIp = '192.168.1.28'` to your IP

## Step 4: Run Flutter App

```bash
flutter run
```

## Troubleshooting

### Connection Refused Error
1. **Check backend is running**: Open browser to `http://localhost:5000/api/health`
2. **Check IP address**: Make sure `_defaultIp` in `auth_service.dart` matches your computer's IP
3. **Check firewall**: Windows Firewall might be blocking port 5000
4. **Check same network**: Phone and computer must be on same WiFi network

### MongoDB Connection Error
1. Make sure MongoDB is running
2. Check MongoDB is on port 27017
3. Try: `mongosh` or `mongo` to test connection

### Port Already in Use
If port 5000 is busy, change it in:
- `backend/app.py` (line with `port = int(os.getenv('PORT', 5000))`)
- `lib/services/auth_service.dart` (change `_port = 5000`)

## Testing

1. Start MongoDB
2. Start backend server
3. Run Flutter app
4. Enter phone number
5. Check backend console for OTP (for testing)
6. Enter OTP to login

## Current Configuration

- **Backend URL**: `http://192.168.1.28:5000/api` (for physical device)
- **MongoDB**: `mongodb://localhost:27017/`
- **Database**: `otp_auth_db`
