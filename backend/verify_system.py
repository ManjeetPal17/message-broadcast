import json
import urllib.request
import urllib.error

BASE_URL = 'http://127.0.0.1:5000'

def test_connection():
    print("1. Testing Connection (/api/whatsapp/test)...")
    try:
        with urllib.request.urlopen(f'{BASE_URL}/api/whatsapp/test') as response:
            status = response.status
            body = response.read().decode('utf-8')
            print(f"   Status: {status}")
            print(f"   Response: {body}")
            if status == 200:
                print("   [OK] Connection Test Passed")
            else:
                print(f"   [FAIL] Connection Test Failed (Status: {status})")
    except urllib.error.URLError as e:
        print(f"   [FAIL] Connection Failed: {e}")

def test_send_message_with_name():
    print("\n2. Testing Send Message with Name (/api/messages)...")
    payload = {
        'sender': '919999999999',
        'sender_name': 'Test User Agent',
        'receiver': '918888888888',
        'text': 'Hello from verification script!',
        'receivers': ['918888888888']
    }
    
    data = json.dumps(payload).encode('utf-8')
    req = urllib.request.Request(
        f'{BASE_URL}/api/messages',
        data=data,
        headers={'Content-Type': 'application/json'}
    )
    
    try:
        with urllib.request.urlopen(req) as response:
            status = response.status
            body = response.read().decode('utf-8')
            print(f"   Status: {status}")
            print(f"   Response: {body}")
            
            if status == 201 or status == 200:
                print("   [OK] Message Send Request Successful")
                print("   (Verify in WhatsApp Web that 'Test User Agent' sent a message)")
            else:
                print("   [FAIL] Send Message Failed")
            
    except urllib.error.URLError as e:
        print(f"   [FAIL] Request Failed: {e}")
        if hasattr(e, 'read'):
            try:
                print(f"   Error Body: {e.read().decode('utf-8')}")
            except:
                pass

if __name__ == "__main__":
    test_connection()
    test_send_message_with_name()
