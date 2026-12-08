import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:aquera/app/admin_navigation_bar.dart';
import 'package:aquera/app/routes.dart';
import 'package:aquera/core/models/cash_payment_audit.dart';
import 'package:aquera/core/models/order.dart';
import 'package:aquera/features/admin/admin_order_badge.dart';
import 'package:aquera/features/admin/admin_order_provider.dart';

class AdminTransactionsPage extends StatefulWidget {
  const AdminTransactionsPage({super.key});

  @override
  State<AdminTransactionsPage> createState() => _AdminTransactionsPageState();
}

class _AdminTransactionsPageState extends State<AdminTransactionsPage> {
  late Stream<List<Order>> _orders;
  String _query = '';
  String _paymentStatus = 'All';
  final Set<String> _expandedAuditOrderIds = {};
  final Map<String, Future<CashPaymentAudit?>> _paymentAuditRequests = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _orders = context.read<AdminOrderProvider>().watchOrders();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Transaction records')),
      bottomNavigationBar: const AdminNavigationBar(selectedIndex: 2),
      body: StreamBuilder<List<Order>>(
        stream: _orders,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_outlined, size: 40),
                    const SizedBox(height: 12),
                    const Text(
                      'Transaction records could not be loaded. Check your connection and try again.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _retry,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final orders = snapshot.data!;
          final recognizedSales = orders
              .where(
                (order) =>
                    order.status == OrderStatus.delivered &&
                    order.paymentStatus == 'Paid',
              )
              .fold<double>(0, (total, order) => total + order.paidAmount);
          final filteredOrders = orders.where(_matchesFilters).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  children: [
                    KeyedSubtree(
                      key: const ValueKey('recognized-sales-metric'),
                      child: _MetricCard(
                        label: 'Recognized sales',
                        value: 'PHP ${recognizedSales.toStringAsFixed(2)}',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _MetricCard(
                            label: 'Paid orders',
                            value:
                                '${orders.where((order) => order.paymentStatus == 'Paid').length}',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _MetricCard(
                            label: 'Unpaid orders',
                            value:
                                '${orders.where((order) => order.paymentStatus == 'Unpaid').length}',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const ValueKey('transaction-search'),
                      onChanged: (value) =>
                          setState(() => _query = value.trim().toLowerCase()),
                      decoration: const InputDecoration(
                        labelText: 'Search order or customer',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      key: const ValueKey('transaction-payment-filter'),
                      initialValue: _paymentStatus,
                      decoration: const InputDecoration(
                        labelText: 'Filter by payment status',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'All', child: Text('All')),
                        DropdownMenuItem(value: 'Paid', child: Text('Paid')),
                        DropdownMenuItem(
                          value: 'Unpaid',
                          child: Text('Unpaid'),
                        ),
                      ],
                      onChanged: (value) =>
                          setState(() => _paymentStatus = value ?? 'All'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: filteredOrders.isEmpty
                    ? Center(
                        child: Text(
                          orders.isEmpty
                              ? 'No transaction records yet.'
                              : 'No records match your filters.',
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                        itemCount: filteredOrders.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 4),
                        itemBuilder: (context, index) {
                          final order = filteredOrders[index];
                          final amount = order.paymentStatus == 'Paid'
                              ? order.paidAmount
                              : order.total;
                          final amountLabel = order.paymentStatus == 'Paid'
                              ? 'Paid'
                              : 'Due';
                          final customerLabel = order.recipientName.isEmpty
                              ? 'Customer ${order.userId}'
                              : order.recipientName;
                          final auditExpanded = _expandedAuditOrderIds.contains(
                            order.id,
                          );
                          return Card(
                            child: Column(
                              children: [
                                ListTile(
                                  title: Text(order.id),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        customerLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        children: [
                                          AdminOrderBadge.fulfillment(
                                            order.fulfillment,
                                          ),
                                          AdminOrderBadge.status(order),
                                          AdminOrderBadge.paymentStatus(
                                            order.paymentStatus,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${order.paymentMethod}'
                                        '${order.createdLabel.isEmpty ? '' : ' · ${order.createdLabel}'}',
                                      ),
                                    ],
                                  ),
                                  trailing: SizedBox(
                                    width: 112,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          amountLabel,
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall,
                                        ),
                                        Text(
                                          'PHP ${amount.toStringAsFixed(2)}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.end,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  onTap: () => Navigator.pushNamed(
                                    context,
                                    AppRoutes.adminOrderDetail,
                                    arguments: order.id,
                                  ),
                                ),
                                if (order.paymentStatus == 'Paid') ...[
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton.icon(
                                      key: ValueKey(
                                        'payment-audit-toggle-${order.id}',
                                      ),
                                      onPressed: () =>
                                          _togglePaymentAudit(order),
                                      icon: Icon(
                                        auditExpanded
                                            ? Icons.expand_less
                                            : Icons.receipt_long_outlined,
                                      ),
                                      label: Text(
                                        auditExpanded
                                            ? 'Hide payment audit'
                                            : 'View payment audit',
                                      ),
                                    ),
                                  ),
                                  if (auditExpanded)
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        0,
                                        16,
                                        16,
                                      ),
                                      child: _paymentAuditDetails(order),
                                    ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  bool _matchesFilters(Order order) {
    if (_paymentStatus != 'All' && order.paymentStatus != _paymentStatus) {
      return false;
    }
    if (_query.isEmpty) return true;
    return order.id.toLowerCase().contains(_query) ||
        order.userId.toLowerCase().contains(_query) ||
        order.recipientName.toLowerCase().contains(_query) ||
        order.paymentMethod.toLowerCase().contains(_query);
  }

  Widget _paymentAuditDetails(Order order) {
    if (order.lastPaymentActionId.isEmpty) {
      return const Align(
        alignment: Alignment.centerLeft,
        child: Text('Payment audit reference is unavailable for this order.'),
      );
    }

    final requestKey = '${order.id}:${order.lastPaymentActionId}';
    final request = _paymentAuditRequests.putIfAbsent(
      requestKey,
      () => context.read<AdminOrderProvider>().getCashPaymentAudit(
        order.lastPaymentActionId,
      ),
    );
    return FutureBuilder<CashPaymentAudit?>(
      key: ValueKey('payment-audit-details-${order.id}'),
      future: request,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Row(
            children: [
              const Expanded(
                child: Text('Payment audit details could not be loaded.'),
              ),
              TextButton(
                onPressed: () => _retryPaymentAudit(order, requestKey),
                child: const Text('Retry'),
              ),
            ],
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const Align(
            alignment: Alignment.centerLeft,
            child: CircularProgressIndicator(),
          );
        }
        final audit = snapshot.data;
        if (audit == null || audit.orderId != order.id) {
          return const Align(
            alignment: Alignment.centerLeft,
            child: Text('Payment audit record is unavailable.'),
          );
        }

        final localTime = audit.createdAt?.toLocal();
        final recordedAt = localTime == null
            ? 'Timestamp unavailable'
            : '${MaterialLocalizations.of(context).formatFullDate(localTime)} '
                  'at ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(localTime))}';
        return Align(
          alignment: Alignment.centerLeft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Amount received: PHP ${audit.amount.toStringAsFixed(2)}'),
              Text('Confirmed by admin: ${audit.adminUid}'),
              Text('Recorded: $recordedAt'),
            ],
          ),
        );
      },
    );
  }

  void _togglePaymentAudit(Order order) {
    setState(() {
      if (!_expandedAuditOrderIds.add(order.id)) {
        _expandedAuditOrderIds.remove(order.id);
      }
    });
  }

  void _retryPaymentAudit(Order order, String requestKey) {
    setState(() {
      _paymentAuditRequests[requestKey] = context
          .read<AdminOrderProvider>()
          .getCashPaymentAudit(order.lastPaymentActionId);
    });
  }

  void _retry() {
    setState(() {
      _orders = context.read<AdminOrderProvider>().watchOrders();
    });
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;

  const _MetricCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    ),
  );
}
