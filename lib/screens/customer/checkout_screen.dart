import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/order_models.dart';
import '../../models/restaurant.dart';
import '../../services/order_repository.dart';
import '../../widgets/sign_out_button.dart';
import 'cart_controller.dart';
import 'order_tracking_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, required this.restaurant, required this.customer});

  final Restaurant restaurant;
  final AppUser customer;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  double _urgency = 0.5;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartController>();
    final orders = context.read<OrderRepository>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout'),
        actions: const [SignOutButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Delivery urgency', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Slider(value: _urgency, onChanged: (v) => setState(() => _urgency = v)),
                  Text(
                    'Feeds the assignment engine (higher = more time-sensitive).',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text('Your bag', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          ...cart.lines.map(
            (l) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text('${l.item.name} × ${l.qty}'),
                trailing: Text(
                  '\$${(l.item.priceCents * l.qty / 100).toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              Text(
                '\$${(cart.subtotalCents / 100).toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: _busy || cart.lines.isEmpty
                ? null
                : () async {
                    setState(() => _busy = true);
                    try {
                      final lines = cart.lines
                          .map(
                            (l) => CartLine(
                              menuItemId: l.item.id,
                              name: l.item.name,
                              priceCents: l.item.priceCents,
                              qty: l.qty,
                            ),
                          )
                          .toList();
                      final id = await orders.placeOrder(
                        customerId: widget.customer.uid,
                        restaurantId: widget.restaurant.id,
                        lines: lines,
                        urgency: _urgency,
                        deliveryLat: widget.restaurant.lat + 0.02,
                        deliveryLng: widget.restaurant.lng + 0.02,
                      );
                      if (!context.mounted) return;
                      cart.clear();
                      Navigator.of(context).popUntil((route) => route.isFirst);
                      await Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => OrderTrackingScreen(orderId: id),
                        ),
                      );
                    } finally {
                      if (mounted) setState(() => _busy = false);
                    }
                  },
            child: _busy
                ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Place order'),
          ),
        ),
      ),
    );
  }
}
