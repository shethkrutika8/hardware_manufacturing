import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:hardware_manufacturing/screen/common_widgets.dart';
import 'package:hardware_manufacturing/screen/firebase_service.dart';
import 'package:hardware_manufacturing/screen/panel_scaffold.dart';
import 'package:hardware_manufacturing/screen/product_model.dart';

class AdminReportsPage extends StatelessWidget {
  const AdminReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseService.instance.streamAllOrders(),
      builder: (context, ordersSnapshot) {
        return StreamBuilder<List<Product>>(
          stream: FirebaseService.instance.streamProducts(),
          builder: (context, productsSnapshot) {
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseService.instance.streamAllUsers(),
              builder: (context, usersSnapshot) {
                final error = ordersSnapshot.error ??
                    productsSnapshot.error ??
                    usersSnapshot.error;
                if (error != null) {
                  return PanelPage(
                    title: 'Reports',
                    drawer: const AdminDrawer(),
                    children: [Text('Unable to load reports: $error')],
                  );
                }
                if (!ordersSnapshot.hasData ||
                    !productsSnapshot.hasData ||
                    !usersSnapshot.hasData) {
                  return const PanelPage(
                    title: 'Reports',
                    drawer: AdminDrawer(),
                    children: [Center(child: CircularProgressIndicator())],
                  );
                }

                final orders = ordersSnapshot.data!.docs;
                final products = productsSnapshot.data!;
                final users = usersSnapshot.data!.docs;
                final orderValue = orders.fold<double>(
                  0,
                  (total, order) =>
                      total +
                      ((order.data()['totalAmount'] as num?)?.toDouble() ?? 0),
                );
                final pendingCount = orders.where((order) {
                  final data = order.data();
                  return (data['orderStatus'] ?? data['status']) ==
                      'Processing';
                }).length;
                final customerCount = users
                    .where((user) => user.data()['role'] == 'Customer')
                    .length;

                return PanelPage(
                  title: 'Reports',
                  drawer: const AdminDrawer(),
                  children: [
                    _reportCard(
                      'Total order value (payment not processed)',
                      formatRupees(orderValue),
                      Icons.trending_up,
                    ),
                    const SizedBox(height: 16),
                    _reportCard(
                      'Total Orders',
                      '${orders.length}',
                      Icons.receipt_long,
                    ),
                    const SizedBox(height: 16),
                    _reportCard(
                      'Total Products',
                      '${products.length}',
                      Icons.inventory_2,
                    ),
                    const SizedBox(height: 16),
                    _reportCard(
                      'Total Customers',
                      '$customerCount',
                      Icons.people,
                    ),
                    const SizedBox(height: 16),
                    _reportCard(
                      'Processing Orders',
                      '$pendingCount',
                      Icons.hourglass_empty,
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _reportCard(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Colors.white, fontSize: 15),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
