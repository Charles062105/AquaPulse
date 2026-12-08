class AppConstants {
  static const double deliveryFee = 10;
  static const int maxDistinctProducts = 3;

  static String formatMoney(num amount) =>
      'PHP ${amount.toStringAsFixed(2)}';
}
