import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/menu_item.dart';
import '../../models/order_models.dart';
import '../../models/restaurant.dart';
import '../../services/order_repository.dart';
import '../../services/restaurant_repository.dart';
import '../../services/storage_service.dart';
import '../../services/user_repository.dart';
import '../../widgets/delivery_flow_help.dart';
import '../../widgets/order_status_chip.dart';
import '../../widgets/sign_out_button.dart';

class RestaurantDashboardScreen extends StatefulWidget {
  const RestaurantDashboardScreen({super.key, required this.profile, required this.restaurants});

  final AppUser profile;
  final List<Restaurant> restaurants;

  @override
  State<RestaurantDashboardScreen> createState() => _RestaurantDashboardScreenState();
}

class _RestaurantDashboardScreenState extends State<RestaurantDashboardScreen> {
  late String _selectedId = widget.restaurants.first.id;

  @override
  Widget build(BuildContext context) {
    final rest = widget.restaurants.firstWhere((r) => r.id == _selectedId, orElse: () => widget.restaurants.first);
    final ordersRepo = context.read<OrderRepository>();
    final usersRepo = context.read<UserRepository>();
    final menuRepo = context.read<RestaurantRepository>();
    final storage = context.read<StorageService>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kitchen'),
        actions: [
          IconButton(
            tooltip: 'How it works',
            onPressed: () => showDeliveryFlowHelp(context),
            icon: const Icon(Icons.help_outline_rounded),
          ),
          IconButton(
            tooltip: 'Add menu item',
            onPressed: () => _promptAddMenuItem(context, menuRepo, storage, rest.id),
            icon: const Icon(Icons.add_rounded),
          ),
          const SignOutButton(),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.restaurants.length > 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: DropdownButtonFormField<String>(
                value: _selectedId,
                decoration: const InputDecoration(labelText: 'Location', isDense: true),
                items: widget.restaurants
                    .map((r) => DropdownMenuItem(value: r.id, child: Text(r.name)))
                    .toList(),
                onChanged: (v) => setState(() => _selectedId = v ?? _selectedId),
              ),
            ),
          Expanded(
            child: StreamBuilder<List<DeliveryOrder>>(
              stream: ordersRepo.watchRestaurantOrders(rest.id),
              builder: (context, snap) {
                if (!snap.hasData) return const Center(child: CircularProgressIndicator());
                final list = snap.data!;
                list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
                if (list.isEmpty) {
                  return Center(
                    child: Text(
                      'No tickets yet — when a customer orders, it appears here.',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                      textAlign: TextAlign.center,
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final o = list[i];
                    final hint = _statusSubtitle(o.status);
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                OrderStatusChip(status: o.status),
                                const Spacer(),
                                Text(
                                  '\$${(o.subtotalCents / 100).toStringAsFixed(2)}',
                                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                                ),
                              ],
                            ),
                            if (hint.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                hint,
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                                      height: 1.35,
                                    ),
                              ),
                            ],
                            if (o.status == 'placed' ||
                                o.status == 'confirmed' ||
                                o.status == 'awaiting_drivers') ...[
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  if (o.status == 'placed')
                                    FilledButton.tonal(
                                      onPressed: () => ordersRepo.confirmOrder(o.id),
                                      child: const Text('Confirm'),
                                    ),
                                  if (o.status == 'confirmed' || o.status == 'awaiting_drivers')
                                    FilledButton(
                                      onPressed: () async {
                                        final drivers = await usersRepo.fetchDriversOnce();
                                        await ordersRepo.dispatchAssignment(
                                          orderId: o.id,
                                          drivers: drivers,
                                          restaurantLat: rest.lat,
                                          restaurantLng: rest.lng,
                                          urgency: o.urgency,
                                        );
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(content: Text('Dispatch sent')),
                                          );
                                        }
                                      },
                                      child: const Text('Dispatch'),
                                    ),
                                ],
                              ),
                            ],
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

  String _statusSubtitle(String status) {
    switch (status) {
      case 'placed':
        return 'Confirm to accept, then Dispatch to match a driver.';
      case 'confirmed':
        return 'Dispatch notifies drivers (they need GPS saved).';
      case 'awaiting_drivers':
        return 'No ranked drivers last time — driver saves GPS, tap Dispatch again.';
      case 'driver_offered':
        return 'Waiting for driver response.';
      default:
        return '';
    }
  }

  Future<void> _promptAddMenuItem(
    BuildContext context,
    RestaurantRepository menuRepo,
    StorageService storage,
    String restaurantId,
  ) async {
    final name = TextEditingController(text: 'Burger');
    final price = TextEditingController(text: '899');
    File? image;
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('New menu item'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
                TextField(
                  controller: price,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Price (cents)'),
                ),
                TextButton(
                  onPressed: () async {
                    final pick = await ImagePicker().pickImage(source: ImageSource.gallery);
                    if (pick != null) image = File(pick.path);
                  },
                  child: const Text('Optional image'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                final id = await menuRepo.addMenuItem(
                  MenuItem(
                    id: '',
                    restaurantId: restaurantId,
                    name: name.text.trim(),
                    priceCents: int.tryParse(price.text.trim()) ?? 0,
                  ),
                );
                if (image != null) {
                  try {
                    final url = await storage.uploadMenuImage(
                      restaurantId: restaurantId,
                      menuItemId: id,
                      file: image!,
                    );
                    await menuRepo.updateMenuItemImage(id, url);
                  } on FirebaseException catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Saved item; image skipped (${e.code})')),
                      );
                    }
                  }
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }
}
