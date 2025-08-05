import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Circle Wallet Demo',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        useMaterial3: true,
      ),
      home: WelcomeScreen(),
    );
  }
}

class WelcomeScreen extends StatefulWidget {
  @override
  _WelcomeScreenState createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  static const MethodChannel _channel = MethodChannel('circle_wallet_sdk');
  final FlutterSecureStorage _secureStorage = FlutterSecureStorage();
  
  bool _isInitialized = false;
  bool _isLoading = false;
  String _status = 'Welcome to Circle Wallet';
  
  // Configuration
  final String _endpoint = 'https://api.circle.com/v1/w3s/';
  final String _appId = '5ea808ba-0708-567a-a8bf-eed6caff518c';
  final String _apiBaseUrl = 'http://192.168.20.222:8000';

  @override
  void initState() {
    super.initState();
    _initializeSDK();
  }

  Future<void> _initializeSDK() async {
    setState(() {
      _isLoading = true;
      _status = 'Initializing Circle SDK...';
    });

    try {
      final result = await _channel.invokeMethod('initSdk', {
        'endpoint': _endpoint,
        'appId': _appId,
      });

      if (result == true) {
        setState(() {
          _isInitialized = true;
          _status = 'Circle SDK initialized successfully';
        });
      }
    } catch (e) {
      setState(() {
        _status = 'SDK initialization failed: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _navigateToRegistration() {
    if (!_isInitialized) {
      _showDialog('Error', 'Please wait for SDK initialization to complete');
      return;
    }
    
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => RegistrationScreen(apiBaseUrl: _apiBaseUrl)),
    );
  }

  void _navigateToLogin() {
    if (!_isInitialized) {
      _showDialog('Error', 'Please wait for SDK initialization to complete');
      return;
    }
    
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => LoginScreen(apiBaseUrl: _apiBaseUrl)),
    );
  }

  void _showDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Circle Wallet Demo'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Logo/Icon
            Icon(
              Icons.account_balance_wallet,
              size: 80,
              color: Colors.blue,
            ),
            SizedBox(height: 32),
            
            // Title
            Text(
              'Welcome to Circle Wallet',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 16),
            
            // Subtitle
            Text(
              'Create or access your secure digital wallet',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
            SizedBox(height: 32),
            
            // Status
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _isInitialized ? Colors.green[50] : Colors.orange[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _isInitialized ? Colors.green : Colors.orange,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _isInitialized ? Icons.check_circle : Icons.hourglass_empty,
                    color: _isInitialized ? Colors.green : Colors.orange,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _status,
                      style: TextStyle(
                        color: _isInitialized ? Colors.green[700] : Colors.orange[700],
                      ),
                    ),
                  ),
                  if (_isLoading) CircularProgressIndicator(strokeWidth: 2),
                ],
              ),
            ),
            SizedBox(height: 48),
            
            // Register Button
            ElevatedButton.icon(
              onPressed: _isInitialized ? _navigateToRegistration : null,
              icon: Icon(Icons.person_add),
              label: Text('Create New Account'),
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
            ),
            SizedBox(height: 16),
            
            // Login Button
            OutlinedButton.icon(
              onPressed: _isInitialized ? _navigateToLogin : null,
              icon: Icon(Icons.login),
              label: Text('Login with Phone Number'),
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RegistrationScreen extends StatefulWidget {
  final String apiBaseUrl;
  
  RegistrationScreen({required this.apiBaseUrl});

  @override
  _RegistrationScreenState createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _isLoading = false;
  String _status = 'Fill in your details to create an account';

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _status = 'Creating your account...';
    });

    try {
      print('Making API call to: ${widget.apiBaseUrl}/users/create');
      final response = await http.post(
        Uri.parse('${widget.apiBaseUrl}/users/create'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'name': _nameController.text.trim(),
          'phoneNumber': _phoneController.text.trim(),
        }),
      );
      print('API response status: ${response.statusCode}');
      print('API response body: ${response.body}');

      final data = json.decode(response.body);

      if (response.statusCode == 201 && data['success']) {
        setState(() {
          _status = 'Account created successfully!';
        });
        
        // Navigate to login
        await Future.delayed(Duration(seconds: 1));
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => LoginScreen(
              apiBaseUrl: widget.apiBaseUrl,
              phoneNumber: _phoneController.text.trim(),
            ),
          ),
        );
      } else {
        throw Exception(data['message'] ?? 'Registration failed');
      }
    } catch (e) {
      setState(() {
        _status = 'Registration failed: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Create Account'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Text(
                'Step 1: Create Account',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Enter your details to get started',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                ),
              ),
              SizedBox(height: 32),
              
              // Name Field
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Full Name',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter your name';
                  }
                  return null;
                },
              ),
              SizedBox(height: 16),
              
              // Phone Field
              TextFormField(
                controller: _phoneController,
                decoration: InputDecoration(
                  labelText: 'Phone Number',
                  prefixIcon: Icon(Icons.phone),
                  border: OutlineInputBorder(),
                  hintText: '+1234567890',
                ),
                keyboardType: TextInputType.phone,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter your phone number';
                  }
                  if (!value.startsWith('+')) {
                    return 'Phone number must include country code (+)';
                  }
                  return null;
                },
              ),
              SizedBox(height: 24),
              
              // Status
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue),
                    SizedBox(width: 8),
                    Expanded(child: Text(_status)),
                    if (_isLoading) CircularProgressIndicator(strokeWidth: 2),
                  ],
                ),
              ),
              SizedBox(height: 24),
              
              // Register Button
              ElevatedButton(
                onPressed: _isLoading ? null : _register,
                child: Text('Create Account'),
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }
}

