import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:aquera/app/app.dart';
import 'package:aquera/features/auth/auth_provider.dart';
import 'package:aquera/features/admin/admin_order_provider.dart';
import 'package:aquera/features/cart/cart_provider.dart';
import 'package:aquera/features/delivery/delivery_slot_provider.dart';
import 'package:aquera/features/orders/order_provider.dart';
import 'package:aquera/features/products/product_provider.dart';
import 'package:aquera/firebase_options.dart';
import 'package:aquera/core/services/auth_service.dart';
import 'package:aquera/core/services/admin_order_service.dart';
import 'package:aquera/core/services/delivery_slot_service.dart';
import 'package:aquera/core/services/firestore_order_service.dart';
import 'package:aquera/core/services/product_service.dart';
import 'package:aquera/core/services/users_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const useFirebaseEmulators = bool.fromEnvironment(
    'AQUERA_USE_FIREBASE_EMULATORS',
    defaultValue: false,
  );
  final firebaseOptions = DefaultFirebaseOptions.currentPlatform;
  final firebaseApp = await Firebase.initializeApp(
    name: useFirebaseEmulators ? 'aquera-emulator' : null,
    options: useFirebaseEmulators
        ? firebaseOptions.copyWith(projectId: 'demo-aquera')
        : firebaseOptions,
  );
  final firebaseAuth = FirebaseAuth.instanceFor(app: firebaseApp);
  final firestore = FirebaseFirestore.instanceFor(app: firebaseApp);

  if (useFirebaseEmulators) {
    const emulatorHostOverride = String.fromEnvironment(
      'AQUERA_FIREBASE_EMULATOR_HOST',
    );
    final host = emulatorHostOverride.isNotEmpty
        ? emulatorHostOverride
        : defaultTargetPlatform == TargetPlatform.android
        ? '10.0.2.2'
        : '127.0.0.1';
    await firebaseAuth.useAuthEmulator(host, 9099);
    firestore.useFirestoreEmulator(host, 8080);
  }

  final usersService = UsersService(firestore: firestore);
  final productService = ProductService(firestore: firestore);
  final deliverySlotService = DeliverySlotService(firestore: firestore);
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(
            auth: AuthService(auth: firebaseAuth),
            users: usersService,
          ),
        ),
        ChangeNotifierProxyProvider<AuthProvider, CartProvider>(
          create: (_) => CartProvider(),
          update: (_, auth, cart) =>
              (cart ?? CartProvider())..bindToUser(auth.user?.uid),
        ),
        ChangeNotifierProxyProvider<AuthProvider, ProductProvider>(
          create: (_) => ProductProvider(service: productService),
          update: (_, auth, provider) =>
              (provider ?? ProductProvider(service: productService))
                ..bindToUser(auth.user?.uid),
        ),
        ChangeNotifierProvider(
          create: (_) => OrderProvider(
            service: FirestoreOrderService(firestore: firestore),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => AdminOrderProvider(
            service: AdminOrderService(firestore: firestore),
            usersService: usersService,
          ),
        ),
        ChangeNotifierProxyProvider<AuthProvider, DeliverySlotProvider>(
          create: (_) => DeliverySlotProvider(service: deliverySlotService),
          update: (_, auth, provider) =>
              (provider ?? DeliverySlotProvider(service: deliverySlotService))
                ..bindToUser(auth.user?.uid),
        ),
      ],
      child: const MyApp(),
    ),
  );
}
