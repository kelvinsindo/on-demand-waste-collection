// ignore_for_file: unnecessary_const

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'collector_history_screen.dart';

class CollectorProfileScreen extends StatefulWidget {
  const CollectorProfileScreen({super.key});

  @override
  State<CollectorProfileScreen> createState() => _CollectorProfileScreenState();
}

class _CollectorProfileScreenState extends State<CollectorProfileScreen> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  Map<String, dynamic>? _collectorData;
  bool _isLoading = true;
  int _totalPickups = 0;

  @override
  void initState() {
    super.initState();
    _loadCollectorData();
    _loadTotalPickups();
  }

  Future<void> _loadCollectorData() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (doc.exists) {
        setState(() => _collectorData = doc.data());
      }
    } catch (e) {
      // Error handled silently
    }
  }

  Future<void> _loadTotalPickups() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      final snapshot = await _firestore
          .collection('requests')
          .where('collectorId', isEqualTo: user.uid)
          .where('status', isEqualTo: 'completed')
          .get();

      setState(() {
        _totalPickups = snapshot.docs.length;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  void _navigateToHistoryScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CollectorHistoryScreen(),
      ),
    );
  }

  void _navigateToDashboard() {
    Navigator.pushNamedAndRemoveUntil(
      context,
      '/collector_dashboard',
          (route) => false,
    );
  }

  Future<bool?> _showLogoutConfirmationDialog() async {
    return showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Logout'),
          content: const Text('Are you sure you want to logout?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Logout', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _logout() async {
    final shouldLogout = await _showLogoutConfirmationDialog();
    if (shouldLogout != true) return;

    try {
      await _auth.signOut();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.pushNamedAndRemoveUntil(
          context,
          '/',
              (route) => false,
        );
      });
    } catch (e) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Logout failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      });
    }
  }

  Future<void> _deleteAccount() async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Account'),
          content: const Text(
              'Are you sure you want to delete your account? This action cannot be undone. All your data will be permanently lost.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );

    if (shouldDelete == true && mounted) {
      try {
        final user = _auth.currentUser;

        if (user != null) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) => const Center(
              child: CircularProgressIndicator(),
            ),
          );

          // FIRST: Delete the requests (while user document still exists)
          try {
            final requestsSnapshot = await _firestore
                .collection('requests')
                .where('collectorId', isEqualTo: user.uid)
                .get();

            if (requestsSnapshot.docs.isNotEmpty) {
              final batch = _firestore.batch();
              for (final doc in requestsSnapshot.docs) {
                batch.delete(doc.reference);
              }
              await batch.commit();
            }
          } catch (e) {
            // Continue with other deletions even if this fails
          }

          // SECOND: Delete user document from Firestore
          try {
            await _firestore.collection('users').doc(user.uid).delete();
          } catch (e) {
            // Continue with auth deletion even if this fails
          }

          // LAST: Delete the user account from Firebase Auth
          await user.delete();

          if (mounted) Navigator.of(context).pop();

          WidgetsBinding.instance.addPostFrameCallback((_) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Account deleted successfully'),
                backgroundColor: Colors.green,
              ),
            );

            Navigator.pushNamedAndRemoveUntil(
              context,
              '/',
                  (route) => false,
            );
          });
        }
      } catch (e) {
        if (mounted) Navigator.of(context).pop();

        String errorMessage = 'Account deletion failed: $e';

        if (e is FirebaseAuthException) {
          switch (e.code) {
            case 'requires-recent-login':
              errorMessage = 'Please log out and log in again to delete your account.';
              break;
            case 'network-request-failed':
              errorMessage = 'Network error. Please check your internet connection.';
              break;
            case 'permission-denied':
              errorMessage = 'Permission denied. Please check your Firestore security rules.';
              break;
            default:
              errorMessage = 'Account deletion failed: ${e.message}';
          }
        } else if (e is FirebaseException && e.code == 'permission-denied') {
          errorMessage = 'Firestore permission denied. Please check your security rules.';
        }

        WidgetsBinding.instance.addPostFrameCallback((_) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 5),
            ),
          );
        });
      }
    }
  }

  Widget _buildProfileAvatar(String? photoUrl, String displayName) {
    if (photoUrl != null && photoUrl.isNotEmpty) {
      return CircleAvatar(
        radius: 64,
        backgroundImage: NetworkImage(photoUrl),
        onBackgroundImageError: (exception, stackTrace) {
          setState(() {});
        },
      );
    }

    final initials = displayName.isNotEmpty
        ? displayName.split(' ').map((n) => n.isNotEmpty ? n[0] : '').take(2).join()
        : 'U';

    return CircleAvatar(
      radius: 64,
      backgroundColor: const Color(0xFF17CF17),
      child: Text(
        initials,
        style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    final displayName = _collectorData?['name'] ?? 'James Mwangi';

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.grey),
                    onPressed: _navigateToDashboard,
                  ),
                  const Expanded(
                    child: Text(
                      'Profile',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),

            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    Column(
                      children: [
                        Stack(
                          children: [
                            _buildProfileAvatar(_collectorData?['photoUrl'], displayName),
                            Positioned(
                              bottom: 4,
                              right: 4,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: Color(0xFF17CF17),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.verified, color: Colors.white, size: 16),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(displayName,
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black)),
                        Text('Collector ID: ${user?.uid.substring(0, 6)}',
                            style: const TextStyle(color: Colors.grey)),
                        const Text('Joined in 2023', style: TextStyle(color: Colors.grey)),
                      ],
                    ),

                    const SizedBox(height: 24),

                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Text('$_totalPickups',
                              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.black)),
                          const Text('Total Pickups',
                              style: TextStyle(fontSize: 14, color: Colors.grey)),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _navigateToHistoryScreen,
                        icon: const Icon(Icons.history, color: Colors.white),
                        label: const Text('View Pickup History', style: TextStyle(color: Colors.white)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF17CF17),
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),

                    const SizedBox(height: 30),

                    ElevatedButton.icon(
                      onPressed: _logout,
                      icon: const Icon(Icons.logout, color: Colors.grey),
                      label: const Text('Logout', style: TextStyle(color: Colors.grey)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: Colors.grey),
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 30),
                    ElevatedButton.icon(
                      onPressed: _deleteAccount,
                      icon: const Icon(Icons.delete, color: Colors.white),
                      label: const Text('Delete Account'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}