import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';

class CollectorDashboard extends StatefulWidget {
  const CollectorDashboard({super.key});

  @override
  State<CollectorDashboard> createState() => _CollectorDashboardState();
}

class _CollectorDashboardState extends State<CollectorDashboard> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  StreamSubscription<Position>? _positionStream;
  bool isSharingLocation = false;

  @override
  void initState() {
    super.initState();
    _listenForCompletion();
  }

  void _listenForCompletion() {
    final user = _auth.currentUser;
    if (user == null) return;

    _firestore
        .collection('requests')
        .where('collectorId', isEqualTo: user.uid)
        .where('status', isEqualTo: 'accepted')
        .snapshots()
        .listen((snapshot) {
      for (var doc in snapshot.docs) {
        if (doc['status'] == 'completed') {
          _positionStream?.cancel();
        }
      }
    });
  }

  Future<void> _acceptRequest(String requestId) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      final permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location permission denied')),
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition();
      final collectorLocation = {
        'latitude': position.latitude,
        'longitude': position.longitude,
      };

      // 1. Fetch Request Document to get Client ID
      final requestDoc = await _firestore.collection('requests').doc(requestId).get();
      final requestData = requestDoc.data();
      final clientId = requestData?['userId'] as String? ?? '';
      if (clientId.isEmpty) throw Exception("Client ID not found in request document.");

      // 2. Fetch collector profile from users
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      final userData = userDoc.data();

      final collectorName = userData?['name'] ?? 'Unknown Collector';
      final collectorPhone = userData?['phone'] ?? '';
      final collectorPhotoUrl = userData?['photoUrl'] ?? '';

      // 3. Update the 'requests' status and metadata
      await _firestore.collection('requests').doc(requestId).update({
        'status': 'accepted',
        'collectorId': user.uid,
        'acceptedAt': FieldValue.serverTimestamp(),
        'collectorLocation': collectorLocation,
        'collectorName': collectorName,
        'collectorPhone': collectorPhone,
        'collectorPhotoUrl': collectorPhotoUrl,
      });

      // 4. SIMPLE FIX: Create notification in top-level notifications collection
      await _firestore.collection('notifications').add({
        'userId': clientId, // The client who should receive this notification
        'title': 'Pickup Confirmed! 🚚',
        'body': '$collectorName has accepted your pickup request and is on their way.',
        'read': false,
        'timestamp': FieldValue.serverTimestamp(),
        'requestId': requestId,
        'type': 'pickup_accepted',
      });

      // 5. Start location streaming if enabled
      if (isSharingLocation) {
        _positionStream = Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 10,
          ),
        ).listen((Position pos) {
          _firestore.collection('requests').doc(requestId).update({
            'collectorLocation': {
              'latitude': pos.latitude,
              'longitude': pos.longitude,
            }
          });
        });
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pickup accepted')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error accepting request: $e')),
      );
    }
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF17CF17);
    const secondaryColor = Color(0xFFF9FAFB);
    const textPrimary = Color(0xFF0E1B0E);
    const textSecondary = Color(0xFF4E974E);

    return Scaffold(
      backgroundColor: secondaryColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        elevation: 1,
        title: const Text(
          'Available Pickups',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Location sharing toggle
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SwitchListTile(
              title: const Text('Share Live Location'),
              value: isSharingLocation,
              onChanged: (value) {
                setState(() => isSharingLocation = value);
              },
              activeTrackColor: primaryColor,
            ),
          ),

          // Pickup list
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore
                  .collection('requests')
                  .where('status', isEqualTo: 'pending')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text('Error loading pickups'));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final requests = snapshot.data!.docs;

                if (requests.isEmpty) {
                  return const Center(child: Text('No pickups available'));
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: requests.length,
                  itemBuilder: (context, index) {
                    final data = requests[index].data() as Map<String, dynamic>;
                    final requestId = requests[index].id;

                    final locationName = data['locationName'] ?? 'Unknown Location';
                    final wasteType = data['wasteType'] ?? 'Unknown Waste';
                    final clientName = data['clientName'] ?? 'Unknown Client';
                    final clientPhone = data['clientPhone'] ?? 'No phone';

                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Location Info
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFD1FAE5),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.location_on, color: primaryColor),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(locationName,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold, color: textPrimary)),
                                      const SizedBox(height: 4),
                                      Text(wasteType,
                                          style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // Client Info
                            Text('Client: $clientName', style: const TextStyle(color: textPrimary)),
                            Text('Phone: $clientPhone', style: const TextStyle(color: textSecondary)),
                            const SizedBox(height: 12),

                            // Accept Button
                            Align(
                              alignment: Alignment.centerRight,
                              child: ElevatedButton(
                                onPressed: () => _acceptRequest(requestId),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: primaryColor,
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                ),
                                child: const Text('Accept', style: TextStyle(color: Colors.white)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}