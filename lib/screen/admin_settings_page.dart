import 'package:flutter/material.dart';
import 'package:hardware_manufacturing/screen/common_widgets.dart';
import 'package:hardware_manufacturing/screen/panel_scaffold.dart';
import 'package:hardware_manufacturing/screen/firebase_service.dart';

class AdminSettingsPage extends StatelessWidget {
  const AdminSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PanelPage(
      title: 'Admin Settings',
      drawer: const AdminDrawer(),
      children: [
        _settingsTile(
          context,
          icon: Icons.person_outline,
          label: 'Edit Profile',
          route: '/admin/profile',
        ),
        const SizedBox(height: 12),
        _settingsTile(
          context,
          icon: Icons.notifications_none,
          label: 'Notifications',
          route: '/admin/notifications',
        ),
        const SizedBox(height: 12),
        _settingsTile(
          context,
          icon: Icons.lock_outline,
          label: 'Change Password',
          route: '/forgot-password',
        ),
        const SizedBox(height: 12),
        ListTile(
          tileColor: Colors.white.withValues(alpha: 0.15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          leading: const Icon(Icons.cloud_upload_outlined, color: Colors.greenAccent),
          title: const Text(
            'Sync / Seed Sample Data to Firebase',
            style: TextStyle(
              color: Colors.greenAccent,
              fontWeight: FontWeight.bold,
            ),
          ),
          subtitle: const Text(
            'Populates products, categories, orders & users in Firestore',
            style: TextStyle(color: Colors.white70, fontSize: 11),
          ),
          trailing: const Icon(Icons.chevron_right, color: Colors.white54),
          onTap: () async {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Uploading sample entries to Firestore...')),
            );
            await FirebaseService.instance.seedInitialDataIfEmpty(forceSeed: true);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Successfully added entries to Firebase! Check Firestore Console.'),
                  backgroundColor: Colors.green,
                ),
              );
            }
          },
        ),
        const SizedBox(height: 12),
        _settingsTile(
          context,
          icon: Icons.logout,
          label: 'Log Out',
          route: '/login',
          isLogout: true,
        ),
      ],
    );
  }

  Widget _settingsTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String route,
    bool isLogout = false,
  }) {
    return ListTile(
      tileColor: Colors.white.withValues(alpha: 0.15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: Icon(icon, color: isLogout ? Colors.red : Colors.white),
      title: Text(
        label,
        style: TextStyle(
          color: isLogout ? Colors.red : Colors.white,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: const Icon(Icons.chevron_right, color: Colors.white54),
      onTap: () {
        if (isLogout) {
          Navigator.pushNamedAndRemoveUntil(context, route, (r) => false);
        } else {
          Navigator.pushNamed(context, route);
        }
      },
    );
  }
}
