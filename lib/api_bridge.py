from flask import Flask, request, jsonify
from flask_cors import CORS

app = Flask(__name__)
# Maintaining your full CORS configuration
CORS(app, resources={r"/": {"origins": ""}})

# Central memory storage matching your exact required structure
LATEST_SIGNAL = {
    "asset": "Waiting", 
    "direction": "---", 
    "accuracy": "0%", 
    "expiry": "---", # This will now hold the minute value (e.g., "3 minutes")
    "entry_time": "---",
    "prep_window": "---",
    "strike_command": False,
    "martingale_l1": "---",
    "martingale_l2": "---",
    "martingale_l3": "---"
}

@app.after_request
def add_cors_headers(response):
    response.headers.add('Access-Control-Allow-Origin', '*')
    response.headers.add('Access-Control-Allow-Headers', 'Content-Type,Authorization')
    response.headers.add('Access-Control-Allow-Methods', 'GET,PUT,POST,DELETE,OPTIONS')
    return response

@app.route('/api/update_signal', methods=['POST', 'OPTIONS'])
def update_signal():
    global LATEST_SIGNAL
    if request.method == 'OPTIONS':
        return jsonify({"status": "ok"}), 200
        
    data = request.get_json()
    if not data:
        return jsonify({"status": "error", "message": "No data received"}), 400
        
    # Full update of the dictionary
    LATEST_SIGNAL.update(data)
    print(f"[Bridge Sync]: Signal updated -> Asset: {data.get('asset')} | Expiry: {data.get('expiry')}")
    return jsonify({"status": "success"}), 200

@app.route('/api/get_signal', methods=['GET', 'OPTIONS'])
def get_signal():
    if request.method == 'OPTIONS':
        return jsonify({"status": "ok"}), 200
    return jsonify(LATEST_SIGNAL), 200

if __name__ == '__main__':
    print("\n🦅 SERVER ONLINE - PORT 62739 READY FOR TRADING MATRIX...")
    app.run(host='127.0.0.1', port=62739, debug=False)