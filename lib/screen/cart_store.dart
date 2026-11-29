import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hardware_manufacturing/screen/product_model.dart';
import 'package:hardware_manufacturing/screen/firebase_service.dart';

class CartItem {
  const CartItem({required this.product, required this.quantity});

  final Product product;
  final int quantity;

  double get totalPrice => product.numericPrice * quantity;

  CartItem copyWith({Product? product, int? quantity}) {
    return CartItem(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
    );
  }
}

class CartStore {
  static final List<CartItem> _items = [];
  static List<CartItem> get items => List.unmodifiable(_items);

  static final ValueNotifier<int> cartChangeNotifier = ValueNotifier<int>(0);
  static bool isLoading = false;
  static Object? lastError;
  static StreamSubscription<User?>? _authSubscription;
  static StreamSubscription<List<CartItem>>? _cartSubscription;

  static void _notify() => cartChangeNotifier.value++;

  static void bindToAuthChanges() {
    _authSubscription ??= FirebaseService.instance.authStateChanges.listen(
      (user) => _bindToUser(user?.uid),
      onError: (Object error) {
        lastError = error;
        isLoading = false;
        _notify();
      },
    );
  }

  static void _bindToUser(String? uid) {
    _cartSubscription?.cancel();
    _items.clear();
    isLoading = uid != null;
    lastError = null;
    _notify();
    if (uid == null) return;

    _cartSubscription = FirebaseService.instance.streamUserCart().listen(
      (items) {
        _items
          ..clear()
          ..addAll(items);
        isLoading = false;
        lastError = null;
        _notify();
      },
      onError: (Object error) {
        isLoading = false;
        lastError = error;
        _notify();
      },
    );
  }

  static Future<void> addProduct(Product product, [int quantity = 1]) =>
      FirebaseService.instance.addCartProduct(product, quantity);

  static Future<void> increment(int index) async {
    if (index < 0 || index >= _items.length) return;
    final item = _items[index];
    await FirebaseService.instance.updateCartQuantity(
      item.product.id,
      item.quantity + 1,
    );
  }

  static Future<void> decrement(int index) async {
    if (index < 0 || index >= _items.length || _items[index].quantity <= 1) {
      return;
    }
    final item = _items[index];
    await FirebaseService.instance.updateCartQuantity(
      item.product.id,
      item.quantity - 1,
    );
  }

  static Future<void> setQuantity(int index, int quantity) async {
    if (index < 0 || index >= _items.length || quantity < 1) return;
    await FirebaseService.instance.updateCartQuantity(
      _items[index].product.id,
      quantity,
    );
  }

  static Future<void> removeItem(int index) async {
    if (index < 0 || index >= _items.length) return;
    await FirebaseService.instance.removeCartProduct(_items[index].product.id);
  }

  /// Clears only the in-memory view; Firestore cart data is retained.
  static void clear() {
    _items.clear();
    _notify();
  }

  static int get itemCount {
    int count = 0;
    for (final item in _items) {
      count += item.quantity;
    }
    return count;
  }

  static double get subtotal {
    double sum = 0.0;
    for (final item in _items) {
      sum += item.totalPrice;
    }
    return sum;
  }

  static double get tax => subtotal * 0.18;

  static double get shipping =>
      _items.isEmpty || subtotal > 500 ? 0.0 : 40.0;

  static double get cartTotal => total;
  static double get total => subtotal + tax + shipping;
}
