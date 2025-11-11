import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:latlong2/latlong.dart';
import 'collector_navigation_screen.dart';

class MyPickupsScreen extends StatefulWidget {
  const MyPickupsScreen({super.key});

  @override
  State<MyPickupsScreen> createState() => _MyPickupsScreenState();
}

class _MyPickupsScreenState extends State<MyPickupsScreen> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF17CF17);

    final user = _auth.currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: Text('Not signed in')));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        elevation: 1,
        title: const Text('My Pickups',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection('requests')
            .where('collectorId', isEqualTo: user.uid)
            .where('status', isEqualTo: 'accepted')
            .orderBy('acceptedAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Error loading pickups'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final pickups = snapshot.data!.docs;

          if (pickups.isEmpty) {
            return const Center(child: Text('No accepted pickups yet'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: pickups.length,
            itemBuilder: (context, index) {
              final data = pickups[index].data() as Map<String, dynamic>;

              final locationName = data['locationName'] ?? 'Unknown Location';
              final clientName = data['clientName'] ?? 'Unknown Client';
              final clientPhone = data['clientPhone'] ?? 'No phone';
              final wasteType = data['wasteType'] ?? 'Unknown Waste';

              final pickupLocation = data['location'];
              if (pickupLocation == null) return const SizedBox();

              final latLng = LatLng(
                pickupLocation['latitude'],
                pickupLocation['longitude'],
              );

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: const Icon(Icons.location_on, color: primaryColor, size: 32),
                  title: Text(locationName,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Client: $clientName'),
                      Text('Phone: $clientPhone'),
                      Text('Waste: $wasteType'),
                    ],
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => CollectorNavigationScreen(
                          pickupLocation: latLng,
                          clientName: clientName,
                          clientPhone: clientPhone,
                          locationName: locationName,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}
