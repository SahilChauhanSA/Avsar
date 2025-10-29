import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class VendorDashboard extends StatefulWidget {
  const VendorDashboard({Key? key}) : super(key: key);

  @override
  State<VendorDashboard> createState() => _VendorDashboardState();
}

class _VendorDashboardState extends State<VendorDashboard> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  User? _user;
  String? name, phone, email, vendorType;
  int approved = 0, pending = 0, rejected = 0;

  final List<String> vendorTypes = [
    'Catering',
    'DJ',
    'Videography',
    'Entertainment',
    'Security',
    'Marketing and Promotion',
    'Clothing/Fashion designer',
    'Makeup Artist',
    'Florist',
    'Photography',
    'Decoration',
    'Music',
    'Lighting',
    'Venue',
    'Other'
  ];

  String? selectedType;
  bool isTypeLocked = false;

  @override
  void initState() {
    super.initState();
    _user = _auth.currentUser;
    _fetchVendorData();
  }

  Future<void> _fetchVendorData() async {
    if (_user != null) {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_user!.uid)
          .get();
      if (doc.exists && doc.data()?['role'] == 'Vendor') {
        final data = doc.data()!;
        setState(() {
          name = data['name'] ?? '';
          phone = data['phone'] ?? '';
          email = data['email'] ?? _user!.email;
          vendorType = data['vendorType'];
          approved = data['approvedUploads'] ?? 0;
          pending = data['pendingUploads'] ?? 0;
          rejected = data['rejectedUploads'] ?? 0;

          if (vendorType != null && vendorType!.isNotEmpty) {
            selectedType = vendorType;
            isTypeLocked = true;
          }
        });
      }
    }
  }

  Future<void> _saveVendorType() async {
    if (selectedType != null && _user != null && !isTypeLocked) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_user!.uid)
          .update({'vendorType': selectedType});

      setState(() {
        isTypeLocked = true;
        vendorType = selectedType;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Vendor type saved successfully!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final int totalUploads = approved + pending + rejected;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Vendor details container
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.black12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Vendor name: ${name ?? ''}"),
                    Text("Mobile no.: ${phone ?? ''}"),
                    Text("Email ID: ${email ?? ''}"),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: selectedType,
                            decoration: InputDecoration(
                              labelText: 'Vendor type',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                            items: vendorTypes
                                .map((type) => DropdownMenuItem<String>(
                              value: type,
                              child: Text(type),
                            ))
                                .toList(),
                            onChanged: isTypeLocked
                                ? null
                                : (value) {
                              setState(() {
                                selectedType = value;
                              });
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: isTypeLocked ? null : _saveVendorType,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                          child: const Text("Save"),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Upload status
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Column(
                    children: [
                      const Text("Uploads", style: TextStyle(fontSize: 18)),
                      Text("$totalUploads",
                          style: const TextStyle(
                              fontSize: 32, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Status",
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      Text("Approved: $approved",
                          style: const TextStyle(color: Colors.green)),
                      Text("Pending: $pending",
                          style: const TextStyle(color: Colors.orange)),
                      Text("Rejected: $rejected",
                          style: const TextStyle(color: Colors.red)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Action buttons
              Wrap(
                spacing: 20,
                runSpacing: 20,
                alignment: WrapAlignment.center,
                children: [
                  _iconButton(Icons.upload, "Upload",
                          () => Navigator.pushNamed(context, '/upload')),
                  _iconButton(Icons.notifications, "Notifications",
                          () => Navigator.pushNamed(context, '/notifications')),
                  _iconButton(Icons.account_balance_wallet, "Wallet",
                          () => Navigator.pushNamed(context, '/wallet')),
                  _iconButton(Icons.person_outline, "Profile",
                          () => Navigator.pushNamed(context, '/profile')),
                ],
              ),

              const Spacer(),

              // Logout button
              ElevatedButton.icon(
                onPressed: () async {
                  await _auth.signOut();
                  Navigator.pushReplacementNamed(context, '/login');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.lightBlue,
                  padding:
                  const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30)),
                ),
                icon: const Icon(Icons.power_settings_new),
                label: const Text("Log out"),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _iconButton(IconData icon, String label, VoidCallback onPressed) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          color: Colors.amber.shade100,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 32),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontSize: 14)),
          ],
        ),
      ),
    );
  }
}