class LoginScreen extends StatefulWidget {
  final String apiBaseUrl;
  final String? phoneNumber;
  
  LoginScreen({required this.apiBaseUrl, this.phoneNumber});

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const MethodChannel _channel = MethodChannel('circle_wallet_sdk');
  final FlutterSecureStorage _secureStorage = FlutterSecureStorage();
  
  final _phoneController = TextEditingController();
  bool _isLoading = false;
  String _status = 'Enter your phone number to login';
  
  Map<String, dynamic>? _userLogin;
  String? _deviceId;

  @override
  void initState() {
    super.initState();
    if (widget.phoneNumber != null) {
      _phoneController.text = widget.phoneNumber!;
      _status = 'Account created! Now login to continue';
    }
    _getDeviceId();
  }

  Future<void> _getDeviceId() async {
    try {
      final deviceId = await _channel.invokeMethod('getDeviceId');
      setState(() {
        _deviceId = deviceId;
      });
    } catch (e) {
      print('Error getting device ID: $e');
    }
  }

  Future<void> _login() async {
    if (_phoneController.text.trim().isEmpty) {
      _showDialog('Error', 'Please enter your phone number');
      return;
    }

    setState(() {
      _isLoading = true;
      _status = 'Logging in...';
    });

    try {
      final response = await http.post(
        Uri.parse('${widget.apiBaseUrl}/users/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'phoneNumber': _phoneController.text.trim(),
        }),
      );

      final data = json.decode(response.body);

      if (response.statusCode == 200 && data['success']) {
        setState(() {
          _userLogin = data['data'];
          if (_userLogin!['isWalletInitialized'] == true) {
            _status = 'Login successful! Wallet already initialized';
          } else {
            _status = 'Login successful! Ready for wallet initialization';
          }
        });
        
        // Store user data
        await _secureStorage.write(key: 'user_id', value: _userLogin!['userId']);
        await _secureStorage.write(key: 'circle_user_id', value: _userLogin!['circleUserId']);
        await _secureStorage.write(key: 'user_token', value: _userLogin!['userToken']);
        await _secureStorage.write(key: 'encryption_key', value: _userLogin!['encryptionKey']);
        
        // Check if wallet is already initialized
        if (_userLogin!['isWalletInitialized'] == true) {
          // Navigate to success screen for existing wallet
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => WalletSuccessScreen(
                userLogin: _userLogin!,
                walletAddress: _userLogin!['walletAddress'],
              ),
            ),
          );
        } else {
          // Navigate to wallet initialization for new wallet
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => WalletInitScreen(
                apiBaseUrl: widget.apiBaseUrl,
                userLogin: _userLogin!,
                userToken: _userLogin!['userToken'],
                encryptionKey: _userLogin!['encryptionKey'],
              ),
            ),
          );
        }
      } else {
        throw Exception(data['message'] ?? 'Login failed');
      }
    } catch (e) {
      setState(() {
        _status = 'Login failed: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Login'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: EdgeInsets.all(24.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Text(
                'Step 2: Login',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            SizedBox(height: 8),
            Text(
              'Enter your phone number to access your account and initialize your wallet',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
            SizedBox(height: 32),
            
            // Phone Field
            TextFormField(
              controller: _phoneController,
              decoration: InputDecoration(
                labelText: 'Phone Number',
                prefixIcon: Icon(Icons.phone),
                border: OutlineInputBorder(),
                hintText: '+1234567890',
              ),
              keyboardType: TextInputType.phone,
            ),
            SizedBox(height: 24),
            
            // Status
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blue),
                  SizedBox(width: 8),
                  Expanded(child: Text(_status)),
                  if (_isLoading) CircularProgressIndicator(strokeWidth: 2),
                ],
              ),
            ),
            SizedBox(height: 24),
            
            // Login Button
            ElevatedButton(
              onPressed: _isLoading ? null : _login,
              child: Text('Login'),
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
            ),
          ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }
}


