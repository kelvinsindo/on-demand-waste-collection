// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class RequestPickupScreen extends StatefulWidget {
  final LatLng? currentLocation;
  final String locationName;

  const RequestPickupScreen({
    super.key,
    required this.currentLocation,
    required this.locationName,
  });

  @override
  State<RequestPickupScreen> createState() => _RequestPickupScreenState();
}

class _RequestPickupScreenState extends State<RequestPickupScreen> {
  String _selectedWasteType = 'General Waste';
  late LatLng _pickupLocation;
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    _pickupLocation = widget.currentLocation ?? const LatLng(-0.716, 36.432); // fallback to Naivasha
  }

  Future<void> _confirmRequest() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User not logged in')),
      );
      return;
    }

    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final clientName = userDoc.data()?['name'] ?? 'Unknown';
      final clientPhone = userDoc.data()?['phone'] ?? 'Unknown';

      await FirebaseFirestore.instance.collection('requests').add({
        'userId': user.uid,
        'clientName': clientName,
        'clientPhone': clientPhone,
        'locationName': widget.locationName,
        'wasteType': _selectedWasteType,
        'location': {
          'latitude': _pickupLocation.latitude,
          'longitude': _pickupLocation.longitude,
        },
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'pending',
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pickup request submitted successfully!')),
      );

      Navigator.pop(context); // Optionally redirect to previous screen
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error submitting request: $e')),
      );
    }
  }

  void _updateLocation(LatLng point) {
    setState(() {
      _pickupLocation = point;
    });
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF22C55E);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Request Pickup',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select Waste Type',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _buildWasteOption('General Waste', Icons.delete),
            _buildWasteOption('Recyclable Waste', Icons.recycling),
            _buildWasteOption('Organic Waste', Icons.eco),
            const SizedBox(height: 24),
            const Text(
              'Pickup Location',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 200,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _pickupLocation,
                    initialZoom: 15,
                    onTap: (tapPosition, point) => _updateLocation(point),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.takacollect.taka_collect',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          width: 40,
                          height: 40,
                          point: _pickupLocation,
                          child: const Icon(Icons.location_pin, color: Colors.red, size: 40),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                'Location: ${widget.locationName}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
            ),
            const SizedBox(height: 8),
            const Center(
              child: Text(
                'Confirm your pickup location. Tap the map to adjust.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _confirmRequest,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 5,
                ),
                child: const Text(
                  'Confirm Request',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWasteOption(String label, IconData icon) {
    return Card(
      elevation: _selectedWasteType == label ? 4 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: _selectedWasteType == label ? const Color(0xFF22C55E) : Colors.transparent,
          width: 2,
        ),
      ),
      child: RadioListTile<String>(
        value: label,
        groupValue: _selectedWasteType,
        onChanged: (value) {
          if (value != null) {
            setState(() {
              _selectedWasteType = value;
            });
          }
        },
        title: Row(
          children: [
            Icon(icon, color: _selectedWasteType == label ? const Color(0xFF22C55E) : Colors.grey[600]),
            const SizedBox(width: 12),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          ],
        ),
        activeColor: const Color(0xFF22C55E),
      ),
    );
  }
}
