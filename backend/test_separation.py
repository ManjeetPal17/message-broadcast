import requests
import json
import time

BASE_URL = 'http://localhost:5000/api'
SENDER = '919876543210' # Current User
TEST_RECEIVER = '919876543211' # Simran

def test_separation():
    print("=== Testing Platform Separation ===")
    
    # 1. Send Instagram Message
    print("\n1. Sending Instagram Message...")
    payload_insta = {
        'sender': SENDER,
        'receiver': TEST_RECEIVER,
        'text': 'Insta Test ' + str(time.time()),
        'platform': 'instagram'
    }
    resp = requests.post(f'{BASE_URL}/messages', json=payload_insta)
    print(f"Send Insta Status: {resp.status_code}")
    print(f"Send Insta Response: {resp.json()}")

    # 2. Send WhatsApp Message
    print("\n2. Sending WhatsApp Message...")
    payload_wa = {
        'sender': SENDER,
        'receiver': TEST_RECEIVER,
        'text': 'WhatsApp Test ' + str(time.time()),
        'platform': 'whatsapp'
    }
    resp = requests.post(f'{BASE_URL}/messages', json=payload_wa)
    print(f"Send WA Status: {resp.status_code}")
    print(f"Send WA Response: {resp.json()}")

    # 3. Check WhatsApp Conversations (Default)
    print("\n3. Checking WhatsApp Conversations (platform='whatsapp')...")
    resp = requests.get(f'{BASE_URL}/conversations?phone={SENDER}&platform=whatsapp')
    data = resp.json()
    print(f"WA Conversations: {json.dumps(data, indent=2)}")
    
    # Verify last message for Simran in WA
    convs = data.get('conversations', [])
    simran_wa = next((c for c in convs if c['contact_phone'] == TEST_RECEIVER), None)
    if simran_wa:
        print(f"Simran WA Last Msg: {simran_wa['last_message']}")
        is_wa_correct = 'WhatsApp Test' in simran_wa['last_message']
        print(f"VERDICT WA: {'PASS' if is_wa_correct else 'FAIL'}")
    else:
        print("VERDICT WA: Simran not found in WA list (unexpected if msg sent)")

    # 4. Check Instagram Conversations
    print("\n4. Checking Instagram Conversations (platform='instagram')...")
    resp = requests.get(f'{BASE_URL}/conversations?phone={SENDER}&platform=instagram')
    data = resp.json()
    print(f"Insta Conversations: {json.dumps(data, indent=2)}")

    # Verify last message for Simran in Insta
    convs = data.get('conversations', [])
    simran_insta = next((c for c in convs if c['contact_phone'] == TEST_RECEIVER), None)
    if simran_insta:
        print(f"Simran Insta Last Msg: {simran_insta['last_message']}")
        is_insta_correct = 'Insta Test' in simran_insta['last_message']
        print(f"VERDICT INSTA: {'PASS' if is_insta_correct else 'FAIL'}")
    else:
        print("VERDICT INSTA: Simran not found in Insta list (unexpected if msg sent)")

if __name__ == '__main__':
    try:
        test_separation()
    except Exception as e:
        print(f"Test failed with error: {e}")