class WalletInitScreen extends StatefulWidget {
  final String apiBaseUrl;
  final Map<String, dynamic> userLogin;
  final String userToken;
  final String encryptionKey;
  
  WalletInitScreen({
    required this.apiBaseUrl,
    required this.userLogin,
    required this.userToken,
    required this.encryptionKey,
  });

  @override
  _WalletInitScreenState createState() => _WalletInitScreenState();
}

class _WalletInitScreenState extends State<WalletInitScreen> {
  static const MethodChannel _channel = MethodChannel('circle_wallet_sdk');
  
  bool _isLoading = false;
  String _status = 'Ready to initialize your wallet';
  String? _challengeId;
  Timer? _pollTimer;
  bool _isExecuting = false;

  @override
  void initState() {
    super.initState();
    // Set up method channel listener for events from native side
    _channel.setMethodCallHandler(_handleMethodCall);
  }

  Future<void> _handleMethodCall(MethodCall call) async {
    switch (call.method) {
      case 'onEvent':
        final event = call.arguments['event'] as String?;
        if (event == 'executeComplete') {
          setState(() {
            _status = 'PIN setup completed! Checking wallet status...';
            _isExecuting = false;
          });
        } else if (event == 'executeError') {
          final error = call.arguments['error'] as String?;
          setState(() {
            _status = 'PIN setup failed: $error';
            _isLoading = false;
            _isExecuting = false;
          });
        }
        break;
    }
  }

  Future<void> _initializeWallet() async {
    setState(() {
      _isLoading = true;
      _status = 'Initializing wallet...';
    });

    try {
      // Call backend API to initialize wallet
      final response = await http.post(
        Uri.parse('${widget.apiBaseUrl}/users/wallet/initialize'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'userId': widget.userLogin['userId'],
        }),
      );

      final data = json.decode(response.body);

      if (response.statusCode == 200 && data['success']) {
        setState(() {
          _challengeId = data['data']['challengeId'];
          _status = 'Challenge created. Circle SDK will prompt you to set up your PIN...';
        });

        // Execute the challenge in Circle SDK
        await _executeChallenge(_challengeId!);
        
        // Start polling for challenge status
        _startPolling();
      } else {
        // Handle specific error for already initialized wallet
        if (data['message'] != null && data['message'].toString().contains('already initialized')) {
          setState(() {
            _status = 'Wallet is already initialized! Redirecting...';
            _isLoading = false;
          });
          
          // Navigate to success screen
          await Future.delayed(const Duration(seconds: 1));
          if (mounted) {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                builder: (context) => WalletSuccessScreen(
                  userLogin: widget.userLogin,
                  walletAddress: widget.userLogin['walletAddress'],
                ),
              ),
              (route) => false,
            );
          }
          return;
        }
        
