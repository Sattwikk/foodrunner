import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/restaurant.dart';
import '../../services/restaurant_repository.dart';
import '../../widgets/sign_out_button.dart';
import 'restaurant_dashboard_screen.dart';

class RestaurantShell extends StatelessWidget {
  const RestaurantShell({super.key, required this.profile});

  final AppUser profile;

  @override
  Widget build(BuildContext context) {
    final repo = context.read<RestaurantRepository>();
    return StreamBuilder<List<Restaurant>>(
      stream: repo.watchMyRestaurants(profile.uid),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final mine = snap.data!;
        if (mine.isEmpty) {
          return _RestaurantOnboarding(profile: profile);
        }
        return RestaurantDashboardScreen(profile: profile, restaurants: mine);
      },
    );
  }
}

class _RestaurantOnboarding extends StatefulWidget {
  const _RestaurantOnboarding({required this.profile});

  final AppUser profile;

  @override
  State<_RestaurantOnboarding> createState() => _RestaurantOnboardingState();
}

class _RestaurantOnboardingState extends State<_RestaurantOnboarding> {
  final _name = TextEditingController(text: 'Campus Kitchen');
  final _lat = TextEditingController(text: '33.7490');
  final _lng = TextEditingController(text: '-84.3880');
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _lat.dispose();
    _lng.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    setState(() => _busy = true);
    try {
      final repo = context.read<RestaurantRepository>();
      await repo.createRestaurant(
        Restaurant(
          id: '',
          name: _name.text.trim(),
          ownerUid: widget.profile.uid,
          lat: double.tryParse(_lat.text.trim()) ?? 33.749,
          lng: double.tryParse(_lng.text.trim()) ?? -84.388,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Open your kitchen'),
        actions: const [SignOutButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Listing',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 14),
                  TextField(controller: _name, decoration: const InputDecoration(labelText: 'Name')),
                  const SizedBox(height: 10),
                  TextField(controller: _lat, decoration: const InputDecoration(labelText: 'Latitude')),
                  const SizedBox(height: 10),
                  TextField(controller: _lng, decoration: const InputDecoration(labelText: 'Longitude')),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: _busy ? null : _create,
                    child: _busy ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Publish'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
