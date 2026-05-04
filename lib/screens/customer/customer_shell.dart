import 'package:flutter/material.dart';
import '../../models/app_user.dart';
import 'customer_home_screen.dart';
import 'customer_orders_screen.dart';

class CustomerShell extends StatelessWidget {
  const CustomerShell({super.key, required this.profile});

  final AppUser profile;

  @override
  Widget build(BuildContext context) {
    return _CustomerTabs(profile: profile);
  }
}

class _CustomerTabs extends StatefulWidget {
  const _CustomerTabs({required this.profile});

  final AppUser profile;

  @override
  State<_CustomerTabs> createState() => _CustomerTabsState();
}

class _CustomerTabsState extends State<_CustomerTabs> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      CustomerHomeScreen(profile: widget.profile),
      CustomerOrdersScreen(profile: widget.profile),
    ];
    return Scaffold(
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.storefront_outlined), selectedIcon: Icon(Icons.storefront), label: 'Browse'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Orders'),
        ],
      ),
    );
  }
}
