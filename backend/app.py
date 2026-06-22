from flask import Flask, request, jsonify, send_from_directory
from flask_cors import CORS
from pymongo import MongoClient
from datetime import datetime, timedelta
import random
import os
import re
import requests
from dotenv import load_dotenv
import hashlib
import base64
from werkzeug.utils import secure_filename

load_dotenv()

app = Flask(__name__)
CORS(app)  # Enable CORS for Flutter app

# Create uploads directory if it doesn't exist
UPLOAD_FOLDER = os.path.join(os.path.dirname(__file__), 'uploads')
os.makedirs(UPLOAD_FOLDER, exist_ok=True)
app.config['UPLOAD_FOLDER'] = UPLOAD_FOLDER
ALLOWED_EXTENSIONS = {'png', 'jpg', 'jpeg', 'gif', 'webp'}

# WhatsApp Web (dumb client) static files - build with: cd ../whatsapp-web && npm run build
WHATSAPP_WEB_DIST = os.path.join(os.path.dirname(__file__), '..', 'whatsapp-web', 'dist')

# MongoDB connection
MONGO_URI = os.getenv('MONGO_URI', 'mongodb://localhost:27017/')
DB_NAME = os.getenv('DB_NAME', 'otp_auth_db')

try:
    client = MongoClient(MONGO_URI, serverSelectionTimeoutMS=5000)
    db = client[DB_NAME]
    users_collection = db['users']
    otp_collection = db['otps']
    messages_collection = db['messages']
    # Test connection
    client.admin.command('ping')
    print(f"Connected to MongoDB: {DB_NAME}")
except Exception as e:
    print(f"MongoDB connection error: {e}")
    print("WARNING: Using dummy collections!")
    # Create dummy collections to prevent errors
    try:
        client = MongoClient(MONGO_URI)
        db = client[DB_NAME]
        users_collection = db['users']
        otp_collection = db['otps']
        messages_collection = db['messages']
    except:
        pass

# Helper function to generate 6-digit OTP
def generate_otp():
    return str(random.randint(100000, 999999))

# Helper function to hash phone number for storage
def hash_phone(phone):
    return hashlib.sha256(phone.encode()).hexdigest()

def allowed_file(filename):
    """Check if file extension is allowed"""
    return '.' in filename and filename.rsplit('.', 1)[1].lower() in ALLOWED_EXTENSIONS

def save_base64_image(base64_string, filename_prefix='image'):
    """Save base64 encoded image to uploads folder"""
    try:
        # Remove data URL prefix if present
        if ',' in base64_string:
            base64_string = base64_string.split(',')[1]
        
        # Decode base64
        image_data = base64.b64decode(base64_string)
        
        # Generate unique filename
        timestamp = datetime.now().strftime('%Y%m%d_%H%M%S')
        filename = f"{filename_prefix}_{timestamp}.jpg"
        filepath = os.path.join(app.config['UPLOAD_FOLDER'], filename)
        
        # Save file
        with open(filepath, 'wb') as f:
            f.write(image_data)
        
        return filename
    except Exception as e:
        print(f"Error saving image: {e}")
        return None

# ----- WhatsApp Web (dumb client) - serve SPA at /whatsapp-web/ -----
@app.route('/whatsapp-web/')
def whatsapp_web_index():
    """Serve WhatsApp Web SPA index."""
    if not os.path.isdir(WHATSAPP_WEB_DIST):
        return jsonify({
            'error': 'WhatsApp Web not built',
            'hint': 'Run: cd whatsapp-web && npm install && npm run build'
        }), 503
    return send_from_directory(WHATSAPP_WEB_DIST, 'index.html')


