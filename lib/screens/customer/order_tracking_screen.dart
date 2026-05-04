import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../models/order_models.dart';
import '../../models/restaurant.dart';
import '../../services/order_repository.dart';
import '../../services/restaurant_repository.dart';
import '../../services/user_repository.dart';
import '../../widgets/order_status_chip.dart';
import '../../widgets/sign_out_button.dart';

class OrderTrackingScreen extends StatelessWidget {
  const OrderTrackingScreen({super.key, required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context) {
    final orders = context.read<OrderRepository>();
    final restaurants = context.read<RestaurantRepository>();
    final users = context.read<UserRepository>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Track order'),
        actions: const [SignOutButton()],
      ),
      body: StreamBuilder<DeliveryOrder?>(
        stream: orders.watchOrder(orderId),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final order = snap.data;
          if (order == null) {
            return const Center(child: Text('Order not found'));
          }
          return StreamBuilder<Restaurant?>(
            stream: restaurants.watchRestaurant(order.restaurantId),
            builder: (context, rsnap) {
              final rest = rsnap.data;
              final driverId = order.driverId;
              return StreamBuilder(
                stream: driverId == null ? Stream.value(null) : users.watchUser(driverId),
                builder: (context, dsnap) {
                  final driver = dsnap.data;
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  OrderStatusChip(status: order.status),
                                  const Spacer(),
                                  Text(
                                    'v${order.assignmentVersion ?? 0}',
                                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                                        ),
                                  ),
                                ],
                              ),
                              if (order.assignmentCandidates != null && order.assignmentCandidates!.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                ExpansionTile(
                                  tilePadding: EdgeInsets.zero,
                                  title: const Text('Assignment scores'),
                                  children: order.assignmentCandidates!
                                      .map(
                                        (c) => ListTile(
                                          dense: true,
                                          title: Text('${c['driverId']} · score ${(c['totalScore'] as num?)?.toStringAsFixed(3)}'),
                                          subtitle: Text('${c['components']}'),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Card(
                        clipBehavior: Clip.antiAlias,
                        child: SizedBox(
                          height: 260,
                          child: _TrackingMap(
                            restaurant: rest,
                            order: order,
                            driverLat: driver?.lastLat,
                            driverLng: driver?.lastLng,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _TrackingMap extends StatelessWidget {
  const _TrackingMap({
    required this.restaurant,
    required this.order,
    required this.driverLat,
    required this.driverLng,
  });

  final Restaurant? restaurant;
  final DeliveryOrder order;
  final double? driverLat;
  final double? driverLng;

  @override
  Widget build(BuildContext context) {
    final points = <LatLng>[];
    if (restaurant != null) {
      points.add(LatLng(restaurant!.lat, restaurant!.lng));
    }
    if (order.deliveryLat != null && order.deliveryLng != null) {
      points.add(LatLng(order.deliveryLat!, order.deliveryLng!));
    }
    if (driverLat != null && driverLng != null) {
      points.add(LatLng(driverLat!, driverLng!));
    }
    if (points.isEmpty) {
      return Center(
        child: Text(
          'Map needs restaurant location.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      );
    }
    var center = points.first;
    if (points.length > 1) {
      double la = 0, lo = 0;
      for (final p in points) {
        la += p.latitude;
        lo += p.longitude;
      }
      center = LatLng(la / points.length, lo / points.length);
    }
    final polyline = <LatLng>[];
    if (driverLat != null && driverLng != null && restaurant != null) {
      polyline.add(LatLng(driverLat!, driverLng!));
      polyline.add(LatLng(restaurant!.lat, restaurant!.lng));
      if (order.deliveryLat != null && order.deliveryLng != null) {
        polyline.add(LatLng(order.deliveryLat!, order.deliveryLng!));
      }
    } else if (restaurant != null && order.deliveryLat != null && order.deliveryLng != null) {
      polyline.add(LatLng(restaurant!.lat, restaurant!.lng));
      polyline.add(LatLng(order.deliveryLat!, order.deliveryLng!));
    }

    final routeColor = Theme.of(context).colorScheme.secondary;
    return FlutterMap(
      options: MapOptions(initialCenter: center, initialZoom: 13),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.project_2',
        ),
        if (polyline.length >= 2)
          PolylineLayer(
            polylines: [
              Polyline(points: polyline, strokeWidth: 4, color: routeColor),
            ],
          ),
        MarkerLayer(
          markers: [
            if (restaurant != null)
              Marker(
                width: 40,
                height: 40,
                point: LatLng(restaurant!.lat, restaurant!.lng),
                child: const Icon(Icons.store, color: Colors.green),
              ),
            if (order.deliveryLat != null && order.deliveryLng != null)
              Marker(
                width: 40,
                height: 40,
                point: LatLng(order.deliveryLat!, order.deliveryLng!),
                child: const Icon(Icons.home, color: Colors.blue),
              ),
            if (driverLat != null && driverLng != null)
              Marker(
                width: 40,
                height: 40,
                point: LatLng(driverLat!, driverLng!),
                child: const Icon(Icons.delivery_dining, color: Colors.purple),
              ),
          ],
        ),
      ],
    );
  }
}
