import 'package:material_ui/material_ui.dart';

import 'package:aquera/app/app_constants.dart';
import 'package:aquera/app/app_widgets.dart';
import 'package:aquera/core/models/order.dart';

class OrderConfirmationPage extends StatelessWidget {
  final Order order;

  const OrderConfirmationPage({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order placed'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Icon(
                  Icons.check_circle,
                  size: 64,
                  color: Colors.green.shade700,
                ),
                const SizedBox(height: 16),
                Text(
                  'Thank you!',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 20),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        AppDetailRow(
                          label: 'Order ID',
                          value: order.id,
                          labelWidth: 100,
                          valueWeight: FontWeight.w600,
                        ),
                        AppDetailRow(
                          label: 'Order date',
                          value: order.createdLabel.isEmpty
                              ? 'Just now'
                              : order.createdLabel,
                          labelWidth: 100,
                          valueWeight: FontWeight.w600,
                        ),
                        AppDetailRow(
                          label: 'Status',
                          value: order.displayStatus,
                          labelWidth: 100,
                          valueWeight: FontWeight.w600,
                        ),
                        AppDetailRow(
                          label: 'Payment',
                          value:
                              '${order.paymentMethod} (${order.paymentStatus})',
                          labelWidth: 100,
                          valueWeight: FontWeight.w600,
                        ),
                        AppDetailRow(
                          label: 'Fulfillment',
                          value: order.fulfillment,
                          labelWidth: 100,
                          valueWeight: FontWeight.w600,
                        ),
                        AppDetailRow(
                          label: 'Total',
                          value: AppConstants.formatMoney(order.total),
                          labelWidth: 100,
                          valueWeight: FontWeight.w700,
                        ),
                      ],
                    ),
                  ),
                ),
                if (order.paymentStatus == 'Unpaid') ...[
                  const SizedBox(height: 16),
                  const Card(
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      leading: Icon(Icons.info_outline),
                      title: Text('Cash is due at handover'),
                      subtitle: Text(
                        'Your payment will be marked paid after the administrator confirms receipt.',
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () =>
                      Navigator.popUntil(context, (route) => route.isFirst),
                  child: const Text('Back to home'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