@app.route('/whatsapp-web/<path:path>')
def whatsapp_web_static(path):
    """Serve WhatsApp Web static assets; fallback to index.html for SPA routes."""
    if not os.path.isdir(WHATSAPP_WEB_DIST):
        return jsonify({'error': 'WhatsApp Web not built'}), 503
    filepath = os.path.join(WHATSAPP_WEB_DIST, path)
    if os.path.isfile(filepath):
        return send_from_directory(WHATSAPP_WEB_DIST, path)
    return send_from_directory(WHATSAPP_WEB_DIST, 'index.html')

# ----- Instagram Web (static site) - serve at /instagram-web/ -----



@app.route('/api/health', methods=['GET'])
def health_check():
    """Health check endpoint"""
    try:
        # Test MongoDB connection
        client.admin.command('ping')
        return jsonify({
            'status': 'healthy',
            'database': 'connected',
            'timestamp': datetime.now().isoformat()
        }), 200
    except Exception as e:
        return jsonify({
            'status': 'unhealthy',
            'database': 'disconnected',
            'error': str(e)
        }), 500

@app.route('/api/uploads/<filename>')
def uploaded_file(filename):
    """Serve uploaded files"""
    return send_from_directory(app.config['UPLOAD_FOLDER'], filename)

@app.route('/api/send-otp', methods=['POST'])
def send_otp():
    """Send OTP to phone number"""
    try:
        data = request.get_json()
        phone_number = data.get('phone_number', '').strip()
        
        if not phone_number:
            return jsonify({
                'success': False,
                'message': 'Phone number is required'
            }), 400
        
        # Validate phone number format (basic validation)
        if len(phone_number) < 10:
            return jsonify({
                'success': False,
                'message': 'Invalid phone number format'
            }), 400
        
        # Generate OTP
        otp = generate_otp()
        expires_at = datetime.now() + timedelta(minutes=5)  # OTP expires in 5 minutes
        
        # Store OTP in database
        otp_doc = {
            'phone_number': phone_number,
            'otp': otp,
            'created_at': datetime.now(),
            'expires_at': expires_at,
            'verified': False,
            'attempts': 0
        }
        
        # Remove old OTPs for this phone number
        otp_collection.delete_many({
            'phone_number': phone_number,
            'verified': False
        })
        
        # Insert new OTP
        try:
            otp_collection.insert_one(otp_doc)
            print(f"OTP stored in database for {phone_number}")
        except Exception as db_error:
            print(f"Database error (OTP still generated): {db_error}")
        
        # In production, send OTP via SMS service (Twilio, AWS SNS, etc.)
        # For now, we'll return it in the response (remove this in production!)
        print(f"\n" + "="*50)
        print(f"🔑 OTP GENERATED FOR: {phone_number}")
        print(f"OTP: {otp}")
        print(f"(This OTP will expire in 5 minutes)")
        print("="*50 + "\n")
        
        return jsonify({
            'success': True,
            'message': 'OTP sent successfully',
            'otp': otp,  # Remove this in production - only for testing
            'expires_in': 300  # 5 minutes in seconds
        }), 200
        
    except Exception as e:
        print(f"Error sending OTP: {e}")
        return jsonify({
            'success': False,
            'message': f'Failed to send OTP: {str(e)}'
        }), 500

