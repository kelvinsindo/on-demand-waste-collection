import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class TrackingScreen extends StatefulWidget {
  final String requestId;
  final String collectorName;
  final String collectorPhone;
  final String collectorPhotoUrl;

  const TrackingScreen({
    super.key,
    required this.requestId,
    required this.collectorName,
    required this.collectorPhone,
    required this.collectorPhotoUrl,
  });

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  final MapController _mapController = MapController();

  void _zoomIn() {
    final currentZoom = _mapController.camera.zoom;
    _mapController.move(_mapController.camera.center, currentZoom + 1);
  }

  void _zoomOut() {
    final currentZoom = _mapController.camera.zoom;
    _mapController.move(_mapController.camera.center, currentZoom - 1);
  }

  void _recenter(LatLng location) {
    _mapController.move(location, 15);
  }

  Future<void> _confirmCollection() async {
    await FirebaseFirestore.instance.collection('requests').doc(widget.requestId).update({
      'status': 'completed',
      'collectedAt': FieldValue.serverTimestamp(),
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Request marked as collected')),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF17CF17);
    const secondaryColor = Color(0xFFF8FCF8);
    const textPrimary = Color(0xFF0E1B0E);
    const textSecondary = Color(0xFF4E974E);

    return Scaffold(
      backgroundColor: secondaryColor,
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('requests')
            .doc(widget.requestId)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;
          final location = data['collectorLocation'];
          if (location == null) {
            return const Center(child: Text('Waiting for collector to share location...'));
          }

          final latLng = LatLng(location['latitude'], location['longitude']);

          return Stack(
            children: [
              // Map Background
              Positioned.fill(
                child: FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: latLng,
                    initialZoom: 15,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.takacollect.taka_collect',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: latLng,
                          child: const Icon(Icons.navigation, color: primaryColor, size: 40),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Header
              Positioned(
                top: 40,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [secondaryColor, Colors.transparent],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                  child: const Center(
                    child: Text(
                      'Tracking',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textPrimary),
                    ),
                  ),
                ),
              ),

              // Zoom & Navigation Buttons
              Positioned(
                top: 100,
                right: 16,
                child: Column(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: secondaryColor,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
                      ),
                      child: Column(
                        children: [
                          IconButton(icon: const Icon(Icons.add, color: textPrimary), onPressed: _zoomIn),
                          const Divider(height: 1, color: textSecondary),
                          IconButton(icon: const Icon(Icons.remove, color: textPrimary), onPressed: _zoomOut),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    FloatingActionButton(
                      mini: true,
                      backgroundColor: secondaryColor,
                      onPressed: () => _recenter(latLng),
                      child: const Icon(Icons.navigation, color: textPrimary),
                    ),
                  ],
                ),
              ),

              // Bottom Sheet
              Positioned(
                bottom: 10,
                left: 0,
                right: 0,
                child: Container(
                  decoration: const BoxDecoration(
                    color: secondaryColor,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                    boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 12)],
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Collector: ${widget.collectorName}',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: textPrimary)),
                      const SizedBox(height: 4),
                      Text('Phone: ${widget.collectorPhone}',
                          style: const TextStyle(color: textSecondary)),

                      const SizedBox(height: 12),
                      const Divider(color: Color(0xFFE7F3E7)),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _confirmCollection,
                          icon: const Icon(Icons.check_circle_outline),
                          label: const Text('Confirm Waste Collected'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
