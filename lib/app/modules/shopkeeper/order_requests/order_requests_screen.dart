import 'package:shopfinder/app/widgets/stable_network_image.dart';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/order_request_model.dart';
import 'order_requests_controller.dart';

class OrderRequestsScreen extends GetView<OrderRequestsController> {
  const OrderRequestsScreen({super.key});
  static const statuses = ['all','confirmed','preparing','ready','out_for_delivery','completed','cancelled'];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Order requests')),
    /*body: Column(children: [
      SizedBox(height: 52, child: Obx(() => ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        scrollDirection: Axis.horizontal,
        itemCount: statuses.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final value = statuses[i];
          return ChoiceChip(
            label: Text(value == 'all' ? 'All' : OrderRequestsController.label(value)),
            selected: controller.selectedStatus.value == value,
            onSelected: (_) => controller.selectedStatus.value = value,
          );
        },
      ))),
     /* Expanded(child: Obx(() {
        controller.selectedStatus.value;
        return
          StreamBuilder<List<OrderRequestModel>>(
          stream: controller.orders,
          builder: (_, snapshot) {
            if (snapshot.hasError) return Center(child: Text('Unable to load orders: ${snapshot.error}'));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final orders = snapshot.data!;
            if (orders.isEmpty) return const Center(child: Text('No orders in this section.'));
            return ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: orders.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _OrderCard(order: orders[i], controller: controller),
            );
          },
        );
      })),*/
      Expanded(
        child: Obx(() {
          final selectedStatus = controller.selectedStatus.value;

          return StreamBuilder<List<OrderRequestModel>>(
            stream: controller.orders,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'Unable to load orders: ${snapshot.error}',
                  ),
                );
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final allOrders =
                  snapshot.data ?? const <OrderRequestModel>[];

              final filteredOrders = selectedStatus == 'all'
                  ? allOrders
                  : allOrders
                  .where(
                    (order) => order.status == selectedStatus,
              )
                  .toList();

              if (filteredOrders.isEmpty) {
                return const Center(
                  child: Text('No orders in this section.'),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: filteredOrders.length,
                separatorBuilder: (_, __) =>
                const SizedBox(height: 10),
                itemBuilder: (_, index) {
                  return _OrderCard(
                    order: filteredOrders[index],
                    controller: controller,
                  );
                },
              );
            },
          );
        }),
      ),
    ]),*/
    body: Obx(() {
      final selectedStatus = controller.selectedStatus.value;

      return Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              scrollDirection: Axis.horizontal,
              itemCount: statuses.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, index) {
                final value = statuses[index];

                return ChoiceChip(
                  label: Text(
                    value == 'all'
                        ? 'All'
                        : OrderRequestsController.label(value),
                  ),
                  selected: selectedStatus == value,
                  onSelected: (_) {
                    controller.selectedStatus.value = value;
                  },
                );
              },
            ),
          ),
          Expanded(
            child: StreamBuilder<List<OrderRequestModel>>(
              stream: controller.orders,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Unable to load orders: ${snapshot.error}',
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final allOrders =
                    snapshot.data ?? const <OrderRequestModel>[];

                final filteredOrders = selectedStatus == 'all'
                    ? allOrders
                    : allOrders
                    .where(
                      (order) => order.status == selectedStatus,
                )
                    .toList();

                if (filteredOrders.isEmpty) {
                  return const Center(
                    child: Text('No orders in this section.'),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: filteredOrders.length,
                  separatorBuilder: (_, __) =>
                  const SizedBox(height: 10),
                  itemBuilder: (_, index) {
                    return _OrderCard(
                      order: filteredOrders[index],
                      controller: controller,
                    );
                  },
                );
              },
            ),
          ),
        ],
      );
    }),
  );
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.controller});
  final OrderRequestModel order;
  final OrderRequestsController controller;

  @override
  Widget build(BuildContext context) {
    final next = OrderRequestsController.nextStatuses(order.status);
    return Card(child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          ClipRRect(borderRadius: BorderRadius.circular(8), child: CachedNetworkImage(
            imageUrl: order.productImage ?? '', width: 58, height: 58, fit: BoxFit.cover,
            errorWidget: (_, __, ___) => const SizedBox(width: 58, height: 58, child: Icon(Icons.image_outlined)),
          )),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(order.productName, style: const TextStyle(fontWeight: FontWeight.w700)),
            Text('Qty ${order.quantity} • ${order.fulfilmentMethod.replaceAll('_', ' ')}'),
            Text(OrderRequestsController.label(order.status), style: const TextStyle(fontWeight: FontWeight.w600)),
          ])),
        ]),
        if (order.customerMessage?.trim().isNotEmpty == true) ...[
          const SizedBox(height: 8), Text('Customer: ${order.customerMessage}'),
        ],
        if (order.shopMessage?.trim().isNotEmpty == true) ...[
          const SizedBox(height: 6), Text('Your update: ${order.shopMessage}'),
        ],
        if (next.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: next.map((status) =>
            status == 'cancelled'
              ? OutlinedButton(onPressed: () => _update(context, status), child: Text(OrderRequestsController.label(status)))
              : FilledButton(onPressed: () => _update(context, status), child: Text(OrderRequestsController.label(status)))
          ).toList()),
        ],
      ]),
    ));
  }

  Future<void> _update(BuildContext context, String status) async {
    final text = TextEditingController(text: order.shopMessage ?? '');
    final message = await showDialog<String>(context: context, builder: (_) => AlertDialog(
      title: Text('Mark ${OrderRequestsController.label(status)}'),
      content: TextField(controller: text, maxLines: 3, decoration: const InputDecoration(labelText: 'Customer message (optional)')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Back')),
        FilledButton(onPressed: () => Navigator.pop(context, text.text), child: const Text('Update')),
      ],
    ));
    if (message == null) return;
    try {
      await controller.updateStatus(order, status, message: message);
      Get.snackbar('Order updated', 'The customer has been notified.');
    } catch (e) {
      Get.snackbar('Unable to update', e.toString());
    }
  }
}