@app.route('/api/verify-otp', methods=['POST'])
def verify_otp():
    """Verify OTP and authenticate user"""
    try:
        data = request.get_json()
        phone_number = data.get('phone_number', '').strip()
        otp = data.get('otp', '').strip()
        
        if not phone_number or not otp:
            return jsonify({
                'success': False,
                'message': 'Phone number and OTP are required'
            }), 400
        
        # Find OTP in database
        otp_doc = otp_collection.find_one({
            'phone_number': phone_number,
            'verified': False
        })
        
        if not otp_doc:
            return jsonify({
                'success': False,
                'message': 'OTP not found or already used'
            }), 404
        
        # Check if OTP has expired
        if datetime.now() > otp_doc['expires_at']:
            otp_collection.delete_one({'_id': otp_doc['_id']})
            return jsonify({
                'success': False,
                'message': 'OTP has expired. Please request a new one.'
            }), 400
        
        # Check attempts (max 5 attempts)
        if otp_doc.get('attempts', 0) >= 5:
            otp_collection.delete_one({'_id': otp_doc['_id']})
            return jsonify({
                'success': False,
                'message': 'Too many failed attempts. Please request a new OTP.'
            }), 400
        
        # Verify OTP
        if otp_doc['otp'] != otp:
            # Increment attempts
            otp_collection.update_one(
                {'_id': otp_doc['_id']},
                {'$inc': {'attempts': 1}}
            )
            return jsonify({
                'success': False,
                'message': 'Invalid OTP'
            }), 400
        
        # OTP is valid - mark as verified
        otp_collection.update_one(
            {'_id': otp_doc['_id']},
            {'$set': {'verified': True, 'verified_at': datetime.now()}}
        )
        
        # Create or update user in database
        user_doc = {
            'phone_number': phone_number,
            'last_login': datetime.now(),
            'created_at': datetime.now() if not users_collection.find_one({'phone_number': phone_number}) else None
        }
        
        existing_user = users_collection.find_one({'phone_number': phone_number})
        if existing_user:
            users_collection.update_one(
                {'phone_number': phone_number},
                {'$set': {'last_login': datetime.now()}}
            )
            user_id = str(existing_user['_id'])
        else:
            result = users_collection.insert_one(user_doc)
            user_id = str(result.inserted_id)
        
        # Generate a simple session token (in production, use JWT)
        session_token = hashlib.sha256(
            f"{phone_number}{datetime.now().isoformat()}".encode()
        ).hexdigest()
        
        # Store session (in production, use Redis or database)
        users_collection.update_one(
            {'phone_number': phone_number},
            {'$set': {'session_token': session_token, 'session_expires': datetime.now() + timedelta(days=30)}}
        )
        
        return jsonify({
            'success': True,
            'message': 'OTP verified successfully',
            'user': {
                'phone_number': phone_number,
                'user_id': user_id
            },
            'session_token': session_token
        }), 200
        
    except Exception as e:
        print(f"Error verifying OTP: {e}")
        return jsonify({
            'success': False,
            'message': f'Failed to verify OTP: {str(e)}'
        }), 500

@app.route('/api/verify-session', methods=['POST'])
def verify_session():
    """Verify user session token"""
    try:
        data = request.get_json()
        session_token = data.get('session_token', '').strip()
        phone_number = data.get('phone_number', '').strip()
        
        if not session_token or not phone_number:
            return jsonify({
                'success': False,
                'message': 'Session token and phone number are required'
            }), 400
        
        user = users_collection.find_one({
            'phone_number': phone_number,
            'session_token': session_token
        })
        
        if not user:
            return jsonify({
                'success': False,
                'message': 'Invalid session'
            }), 401
        
        # Check if session expired
        if 'session_expires' in user and datetime.now() > user['session_expires']:
            return jsonify({
                'success': False,
                'message': 'Session expired'
            }), 401
        
        return jsonify({
            'success': True,
            'user': {
                'phone_number': phone_number,
                'user_id': str(user['_id'])
            }
        }), 200
        
    except Exception as e:
        return jsonify({
            'success': False,
            'message': f'Failed to verify session: {str(e)}'
        }), 500

# WhatsApp Cloud API (optional): token and phone number ID from Meta Developer Console
WHATSAPP_ACCESS_TOKEN = os.getenv('WHATSAPP_ACCESS_TOKEN', '')
WHATSAPP_PHONE_NUMBER_ID = os.getenv('WHATSAPP_PHONE_NUMBER_ID', '')

def _format_phone_for_whatsapp(phone):
    """Remove non-digits and ensure international format (no +)."""
    cleaned = re.sub(r'[^\d]', '', str(phone))
    if cleaned.startswith('0'):
        cleaned = cleaned[1:]
    return cleaned

