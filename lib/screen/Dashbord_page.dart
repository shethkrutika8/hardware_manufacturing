import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:hardware_manufacturing/screen/common_widgets.dart';
import 'package:hardware_manufacturing/screen/firebase_service.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseService.instance.streamAllOrders(),
      builder: (context, ordersSnapshot) {
        return StreamBuilder(
          stream: FirebaseService.instance.streamProducts(),
          builder: (context, productsSnapshot) {
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseService.instance.streamAllUsers(),
              builder: (context, usersSnapshot) {
                final error = ordersSnapshot.error ??
                    productsSnapshot.error ??
                    usersSnapshot.error;
                if (error != null) {
                  return Scaffold(
                    body: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Unable to load dashboard data from Firebase:\n$error',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  );
                }
                if (!ordersSnapshot.hasData ||
                    !productsSnapshot.hasData ||
                    !usersSnapshot.hasData) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }

                final orders = ordersSnapshot.data!.docs;
                final products = productsSnapshot.data!;
                final users = usersSnapshot.data!.docs;
                final pendingCount = orders.where((order) {
                  final status = (order.data()['orderStatus'] ??
                          order.data()['status'] ??
                          'Processing')
                      .toString();
                  return status == 'Processing';
                }).length;
                final orderValue = orders.fold<double>(
                  0,
                  (total, order) =>
                      total +
                      ((order.data()['totalAmount'] as num?)?.toDouble() ?? 0),
                );
                final recentOrders = orders.take(5).toList();

                return Scaffold(
                  drawer: const AdminDrawer(),
                  appBar: AppBar(
                    backgroundColor: kAppBarBlue,
                    elevation: 0,
                    centerTitle: true,
                    title: const Text(
                      'Dashboard',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    actions: [
                      IconButton(
                        icon: const Icon(Icons.notifications_none),
                        tooltip: 'Notifications',
                        onPressed: () => Navigator.pushNamed(
                          context,
                          '/admin/notifications',
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.account_circle_outlined),
                        tooltip: 'Admin Profile',
                        onPressed: () => Navigator.pushNamed(
                          context,
                          '/admin/profile',
                        ),
                      ),
                    ],
                  ),
                  body: Container(
                    width: double.infinity,
                    height: double.infinity,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF619DCA), Color(0xFF355D7C)],
                      ),
                    ),
                    child: SafeArea(
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          const Center(
                            child: BuildTechLogo(width: 180, height: 60),
                          ),
                          const SizedBox(height: 20),
                          GridView.count(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            crossAxisCount: 2,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 14,
                            childAspectRatio: 1.15,
                            children: [
                              _StatCard(
                                title: 'Total Products',
                                value: '${products.length}',
                                icon: Icons.inventory_2,
                                route: '/admin/products',
                              ),
                              _StatCard(
                                title: 'Total Orders',
                                value: '${orders.length}',
                                icon: Icons.receipt_long,
                                route: '/admin/inventory',
                              ),
                              _StatCard(
                                title: 'Customers',
                                value: '${users.where((user) => user.data()['role'] == 'Customer').length}',
                                icon: Icons.people,
                                route: '/admin/customers',
                              ),
                              _StatCard(
                                title: 'Order Value',
                                value: formatRupees(orderValue),
                                icon: Icons.currency_rupee,
                                route: '/admin/reports',
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          const Text(
                            'Quick Actions',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _quickAction(
                            context,
                            icon: Icons.add_circle_outline,
                            label: 'Add Product',
                            route: '/admin/add-product',
                          ),
                          const SizedBox(height: 10),
                          _quickAction(
                            context,
                            icon: Icons.assignment_turned_in_outlined,
                            label: 'Assign Orders',
                            route: '/admin/assign-orders',
                          ),
                          const SizedBox(height: 10),
                          _quickAction(
                            context,
                            icon: Icons.warehouse_outlined,
                            label: 'Inventory & Orders',
                            route: '/admin/inventory',
                          ),
                          const SizedBox(height: 22),
                          const Text(
                            'Orders Summary',
                            style: TextStyle(color: Colors.white, fontSize: 17),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Processing orders: $pendingCount'),
                                Text('Total order value: ${formatRupees(orderValue)}'),
                              ],
                            ),
                          ),
                          const SizedBox(height: 22),
                          const Text(
                            'Recent Orders',
                            style: TextStyle(color: Colors.white, fontSize: 17),
                          ),
                          const SizedBox(height: 10),
                          if (recentOrders.isEmpty)
                            const Text(
                              'No orders have been placed.',
                              style: TextStyle(color: Colors.white70),
                            )
                          else
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                children: [
                                  for (int i = 0; i < recentOrders.length; i++) ...[
                                    if (i > 0) const Divider(height: 1),
                                    _orderRow(
                                      context,
                                      recentOrders[i].id,
                                      (recentOrders[i].data()['totalAmount']
                                                  as num?)
                                              ?.toDouble() ??
                                          0,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _quickAction(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String route,
  }) {
    return InkWell(
      onTap: () => Navigator.pushNamed(context, route),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white54),
          ],
        ),
      ),
    );
  }

  Widget _orderRow(BuildContext context, String orderId, double amount) {
    return ListTile(
      leading: const Icon(Icons.receipt_long, color: Color(0xFF355D7C)),
      title: Text(orderId),
      trailing: Text(formatRupees(amount)),
      onTap: () => Navigator.pushNamed(
        context,
        '/admin/order-details',
        arguments: orderId,
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.route,
  });

  final String title;
  final String value;
  final IconData icon;
  final String route;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.pushNamed(context, route),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 28, color: const Color(0xFF355D7C)),
            const SizedBox(height: 10),
            Text(title, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}
