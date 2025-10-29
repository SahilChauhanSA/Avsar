// ✅ Import remains the same
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart'; // ✅ Realtime DB import
import 'package:flutter/foundation.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'home_page.dart';
import 'vendor_dashboard.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

enum VerificationMethod { email, phone }

class _RegisterPageState extends State<RegisterPage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  String _role = 'User';
  VerificationMethod? _verificationMethod;
  bool _isLoading = false;
  String _completePhoneNumber = '';

  Future<void> _register() async {
    if (!_formKey.currentState!.validate() || _verificationMethod == null) {
      _showMessage("Please fill all fields and select a verification method.");
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (_verificationMethod == VerificationMethod.phone) {
        await _verifyPhoneNumber(_completePhoneNumber);
      } else {
        final userCredential = await _auth.createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
        await _saveUserData(userCredential.user!);
        _showMessage("Email account created successfully!");
        _redirectToRolePage();
      }
    } catch (e) {
      print('Register error: $e (${e.runtimeType})');
      _showMessage("Error: ${_extractErrorMessage(e)}");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveUserData(User user) async {
    final userData = {
      'uid': user.uid,
      'name': _nameController.text,
      'email': user.email ?? _emailController.text,
      'phone': user.phoneNumber ?? _completePhoneNumber,
      'role': _role,
      'createdAt': FieldValue.serverTimestamp(),
    };

    // 🔥 Save to Firestore
    await FirebaseFirestore.instance.collection('users').doc(user.uid).set(userData);

    // 💡 Save to Realtime Database
    await FirebaseDatabase.instance.ref("users/${user.uid}").set({
      'uid': user.uid,
      'name': _nameController.text,
      'email': user.email ?? _emailController.text,
      'phone': user.phoneNumber ?? _completePhoneNumber,
      'role': _role,
      'createdAt': DateTime.now().toIso8601String(),
    });
  }

  void _redirectToRolePage() {
    if (_role == 'Vendor') {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const VendorDashboard()));
    } else {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomePage()));
    }
  }

  String _extractErrorMessage(Object e) {
    if (e is FirebaseAuthException) return e.message ?? e.code;
    if (e is FirebaseException) return e.message ?? e.code;
    return 'An unexpected error occurred.';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _verifyPhoneNumber(String phone) async {
    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phone,
        verificationCompleted: (PhoneAuthCredential credential) async {
          final userCredential = await _auth.signInWithCredential(credential);
          await _saveUserData(userCredential.user!);
          _showMessage("Phone verified!");
          _redirectToRolePage();
        },
        verificationFailed: (FirebaseAuthException e) {
          _showMessage("Phone verification failed: ${_extractErrorMessage(e)}");
        },
        codeSent: (String verificationId, int? resendToken) async {
          final smsCode = await _promptOTPDialog();
          final credential = PhoneAuthProvider.credential(
            verificationId: verificationId,
            smsCode: smsCode,
          );
          final userCredential = await _auth.signInWithCredential(credential);
          await _saveUserData(userCredential.user!);
          _showMessage("Phone verified and account created!");
          _redirectToRolePage();
        },
        codeAutoRetrievalTimeout: (_) {},
      );
    } catch (e) {
      print('Phone verify error: $e (${e.runtimeType})');
      _showMessage("Verification exception: ${_extractErrorMessage(e)}");
    }
  }

  Future<String> _promptOTPDialog() async {
    String code = '';
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text("Enter OTP"),
        content: TextField(
          keyboardType: TextInputType.number,
          onChanged: (value) => code = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text("Submit"),
          ),
        ],
      ),
    );
    return code;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 50),
                const Text("Hello! Register to get started", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                const SizedBox(height: 20),
                _buildTextField(_nameController, "Name", TextInputType.text),
                _buildTextField(_emailController, "Email", TextInputType.emailAddress),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: IntlPhoneField(
                    decoration: InputDecoration(
                      labelText: 'Mobile Number',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    initialCountryCode: 'IN',
                    onChanged: (phone) {
                      _completePhoneNumber = phone.completeNumber;
                      _phoneController.text = phone.number;
                    },
                  ),
                ),
                _buildTextField(_passwordController, "Password", TextInputType.visiblePassword, obscure: true),
                _buildTextField(_confirmPasswordController, "Confirm your password", TextInputType.visiblePassword, obscure: true),
                const SizedBox(height: 10),
                const Text("Register As:"),
                Row(
                  children: [
                    Expanded(
                      child: RadioListTile(
                        title: const Text("User"),
                        value: 'User',
                        groupValue: _role,
                        onChanged: (value) => setState(() => _role = value!),
                      ),
                    ),
                    Expanded(
                      child: RadioListTile(
                        title: const Text("Vendor"),
                        value: 'Vendor',
                        groupValue: _role,
                        onChanged: (value) => setState(() => _role = value!),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text("Select Verification Method:"),
                RadioListTile<VerificationMethod>(
                  title: const Text('Email Verification'),
                  value: VerificationMethod.email,
                  groupValue: _verificationMethod,
                  onChanged: (value) => setState(() => _verificationMethod = value),
                ),
                RadioListTile<VerificationMethod>(
                  title: const Text('Phone Verification'),
                  value: VerificationMethod.phone,
                  groupValue: _verificationMethod,
                  onChanged: (value) => setState(() => _verificationMethod = value),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _isLoading ? null : _register,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple[800],
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("Sign Up", style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, TextInputType type, {bool obscure = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        controller: controller,
        keyboardType: type,
        obscureText: obscure,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
        validator: (value) {
          if (value == null || value.isEmpty) return '$label is required';
          if (label == "Confirm your password" && value != _passwordController.text) {
            return "Passwords do not match";
          }
          return null;
        },
      ),
    );
  }
}
