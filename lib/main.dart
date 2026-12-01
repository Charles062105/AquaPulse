import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';

import 'app/app.dart';
import 'features/authentication/providers/auth_provider.dart';
import 'features/admin/providers/admin_order_provider.dart';
import 'features/cart/providers/cart_provider.dart';
import 'features/delivery_slots/providers/delivery_slot_provider.dart';
import 'features/orders/providers/order_provider.dart';
import 'features/products/providers/product_provider.dart';
import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'services/admin_order_service.dart';
import 'services/delivery_slot_service.dart';
import 'services/firestore_order_service.dart';
import 'services/product_service.dart';
import 'services/users_service.dart';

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
    final host = defaultTargetPlatform == TargetPlatform.android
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
