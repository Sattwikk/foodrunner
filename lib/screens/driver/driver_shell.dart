import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import 'driver_home_screen.dart';

class DriverShell extends StatelessWidget {
  const DriverShell({super.key, required this.profile});

  final AppUser profile;

  @override
  Widget build(BuildContext context) {
    return DriverHomeScreen(profile: profile);
  }
}
