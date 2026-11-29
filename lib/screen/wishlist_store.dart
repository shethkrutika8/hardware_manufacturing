import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:hardware_manufacturing/screen/firebase_service.dart';
import 'package:hardware_manufacturing/screen/product_model.dart';

class WishlistStore {
  static final Set<String> _ids = {};
  static final List<Product> _products = [];

  static final ValueNotifier<int> wishlistChangeNotifier = ValueNotifier<int>(
    0,
  );
  static StreamSubscription<User?>? _authSubscription;
  static StreamSubscription<List<Product>>? _wishlistSubscription;
  static Object? lastError;

  static void _notify() => wishlistChangeNotifier.value++;

  static void bindToAuthChanges() {
    _authSubscription ??= FirebaseService.instance.authStateChanges.listen(
      (user) => _bindToUser(user?.uid),
      onError: (Object error) {
        lastError = error;
        _notify();
      },
    );
  }

  static void _bindToUser(String? uid) {
    _wishlistSubscription?.cancel();
    _ids.clear();
    _products.clear();
    lastError = null;
    _notify();
    if (uid == null) return;

    _wishlistSubscription =
        FirebaseService.instance.streamWishlistProducts().listen(
      (products) {
        _products
          ..clear()
          ..addAll(products);
        _ids
          ..clear()
          ..addAll(products.map((product) => product.id));
        lastError = null;
        _notify();
      },
      onError: (Object error) {
        lastError = error;
        _notify();
      },
    );
  }

  static bool isWishlisted(String productId) => _ids.contains(productId);

  static Future<void> toggle(String productId) =>
      FirebaseService.instance.toggleWishlist(productId);

  static Future<void> add(String productId) =>
      FirebaseService.instance.setWishlistById(productId, true);

  static Future<void> remove(String productId) =>
      FirebaseService.instance.setWishlistById(productId, false);

  static Set<String> get ids => Set.unmodifiable(_ids);
  static List<Product> get products => List.unmodifiable(_products);
  static int get count => _ids.length;
}
