import re
from pymongo import MongoClient

def normalize_phone(phone):
    if not phone:
        return ""
    cleaned = re.sub(r'[^\d]', '', str(phone))
    if len(cleaned) == 10:
        return "91" + cleaned
    return cleaned

def migrate():
    client = MongoClient('mongodb://localhost:27017/')
    db = client['otp_auth_db']
    col = db['messages']
    
    msgs = list(col.find())
    count = 0
    
    for m in msgs:
        s_old = m.get('sender', '')
        r_old = m.get('receiver', '')
        
        s_new = normalize_phone(s_old)
        r_new = normalize_phone(r_old)
        
        if s_new != s_old or r_new != r_old:
            col.update_one(
                {'_id': m['_id']},
                {'$set': {'sender': s_new, 'receiver': r_new}}
            )
            count += 1
            
    print(f"Normalized {count} messages")

if __name__ == "__main__":
    migrate()
