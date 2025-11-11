import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  Map<String, dynamic>? _userData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final doc = await _firestore.collection('users').doc(user.uid).get();
    if (doc.exists) {
      setState(() {
        _userData = doc.data();
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  // Helper method to get valid avatar URL
  String _getAvatarUrl() {
    final photoUrl = _userData?['photoUrl'];

    // Check if photoUrl is valid and not empty
    if (photoUrl != null && photoUrl is String && photoUrl.isNotEmpty) {
      // Validate if it's a proper URL (basic check)
      if (photoUrl.startsWith('http')) {
        return photoUrl;
      }
    }

    // Return empty string to use placeholder
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    final avatarUrl = _getAvatarUrl();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Color(0xFF44403C)),
                    onPressed: () {
                      // Navigate to Dashboard instead of going back
                      Navigator.pushNamedAndRemoveUntil(
                          context,
                          '/client_dashboard',
                              (route) => false
                      );
                    },
                  ),
                  const Text('Profile',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1C1917))),
                  Container(width: 48), // Empty container to maintain spacing
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Profile Info
                    _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : Column(
                      children: [
                        // Avatar with proper fallback
                        Container(
                          width: 128,
                          height: 128,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: avatarUrl.isEmpty ? const Color(0xFFE5E5E5) : null,
                            image: avatarUrl.isNotEmpty
                                ? DecorationImage(
                              image: NetworkImage(avatarUrl),
                              fit: BoxFit.cover,
                            )
                                : null,
                          ),
                          child: avatarUrl.isEmpty
                              ? const Icon(
                            Icons.person,
                            size: 64,
                            color: Color(0xFF78716C),
                          )
                              : null,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _userData?['name'] ?? 'Kiprono Chepkwony',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1C1917),
                          ),
                        ),
                        Text(
                          _userData?['email'] ?? user?.email ?? 'Email',
                          style: const TextStyle(color: Color(0xFF78716C)),
                        ),
                        Text(
                          _userData?['phone'] ?? '+254 712 345 678',
                          style: const TextStyle(color: Color(0xFF78716C)),
                        ),
                      ],
                    ),

                    const SizedBox(height: 100),

                    // Action Buttons
                    Column(
                      children: [
                        ElevatedButton(
                          onPressed: () {
                            _showLogoutConfirmation();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFF5F5F4),
                            foregroundColor: const Color(0xFF44403C),
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Logout'),
                        ),
                        const SizedBox(height: 30),
                        ElevatedButton(
                          onPressed: () {
                            _showDeleteConfirmation();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFFE4E6),
                            foregroundColor: const Color(0xFFDC2626),
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Delete Account'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLogoutConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => _performLogout(context),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Account'),
        content: const Text('This action cannot be undone. Are you sure you want to delete your account?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => _performDeleteAccount(context),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  // Separate methods that don't use context across async gaps
  Future<void> _performLogout(BuildContext dialogContext) async {
    Navigator.pop(dialogContext); // Close the dialog first

    await _auth.signOut();

    // Use a post-frame callback to ensure navigation happens after build
    if (mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
      });
    }
  }

  Future<void> _performDeleteAccount(BuildContext dialogContext) async {
    Navigator.pop(dialogContext); // Close the dialog first

    final user = _auth.currentUser;
    if (user != null) {
      try {
        await user.delete();

        // Use a post-frame callback to ensure navigation happens after build
        if (mounted) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
          });
        }
      } catch (e) {
        // Show error safely
        if (mounted) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error deleting account: $e')),
            );
          });
        }
      }
    }
  }
}