def normalize_phone(phone):
    """Normalize phone number for internal database consistency."""
    if not phone:
        return ""
    cleaned = re.sub(r'[^\d]', '', str(phone))
    # If it's a 10 digit number, add the 91 prefix (India)
    if len(cleaned) == 10:
        return "91" + cleaned
    return cleaned

@app.route('/api/whatsapp/send', methods=['POST'])
def whatsapp_send():
    """Send message(s) via WhatsApp Cloud API. Supports single 'phone' or list 'phones'."""
    is_mock = WHATSAPP_ACCESS_TOKEN == 'YOUR_ACCESS_TOKEN_HERE' or WHATSAPP_PHONE_NUMBER_ID == 'YOUR_PHONE_NUMBER_ID_HERE'
    
    if is_mock:
        print("WARNING: WhatsApp API is in MOCK MODE because keys are not configured.")
    
    try:
        data = request.get_json() or {}
        phone = data.get('phone')
        phones = data.get('phones')
        message = (data.get('message') or '').strip()
        
        # --- ADDED TO SHOW MESSAGE (OTP) IN CONSOLE FOR DEBUGGING ---
        print(f"\n" + "="*50)
        print(f"📱 WHATSAPP MESSAGE (OTP) FROM FLUTTER APP")
        print(f"To: {phones or phone}")
        print(f"Message: {message}")
        print("="*50 + "\n")
        # --------------------------------------------------
        
        if not message:
            return jsonify({
                'success': False,
                'message': 'message is required'
            }), 400
            
        # Convert single phone to list if provided
        target_phones = []
        if phones and isinstance(phones, list):
            target_phones = [str(p).strip() for p in phones if p]
        elif phone:
            target_phones = [str(phone).strip()]
            
        if not target_phones:
            return jsonify({
                'success': False,
                'message': 'phone or phones list is required'
            }), 400

        url = f'https://graph.facebook.com/v18.0/{WHATSAPP_PHONE_NUMBER_ID}/messages'
        headers = {
            'Authorization': f'Bearer {WHATSAPP_ACCESS_TOKEN}',
            'Content-Type': 'application/json',
        }
        
        results = []
        success_count = 0
        
        for p in target_phones:
            to = _format_phone_for_whatsapp(p)
            body = {
                'messaging_product': 'whatsapp',
                'to': to,
                'type': 'text',
                'text': {'body': message},
            }
            
            if is_mock:
                # Simulate success in mock mode
                results.append({'phone': p, 'success': True, 'note': 'Sent via Mock Mode'})
                success_count += 1
                continue

            try:
                resp = requests.post(url, json=body, headers=headers, timeout=15)
                if resp.status_code in (200, 201):
                    results.append({'phone': p, 'success': True})
                    success_count += 1
                else:
                    err = resp.json() if resp.text else {}
                    msg = (err.get('error') or {}).get('message') or resp.text or 'Unknown error'
                    results.append({'phone': p, 'success': False, 'error': msg, 'details': err})
            except Exception as e:
                results.append({'phone': p, 'success': False, 'error': str(e)})
                
        return jsonify({
            'success': success_count > 0,
            'results': results,
            'success_count': success_count,
            'total_count': len(target_phones)
        }), 200 if success_count > 0 else 400
        
    except Exception as e:
        print(f"WhatsApp Bulk Send Error: {e}")
        return jsonify({'success': False, 'message': str(e)}), 500

