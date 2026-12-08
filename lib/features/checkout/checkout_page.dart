import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:aquera/app/app_constants.dart';
import 'package:aquera/app/app_dialogs.dart';
import 'package:aquera/app/app_widgets.dart';
import 'package:aquera/app/routes.dart';
import 'package:aquera/app/validators.dart';
import 'package:aquera/core/models/cart_item.dart';
import 'package:aquera/core/models/order.dart';
import 'package:aquera/core/models/product.dart';
import 'package:aquera/features/auth/auth_provider.dart';
import 'package:aquera/features/cart/cart_provider.dart';
import 'package:aquera/features/delivery/delivery_slot_provider.dart';
import 'package:aquera/features/orders/order_confirmation_page.dart';
import 'package:aquera/features/orders/order_provider.dart';
import 'package:aquera/features/products/product_provider.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  static const _deliveryAreas = {
    'Bucana, Davao City': 'Bucana, Davao City, Davao Region, Mindanao',
  };

  final _formKey = GlobalKey<FormState>();
  final _address = TextEditingController();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  String _fulfillment = 'Pickup';
  String _payment = Order.cashOnPickup;
  String? _deliveryArea = _deliveryAreas.keys.first;
  String? _deliverySlotId;
  final Map<String, int?> _existingContainerCounts = {};
  bool _allowPop = false;
  bool _confirmingLeave = false;
  bool _placingOrder = false;

  bool get _isDelivery => _fulfillment == 'Delivery';

  @override
  void initState() {
    super.initState();
    final profile = context.read<AuthProvider>().profile;
    if (profile == null) return;
    _name.text = profile.name;
    _phone.text = profile.phone;
    _address.text = profile.address.houseNumberStreet;
  }

  String get _paymentMethod =>
      _isDelivery ? Order.cashOnDelivery : Order.cashOnPickup;

  @override
  void dispose() {
    _address.dispose();
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  String get _fullDeliveryAddress =>
      '${_address.text.trim()}, ${_deliveryAreas[_deliveryArea] ?? ''}';

  void _setFulfillment(String value) {
    setState(() {
      _fulfillment = value;
      _payment = _paymentMethod;
      if (value == 'Pickup') _deliverySlotId = null;
    });
  }

  Future<void> _placeOrder() async {
    final orderProvider = context.read<OrderProvider>();
    if (_placingOrder || orderProvider.submitting) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _placingOrder = true);
    try {
      final cart = context.read<CartProvider>();
      final products = {
        for (final product in context.read<ProductProvider>().allProducts)
          product.id: product,
      };
      final newContainerCounts = <String, int>{};
      for (final item in cart.items) {
        final existingCount = _existingContainerCounts[item.productId];
        if (existingCount == null) {
          await _showError(
            'Choose how many ${products[item.productId]?.sizeLabel ?? 'matching'} containers you already have.',
          );
          return;
        }
        final needed = item.quantity - existingCount;
        final product = products[item.productId];
        if (needed > 0 &&
            (product?.containerPrice == null ||
                product!.containerPrice! <= 0)) {
          await _showError(
            'A new-container price is not set for ${product?.sizeLabel ?? 'this size'}. Please contact the store or go back and change your order.',
          );
          return;
        }
        newContainerCounts[item.productId] = needed;
      }

      final containerSummary = _containerPurchaseSummary(
        cart.items,
        products,
        newContainerCounts,
      );
      if (containerSummary.isNotEmpty) {
        final confirmed = await showConfirmationDialog(
          context,
          title: 'Add matching containers?',
          message:
              '$containerSummary\n\nContinue with these one-time container purchases?',
          confirmLabel: 'Continue to checkout',
          cancelLabel: 'Go back and change',
        );
        if (!confirmed || !mounted) return;
      }

      final auth = context.read<AuthProvider>();
      final userId = auth.user?.uid ?? auth.profile?.uid;
      if (userId == null) {
        await _showError('Sign in before placing an order.');
        return;
      }
      if (auth.profile != null &&
          auth.user != null &&
          auth.profile!.uid != auth.user!.uid) {
        await _showError(
          'Your account information is out of sync. Sign out, sign back in, and try again.',
        );
        return;
      }

      final order = await orderProvider.createOrder(
        userId: userId,
        cartItems: cart.items,
        newContainerCounts: newContainerCounts,
        fulfillment: _fulfillment,
        paymentMethod: _payment,
        deliveryAddress: _isDelivery ? _fullDeliveryAddress : '',
        recipientName: _name.text,
        recipientPhone: _phone.text,
        deliverySlotId: _deliverySlotId ?? '',
      );
      if (!mounted) return;
      if (order == null) {
        await _showError(
          orderProvider.error ?? 'Could not place the order. Try again.',
        );
        return;
      }
      cart.clear();
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => OrderConfirmationPage(order: order)),
        (route) => route.isFirst,
      );
    } finally {
      if (mounted) setState(() => _placingOrder = false);
    }
  }

  Future<void> _showError(String message) async {
    if (!mounted) return;
    await showAppFeedback(
      context,
      title: 'Unable to place order',
      message: message,
      isError: true,
    );
  }

  Future<void> _confirmLeaveCheckout() async {
    if (_confirmingLeave) return;
    if (_placingOrder) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please wait while your order is being placed.'),
        ),
      );
      return;
    }
    _confirmingLeave = true;
    try {
      final confirmed = await showConfirmationDialog(
        context,
        title: 'Go back from checkout?',
        message: 'Your cart will stay saved, but delivery and container selections will need to be entered again.',
        confirmLabel: 'Go back',
        cancelLabel: 'Stay in checkout',
      );
      if (!confirmed || !mounted) return;
      setState(() => _allowPop = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
    } finally {
      _confirmingLeave = false;
    }
  }

  String _containerPurchaseSummary(
    List<CartItem> cartItems,
    Map<String, Product> products,
    Map<String, int> newContainerCounts,
  ) {
    final lines = <String>[];
    for (final item in cartItems) {
      final count = newContainerCounts[item.productId] ?? 0;
      if (count == 0) continue;
      final product = products[item.productId]!;
      final price = product.containerPrice!;
      lines.add(
        '$count × ${product.containerLabel}${count == 1 ? '' : 's'}'
        ' — ${AppConstants.formatMoney(count * price)}',
      );
    }
    return lines.join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final orderProvider = context.watch<OrderProvider>();
    final slots = context.watch<DeliverySlotProvider>();
    final productProvider = context.watch<ProductProvider>();
    final products = {
      for (final product in productProvider.allProducts) product.id: product,
    };
    final subtotal = cart.items.fold<double>(
      0,
      (sum, item) =>
          sum + (products[item.productId]?.price ?? 0) * item.quantity,
    );
    final containerSubtotal = cart.items.fold<double>(0, (sum, item) {
      final existingCount = _existingContainerCounts[item.productId];
      final missingCount = existingCount == null
          ? 0
          : item.quantity - existingCount;
      final containerPrice = products[item.productId]?.containerPrice ?? 0;
      return sum + missingCount * containerPrice;
    });
    final volumeMilliGallons = cart.items.fold<int>(
      0,
      (total, item) =>
          total +
          (products[item.productId]?.volumeMilliGallons ?? 0) * item.quantity,
    );
    final containerPricingBlocked = cart.items.any((item) {
      final existingCount = _existingContainerCounts[item.productId];
      if (existingCount == null || existingCount == item.quantity) return false;
      final price = products[item.productId]?.containerPrice;
      return price == null || price <= 0;
    });
    final hasUnavailableItem = cart.items.any(
      (item) => products[item.productId]?.isOrderable != true,
    );
    final catalogBlocked =
        productProvider.loading ||
        productProvider.loadError != null ||
        hasUnavailableItem;
    final scheduleBlocked =
        _isDelivery &&
        (slots.loading || slots.error != null || slots.availableSlots.isEmpty);
    final selectedDeliverySlotAvailable = slots.availableSlots.any(
      (slot) => slot.id == _deliverySlotId,
    );
    if (_deliverySlotId != null &&
        !slots.loading &&
        slots.error == null &&
        !selectedDeliverySlotAvailable) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted ||
            !slots.availableSlots.any((slot) => slot.id == _deliverySlotId)) {
          if (mounted) setState(() => _deliverySlotId = null);
        }
      });
    }
    final deliveryFee = Order.calculateDeliveryFee(
      isDelivery: _isDelivery,
      volumeMilliGallons: volumeMilliGallons,
    );

    return PopScope<Object?>(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_allowPop) unawaited(_confirmLeaveCheckout());
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Checkout')),
        body: SafeArea(
          top: false,
          child: cart.items.isEmpty
              ? AppEmptyView(
                  icon: Icons.shopping_cart_outlined,
                  title: 'Your cart is empty',
                  subtitle: 'Add a water refill before checking out.',
                  action: FilledButton(
                    onPressed: () =>
                        Navigator.pushNamed(context, AppRoutes.products),
                    child: const Text('Browse products'),
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Fulfillment',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            SegmentedButton<String>(
                              segments: const [
                                ButtonSegment(
                                  value: 'Pickup',
                                  label: Text('Pickup'),
                                ),
                                ButtonSegment(
                                  value: 'Delivery',
                                  label: Text('Delivery'),
                                ),
                              ],
                              selected: {_fulfillment},
                              onSelectionChanged: (selection) =>
                                  _setFulfillment(selection.first),
                            ),
                            if (productProvider.loading)
                              const _CheckoutNotice(
                                icon: Icons.sync,
                                message: 'Checking product availability...',
                              )
                            else if (productProvider.loadError != null)
                              _CheckoutNotice(
                                icon: Icons.cloud_off_outlined,
                                message: 'Product availability could not be checked. Check your connection and try again.',
                                actionLabel: 'Retry',
                                onAction: productProvider.reload,
                                isError: true,
                              )
                            else if (hasUnavailableItem)
                              _CheckoutNotice(
                                icon: Icons.remove_shopping_cart_outlined,
                                message: 'A cart item is no longer available. Review your cart before placing the order.',
                                actionLabel: 'Review cart',
                                onAction: () => Navigator.pushNamed(
                                  context,
                                  AppRoutes.cart,
                                ),
                                isError: true,
                              ),
                            const SizedBox(height: 20),
                            Text(
                              'Containers',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'For each refill, tell us how many matching containers you already have. Any missing containers are charged as one-time purchases.',
                            ),
                            const SizedBox(height: 8),
                            ...cart.items.map((item) {
                              final product = products[item.productId];
                              if (product == null) {
                                return const _CheckoutNotice(
                                  icon: Icons.error_outline,
                                  message: 'A cart product is unavailable; return to the cart to review it.',
                                  isError: true,
                                );
                              }
                              final existingCount =
                                  _existingContainerCounts[item.productId];
                              final missingCount = existingCount == null
                                  ? 0
                                  : item.quantity - existingCount;
                              final containerPrice = product.containerPrice;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Card(
                                  margin: EdgeInsets.zero,
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${product.sizeLabel} · ${item.quantity} refill${item.quantity == 1 ? '' : 's'}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        DropdownButtonFormField<int>(
                                          key: ValueKey(
                                            'container-count-${item.productId}',
                                          ),
                                          initialValue: existingCount,
                                          isExpanded: true,
                                          decoration: const InputDecoration(
                                            labelText: 'How many matching containers do you have?',
                                            errorMaxLines: 2,
                                          ),
                                          items: List.generate(
                                            item.quantity + 1,
                                            (count) => DropdownMenuItem(
                                              value: count,
                                              child: Text(
                                                '$count ${count == 1 ? 'container' : 'containers'}',
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ),
                                          onChanged: (value) => setState(() {
                                            _existingContainerCounts[item
                                                    .productId] =
                                                value;
                                          }),
                                          validator: (value) => value == null
                                              ? 'Tell us how many matching containers you already have.'
                                              : null,
                                        ),
                                        if (existingCount != null &&
                                            missingCount > 0 &&
                                            (containerPrice == null ||
                                                containerPrice <= 0))
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              top: 8,
                                            ),
                                            child: Text(
                                              'The new-container price for this size is not set. Please ask the store before continuing.',
                                              style: TextStyle(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .error,
                                              ),
                                            ),
                                          )
                                        else if (missingCount > 0 &&
                                            containerPrice != null)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              top: 8,
                                            ),
                                            child: Text(
                                              'Buy $missingCount new ${product.containerLabel}${missingCount == 1 ? '' : 's'} · ${AppConstants.formatMoney(containerPrice)} each · ${AppConstants.formatMoney(missingCount * containerPrice)}',
                                            ),
                                          )
                                        else if (existingCount != null)
                                          const Padding(
                                            padding: EdgeInsets.only(top: 8),
                                            child: Text(
                                              'You have enough matching containers for these refills.',
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }),
                            const SizedBox(height: 16),
                            TextFormField(
                              key: const ValueKey('checkout-contact-name'),
                              controller: _name,
                              maxLength: 80,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: _isDelivery
                                    ? 'Recipient name'
                                    : 'Customer name',
                                counterText: '',
                              ),
                              validator: Validators.fullName,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              key: const ValueKey('checkout-contact-phone'),
                              controller: _phone,
                              maxLength: 24,
                              keyboardType: TextInputType.phone,
                              textInputAction: _isDelivery
                                  ? TextInputAction.next
                                  : TextInputAction.done,
                              decoration: InputDecoration(
                                labelText: _isDelivery
                                    ? 'Recipient phone'
                                    : 'Customer phone',
                                counterText: '',
                              ),
                              validator: Validators.philippineMobile,
                            ),
                            if (_isDelivery) ...[
                              const SizedBox(height: 16),
                              DropdownButtonFormField<String>(
                                initialValue: _deliveryArea,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Delivery area',
                                ),
                                items: _deliveryAreas.keys
                                    .map(
                                      (area) => DropdownMenuItem(
                                        value: area,
                                        child: Text(
                                          area,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(growable: false),
                                onChanged: (value) =>
                                    setState(() => _deliveryArea = value),
                                validator: (value) => value == null
                                    ? 'Choose an available delivery area.'
                                    : null,
                              ),
                              const Padding(
                                padding: EdgeInsets.only(top: 6),
                                child: Text(
                                  'Davao Region, Mindanao',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                key: const ValueKey('delivery-address-field'),
                                controller: _address,
                                maxLength: 120,
                                textCapitalization: TextCapitalization.words,
                                decoration: const InputDecoration(
                                  labelText: 'House number and street',
                                  hintText: 'e.g. 12 Example Street',
                                  helperText: 'Required so the rider can find your exact address.',
                                  counterText: '',
                                ),
                                validator: (value) =>
                                    Validators.requiredText(
                                      value,
                                      label: 'your house number and street',
                                    ) ??
                                    Validators.optionalText(
                                      value,
                                      label: 'House number and street',
                                    ),
                              ),
                              const SizedBox(height: 12),
                              if (slots.loading)
                                const _CheckoutNotice(
                                  icon: Icons.schedule_outlined,
                                  message: 'Checking available delivery schedules...',
                                )
                              else if (slots.error != null)
                                _CheckoutNotice(
                                  icon: Icons.cloud_off_outlined,
                                  message: 'Delivery schedules could not be loaded. Check your connection and try again.',
                                  actionLabel: 'Retry',
                                  onAction: slots.reload,
                                  isError: true,
                                )
                              else if (slots.availableSlots.isEmpty)
                                const _CheckoutNotice(
                                  icon: Icons.event_busy_outlined,
                                  message: 'No future delivery schedules are available. Choose pickup or try again later.',
                                  isError: true,
                                )
                              else
                                DropdownButtonFormField<String>(
                                  key: const ValueKey('delivery-slot-field'),
                                  initialValue: selectedDeliverySlotAvailable
                                      ? _deliverySlotId
                                      : null,
                                  isExpanded: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Delivery schedule',
                                  ),
                                  items: slots.availableSlots
                                      .map(
                                        (slot) => DropdownMenuItem(
                                          value: slot.id,
                                          child: Text(
                                            '${slot.dateLabel} at ${slot.timeLabel} '
                                            '(${slot.availableCount} spots)',
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (value) =>
                                      setState(() => _deliverySlotId = value),
                                  validator: (value) =>
                                      _isDelivery &&
                                          (value == null || value.isEmpty)
                                      ? 'Choose an available delivery schedule.'
                                      : null,
                                ),
                            ],
                            const SizedBox(height: 24),
                            Text(
                              'Payment method',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            Card(
                              margin: EdgeInsets.zero,
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Theme.of(context)
                                      .colorScheme
                                      .secondaryContainer,
                                  child: const Icon(Icons.payments_outlined),
                                ),
                                title: Text(_payment),
                                subtitle: const Text(
                                  'Pay cash when your order is handed over. The order remains unpaid until receipt is confirmed.',
                                ),
                                trailing: Icon(
                                  Icons.check_circle,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            Text(
                              'Summary',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            ...cart.items.map((item) {
                              final product = products[item.productId];
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 2,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${product?.name ?? 'Unavailable product'} x${item.quantity}',
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      AppConstants.formatMoney(
                                        (product?.price ?? 0) * item.quantity,
                                      ),
                                      textAlign: TextAlign.right,
                                    ),
                                  ],
                                ),
                              );
                            }),
                            const Divider(height: 24),
                            AppAmountRow(label: 'Subtotal', amount: subtotal),
                            if (containerSubtotal > 0)
                              AppAmountRow(
                                label: 'New containers',
                                amount: containerSubtotal,
                              ),
                            AppAmountRow(
                              label: 'Delivery fee',
                              amount: deliveryFee,
                            ),
                            if (_isDelivery)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  deliveryFee == 0
                                      ? 'Delivery is free for orders of 3 gallons or more.'
                                      : 'Orders under 3 gallons include a ${AppConstants.formatMoney(AppConstants.deliveryFee)} delivery fee.',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            const SizedBox(height: 4),
                            AppAmountRow(
                              label: 'Total',
                              amount:
                                  subtotal + containerSubtotal + deliveryFee,
                              bold: true,
                            ),
                            const SizedBox(height: 24),
                            FilledButton(
                              onPressed:
                                  _placingOrder ||
                                      orderProvider.submitting ||
                                      catalogBlocked ||
                                      scheduleBlocked ||
                                      containerPricingBlocked
                                  ? null
                                  : _placeOrder,
                              child: orderProvider.submitting
                                  ? const AppButtonSpinner()
                                  : const Text('Place order'),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Final prices are confirmed from the catalog when you place the order.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class _CheckoutNotice extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isError;

  const _CheckoutNotice({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.isError = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final action = actionLabel != null && onAction != null
        ? TextButton(onPressed: onAction, child: Text(actionLabel!))
        : null;
    return Card(
      margin: const EdgeInsets.only(top: 12),
      color: isError ? colors.errorContainer : colors.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final iconWidget = Icon(
              icon,
              color: isError
                  ? colors.onErrorContainer
                  : colors.onSecondaryContainer,
            );
            final messageWidget = Text(message);
            if (constraints.maxWidth < 260) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      iconWidget,
                      const SizedBox(width: 12),
                      Expanded(child: messageWidget),
                    ],
                  ),
                  action == null
                      ? const SizedBox.shrink()
                      : Align(alignment: Alignment.centerRight, child: action),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                iconWidget,
                const SizedBox(width: 12),
                Expanded(child: messageWidget),
                ?action,
              ],
            );
          },
        ),
      ),
    );
  }
}
