import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'services/assignment_engine.dart';
import 'services/assignment_transaction_service.dart';
import 'services/auth_gate.dart';
import 'services/messaging_service.dart';
import 'services/order_repository.dart';
import 'services/restaurant_repository.dart';
import 'services/storage_service.dart';
import 'services/user_repository.dart';
import 'screens/customer/cart_controller.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    debugPrint('FCM foreground: ${message.notification?.title}');
  });
  runApp(const RoutePulseApp());
}

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('FCM background: ${message.messageId}');
}

class RoutePulseApp extends StatelessWidget {
  const RoutePulseApp({super.key});

  @override
  Widget build(BuildContext context) {
    final firestore = FirebaseFirestore.instance;
    final users = UserRepository(firestore);
    final messaging = MessagingService(FirebaseMessaging.instance, users);
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CartController()),
        Provider.value(value: firestore),
        Provider.value(value: users),
        Provider.value(value: messaging),
        Provider(create: (_) => RestaurantRepository(firestore)),
        Provider(create: (_) => OrderRepository(firestore, AssignmentEngine())),
        Provider(create: (_) => AssignmentTransactionService(firestore)),
        Provider(create: (_) => StorageService(FirebaseStorage.instance)),
      ],
      child: MaterialApp(
        title: 'RoutePulse',
        debugShowCheckedModeBanner: false,
        theme: buildRoutePulseTheme(),
        home: const _AuthGateLoader(),
      ),
    );
  }
}

class _AuthGateLoader extends StatelessWidget {
  const _AuthGateLoader();

  @override
  Widget build(BuildContext context) {
    return AuthGate(
      userRepository: context.read<UserRepository>(),
      messaging: context.read<MessagingService>(),
    );
  }
}
