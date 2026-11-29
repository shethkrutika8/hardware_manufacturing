import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:hardware_manufacturing/screen/common_widgets.dart';
import 'package:hardware_manufacturing/screen/firebase_service.dart';
import 'package:hardware_manufacturing/screen/panel_scaffold.dart';

class OrderDetailsAdminPage extends StatelessWidget {
  const OrderDetailsAdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    final orderId = ModalRoute.of(context)?.settings.arguments as String?;
    if (orderId == null || orderId.isEmpty) {
      return const PanelPage(
        title: 'Order Details',
        drawer: AdminDrawer(),
        children: [Text('Select an order to view its Firebase details.')],
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseService.instance.streamOrder(orderId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return PanelPage(
            title: 'Order Details',
            drawer: const AdminDrawer(),
            children: [
              Text('Unable to load this order from Firebase: ${snapshot.error}'),
            ],
          );
        }
        if (!snapshot.hasData) {
          return const PanelPage(
            title: 'Order Details',
            drawer: AdminDrawer(),
            children: [Center(child: CircularProgressIndicator())],
          );
        }
        if (!snapshot.data!.exists) {
          return const PanelPage(
            title: 'Order Details',
            drawer: AdminDrawer(),
            children: [Text('This order no longer exists.')],
          );
        }

        final order = snapshot.data!.data()!;
        final items = order['items'] is List
            ? (order['items'] as List).whereType<Map>().toList()
            : const <Map>[];
        final status =
            (order['orderStatus'] ?? order['status'] ?? 'Processing').toString();

        return PanelPage(
          title: 'Order Details',
          drawer: const AdminDrawer(),
          children: [
            _infoRow('Order ID', orderId),
            _infoRow(
              'Customer',
              (order['customerName'] ?? 'Customer').toString(),
            ),
            _infoRow('Status', status),
            _infoRow(
              'Amount',
              formatRupees(
                (order['totalAmount'] as num?)?.toDouble() ?? 0,
              ),
            ),
            _infoRow(
              'Delivery Address',
              (order['deliveryAddress'] ?? '').toString(),
            ),
            _infoRow('Payment', (order['paymentMethod'] ?? '').toString()),
            for (final item in items)
              _infoRow(
                (item['productName'] ?? 'Product').toString(),
                'Qty ${item['quantity'] ?? 0} · ${formatRupees((item['subtotal'] as num?)?.toDouble() ?? 0)}',
              ),
            DropdownButtonFormField<String>(
              initialValue: status,
              decoration: const InputDecoration(labelText: 'Update status'),
              items: const [
                DropdownMenuItem(value: 'Processing', child: Text('Processing')),
                DropdownMenuItem(value: 'Shipped', child: Text('Shipped')),
                DropdownMenuItem(value: 'Delivered', child: Text('Delivered')),
                DropdownMenuItem(value: 'Cancelled', child: Text('Cancelled')),
              ],
              onChanged: (newStatus) async {
                if (newStatus == null || newStatus == status) return;
                try {
                  await FirebaseService.instance.updateOrderStatus(
                    orderId,
                    newStatus,
                  );
                } catch (error) {
                  if (context.mounted) {
                    showFirebaseOperationError(context, error);
                  }
                }
              },
            ),
          ],
        );
      },
    );
  }

  Widget _infoRow(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Text(label, style: const TextStyle(color: Colors.white70)),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
