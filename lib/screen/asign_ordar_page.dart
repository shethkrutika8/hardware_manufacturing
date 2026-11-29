import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:hardware_manufacturing/screen/common_widgets.dart';
import 'package:hardware_manufacturing/screen/firebase_service.dart';

class AssignOrdersPage extends StatefulWidget {
  const AssignOrdersPage({super.key});

  @override
  State<AssignOrdersPage> createState() => _AssignOrdersPageState();
}

class _AssignOrdersPageState extends State<AssignOrdersPage> {
  String selectedFilter = 'All';
  final List<String> filters = ['All', 'In Progress', 'Upcoming'];

  @override
  Widget build(BuildContext context) {
    final isAdmin =
        ModalRoute.of(context)?.settings.name == '/admin/assign-orders';
    final orders = isAdmin
        ? FirebaseService.instance.streamAllOrders()
        : FirebaseService.instance.streamAssignedOrders();

    return Scaffold(
      drawer: isAdmin ? const AdminDrawer() : const DeliveryDrawer(),
      appBar: AppBar(
        backgroundColor: kAppBarBlue,
        elevation: 0,
        centerTitle: true,
        title: Text(
          isAdmin ? 'Assign Orders' : 'Assigned Orders',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF66A3D1), Color(0xFF365D7B)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: filters.map((filter) {
                    final selected = selectedFilter == filter;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => selectedFilter = filter),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: selected
                                ? const Color(0xFFD1D970)
                                : Colors.white.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            filter,
                            style: TextStyle(
                              color: selected
                                  ? const Color(0xFF444400)
                                  : Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: orders,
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
                      return const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      );
                    }
                    final docs = snapshot.data!.docs.where((doc) {
                      final status = (doc.data()['orderStatus'] ??
                              doc.data()['status'] ??
                              'Processing')
                          .toString();
                      if (selectedFilter == 'In Progress') {
                        return status == 'Shipped';
                      }
                      if (selectedFilter == 'Upcoming') {
                        return status == 'Processing';
                      }
                      return true;
                    }).toList();
                    if (docs.isEmpty) {
                      return const Center(
                        child: Text(
                          'No matching Firebase orders.',
                          style: TextStyle(color: Colors.white70, fontSize: 15),
                        ),
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      itemCount: docs.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 12),
                      itemBuilder: (context, index) =>
                          _buildOrderCard(context, docs[index], isAdmin),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrderCard(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> order,
    bool isAdmin,
  ) {
    final data = order.data();
    final status =
        (data['orderStatus'] ?? data['status'] ?? 'Processing').toString();
    final orderId = (data['orderId'] ?? order.id).toString();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => Navigator.pushNamed(
                context,
                isAdmin ? '/admin/order-details' : '/delivery/order-details',
                arguments: orderId,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.receipt_long,
                    color: Color(0xFF365D7B),
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          orderId,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          (data['customerName'] ?? 'Customer').toString(),
                          style: const TextStyle(fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                  _statusBadge(status),
                ],
              ),
            ),
          ),
          if (isAdmin)
            IconButton(
              tooltip: 'Assign delivery staff',
              icon: const Icon(Icons.person_add_alt_1),
              onPressed: () => _assignOrder(context, orderId),
            ),
        ],
      ),
    );
  }

  Future<void> _assignOrder(BuildContext context, String orderId) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Assign delivery staff'),
        content: SizedBox(
          width: 360,
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseService.instance.streamDeliveryStaff(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text('Unable to load staff: ${snapshot.error}');
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.data!.docs.isEmpty) {
                return const Text(
                  'No delivery accounts found. Create an Auth user and set its users document role to Delivery.',
                );
              }
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final staff in snapshot.data!.docs)
                    ListTile(
                      title: Text(
                        (staff.data()['fullName'] ??
                                staff.data()['name'] ??
                                staff.data()['email'] ??
                                staff.id)
                            .toString(),
                      ),
                      onTap: () async {
                        try {
                          await FirebaseService.instance.assignOrder(
                            orderId: orderId,
                            staffUid: staff.id,
                            staffName: (staff.data()['fullName'] ??
                                    staff.data()['name'] ??
                                    staff.data()['email'] ??
                                    staff.id)
                                .toString(),
                          );
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext);
                          }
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
          ),
        ),
      ),
    );
  }

  Widget _statusBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: status == 'Delivered'
            ? const Color(0xFF899AE0)
            : const Color(0xFFD1DA72),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}
