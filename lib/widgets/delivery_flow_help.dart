import 'package:flutter/material.dart';

/// On-demand copy for demo / grading — keeps primary UI uncluttered.
void showDeliveryFlowHelp(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: Icon(Icons.route_outlined, color: Theme.of(ctx).colorScheme.primary, size: 32),
      title: const Text('How RoutePulse runs'),
      content: SingleChildScrollView(
        child: Text(
          'Customer checks out → order is placed.\n\n'
          'Restaurant opens the dashboard → Confirm → Dispatch (weighted driver match + Firestore listeners).\n\n'
          'Driver: stay Available, save GPS, accept on Offers; pickup and proof on Delivering.\n\n'
          'No drivers ranked? Driver saves GPS, restaurant taps Dispatch again.',
          style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(height: 1.45),
        ),
      ),
      actions: [
        FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Got it')),
      ],
    ),
  );
}