@app.route('/api/whatsapp/test', methods=['GET'])
def whatsapp_test_connection():
    """Test the WhatsApp API configuration and credentials"""
    is_mock = WHATSAPP_ACCESS_TOKEN == 'YOUR_ACCESS_TOKEN_HERE' or WHATSAPP_PHONE_NUMBER_ID == 'YOUR_PHONE_NUMBER_ID_HERE'
    
    if is_mock:
        return jsonify({
            'success': True,
            'message': 'WhatsApp API is in MOCK MODE (using placeholders)',
            'details': 'To use the real WhatsApp API, please update WHATSAPP_ACCESS_TOKEN and WHATSAPP_PHONE_NUMBER_ID in the backend/.env file.'
        }), 200
        
    if not WHATSAPP_ACCESS_TOKEN or not WHATSAPP_PHONE_NUMBER_ID:
        return jsonify({
            'success': False,
            'message': 'WhatsApp API is not configured. Missing WHATSAPP_ACCESS_TOKEN or WHATSAPP_PHONE_NUMBER_ID.'
        }), 400
        
    try:
        # Test 1: Verify Access Token by calling Meta's /me endpoint
        url = f'https://graph.facebook.com/v18.0/me?access_token={WHATSAPP_ACCESS_TOKEN}'
        resp = requests.get(url, timeout=10)
        
        token_info = resp.json()
        if resp.status_code != 200:
            return jsonify({
                'success': False,
                'message': 'Invalid Access Token',
                'details': token_info.get('error', {}).get('message', 'Unknown error')
            }), 401
            
        # Test 2: Verify Phone Number ID
        ping_url = f'https://graph.facebook.com/v18.0/{WHATSAPP_PHONE_NUMBER_ID}'
        headers = {'Authorization': f'Bearer {WHATSAPP_ACCESS_TOKEN}'}
        ping_resp = requests.get(ping_url, headers=headers, timeout=10)
        
        id_info = ping_resp.json()
        if ping_resp.status_code != 200:
            return jsonify({
                'success': False,
                'message': 'Invalid Phone Number ID',
                'details': id_info.get('error', {}).get('message', 'Unknown error')
            }), 401
            
        return jsonify({
            'success': True,
            'message': 'WhatsApp API Connection Successful',
            'token_name': token_info.get('name'),
            'phone_id': WHATSAPP_PHONE_NUMBER_ID
        }), 200
        
    except Exception as e:
        return jsonify({
            'success': False,
            'message': f'Connection Test Failed: {str(e)}'
        }), 500

@app.route('/api/whatsapp/send-address', methods=['POST'])
def whatsapp_send_address_request():
    """Send an interactive Address Message request via WhatsApp Cloud API"""
    if not WHATSAPP_ACCESS_TOKEN or not WHATSAPP_PHONE_NUMBER_ID:
        return jsonify({
            'success': False,
            'message': 'WhatsApp API is not configured on the server.'
        }), 503
    
    try:
        data = request.get_json() or {}
        phone = data.get('phone')
        message_text = data.get('message', "Please provide your delivery address.")
        country_code = data.get('country_code', 'IN') # Default to India
        
        if not phone:
            return jsonify({'success': False, 'message': 'phone is required'}), 400

        to = _format_phone_for_whatsapp(str(phone))
        url = f'https://graph.facebook.com/v18.0/{WHATSAPP_PHONE_NUMBER_ID}/messages'
        headers = {
            'Authorization': f'Bearer {WHATSAPP_ACCESS_TOKEN}',
            'Content-Type': 'application/json',
        }
        
        body = {
            "messaging_product": "whatsapp",
            "recipient_type": "individual",
            "to": to,
            "type": "interactive",
            "interactive": {
                "type": "address_message",
                "body": {
                    "text": message_text
                },
                "action": {
                    "name": "address_message",
                    "parameters": {
                        "country": country_code
                    }
                }
            }
        }
        
        resp = requests.post(url, json=body, headers=headers, timeout=15)
        resp_data = resp.json() if resp.text else {}
        
        if resp.status_code in (200, 201):
            return jsonify({
                'success': True,
                'message': 'Address request sent successfully',
                'data': resp_data
            }), 200
        else:
            msg = (resp_data.get('error') or {}).get('message') or resp.text or 'Unknown error'
            return jsonify({
                'success': False,
                'message': f'WhatsApp API Error: {msg}',
                'details': resp_data
            }), resp.status_code
            
    except Exception as e:
        print(f"WhatsApp Address Send Error: {e}")
        return jsonify({'success': False, 'message': str(e)}), 500

