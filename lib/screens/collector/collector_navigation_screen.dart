// ignore_for_file: unused_local_variable

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class CollectorNavigationScreen extends StatefulWidget {
  final LatLng pickupLocation;
  final String clientName;
  final String clientPhone;
  final String locationName;

  const CollectorNavigationScreen({
    super.key,
    required this.pickupLocation,
    required this.clientName,
    required this.clientPhone,
    required this.locationName,
  });

  @override
  State<CollectorNavigationScreen> createState() => _CollectorNavigationScreenState();
}

class _CollectorNavigationScreenState extends State<CollectorNavigationScreen> {
  final MapController _mapController = MapController();

  void _zoomIn() {
    final zoom = _mapController.camera.zoom;
    _mapController.move(_mapController.camera.center, zoom + 1);
  }

  void _zoomOut() {
    final zoom = _mapController.camera.zoom;
    _mapController.move(_mapController.camera.center, zoom - 1);
  }

  void _centerOnPickup() => _mapController.move(widget.pickupLocation, 15);

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF17CF17);
    const secondaryColor = Color(0xFFF9FAFB);
    const textPrimary = Color(0xFF0E1B0E);
    const textSecondary = Color(0xFF4E974E);

    return Scaffold(
      backgroundColor: secondaryColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.grey),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Navigation',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          // Map
          Positioned.fill(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: widget.pickupLocation,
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
                      width: 40,
                      height: 40,
                      point: widget.pickupLocation,
                      child: const Icon(Icons.location_pin, color: Colors.red, size: 40),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Zoom & Recenter
          Positioned(
            top: 16,
            right: 16,
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
                  ),
                  child: Column(
                    children: [
                      IconButton(icon: const Icon(Icons.add), onPressed: _zoomIn),
                      const Divider(height: 1),
                      IconButton(icon: const Icon(Icons.remove), onPressed: _zoomOut),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                FloatingActionButton(
                  mini: true,
                  backgroundColor: Colors.white,
                  onPressed: _centerOnPickup,
                  child: const Icon(Icons.navigation, color: Colors.grey),
                ),
              ],
            ),
          ),

          // Bottom Panel with Client Info
          Positioned(
            bottom: 10,
            left: 0,
            right: 0,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
              ),
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.locationName,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: textSecondary)),
                        const SizedBox(height: 4),
                        Text('Client: ${widget.clientName}',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textPrimary)),
                        Text('Phone: ${widget.clientPhone}',
                            style: const TextStyle(fontSize: 14, color: Colors.grey)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),

                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
