"""
Quick test script to verify OTP generation and MongoDB connection
"""
import requests
import json

BASE_URL = "http://localhost:5000/api"

def test_health():
    """Test if backend is running"""
    try:
        response = requests.get(f"{BASE_URL}/health")
        print(f"Health Check: {response.status_code}")
        print(f"Response: {json.dumps(response.json(), indent=2)}")
        return response.status_code == 200
    except Exception as e:
        print(f"Health check failed: {e}")
        return False

def test_send_otp(phone_number):
    """Test sending OTP"""
    try:
        response = requests.post(
            f"{BASE_URL}/send-otp",
            json={"phone_number": phone_number},
            headers={"Content-Type": "application/json"}
        )
        print(f"\nSend OTP Status: {response.status_code}")
        data = response.json()
        print(f"Response: {json.dumps(data, indent=2)}")
        
        if data.get('success') and data.get('otp'):
            print(f"\n✅ OTP Generated: {data['otp']}")
            return data['otp']
        else:
            print(f"\n❌ Failed: {data.get('message', 'Unknown error')}")
            return None
    except Exception as e:
        print(f"Send OTP failed: {e}")
        return None

if __name__ == "__main__":
    print("=" * 50)
    print("OTP Backend Test Script")
    print("=" * 50)
    
    # Test health
    if not test_health():
        print("\n❌ Backend is not running or MongoDB is not connected!")
        print("Please start the backend server first.")
        exit(1)
    
    # Test send OTP
    phone = input("\nEnter phone number to test (e.g., +919876543210): ").strip()
    if phone:
        otp = test_send_otp(phone)
        if otp:
            print(f"\n✅ Test successful! OTP: {otp}")
        else:
            print("\n❌ Test failed!")
    else:
        print("No phone number provided.")
