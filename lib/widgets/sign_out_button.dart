import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../screens/customer/cart_controller.dart';

/// Signs out of Firebase Auth; [AuthGate] returns to the login screen.
class SignOutButton extends StatelessWidget {
  const SignOutButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Sign out',
      icon: const Icon(Icons.logout),
      onPressed: () async {
        try {
          context.read<CartController>().clear();
        } catch (_) {}
        await FirebaseAuth.instance.signOut();
      },
    );
  }
}
