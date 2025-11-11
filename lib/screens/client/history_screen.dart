import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  List<Map<String, dynamic>> _completedRequests = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCompletedRequests();
  }

  Future<void> _loadCompletedRequests() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final snapshot = await _firestore
        .collection('requests')
        .where('userId', isEqualTo: user.uid)
        .where('status', isEqualTo: 'completed')
        .orderBy('timestamp', descending: true)
        .get();

    setState(() {
      _completedRequests = snapshot.docs.map((doc) => doc.data()).toList();
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    const textPrimary = Color(0xFF1C1917);
    const textSecondary = Color(0xFF78716C);
    const badgeColor = Color(0xFFDCFCE7);
    const badgeText = Color(0xFF15803D);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('History'),
        backgroundColor: Colors.white,
        foregroundColor: textPrimary,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _completedRequests.isEmpty
          ? const Center(
        child: Text(
          'No completed requests yet.',
          style: TextStyle(color: textSecondary),
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _completedRequests.length,
        itemBuilder: (context, index) {
          final req = _completedRequests[index];
          final locationName = req['locationName'] ?? 'Unknown location';
          final wasteType = req['wasteType'] ?? 'Unknown type';
          final collectorName = req['collectorName'] ?? 'Not assigned';
          final collectorPhone = req['collectorPhone'] ?? '';
          final date = (req['timestamp'] as Timestamp?)?.toDate();
          final formattedDate = date != null
              ? '${date.day}/${date.month}/${date.year}'
              : 'Unknown date';

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFAFAF9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(locationName,
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: textPrimary)),
                const SizedBox(height: 4),
                Text('Waste Type: $wasteType',
                    style: const TextStyle(color: textSecondary)),
                Text('Date: $formattedDate',
                    style: const TextStyle(color: textSecondary)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text('Collected',
                      style: TextStyle(
                          color: badgeText,
                          fontWeight: FontWeight.w500)),
                ),
                if (collectorName != 'Not assigned') ...[
                  const SizedBox(height: 8),
                  Text('Collector: $collectorName',
                      style: const TextStyle(color: textSecondary)),
                  if (collectorPhone.isNotEmpty)
                    Text('Phone: $collectorPhone',
                        style: const TextStyle(color: textSecondary)),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