# Chat Messages Endpoints
@app.route('/api/messages', methods=['POST'])
def save_message():
    """Save new message(s) to MongoDB and optionally send via WhatsApp"""
    try:
        data = request.get_json()
        if not data:
            return jsonify({'success': False, 'message': 'No JSON data provided'}), 400
            
        sender = normalize_phone(data.get('sender', ''))
        receiver = normalize_phone(data.get('receiver', ''))
        receivers = data.get('receivers', [])
        platform = data.get('platform', 'whatsapp') # Default to whatsapp for backward compatibility
        
        # Validate input
        if not sender:
            return jsonify({'success': False, 'message': 'Sender phone number is required'}), 400
            
        if not receiver and not receivers and not data.get('receivers_data'):
            return jsonify({'success': False, 'message': 'At least one receiver is required'}), 400

        text = (data.get('text') or '').strip()
        sender_name = (data.get('sender_name') or '').strip()
        image_base64 = data.get('image')
        
        # Save image if provided
        image_filename = None
        if image_base64:
            image_filename = save_base64_image(image_base64, f'msg_{sender}')
            if image_filename:
                print(f"Image saved: {image_filename}")
            
        target_receivers = []
        receivers_data = data.get('receivers_data', []) # List of {phone, name}
        
        # Normalize receivers list
        target_receivers = []
        receiver_map = {} # Map phone -> name
        
        # Handle single receiver
        if receiver:
            norm = normalize_phone(receiver)
            target_receivers.append(norm)
            # Try to find name if passed in receivers_data
            for r in receivers_data:
                if normalize_phone(r.get('phone', '')) == norm:
                    receiver_map[norm] = r.get('name', '')
                    break
        
        # Handle legacy 'receivers' list
        if isinstance(receivers, list):
            for r in receivers:
                if r:
                    norm = normalize_phone(r)
                    target_receivers.append(norm)

        # Handle new 'receivers_data'
        if isinstance(receivers_data, list):
            for r in receivers_data:
                phone = r.get('phone')
                name = r.get('name')
                if phone:
                    norm = normalize_phone(phone)
                    target_receivers.append(norm)
                    if name:
                        receiver_map[norm] = name
            
        target_receivers = list(set(target_receivers)) # Unique receivers
        print(f"Saving {platform} messages from {sender} ({sender_name}) to {len(target_receivers)} recipients")
        
        results = []
        whatsapp_statuses = {}
        
        for rec in target_receivers:
            if not rec: continue
            
            message_doc = {
                'sender': sender,
                'sender_name': sender_name,
                'receiver': rec,
                'receiver_name': receiver_map.get(rec, ''), # Store receiver name
                'text': text,
                'timestamp': datetime.now(),
                'status': 'sent',
                'platform': platform
            }
            
            # Add image URL if image was uploaded
            if image_filename:
                message_doc['image'] = f'/api/uploads/{image_filename}'
            
            # Save to MongoDB
            messages_collection.insert_one(message_doc)
            message_doc['_id'] = str(message_doc['_id'])
            message_doc['timestamp'] = message_doc['timestamp'].isoformat()
            results.append(message_doc)
            
            # Try to send via WhatsApp (ONLY if platform is 'whatsapp')
            whatsapp_result = None
            
            if platform == 'whatsapp':
                # Check for mock mode
                # Mock if tokens are missing, empty, placeholders, or too short
                is_token_mock = not WHATSAPP_ACCESS_TOKEN or \
                               WHATSAPP_ACCESS_TOKEN == 'YOUR_ACCESS_TOKEN_HERE' or \
                               len(WHATSAPP_ACCESS_TOKEN) < 20
                               
                is_phone_mock = not WHATSAPP_PHONE_NUMBER_ID or \
                               WHATSAPP_PHONE_NUMBER_ID == 'YOUR_PHONE_NUMBER_ID_HERE' or \
                               len(WHATSAPP_PHONE_NUMBER_ID) < 5
                
                is_mock = is_token_mock or is_phone_mock
                
                if is_mock:
                    whatsapp_result = 'success_mock'
                elif len(rec) >= 10:
                    try:
                        to = _format_phone_for_whatsapp(rec)
                        url = f'https://graph.facebook.com/v18.0/{WHATSAPP_PHONE_NUMBER_ID}/messages'
                        headers = {
                            'Authorization': f'Bearer {WHATSAPP_ACCESS_TOKEN}',
                            'Content-Type': 'application/json',
                        }
                        body = {
                            'messaging_product': 'whatsapp',
                            'to': to,
                            'type': 'text',
                            'text': {'body': text},
                        }
                        resp = requests.post(url, json=body, headers=headers, timeout=10)
                        if resp.status_code in (200, 201):
                            whatsapp_result = 'success'
                        else:
                            err_data = resp.json() if resp.text else {}
                            whatsapp_result = f"error: {(err_data.get('error') or {}).get('message') or resp.text}"
                    except Exception as e:
                        whatsapp_result = f'exception: {str(e)}'
                else:
                    whatsapp_result = 'skipped_invalid_number'
            else:
                 whatsapp_result = 'skipped_wrong_platform'
            
            whatsapp_statuses[rec] = whatsapp_result
        
        return jsonify({
            'success': True,
            'message': f'Messages saved for {len(target_receivers)} receivers',
            'data': results,
            'whatsapp_statuses': whatsapp_statuses
        }), 201
        
    except Exception as e:
        print(f"Error in save_message: {e}")
        return jsonify({
            'success': False,
            'message': str(e)
        }), 500

