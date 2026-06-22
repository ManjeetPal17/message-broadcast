import requests
import json
import time

BASE_URL = "http://localhost:5000"

def test_instagram_flow():
    print("Testing Instagram Web Backend Endpoints...")

    # 1. Health Check
    try:
        resp = requests.get(f"{BASE_URL}/api/health")
        if resp.status_code == 200:
            print("OK: /api/health is UP")
        else:
            print(f"FAIL: /api/health failed: {resp.status_code}")
            return
    except Exception as e:
        print(f"FAIL: Cannot connect to backend: {e}")
        print("Please ensure the backend server is running (python app.py)!")
        return

    # 2. Setup Dummy Data (Send a message)
    sender = "1000000000"
    receiver = "2000000000"
    message_text = f"Test message {time.time()}"
    
    payload = {
        "sender": sender,
        "receiver": receiver,
        "text": message_text,
        "sender_name": "Test User 1"
    }

    print(f"Sending message from {sender} to {receiver}...")
    resp = requests.post(f"{BASE_URL}/api/messages", json=payload)
    if resp.status_code in [200, 201]:
        print("OK: Message sent successfully")
    else:
        print(f"FAIL: Failed to send message: {resp.text}")

    # 3. Test /api/conversations
    print(f"Fetching conversations for {sender}...")
    resp = requests.get(f"{BASE_URL}/api/conversations?phone={sender}")
    if resp.status_code == 200:
        data = resp.json()
        if data.get('success'):
            convs = data.get('conversations', [])
            print(f"OK: /api/conversations returned {len(convs)} conversations")
            # Verify the conversation with receiver exists
            found = False
            for c in convs:
                if c.get('contact_phone') == receiver:
                    found = True
                    print(f"   Found conversation with {receiver}: {c.get('last_message')}")
                    break
            if found:
                print("OK: Conversation data validated")
            else:
                print("FAIL: Expected conversation not found in list")
        else:
            print(f"FAIL: API returned success=False: {data}")
    else:
        print(f"FAIL: /api/conversations failed: {resp.status_code} {resp.text}")

    # 4. Test Serving Static Files
    print("Fetching /instagram-web/ index...")
    resp = requests.get(f"{BASE_URL}/instagram-web/")
    if resp.status_code == 200 and "<html" in resp.text.lower():
        print("OK: /instagram-web/ served HTML successfully")
    else:
        print(f"FAIL: /instagram-web/ failed: {resp.status_code}")

if __name__ == "__main__":
    test_instagram_flow()