        throw Exception(data['message'] ?? 'Wallet initialization failed');
      }
    } catch (e) {
      setState(() {
        _status = 'Wallet initialization failed: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _executeChallenge(String challengeId) async {
    try {
      setState(() {
        _isExecuting = true;
        _status = 'Launching Circle SDK for PIN setup...';
      });

      final result = await _channel.invokeMethod('execute', {
        'userToken': widget.userToken,
        'encryptionKey': widget.encryptionKey,
        'challengeIds': [challengeId],
      });

      // The result will be handled by the event listener
      print('Execute result: $result');
      
      setState(() {
        _status = 'Please complete PIN setup in Circle SDK popup. Waiting for completion...';
      });
    } catch (e) {
      setState(() {
        _status = 'Challenge execution failed: $e';
        _isLoading = false;
        _isExecuting = false;
      });
    }
  }

  void _startPolling() {
    _pollTimer = Timer.periodic(Duration(seconds: 3), (timer) async {
      await _checkChallengeStatus();
    });
  }

  Future<void> _checkChallengeStatus() async {
    if (_challengeId == null) return;

    try {
      final response = await http.get(
        Uri.parse('${widget.apiBaseUrl}/users/challenges/$_challengeId'),
        headers: {'Content-Type': 'application/json'},
      );

      final data = json.decode(response.body);

      if (response.statusCode == 200 && data['success']) {
        final challenge = data['data'];
        final status = challenge['status'];

        setState(() {
          _status = 'Challenge status: $status';
        });

        if (status == 'COMPLETE') {
          _pollTimer?.cancel();
          setState(() {
            _isLoading = false;
            _status = 'Wallet initialized successfully! 🎉';
          });
          
          // Navigate to success screen
          await Future.delayed(const Duration(seconds: 2));
          if (mounted) {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                builder: (context) => WalletSuccessScreen(
                  userLogin: widget.userLogin,
                  walletAddress: widget.userLogin['walletAddress'],
                ),
              ),
              (route) => false,
            );
          }
        } else if (status == 'FAILED' || status == 'EXPIRED') {
          _pollTimer?.cancel();
          setState(() {
            _isLoading = false;
            _status = 'Wallet initialization $status. Please try again.';
          });
        }
      }
    } catch (e) {
      print('Error checking challenge status: $e');
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _channel.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Initialize Wallet'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Text(
              'Step 3: Initialize Wallet',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Set up your PIN and create your secure blockchain wallet',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
            SizedBox(height: 32),
            
            // User Info
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Account Details:', style: TextStyle(fontWeight: FontWeight.bold)),
                  Text('Name: ${widget.userLogin['name']}'),
                  Text('Phone: ${widget.userLogin['phoneNumber']}'),
                  Text('Wallet Status: ${widget.userLogin['isWalletInitialized'] ? 'Initialized' : 'Not Initialized'}'),
                ],
              ),
            ),
            SizedBox(height: 24),
            
            // Challenge Info
            if (_challengeId != null) ...[
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Challenge ID:', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text(_challengeId!.substring(0, 20) + '...'),
                  ],
                ),
              ),
              SizedBox(height: 24),
            ],
            
            // Status
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green),
              ),
              child: Row(
                children: [
                  Icon(
                    _isLoading ? Icons.hourglass_empty : Icons.info_outline,
                    color: Colors.green,
                  ),
                  SizedBox(width: 8),
                  Expanded(child: Text(_status)),
                  if (_isLoading) CircularProgressIndicator(strokeWidth: 2),
                ],
              ),
            ),
            SizedBox(height: 24),
            
            // Initialize Button
            if (_challengeId == null)
              ElevatedButton(
                onPressed: _isLoading ? null : _initializeWallet,
                child: Text('Initialize Wallet'),
                style: ElevatedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class WalletSuccessScreen extends StatelessWidget {
  final Map<String, dynamic> userLogin;
  final String? walletAddress;
  
  WalletSuccessScreen({
    required this.userLogin,
    this.walletAddress,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Wallet Ready'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Success Icon
            Icon(
              Icons.check_circle,
              size: 80,
              color: Colors.green,
            ),
            SizedBox(height: 32),
            
            // Title
            Text(
              'Wallet Created Successfully!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            SizedBox(height: 16),
            
            // Subtitle
            Text(
              'Your secure blockchain wallet is now ready to use',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
            SizedBox(height: 32),
            
            // Wallet Info
            Container(
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Wallet Details:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  SizedBox(height: 12),
                  _buildDetailRow('Owner', userLogin['name']),
                  _buildDetailRow('Phone', userLogin['phoneNumber']),
                  _buildDetailRow('User ID', userLogin['userId'].substring(0, 8) + '...'),
                  if (walletAddress != null && walletAddress!.isNotEmpty)
                    _buildDetailRow('Wallet Address', walletAddress!.substring(0, 10) + '...')
                  else
                    _buildDetailRow('Wallet Address', 'Retrieving...'),
                  _buildDetailRow('Status', 'Active ✅'),
                  _buildDetailRow('Blockchain', 'BASE Sepolia'),
                ],
              ),
            ),
            SizedBox(height: 32),
            
            // Done Button
            ElevatedButton(
              onPressed: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => WelcomeScreen()),
                  (route) => false,
                );
              },
              child: Text('Done'),
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.symmetric(vertical: 16),
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label: ',
            style: TextStyle(fontWeight: FontWeight.w500),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: Colors.grey[700]),
            ),
          ),
        ],
      ),
    );
  }
}