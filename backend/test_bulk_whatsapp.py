import requests
import json

def test_bulk_whatsapp():
    url = "http://localhost:5000/api/whatsapp/send"
    
    payload = {
        "phones": ["918948770723", "911111111112"],
        "message": "Test Bulk Message from Python Script"
    }
    
    headers = {
        "Content-Type": "application/json"
    }
    
    print(f"Sending request to {url}...")
    try:
        response = requests.post(url, data=json.dumps(payload), headers=headers)
        print(f"Status Code: {response.status_code}")
        print(f"Response Body: {json.dumps(response.json(), indent=2)}")
    except Exception as e:
        print(f"Error: {e}")

if __name__ == "__main__":
    test_bulk_whatsapp()
