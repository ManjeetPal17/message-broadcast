# Troubleshooting Guide

## OTP Not Coming / Not Showing

### 1. Check Backend Server is Running

**Test backend:**
```bash
# Open browser or use curl
curl http://localhost:5000/api/health
```

**Expected response:**
```json
{
  "status": "healthy",
  "database": "connected",
  "timestamp": "..."
}
```

**If not running:**
```bash
cd backend
python app.py
```

### 2. Check MongoDB Connection

**Backend console should show:**
```
✅ Connected to MongoDB: otp_auth_db
```

**If you see:**
```
❌ MongoDB connection error: ...
```

**Start MongoDB:**
```bash
# Option 1: Docker (easiest)
docker run -d -p 27017:27017 mongo

# Option 2: Install MongoDB
# Download from: https://www.mongodb.com/try/download/community
```

### 3. Check Flutter App Connection

**Verify IP address in `lib/services/auth_service.dart`:**
- Physical device: Use your computer's IP (e.g., `192.168.1.28`)
- Emulator: Use `10.0.2.2`

**Find your IP:**
```bash
# Windows
ipconfig

# Look for IPv4 Address
```

### 4. Check Backend Console for OTP

When you request OTP, backend console should show:
```
📱 OTP for +919876543210: 123456
   (This OTP will expire in 5 minutes)
✅ OTP stored in database for +919876543210
```

### 5. OTP Dialog Not Showing

The app now shows OTP in a dialog for testing. If it doesn't appear:
- Check if request was successful (green snackbar)
- Check backend console for errors
- Verify network connection

### 6. Test Backend Manually

**Use the test script:**
```bash
cd backend
python test_otp.py
```

This will:
- Test backend health
- Test MongoDB connection
- Generate and display OTP

### 7. Common Errors

#### "Connection refused"
- Backend server is not running
- Start backend: `cd backend && python app.py`

#### "Failed host lookup"
- Wrong IP address in `auth_service.dart`
- Update `_defaultIp` to your computer's IP

#### "MongoDB connection error"
- MongoDB is not running
- Start MongoDB (see step 2)

#### "OTP not found"
- OTP expired (5 minutes)
- OTP already used
- Request a new OTP

### 8. Verify Everything is Working

1. ✅ Backend running on port 5000
2. ✅ MongoDB running on port 27017
3. ✅ Backend shows "Connected to MongoDB"
4. ✅ Flutter app uses correct IP address
5. ✅ Phone and computer on same WiFi network
6. ✅ Firewall allows port 5000

### 9. Debug Steps

1. **Check backend logs:**
   - Look for "OTP for..." messages
   - Check for any error messages

2. **Check Flutter logs:**
   - Look for network errors
   - Check if request is being sent

3. **Test API directly:**
   ```bash
   curl -X POST http://localhost:5000/api/send-otp \
     -H "Content-Type: application/json" \
     -d "{\"phone_number\":\"+919876543210\"}"
   ```

4. **Check MongoDB:**
   ```bash
   mongosh
   use otp_auth_db
   db.otps.find().pretty()
   ```

### 10. Still Not Working?

1. Restart backend server
2. Restart MongoDB
3. Restart Flutter app
4. Check firewall settings
5. Verify same network
6. Check backend console for detailed errors
