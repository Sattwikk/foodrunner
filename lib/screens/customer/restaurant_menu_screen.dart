import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/restaurant.dart';
import '../../services/restaurant_repository.dart';
import '../../widgets/sign_out_button.dart';
import 'cart_controller.dart';
import 'checkout_screen.dart';

class RestaurantMenuScreen extends StatelessWidget {
  const RestaurantMenuScreen({super.key, required this.restaurant, required this.customer});

  final Restaurant restaurant;
  final AppUser customer;

  @override
  Widget build(BuildContext context) {
    final menuRepo = context.read<RestaurantRepository>();
    final cart = context.watch<CartController>();
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(restaurant.name),
        actions: const [SignOutButton()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: cart.lines.isEmpty
            ? null
            : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => CheckoutScreen(restaurant: restaurant, customer: customer),
                  ),
                ),
        icon: const Icon(Icons.shopping_bag_outlined),
        label: Text('Checkout · ${cart.lines.length}'),
      ),
      body: StreamBuilder(
        stream: menuRepo.watchMenu(restaurant.id),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final items = snap.data!;
          if (items.isEmpty) {
            return Center(
              child: Text(
                'Menu coming soon.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final m = items[i];
              final qty = cart.quantityFor(m.id);
              return Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(m.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text('\$${(m.priceCents / 100).toStringAsFixed(2)}'),
                        ),
                      ),
                      IconButton(onPressed: () => cart.removeOne(m.id), icon: const Icon(Icons.remove_circle_outline)),
                      Text('$qty', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                      IconButton(onPressed: () => cart.add(m), icon: Icon(Icons.add_circle_outline, color: scheme.primary)),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
