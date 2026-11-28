import 'package:flutter/material.dart';

import '../features/authentication/presentation/login_page.dart';
import '../features/authentication/presentation/register_page.dart';
import '../features/admin/presentation/admin_dashboard_page.dart';
import '../features/admin/presentation/admin_order_detail_page.dart';
import '../features/admin/presentation/admin_orders_page.dart';
import '../features/admin/presentation/admin_products_page.dart';
import '../features/admin/presentation/admin_transactions_page.dart';
import '../features/admin/presentation/admin_delivery_slots_page.dart';
import '../features/cart/presentation/cart_page.dart';
import '../features/checkout/presentation/checkout_page.dart';
import '../features/home/presentation/home_page.dart';
import '../features/orders/presentation/order_detail_page.dart';
import '../features/orders/presentation/order_history_page.dart';
import '../features/products/presentation/product_detail_page.dart';
import '../features/products/presentation/product_list_page.dart';
import '../features/profile/presentation/profile_page.dart';
import '../models/product.dart';
import 'auth_gate.dart';
import 'placeholder_page.dart';

class AppRoutes {
  static const login = '/login';
  static const register = '/register';
  static const home = '/home';
  static const products = '/products';
  static const productDetail = '/product-detail';
  static const cart = '/cart';
  static const checkout = '/checkout';
  static const orders = '/orders';
  static const orderDetail = '/order-detail';
  static const profile = '/profile';
  static const admin = '/admin';
  static const adminOrders = '/admin/orders';
  static const adminProducts = '/admin/products';
  static const adminTransactions = '/admin/transactions';
  static const adminOrderDetail = '/admin/order-detail';
  static const adminDeliverySlots = '/admin/delivery-slots';

  static Map<String, WidgetBuilder> get routes => {
    login: (_) => const LoginPage(),
    register: (_) => const RegisterPage(),
    home: (_) => const AuthenticatedRoute(child: HomePage()),
    products: (_) => const AuthenticatedRoute(child: ProductListPage()),
    productDetail: (context) {
      final product = ModalRoute.of(context)?.settings.arguments;
      if (product is! Product) {
        return const PlaceholderPage(
          title: 'Product details',
          message: 'Select a product from the catalog.',
        );
      }
      return AuthenticatedRoute(child: ProductDetailPage(product: product));
    },
    cart: (_) => const AuthenticatedRoute(child: CartPage()),
    checkout: (_) => const AuthenticatedRoute(child: CheckoutPage()),
    orders: (_) => AuthenticatedRoute(child: OrderHistoryPage()),
    orderDetail: (context) {
      final orderId = ModalRoute.of(context)?.settings.arguments;
      if (orderId is! String || orderId.isEmpty) {
        return const PlaceholderPage(
          title: 'Order details',
          message: 'No order was selected.',
        );
      }
      return AuthenticatedRoute(child: OrderDetailPage(orderId: orderId));
    },
    profile: (_) => const AuthenticatedRoute(child: ProfilePage()),
    admin: (_) => const AdminRoute(child: AdminDashboardPage()),
    adminOrders: (_) => const AdminRoute(child: AdminOrdersPage()),
    adminProducts: (_) => const AdminRoute(child: AdminProductsPage()),
    adminTransactions: (_) => const AdminRoute(child: AdminTransactionsPage()),
    adminDeliverySlots: (_) =>
        const AdminRoute(child: AdminDeliverySlotsPage()),
    adminOrderDetail: (context) {
      final orderId = ModalRoute.of(context)?.settings.arguments;
      if (orderId is! String || orderId.isEmpty) {
        return const PlaceholderPage(
          title: 'Admin order details',
          message: 'No order was selected.',
        );
      }
      return AdminRoute(child: AdminOrderDetailPage(orderId: orderId));
    },
  };
}
