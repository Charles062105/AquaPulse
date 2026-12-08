import 'package:material_ui/material_ui.dart';

import 'package:aquera/features/auth/register_page.dart';
import 'package:aquera/features/admin/admin_dashboard_page.dart';
import 'package:aquera/features/admin/admin_order_detail_page.dart';
import 'package:aquera/features/admin/admin_orders_page.dart';
import 'package:aquera/features/admin/admin_products_page.dart';
import 'package:aquera/features/admin/admin_transactions_page.dart';
import 'package:aquera/features/admin/admin_delivery_slots_page.dart';
import 'package:aquera/features/cart/cart_page.dart';
import 'package:aquera/features/checkout/checkout_page.dart';
import 'package:aquera/features/home/home_page.dart';
import 'package:aquera/features/orders/order_detail_page.dart';
import 'package:aquera/features/orders/order_history_page.dart';
import 'package:aquera/features/products/product_detail_page.dart';
import 'package:aquera/features/products/product_list_page.dart';
import 'package:aquera/features/profile/profile_page.dart';
import 'package:aquera/core/models/product.dart';
import 'package:aquera/app/auth_gate.dart';
import 'package:aquera/app/placeholder_page.dart';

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
    login: (_) => const AuthenticationGate(),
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
    orders: (_) => const AuthenticatedRoute(child: OrderHistoryPage()),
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
