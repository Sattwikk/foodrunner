import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/order_models.dart';
import '../../services/assignment_transaction_service.dart';
import '../../services/order_repository.dart';
import '../../services/storage_service.dart';
import '../../services/user_repository.dart';
import '../../widgets/delivery_flow_help.dart';
import '../../widgets/order_status_chip.dart';
import '../../widgets/sign_out_button.dart';

class DriverHomeScreen extends StatefulWidget {
  const DriverHomeScreen({super.key, required this.profile});

  final AppUser profile;

  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen> {
  String _status = 'available';
  bool _updatingGps = false;

  @override
  void initState() {
    super.initState();
    _status = widget.profile.driverStatus ?? 'available';
  }

  Future<void> _pushGps() async {
    setState(() => _updatingGps = true);
    final users = context.read<UserRepository>();
    try {
      final perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permission denied')),
          );
        }
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      await users.updateDriverTelemetry(
        uid: widget.profile.uid,
        lat: pos.latitude,
        lng: pos.longitude,
        driverStatus: _status,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Location saved · ${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)}')),
        );
      }
    } finally {
      if (mounted) setState(() => _updatingGps = false);
    }
  }

  Future<void> _setStatus(String s) async {
    setState(() => _status = s);
    await context.read<UserRepository>().setDriverStatus(widget.profile.uid, s);
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.read<OrderRepository>();
    final txn = context.read<AssignmentTransactionService>();
    final storage = context.read<StorageService>();
    final scheme = Theme.of(context).colorScheme;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Driver'),
          actions: [
            IconButton(
              tooltip: 'How it works',
              onPressed: () => showDeliveryFlowHelp(context),
              icon: const Icon(Icons.help_outline_rounded),
            ),
            const SignOutButton(),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Offers'),
              Tab(text: 'Delivering'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            StreamBuilder<List<DeliveryOrder>>(
              stream: orders.watchOffersForDriver(widget.profile.uid),
              builder: (context, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final list = snap.data!;
                if (list.isEmpty) {
                  return _OffersEmpty(
                    hasGps: widget.profile.lastLat != null && widget.profile.lastLng != null,
                    lat: widget.profile.lastLat,
                    lng: widget.profile.lastLng,
                    status: _status,
                    scheme: scheme,
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final o = list[i];
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Order #${o.id.substring(0, 6)}',
                                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                const Spacer(),
                                OrderStatusChip(status: o.status),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Urgency ${(o.urgency * 100).round()}%',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton(
                                  onPressed: () => orders.advanceOfferAfterDecline(o.id),
                                  child: const Text('Decline'),
                                ),
                                const SizedBox(width: 8),
                                FilledButton(
                                  onPressed: () async {
                                    try {
                                      await txn.acceptOffer(orderId: o.id, driverId: widget.profile.uid);
                                    } catch (e) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                                      }
                                    }
                                  },
                                  child: const Text('Accept'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
            StreamBuilder<List<DeliveryOrder>>(
              stream: orders.watchActiveDeliveryForDriver(widget.profile.uid),
              builder: (context, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final active = snap.data!.where((o) => o.status != 'delivered').toList();
                if (active.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.local_shipping_rounded, size: 48, color: scheme.primary.withValues(alpha: 0.5)),
                          const SizedBox(height: 16),
                          Text(
                            'No active run',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Accept an invite on Offers first — then finish pickup and drop-off here.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  height: 1.4,
                                ),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                final o = active.first;
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Order #${o.id.substring(0, 8)}…',
                                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                ),
                                OrderStatusChip(status: o.status),
                              ],
                            ),
                            const SizedBox(height: 16),
                            if (o.status == 'assigned')
                              FilledButton.icon(
                                onPressed: () => orders.markPickedUp(o.id),
                                icon: const Icon(Icons.store_mall_directory_outlined),
                                label: const Text('Picked up from kitchen'),
                              ),
                            if (o.status == 'picked_up') ...[
                              FilledButton.icon(
                                onPressed: () async {
                                  final messenger = ScaffoldMessenger.of(context);
                                  final pick = await ImagePicker().pickImage(source: ImageSource.camera);
                                  if (pick == null) return;
                                  final file = File(pick.path);
                                  try {
                                    final url = await storage.uploadDeliveryProof(orderId: o.id, file: file);
                                    await orders.markDelivered(orderId: o.id, proofImageUrl: url);
                                    if (!context.mounted) return;
                                    messenger.showSnackBar(const SnackBar(content: Text('Delivered · proof saved')));
                                  } on FirebaseException catch (e) {
                                    if (!context.mounted) return;
                                    messenger.showSnackBar(SnackBar(content: Text('Upload failed (${e.code})')));
                                  }
                                },
                                icon: const Icon(Icons.photo_camera_outlined),
                                label: const Text('Complete with photo'),
                              ),
                              const SizedBox(height: 10),
                              TextButton(
                                onPressed: () async {
                                  await orders.markDelivered(orderId: o.id);
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Marked delivered (no photo)')),
                                  );
                                },
                                child: const Text('Complete without photo'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'available', label: Text('Available')),
                    ButtonSegment(value: 'near_completion', label: Text('Near done')),
                    ButtonSegment(value: 'busy', label: Text('Busy')),
                  ],
                  selected: {_status},
                  onSelectionChanged: (s) {
                    if (s.isEmpty) return;
                    _setStatus(s.first);
                  },
                ),
                const SizedBox(height: 10),
                FilledButton.tonal(
                  onPressed: _updatingGps ? null : _pushGps,
                  child: _updatingGps
                      ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Save location'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OffersEmpty extends StatelessWidget {
  const _OffersEmpty({
    required this.hasGps,
    required this.lat,
    required this.lng,
    required this.status,
    required this.scheme,
  });

  final bool hasGps;
  final double? lat;
  final double? lng;
  final String status;
  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Icon(Icons.notifications_none_rounded, size: 56, color: scheme.primary.withValues(alpha: 0.45)),
        const SizedBox(height: 16),
        Text(
          'No invites right now',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
        ),
        const SizedBox(height: 10),
        Text(
          'Invites appear after the kitchen Dispatches. Accepted jobs move to the Delivering tab.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant, height: 1.45),
        ),
        if (status == 'busy') ...[
          const SizedBox(height: 16),
          Card(
            color: scheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: scheme.onErrorContainer),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'You are on Busy — switch to Available so matching can include you in the first pass.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onErrorContainer, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Quick checklist', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                _Check(icon: Icons.sensors, ok: hasGps, label: hasGps ? 'Location on file' : 'Tap Save location below'),
                _Check(icon: Icons.person_outline, ok: status != 'busy', label: 'Prefer Available for demos'),
                _Check(icon: Icons.storefront, ok: true, label: 'Restaurant: Confirm → Dispatch after each order'),
              ],
            ),
          ),
        ),
        if (hasGps && lat != null && lng != null) ...[
          const SizedBox(height: 12),
          Text(
            '${lat!.toStringAsFixed(4)}, ${lng!.toStringAsFixed(4)}',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}

class _Check extends StatelessWidget {
  const _Check({required this.icon, required this.ok, required this.label});

  final IconData icon;
  final bool ok;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked, size: 20, color: ok ? scheme.primary : scheme.outline),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
