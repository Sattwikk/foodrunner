import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/user_role.dart';
import '../screens/auth_screen.dart';
import '../screens/profile_setup_screen.dart';
import '../screens/customer/customer_shell.dart';
import '../screens/driver/driver_shell.dart';
import '../screens/restaurant/restaurant_shell.dart';
import 'messaging_service.dart';
import 'user_repository.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key, required this.userRepository, required this.messaging});

  final UserRepository userRepository;
  final MessagingService messaging;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snap) {
        final user = snap.data;
        if (user == null) {
          messaging.clearBinding();
          return const AuthScreen();
        }
        return StreamBuilder<AppUser?>(
          stream: userRepository.watchUser(user.uid),
          builder: (context, profileSnap) {
            final profile = profileSnap.data;
            if (profileSnap.connectionState == ConnectionState.waiting && profile == null) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            if (profile == null) {
              return ProfileSetupScreen(uid: user.uid, email: user.email ?? '');
            }
            messaging.initForSignedInUser(user.uid);
            switch (profile.role) {
              case UserRole.customer:
                return CustomerShell(profile: profile);
              case UserRole.restaurant:
                return RestaurantShell(profile: profile);
              case UserRole.driver:
                return DriverShell(profile: profile);
            }
          },
        );
      },
    );
  }
}
