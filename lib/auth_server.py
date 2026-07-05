import sqlite3
import random
import string
import datetime
from flask import Flask, request, jsonify
from flask_cors import CORS

app = Flask(__name__)
CORS(app)  # Allows your web app to communicate safely across different local ports

DB_FILE = "celooh_users.db"

def init_db():
    conn = sqlite3.connect(DB_FILE)
    cursor = conn.cursor()
    # Create Users table
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            username TEXT UNIQUE NOT NULL,
            password TEXT NOT NULL,
            premium_expiry TEXT
        )
    """)
    # Create Promo Codes table
    cursor.execute("""
        CREATE TABLE IF NOT EXISTS access_codes (
            code TEXT PRIMARY KEY,
            is_used INTEGER DEFAULT 0,
            duration_days INTEGER DEFAULT 30
        )
    """)
    conn.commit()
    conn.close()

# --- ADMIN COMMAND LINE UTILITY ---
def generate_access_code():
    """Run this function or call via an internal route to create manual codes"""
    code = "CELOOH-" + "".join(random.choices(string.ascii_uppercase + string.digits, k=8))
    conn = sqlite3.connect(DB_FILE)
    cursor = conn.cursor()
    cursor.execute("INSERT INTO access_codes (code) VALUES (?)", (code,))
    conn.commit()
    conn.close()
    print(f"\n[ADMIN] Created 1-Month Premium Activation Key: {code}\n")
    return code

# --- API ROUTES FOR THE FLUTTER APP ---

@app.route('/api/register', methods=['POST'])
def register_user():
    data = request.json
    username = data.get('username')
    password = data.get('password') # In production, consider hashing passwords for security
    
    if not username or not password:
        return jsonify({"success": False, "message": "Missing fields"}), 400
        
    try:
        conn = sqlite3.connect(DB_FILE)
        cursor = conn.cursor()
        cursor.execute("INSERT INTO users (username, password, premium_expiry) VALUES (?, ?, ?)", 
                       (username, password, None))
        conn.commit()
        conn.close()
        return jsonify({"success": True, "message": "Registration successful!"})
    except sqlite3.IntegrityError:
        return jsonify({"success": False, "message": "Username already exists"}), 400

@app.route('/api/login', methods=['POST'])
def login_user():
    data = request.json
    username = data.get('username')
    password = data.get('password')
    
    conn = sqlite3.connect(DB_FILE)
    cursor = conn.cursor()
    cursor.execute("SELECT password, premium_expiry FROM users WHERE username = ?", (username,))
    row = cursor.fetchone()
    conn.close()
    
    if row and row[0] == password:
        expiry_str = row[1]
        is_premium = False
        if expiry_str:
            expiry_date = datetime.datetime.strptime(expiry_str, "%Y-%m-%d %H:%M:%S")
            if expiry_date > datetime.datetime.now():
                is_premium = True
                
        return jsonify({
            "success": True, 
            "username": username,
            "is_premium": is_premium, 
            "expiry": expiry_str or "No Active Subscription"
        })
    return jsonify({"success": False, "message": "Invalid username or password"}), 401

@app.route('/api/redeem', methods=['POST'])
def redeem_code():
    data = request.json
    username = data.get('username')
    code = data.get('code')
    
    conn = sqlite3.connect(DB_FILE)
    cursor = conn.cursor()
    
    # Check if code is valid and unused
    cursor.execute("SELECT is_used, duration_days FROM access_codes WHERE code = ?", (code,))
    code_row = cursor.fetchone()
    
    if not code_row:
        conn.close()
        return jsonify({"success": False, "message": "Invalid access token"}), 400
    if code_row[0] == 1:
        conn.close()
        return jsonify({"success": False, "message": "Token already redeemed"}), 400
        
    # Mark code as used
    cursor.execute("UPDATE access_codes SET is_used = 1 WHERE code = ?", (code,))
    
    # Calculate premium expiration date (30 days from now)
    new_expiry = (datetime.datetime.now() + datetime.timedelta(days=30)).strftime("%Y-%m-%d %H:%M:%S")
    cursor.execute("UPDATE users SET premium_expiry = ? WHERE username = ?", (new_expiry, username))
    
    conn.commit()
    conn.close()
    return jsonify({"success": True, "expiry": new_expiry})

if __name__ == '__main__':
    init_db()
    # Generate 3 initial keys right in your terminal console to copy/paste for testing
    print("\n--- GENERATING RUNTIME ACCESS KEYS ---")
    generate_access_code()
    generate_access_code()
    generate_access_code()
    print("---------------------------------------\n")
    app.run(host='0.0.0.0', port=5000)