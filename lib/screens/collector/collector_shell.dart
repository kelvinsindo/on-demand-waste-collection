// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'collector_dashboard.dart';
import 'my_pickups_screen.dart';
import 'collector_profile_screen.dart';

class CollectorShell extends StatefulWidget {
  final int initialIndex;
  const CollectorShell({super.key, this.initialIndex = 0});

  @override
  State<CollectorShell> createState() => _CollectorShellState();
}

class _CollectorShellState extends State<CollectorShell> {
  late int _currentIndex;

  final List<Widget> _screens = const [
    CollectorDashboard(),
    MyPickupsScreen(),
    CollectorProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, _screens.length - 1);
  }

  void _onTabTapped(int index) {
    if (index != _currentIndex) {
      setState(() => _currentIndex = index);
    }
  }

  Future<bool> _handleBackPress() async {
    if (_currentIndex != 0) {
      setState(() => _currentIndex = 0);
      return false; // Prevent app from exiting
    }
    return true; // Allow app to exit
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF17CF17);
    const secondaryColor = Color(0xFF4E974E);

    return WillPopScope(
      onWillPop: _handleBackPress,
      child: Scaffold(
        body: IndexedStack(
          index: _currentIndex,
          children: _screens,
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _currentIndex,
          selectedItemColor: primaryColor,
          unselectedItemColor: secondaryColor,
          type: BottomNavigationBarType.fixed,
          onTap: _onTabTapped,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Dashboard'),
            BottomNavigationBarItem(icon: Icon(Icons.local_shipping), label: 'My Pickups'),
            BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
          ],
        ),
      ),
    );
  }
}
