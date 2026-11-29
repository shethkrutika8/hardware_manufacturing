import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:hardware_manufacturing/screen/firebase_service.dart';

class AuthGuard extends StatelessWidget {
  const AuthGuard({
    super.key,
    required this.child,
    required this.requiredRole,
  });

  final Widget child;
  final String requiredRole;

  @override
  Widget build(BuildContext context) {
    if (!FirebaseService.isInitialized) {
      return const _GuardMessage(
        message: 'Firebase is not initialized. Restart the app and check its configuration.',
      );
    }
    return StreamBuilder<User?>(
      stream: FirebaseService.instance.authStateChanges,
      builder: (context, authSnapshot) {
        if (authSnapshot.hasError) {
          return _GuardMessage(
            message: 'Could not verify your Firebase session: ${authSnapshot.error}',
          );
        }
        if (!authSnapshot.hasData) {
          if (authSnapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          return _GuardMessage(
            message: 'Sign in is required to open this page.',
            actionLabel: 'Go to sign in',
            onPressed: () => Navigator.pushNamedAndRemoveUntil(
              context,
              '/login',
              (route) => false,
            ),
          );
        }

        final user = authSnapshot.data;
        if (user == null) {
          return _GuardMessage(
            message: 'Sign in is required to open this page.',
            actionLabel: 'Go to sign in',
            onPressed: () => Navigator.pushNamedAndRemoveUntil(
              context,
              '/login',
              (route) => false,
            ),
          );
        }

        return StreamBuilder(
          stream: FirebaseService.instance.streamUserProfile(user.uid),
          builder: (context, profileSnapshot) {
            if (profileSnapshot.hasError) {
              return _GuardMessage(
                message:
                    'Could not load your account profile: ${profileSnapshot.error}',
              );
            }
            if (!profileSnapshot.hasData) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            final profile = profileSnapshot.data;
            if (profile == null || !profile.exists) {
              return _GuardMessage(
                message: 'Your Firebase user profile is missing.',
              );
            }
            final role = (profile.data()?['role'] ?? 'Customer').toString();
            if (role != requiredRole) {
              return _GuardMessage(
                message: 'This page is available only to $requiredRole accounts.',
                actionLabel: 'Sign out',
                onPressed: () async {
                  await FirebaseService.instance.signOut();
                  if (context.mounted) {
                    Navigator.pushNamedAndRemoveUntil(
                      context,
                      '/login',
                      (route) => false,
                    );
                  }
                },
              );
            }
            return child;
          },
        );
      },
    );
  }
}

class _GuardMessage extends StatelessWidget {
  const _GuardMessage({
    required this.message,
    this.actionLabel,
    this.onPressed,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message, textAlign: TextAlign.center),
              if (actionLabel != null && onPressed != null) ...[
                const SizedBox(height: 16),
                FilledButton(onPressed: onPressed, child: Text(actionLabel!)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
