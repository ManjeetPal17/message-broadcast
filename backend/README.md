# OTP Authentication Backend

Python Flask backend with MongoDB for phone number OTP authentication.

## Setup

1. Install Python dependencies:
```bash
pip install -r requirements.txt
```

2. Install and start MongoDB:
- Download from https://www.mongodb.com/try/download/community
- Or use Docker: `docker run -d -p 27017:27017 mongo`

3. Create `.env` file from `.env.example`:
```bash
cp .env.example .env
```

4. Update `.env` with your MongoDB connection string if needed.

5. Run the server:
```bash
python app.py
```

The server will run on `http://localhost:5000`

## API Endpoints

### Health Check
- `GET /api/health` - Check server and database status

### Send OTP
- `POST /api/send-otp`
- Body: `{"phone_number": "+919876543210"}`
- Returns: OTP (for testing only - remove in production)

### Verify OTP
- `POST /api/verify-otp`
- Body: `{"phone_number": "+919876543210", "otp": "123456"}`
- Returns: Session token and user info

### Verify Session
- `POST /api/verify-session`
- Body: `{"phone_number": "+919876543210", "session_token": "..."}`
- Returns: User info if session is valid

### Logout
- `POST /api/logout`
- Body: `{"phone_number": "+919876543210"}`
- Clears user session

## Production Notes

1. **SMS Service**: Integrate with Twilio, AWS SNS, or similar service to send OTP via SMS
2. **JWT Tokens**: Replace simple session tokens with JWT tokens
3. **Rate Limiting**: Add rate limiting to prevent abuse
4. **Environment Variables**: Never commit `.env` file
5. **HTTPS**: Use HTTPS in production
6. **Remove OTP from Response**: Don't return OTP in API response in production
