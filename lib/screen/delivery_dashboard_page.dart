import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:hardware_manufacturing/screen/common_widgets.dart';
import 'package:hardware_manufacturing/screen/firebase_service.dart';

class DeliveryDashboardPage extends StatelessWidget {
  const DeliveryDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseService.instance.streamAssignedOrders(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Text(
                'Unable to load assigned orders from Firebase:\n${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final orders = snapshot.data!.docs;
        final processing = orders.where((order) {
          final data = order.data();
          final status = data['orderStatus'] ?? data['status'];
          return status == 'Processing' || status == 'In Progress';
        }).length;
        final shipped = orders.where((order) {
          final data = order.data();
          return (data['orderStatus'] ?? data['status']) == 'Shipped';
        }).length;
        final delivered = orders.where((order) {
          final data = order.data();
          return (data['orderStatus'] ?? data['status']) == 'Delivered';
        }).length;

        return Scaffold(
          drawer: const DeliveryDrawer(),
          appBar: AppBar(
            backgroundColor: kAppBarBlue,
            elevation: 0,
            centerTitle: true,
            title: const Text(
              'Delivery Dashboard',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.notifications_none),
                tooltip: 'Notifications',
                onPressed: () =>
                    Navigator.pushNamed(context, '/delivery/notifications'),
              ),
            ],
          ),
          body: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: kPageGradient,
            child: SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Center(child: BuildTechLogo(width: 180, height: 60)),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      _statCard('Assigned', orders.length, Icons.assignment),
                      const SizedBox(width: 10),
                      _statCard(
                        'In progress',
                        processing + shipped,
                        Icons.local_shipping,
                      ),
                      const SizedBox(width: 10),
                      _statCard(
                        'Delivered',
                        delivered,
                        Icons.check_circle_outline,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Assigned Orders',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pushNamed(
                          context,
                          '/delivery/assigned-orders',
                        ),
                        child: const Text('View all'),
                      ),
                    ],
                  ),
                  if (orders.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'No orders have been assigned to your account.',
                        style: TextStyle(color: Colors.white70),
                      ),
                    )
                  else
                    for (final order in orders.take(5))
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.receipt_long),
                          title: Text(
                            (order.data()['orderId'] ?? order.id).toString(),
                          ),
                          subtitle: Text(
                            (order.data()['orderStatus'] ?? 'Processing')
                                .toString(),
                          ),
                          trailing: const Icon(Icons.arrow_forward_ios),
                          onTap: () => Navigator.pushNamed(
                            context,
                            '/delivery/order-details',
                            arguments: (order.data()['orderId'] ?? order.id)
                                .toString(),
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _statCard(String title, int value, IconData icon) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: const Color(0xff365d7b)),
          const SizedBox(height: 6),
          Text(
            '$value',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 10),
          ),
        ],
      ),
    ),
  );
}
