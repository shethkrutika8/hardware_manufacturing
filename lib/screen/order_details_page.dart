import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:hardware_manufacturing/screen/common_widgets.dart';
import 'package:hardware_manufacturing/screen/firebase_service.dart';

class DeliveryOrderDetailsScreen extends StatelessWidget {
  const DeliveryOrderDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final orderId = ModalRoute.of(context)?.settings.arguments as String?;
    if (orderId == null || orderId.isEmpty) {
      return _page(
        context,
        const Center(
          child: Text(
            'Open an assigned order to see its details.',
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseService.instance.streamOrder(orderId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _page(
            context,
            Center(
              child: Text(
                'Unable to load order from Firebase:\n${snapshot.error}',
                style: const TextStyle(color: Colors.white),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return _page(
            context,
            const Center(child: CircularProgressIndicator(color: Colors.white)),
          );
        }
        if (!snapshot.data!.exists) {
          return _page(
            context,
            const Center(
              child: Text(
                'This order is not available to your delivery account.',
                style: TextStyle(color: Colors.white),
              ),
            ),
          );
        }

        final order = snapshot.data!.data()!;
        final items = order['items'] is List
            ? (order['items'] as List).whereType<Map>().toList()
            : const <Map>[];
        return _page(
          context,
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _card(
                child: Column(
                  children: [
                    _row('Order ID', orderId),
                    _row(
                      'Status',
                      (order['orderStatus'] ?? 'Processing').toString(),
                    ),
                    _row('Customer', (order['customerName'] ?? '').toString()),
                    _row('Phone', (order['phone'] ?? '').toString()),
                    _row(
                      'Address',
                      (order['deliveryAddress'] ?? '').toString(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Order Items',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    for (final item in items)
                      _row(
                        (item['productName'] ?? 'Product').toString(),
                        'Qty ${item['quantity'] ?? 0}',
                      ),
                    const Divider(),
                    _row(
                      'Total',
                      formatRupees(
                        (order['totalAmount'] as num?)?.toDouble() ?? 0,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                icon: const Icon(Icons.update),
                label: const Text('Update Delivery Status'),
                onPressed: () => Navigator.pushNamed(
                  context,
                  '/delivery/updates',
                  arguments: orderId,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _page(BuildContext context, Widget body) {
    return Scaffold(
      drawer: const DeliveryDrawer(),
      appBar: AppBar(
        backgroundColor: kAppBarBlue,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Order Details',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: kPageGradient,
        child: SafeArea(child: body),
      ),
    );
  }

  Widget _card({required Widget child}) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
    ),
    child: child,
  );

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(label, style: const TextStyle(color: Colors.grey)),
        ),
        Expanded(child: Text(value)),
      ],
    ),
  );
}
