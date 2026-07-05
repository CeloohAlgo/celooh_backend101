import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';

void main() {
  runApp(const CeloohAlgoInsightsApp());
}

class CeloohAlgoInsightsApp extends StatelessWidget {
  const CeloohAlgoInsightsApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Celooh Algo Insights',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0B0C10),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFFFD700), // Gold Accent
          secondary: Color(0xFF66FCF1), // Teal/Cyan Accent
          surface: Color(0xFF1F2833), // Component Card Backgrounds
        ),
      ),
      home: const MainAppNavigationEngine(),
    );
  }
}

class MainAppNavigationEngine extends StatefulWidget {
  const MainAppNavigationEngine({Key? key}) : super(key: key);

  @override
  State<MainAppNavigationEngine> createState() => _MainAppNavigationEngineState();
}

class _MainAppNavigationEngineState extends State<MainAppNavigationEngine> {
  // Navigation & Authentication States
  bool isUserLoggedIn = false;
  bool isPremiumUnlocked = false;
  bool showingRegistrationForm = false;
  String currentUsername = "";
  String currentExpiryDate = "No Active Subscription";

  // Text Form Controllers
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _promoCodeController = TextEditingController();

  // Real-Time Signal Core Data States
  String asset = "Waiting";
  String direction = "---";
  String accuracy = "0%";
  String entryTime = "---";
  bool strikeCommand = false;
  String m1 = "---";
  String m2 = "---";
  String m3 = "---";

  Timer? _networkSyncTimer;
  String connectionLog = "Synchronizing data matrices...";
  String authErrorMessage = "";

