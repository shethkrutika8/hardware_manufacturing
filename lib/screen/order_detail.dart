import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:hardware_manufacturing/screen/common_widgets.dart';
import 'package:hardware_manufacturing/screen/firebase_service.dart';

class OrderDetailsPage extends StatelessWidget {
  const OrderDetailsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BluePageScaffold(
      body: Column(
        children: [
          const PageHeading('Order History'),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseService.instance.streamCustomerOrders(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Unable to load orders from Firebase:\n${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final orders = snapshot.data!.docs.toList()
                  ..sort((a, b) {
                    final aDate = a.data()['createdAt'];
                    final bDate = b.data()['createdAt'];
                    if (aDate is Timestamp && bDate is Timestamp) {
                      return bDate.compareTo(aDate);
                    }
                    return 0;
                  });
                if (orders.isEmpty) {
                  return const Center(
                    child: Text(
                      'No orders have been placed yet.',
                      style: TextStyle(color: Colors.white),
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(14),
                  itemCount: orders.length,
                  itemBuilder: (context, index) =>
                      _orderCard(context, orders[index].data()),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _orderCard(BuildContext context, Map<String, dynamic> order) {
    final orderId = (order['orderId'] ?? '').toString();
    final items = order['items'] is List
        ? (order['items'] as List).whereType<Map>().toList()
        : const <Map>[];
    final createdAt = order['createdAt'];
    final date = createdAt is Timestamp
        ? createdAt.toDate().toLocal().toString().split('.').first
        : 'Date pending';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        title: Text(orderId, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(
          '$date  ·  ${order['orderStatus'] ?? 'Processing'}',
          style: const TextStyle(fontSize: 11),
        ),
        trailing: Text(
          formatRupees((order['totalAmount'] as num?)?.toDouble() ?? 0),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text('Delivery address: ${order['deliveryAddress'] ?? ''}'),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: Text('Payment: ${order['paymentMethod'] ?? ''}'),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: Text('Payment status: ${order['paymentStatus'] ?? 'Pending'}'),
          ),
          const Divider(),
          for (final item in items)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text((item['productName'] ?? 'Product').toString()),
              subtitle: Text('Qty: ${item['quantity'] ?? 0}'),
              trailing: Text(
                formatRupees((item['subtotal'] as num?)?.toDouble() ??
                    ((item['price'] as num?)?.toDouble() ?? 0) *
                        ((item['quantity'] as num?)?.toInt() ?? 0)),
              ),
            ),
          const Divider(),
          _summary('Subtotal', order['subtotal']),
          _summary('Tax', order['tax']),
          _summary('Delivery', order['shipping']),
        ],
      ),
    );
  }

  Widget _summary(String label, dynamic value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label),
            Text(formatRupees((value as num?)?.toDouble() ?? 0)),
          ],
        ),
      );
}
