// ignore_for_file: unused_local_variable

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';

// Import the new FCM Service
import 'package:taka_collect/services/fcm_service.dart';

// Import your existing screens
import 'request_pickup_screen.dart';
import 'tracking_screen.dart';

// Import the separate notifications screen
import 'notifications_screen.dart';

// --- Client Dashboard ---

class ClientDashboard extends StatefulWidget {
  const ClientDashboard({super.key});

  @override
  State<ClientDashboard> createState() => _ClientDashboardState();
}

class _ClientDashboardState extends State<ClientDashboard> {
  LatLng? _currentLocation;
  String? _locationName;
  bool _isLoading = true;
  final MapController _mapController = MapController();

  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  List<AppNotification> _notifications = [];
  String? _userId;

  @override
  void initState() {
    super.initState();
    _userId = _auth.currentUser?.uid;
    if (_userId != null) {
      _startNotificationListener(_userId!);
    }
    _fetchLocation();

    // Initialize FCM for push notifications
    FCMService().initializeFCM();
  }

  // --- Notification Logic ---

  void _startNotificationListener(String userId) {
    _firestore
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .listen((snapshot) {
      if (!mounted) return;

      setState(() {
        _notifications = snapshot.docs.map((doc) => AppNotification.fromFirestore(doc)).toList();
      });
    }, onError: (error) {
      // Handle error silently or show user-friendly message
    });
  }

  int get _unreadCount => _notifications.where((n) => !n.read).length;

  Future<void> _markAllAsRead() async {
    final batch = _firestore.batch();
    final unread = _notifications.where((n) => !n.read).toList();

    for (var notification in unread) {
      final docRef = _firestore.collection('notifications').doc(notification.id);
      batch.update(docRef, {'read': true});
    }

    if (unread.isNotEmpty) {
      await batch.commit();
    }
  }

  Future<void> _clearAllNotifications() async {
    final batch = _firestore.batch();
    final notificationsToDelete = _notifications.toList();

    for (var notification in notificationsToDelete) {
      final docRef = _firestore.collection('notifications').doc(notification.id);
      batch.delete(docRef);
    }

    if (notificationsToDelete.isNotEmpty) {
      await batch.commit();
    }
  }

  Widget _buildNotificationIcon(BuildContext context) {
    const greenAccent = Color(0xFF17CF17);
    return Stack(
      children: [
        IconButton(
          icon: const Icon(Icons.notifications, color: Colors.white),
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (ctx) => NotificationsScreen(
                  notifications: _notifications,
                  markAllAsRead: _markAllAsRead,
                  clearAllNotifications: _clearAllNotifications,
                ),
              ),
            );
          },
        ),
        if (_unreadCount > 0)
          Positioned(
            right: 8,
            top: 8,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(6),
              ),
              constraints: const BoxConstraints(
                minWidth: 16,
                minHeight: 16,
              ),
              child: Text(
                _unreadCount > 9 ? '9+' : '$_unreadCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }

  // --- Location and Map Logic ---

  Future<void> _fetchLocation() async {
    try {
      final permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        return;
      }

      final position = await Geolocator.getCurrentPosition();
      final latLng = LatLng(position.latitude, position.longitude);
      final name = await _getLocationName(latLng);

      if (!mounted) return;
      setState(() {
        _currentLocation = latLng;
        _locationName = name;
        _isLoading = false;
      });

      _mapController.move(latLng, 15);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<String?> _getLocationName(LatLng location) async {
    try {
      final placemarks = await placemarkFromCoordinates(location.latitude, location.longitude);
      final place = placemarks.first;
      return '${place.name}, ${place.locality}';
    } catch (e) {
      return null;
    }
  }

  void _zoomIn() {
    final currentZoom = _mapController.camera.zoom;
    _mapController.move(_mapController.camera.center, currentZoom + 1);
  }

  void _zoomOut() {
    final currentZoom = _mapController.camera.zoom;
    _mapController.move(_mapController.camera.center, currentZoom - 1);
  }

  void _navigateToRequestPickup() {
    if (_currentLocation == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RequestPickupScreen(
          currentLocation: _currentLocation!,
          locationName: _locationName ?? 'Unknown Location',
        ),
      ),
    );
  }

  Future<void> _navigateToTracking() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final snapshot = await _firestore
        .collection('requests')
        .where('userId', isEqualTo: user.uid)
        .where('status', isEqualTo: 'accepted')
        .orderBy('acceptedAt', descending: true)
        .limit(1)
        .get();

    if (!mounted) return;

    if (snapshot.docs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No active request found')),
      );
      return;
    }

    final request = snapshot.docs.first;
    final data = request.data();

    if (data['collectorLocation'] == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Collector location not available')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TrackingScreen(
          requestId: request.id,
          collectorName: data['collectorName'] ?? 'Unknown',
          collectorPhone: data['collectorPhone'] ?? '',
          collectorPhotoUrl: data['collectorPhotoUrl'] ?? '',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const greenAccent = Color(0xFF17CF17);
    const textPrimary = Color(0xFF0E1B0E);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FCF8),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: greenAccent,
        elevation: 0,
        title: const Text(
          'OnDemandWasteCollection',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          _buildNotificationIcon(context),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          // Map Background
          Positioned.fill(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _currentLocation == null
                ? const Center(child: Text('Location not available'))
                : FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _currentLocation!,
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
                      point: _currentLocation!,
                      child: const Icon(Icons.location_pin, color: Colors.red, size: 40),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Search Bar
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
              ),
              child: TextField(
                readOnly: true,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.location_on, color: Color(0xFF4E974E)),
                  hintText: _locationName ?? 'Detecting location...',
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),

          // Zoom & Location Buttons
          Positioned(
            bottom: 180,
            right: 16,
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)],
                  ),
                  child: Column(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.add, color: textPrimary),
                        onPressed: _zoomIn,
                      ),
                      IconButton(
                        icon: const Icon(Icons.remove, color: textPrimary),
                        onPressed: _zoomOut,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                FloatingActionButton(
                  mini: true,
                  backgroundColor: Colors.white,
                  onPressed: _fetchLocation,
                  child: const Icon(Icons.near_me, color: textPrimary),
                ),
              ],
            ),
          ),

          // Request Pickup Button
          Positioned(
            bottom: 100,
            left: 16,
            right: 16,
            child: ElevatedButton(
              onPressed: _navigateToRequestPickup,
              style: ElevatedButton.styleFrom(
                backgroundColor: greenAccent,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 6,
              ),
              child: const Text(
                'Request Pickup',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
          ),

          // Track My Request Button
          Positioned(
            bottom: 20,
            left: 16,
            right: 16,
            child: ElevatedButton(
              onPressed: _navigateToTracking,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                side: BorderSide(color: greenAccent, width: 2),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              child: Text(
                'Track My Request',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: greenAccent),
              ),
            ),
          ),
        ],
      ),
    );
  }
}