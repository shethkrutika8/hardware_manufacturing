import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:hardware_manufacturing/screen/common_widgets.dart';
import 'package:hardware_manufacturing/screen/firebase_service.dart';

class DeliveryUpdatesPage extends StatefulWidget {
  const DeliveryUpdatesPage({super.key});

  @override
  State<DeliveryUpdatesPage> createState() => _DeliveryUpdatesPageState();
}

class _DeliveryUpdatesPageState extends State<DeliveryUpdatesPage> {
  bool _isUpdating = false;

  @override
  Widget build(BuildContext context) {
    final orderId = ModalRoute.of(context)?.settings.arguments as String?;
    return Scaffold(
      drawer: const DeliveryDrawer(),
      appBar: AppBar(
        backgroundColor: kAppBarBlue,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Delivery Updates',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: kPageGradient,
        child: SafeArea(
          child: orderId == null || orderId.isEmpty
              ? _assignedOrders()
              : _orderStatus(orderId),
        ),
      ),
    );
  }

  Widget _assignedOrders() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseService.instance.streamAssignedOrders(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Unable to load assigned orders:\n${snapshot.error}',
              style: const TextStyle(color: Colors.white),
              textAlign: TextAlign.center,
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.white),
          );
        }
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return const Center(
            child: Text(
              'No orders have been assigned to you.',
              style: TextStyle(color: Colors.white),
            ),
          );
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Select an assigned order',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 12),
            for (final doc in docs)
              Card(
                child: ListTile(
                  title: Text((doc.data()['orderId'] ?? doc.id).toString()),
                  subtitle: Text(
                    (doc.data()['orderStatus'] ?? 'Processing').toString(),
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () => Navigator.pushNamed(
                    context,
                    '/delivery/updates',
                    arguments: doc.id,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _orderStatus(String orderId) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseService.instance.streamOrder(orderId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Unable to load order:\n${snapshot.error}',
              style: const TextStyle(color: Colors.white),
              textAlign: TextAlign.center,
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.white),
          );
        }
        if (!snapshot.data!.exists) {
          return const Center(
            child: Text(
              'This order is not assigned to your account.',
              style: TextStyle(color: Colors.white),
            ),
          );
        }

        final status =
            (snapshot.data!.data()?['orderStatus'] ??
                    snapshot.data!.data()?['status'] ??
                    'Processing')
                .toString();
        final nextStatus = status == 'Processing'
            ? 'Shipped'
            : status == 'Shipped'
            ? 'Delivered'
            : null;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Order $orderId',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Card(
              child: ListTile(
                leading: const Icon(Icons.local_shipping_outlined),
                title: const Text('Current delivery status'),
                subtitle: Text(status),
              ),
            ),
            const SizedBox(height: 20),
            if (nextStatus != null)
              ElevatedButton.icon(
                icon: const Icon(Icons.update),
                label: Text(
                  _isUpdating ? 'Updating...' : 'Mark as $nextStatus',
                ),
                onPressed: _isUpdating
                    ? null
                    : () => _updateStatus(orderId, nextStatus),
              )
            else
              const Text(
                'This order is complete.',
                style: TextStyle(color: Colors.white),
              ),
          ],
        );
      },
    );
  }

  Future<void> _updateStatus(String orderId, String status) async {
    setState(() => _isUpdating = true);
    try {
      await FirebaseService.instance.updateOrderStatus(orderId, status);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Order status saved as $status.')),
        );
      }
    } catch (error) {
      if (mounted) showFirebaseOperationError(context, error);
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }
}