  @override
  void initState() {
    super.initState();
    _networkSyncTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (isUserLoggedIn && isPremiumUnlocked) {
        fetchIncomingSignalState();
      }
    });
  }

  @override
  void dispose() {
    _networkSyncTimer?.cancel();
    _usernameController.dispose();
    _passwordController.dispose();
    _promoCodeController.dispose();
    super.dispose();
  }

  // --- API BACKEND CORE CLIENT ACTIONS ---

  Future<void> handleUserRegistration() async {
    if (_usernameController.text.trim().isEmpty || _passwordController.text.trim().isEmpty) {
      setState(() => authErrorMessage = "Fields cannot be empty.");
      return;
    }
    try {
      final response = await http.post(
        Uri.parse('http://127.0.0.1:5000/api/register'),
        headers: {"Content-Type": "application/json"},
        body: json.encode({
          "username": _usernameController.text.trim(),
          "password": _passwordController.text.trim(),
        }),
      );
      final data = json.decode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        setState(() {
          showingRegistrationForm = false;
          authErrorMessage = "Registration success! Please login.";
          _passwordController.clear();
        });
      } else {
        setState(() => authErrorMessage = data['message'] ?? "Registration failed.");
      }
    } catch (e) {
      setState(() => authErrorMessage = "Cannot connect to auth server.");
    }
  }

  Future<void> handleUserLogin() async {
    if (_usernameController.text.trim().isEmpty || _passwordController.text.trim().isEmpty) {
      setState(() => authErrorMessage = "Fields cannot be empty.");
      return;
    }
    try {
      final response = await http.post(
        Uri.parse('http://127.0.0.1:5000/api/login'),
        headers: {"Content-Type": "application/json"},
        body: json.encode({
          "username": _usernameController.text.trim(),
          "password": _passwordController.text.trim(),
        }),
      );
      final data = json.decode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        setState(() {
          isUserLoggedIn = true;
          currentUsername = data['username'];
          isPremiumUnlocked = data['is_premium'];
          currentExpiryDate = data['expiry'];
          authErrorMessage = "";
          _passwordController.clear();
        });
      } else {
        setState(() => authErrorMessage = data['message'] ?? "Invalid login.");
      }
    } catch (e) {
      setState(() => authErrorMessage = "Cannot connect to auth server.");
    }
  }

  Future<void> handleCodeRedemption() async {
    if (_promoCodeController.text.trim().isEmpty) return;
    try {
      final response = await http.post(
        Uri.parse('http://127.0.0.1:5000/api/redeem'),
        headers: {"Content-Type": "application/json"},
        body: json.encode({
          "username": currentUsername,
          "code": _promoCodeController.text.trim(),
        }),
      );
      final data = json.decode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        setState(() {
          isPremiumUnlocked = true;
          currentExpiryDate = data['expiry'];
          _promoCodeController.clear();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Premium Activated Successfully for 30 Days!")),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? "Invalid Code")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Error contacting validation server.")),
      );
    }
  }

  Future<void> fetchIncomingSignalState() async {
    try {
      final response = await http.get(Uri.parse('http://127.0.0.1:62739/api/get_signal'));
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        setState(() {
          asset = data['asset'] ?? "Waiting";
          direction = data['direction'] ?? "---";
          accuracy = data['accuracy'] ?? "0%";
          entryTime = data['entry_time'] ?? "---";
          strikeCommand = data['strike_command'] ?? false;
          m1 = data['martingale_l1'] ?? "---";
          m2 = data['martingale_l2'] ?? "---";
          m3 = data['martingale_l3'] ?? "---";
          connectionLog = "CORE: SYNCED";
        });
      }
    } catch (error) {
      setState(() {
        connectionLog = "OFFLINE (Verify api_bridge.py execution)";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: !isUserLoggedIn
            ? _buildAuthenticationGateway()
            : (!isPremiumUnlocked ? _buildPremiumPaywallGateway() : _buildLiveSignalsDashboard()),
      ),
    );
  }

  /// FRAME 1: Login & Registration Gate
  Widget _buildAuthenticationGateway() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28.0),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 380),
          padding: const EdgeInsets.all(24.0),
          decoration: BoxDecoration(
            color: const Color(0xFF1F2833),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFFFD700), width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                "🦅 CELOOH ALGO INSIGHTS",
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFFFD700), fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1),
              ),
              const SizedBox(height: 6),
              Text(
                showingRegistrationForm ? "Create Secure Account" : "Access Quant Dashboard",
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFA0A0A0), fontSize: 12),
              ),
              const SizedBox(height: 20),
              if (authErrorMessage.isNotEmpty) ...[
                Text(
                  authErrorMessage,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFFF4A4A), fontSize: 12, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _usernameController,
                decoration: const InputDecoration(
                  labelText: 'Username ID',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person, color: Color(0xFF66FCF1)),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Security Password',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock, color: Color(0xFF66FCF1)),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFD700),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: showingRegistrationForm ? handleUserRegistration : handleUserLogin,
                child: Text(
                  showingRegistrationForm ? "REGISTER PROFILE" : "SIGN IN NOW",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  setState(() {
                    showingRegistrationForm = !showingRegistrationForm;
                    authErrorMessage = "";
                  });
                },
                child: Text(
                  showingRegistrationForm ? "Already have an account? Sign In" : "New platform client? Register here",
                  style: const TextStyle(color: Color(0xFF66FCF1), fontSize: 12),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  /// FRAME 2: Subscription Paywall Gateway View
  Widget _buildPremiumPaywallGateway() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 20.0),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 380),
          padding: const EdgeInsets.all(24.0),
          decoration: BoxDecoration(
            color: const Color(0xFF0B0C10),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFF45A29E), width: 3),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                "CLIENT: $currentUsername",
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFFFD700), fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF1F2833),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFFD700), width: 1),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "QUANT REAL-TIME PROFILE",
                      style: TextStyle(color: Color(0xFFFFD700), fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Daily Accuracy:", style: TextStyle(fontSize: 13, color: Colors.white)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: const Color(0xFF00FF66), borderRadius: BorderRadius.circular(4)),
                          child: const Text("91.3% ACCURATE", style: TextStyle(color: Colors.black, fontSize: 11, fontWeight: FontWeight.bold)),
                        )
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text("• 20 Active Market Feeds Online", style: TextStyle(color: Color(0xFFA0A0A0), fontSize: 12)),
                    const SizedBox(height: 4),
                    const Text("• 130+ Daily Scalper Signals Issued", style: TextStyle(color: Color(0xFFA0A0A0), fontSize: 12)),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              
              // Key Activation Sub-Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF1F2833),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      "🔑 Redeem 1-Month Premium Token",
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF66FCF1)),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _promoCodeController,
                      style: const TextStyle(fontSize: 13),
                      decoration: const InputDecoration(
                        hintText: 'Paste CELOOH-XXXX Key',
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF45A29E)),
                      onPressed: handleCodeRedemption,
                      child: const Text("ACTIVATE ACCOUNT", style: TextStyle(fontSize: 12, color: Colors.white)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              
              const Text(
                "Contact Admin to pay \$10 monthly via Crypto and receive your activation key instantly.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFA0A0A0), fontSize: 11),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, side: const BorderSide(color: Colors.white)),
                onPressed: () {
                  setState(() => isUserLoggedIn = false);
                },
                child: const Text("Log Out Account"),
              )
            ],
          ),
        ),
      ),
    );
  }

  /// FRAME 3: Core Live Signals Dashboard View
  Widget _buildLiveSignalsDashboard() {
    bool signalIsLive = asset != "Waiting" && asset != "---";

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(color: Color(0xFF00FF66), shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    connectionLog.contains("SYNCED") ? "🟢 CORE: SCANNING" : "🔴 $connectionLog",
                    style: const TextStyle(color: Color(0xFF00FF66), fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              TextButton.icon(
                icon: const Icon(Icons.logout, size: 14, color: Colors.grey),
                label: Text(currentUsername, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                onPressed: () {
                  setState(() {
                    isUserLoggedIn = false;
                  });
                },
              )
            ],
          ),
          const SizedBox(height: 20),
          _buildScanningAssetCard("🇪🇺🇺🇸 EUR/USD", "RSI: 54"),
          const SizedBox(height: 12),
          if (!signalIsLive) ...[
            _buildScanningAssetCard("⚡🔮 GLOBAL ALGO ENGINE", "RSI: SCANNING ALL DATA"),
          ] else ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1F2833),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFF4A4A), width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(asset, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: const Color(0xFFFF4A4A), borderRadius: BorderRadius.circular(3)),
                        child: const Text("SIGNAL ACTIVE", style: TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.bold)),
                      )
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "🟥 DIRECTION: $direction",
                        style: const TextStyle(color: Color(0xFFFF4A4A), fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      Text(entryTime, style: const TextStyle(fontSize: 11, color: Colors.white)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.only(top: 6),
                    decoration: const BoxDecoration(border: Border(top: BorderSide(color: Colors.white10))),
                    child: Row(
                      children: [
                        Text(
                          "🎯 Accuracy: $accuracy | Expiry: 1 Min | Valid Until: $currentExpiryDate",
                          style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.9)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.only(left: 8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("• L1 Martingale → $m1", style: const TextStyle(fontSize: 12, color: Color(0xFF66FCF1))),
                        const SizedBox(height: 2),
                        Text("• L2 Martingale → $m2", style: const TextStyle(fontSize: 12, color: Color(0xFF66FCF1))),
                        const SizedBox(height: 2),
                        Text("• L3 Martingale → $m3", style: const TextStyle(fontSize: 12, color: Color(0xFF66FCF1))),
                      ],
                    ),
                  )
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          _buildScanningAssetCard("🇬🇧🇺🇸 GBP/USD", "RSI: 41"),
        ],
      ),
    );
  }

  Widget _buildScanningAssetCard(String assetName, String rsiValue) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: const BoxDecoration(
        color: Color(0xFF1F2833),
        borderRadius: BorderRadius.all(Radius.circular(8)),
        border: Border(left: BorderSide(color: Color(0xFF00FF66), width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(assetName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              Text(rsiValue, style: const TextStyle(fontSize: 11, color: Color(0xFFA0A0A0))),
            ],
          ),
          const SizedBox(height: 6),
          const Text("📡 Analyzing Market Vectors...", style: TextStyle(fontSize: 11, color: Color(0xFF00FF66))),
        ],
      ),
    );
  }
}