@app.route('/api/messages', methods=['GET'])
def get_messages():
    """Fetch message history between two users or for a specific user"""
    try:
        sender = normalize_phone(request.args.get('sender'))
        receiver = normalize_phone(request.args.get('receiver'))
        platform = request.args.get('platform', 'whatsapp') # Default to whatsapp to hide instagram from legacy clients
        
        print(f"DEBUG: get_messages platform={platform} sender={sender} receiver={receiver}")

        query = {}
        if sender and receiver:
            query = {
                '$or': [
                    {'sender': sender, 'receiver': receiver},
                    {'sender': receiver, 'receiver': sender}
                ]
            }
        elif sender:
            query = {'$or': [{'sender': sender}, {'receiver': sender}]}
            
        # Add platform filter (allow None or empty for legacy messages)
        query['platform'] = {'$in': [platform, None, '']}
        
        print(f"DEBUG: get_messages query={query}")
            
        messages = list(messages_collection.find(query).sort('timestamp', 1).limit(100))
        
        # Convert ObjectId to string and datetime to ISO format
        for msg in messages:
            msg['_id'] = str(msg['_id'])
            if isinstance(msg['timestamp'], datetime):
                msg['timestamp'] = msg['timestamp'].isoformat()
                
        return jsonify({
            'success': True,
            'messages': messages,
            'count': len(messages)
        }), 200
        
    except Exception as e:
        print(f"Error fetching messages: {e}")
        return jsonify({
            'success': False,
            'message': str(e)
        }), 500

@app.route('/api/conversations', methods=['GET'])
def get_conversations():
    """Fetch list of unique contacts (conversations) for a user"""
    try:
        user_phone = normalize_phone(request.args.get('phone', ''))
        platform = request.args.get('platform', 'whatsapp') # Default to whatsapp

        print(f"DEBUG: get_conversations platform={platform} phone={user_phone}")

        if not user_phone:
             return jsonify({'success': False, 'message': 'Phone number required'}), 400

        # Build match query
        match_query = {
            '$or': [{'sender': user_phone}, {'receiver': user_phone}],
            'platform': {'$in': [platform, None, '']} # Allow legacy messages
        }
        
        print(f"DEBUG: get_conversations match_query={match_query}")

        # Find all messages where user is sender OR receiver
        pipeline = [
            {
                '$match': match_query
            },
            {
                '$sort': {'timestamp': -1}  # Sort by latest first
            },
            {
                '$group': {
                    '_id': {
                        '$cond': [
                            {'$eq': ['$sender', user_phone]},
                            '$receiver',
                            '$sender'
                        ]
                    },
                    'last_message': {'$first': '$text'},
                    'last_message_time': {'$first': '$timestamp'},
                    'contact_name': {'$first': {'$cond': [{'$eq': ['$sender', user_phone]}, '$receiver_name', '$sender_name']}}
                }
            },
             {
                '$project': {
                    'contact_phone': '$_id',
                    'last_message': 1,
                    'last_message_time': 1,
                    'contact_name': 1,
                    '_id': 0
                }
            },
            {
                '$sort': {'last_message_time': -1}
            }
        ]

        conversations = list(messages_collection.aggregate(pipeline))
        
        # Format timestamps
        for conv in conversations:
            if isinstance(conv.get('last_message_time'), datetime):
                conv['last_message_time'] = conv['last_message_time'].isoformat()

        return jsonify({
            'success': True,
            'conversations': conversations
        }), 200

    except Exception as e:
        print(f"Error fetching conversations: {e}")
        return jsonify({
            'success': False,
            'message': str(e)
        }), 500

# ----- Instagram Web Serving -----
# Serve from 'instagram-web' directory (sibling to backend)
INSTAGRAM_WEB_DIR = os.path.join(os.path.dirname(__file__), '..', 'instagram-web')

@app.route('/instagram-web/')
def instagram_web_index():
    """Serve Instagram Web index.html"""
    if not os.path.exists(INSTAGRAM_WEB_DIR):
        return jsonify({'error': 'Instagram Web directory not found'}), 404
    return send_from_directory(INSTAGRAM_WEB_DIR, 'index.html')

@app.route('/instagram-web/<path:path>')
def instagram_web_static(path):
    """Serve Instagram Web static files"""
    if not os.path.exists(INSTAGRAM_WEB_DIR):
        return jsonify({'error': 'Instagram Web directory not found'}), 404
    return send_from_directory(INSTAGRAM_WEB_DIR, path)


@app.route('/api/logout', methods=['POST'])
def logout():
    """Logout user by clearing session"""
    try:
        data = request.get_json()
        phone_number = data.get('phone_number', '').strip()
        
        if phone_number:
            users_collection.update_one(
                {'phone_number': phone_number},
                {'$unset': {'session_token': '', 'session_expires': ''}}
            )
        
        return jsonify({
            'success': True,
            'message': 'Logged out successfully'
        }), 200
        
    except Exception as e:
        return jsonify({
            'success': False,
            'message': f'Failed to logout: {str(e)}'
        }), 500

if __name__ == '__main__':
    import socket
    
    def get_local_ip():
        try:
            # Connect to a public DNS to get the preferred local IP
            s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            s.connect(("8.8.8.8", 80))
            ip = s.getsockname()[0]
            s.close()
            return ip
        except:
            return "127.0.0.1"

    port = int(os.getenv('PORT', 5000))
    debug_mode = os.getenv('FLASK_DEBUG', 'True').lower() == 'true'
    local_ip = get_local_ip()
    
    print("\n" + "="*50)
    print(f"Server running on port {port}")
    print(f"For Android Emulator use: http://10.0.2.2:{port}")
    print(f"For Physical Device use: http://{local_ip}:{port}")
    print("="*50 + "\n")
    
    if debug_mode:
        # Note: use_reloader=False prevents WinError 10038 on Windows
        app.run(host='0.0.0.0', port=port, debug=True, use_reloader=False)
    else:
        from waitress import serve
        serve(app, host='0.0.0.0', port=port)
