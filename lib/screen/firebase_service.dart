import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:hardware_manufacturing/screen/product_model.dart';
import 'package:hardware_manufacturing/screen/cart_store.dart';

class FirebaseService {
  FirebaseService._();
  static final FirebaseService instance = FirebaseService._();
  static bool get isInitialized => Firebase.apps.isNotEmpty;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  FirebaseAuth get auth => _auth;
  FirebaseFirestore get firestore => _firestore;
  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;
  String? get currentUid => _auth.currentUser?.uid;

  String requireCurrentUid() {
    final uid = currentUid;
    if (uid == null) {
      throw StateError('Sign in before accessing your account data.');
    }
    return uid;
  }

  // =========================================================================
  // 1. AUTHENTICATION & USERS
  // =========================================================================

  /// Register a new user with email, password and profile data
  Future<UserCredential> registerWithEmail({
    required String name,
    required String email,
    required String password,
    required String mobile,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    await cred.user!.updateDisplayName(name.trim());

    // Save profile in Firestore users collection
    await _firestore.collection('users').doc(cred.user!.uid).set({
      'uid': cred.user!.uid,
      'fullName': name.trim(),
      'name': name.trim(),
      'email': cred.user!.email ?? email.trim().toLowerCase(),
      'phoneNumber': mobile.trim(),
      'phone': mobile.trim(),
      'mobile': mobile.trim(),
      'role': 'Customer',
      'profileImage': '',
      'address': '',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return cred;
  }

  /// Sign in user with email and password.
  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final cred = await _auth.signInWithEmailAndPassword(
      email: normalizedEmail,
      password: password,
    );
    final user = cred.user!;
    final profileRef = _firestore.collection('users').doc(user.uid);
    try {
      final profile = await profileRef.get();
      if (!profile.exists) {
        await profileRef.set({
          'uid': user.uid,
          'fullName': user.displayName ?? normalizedEmail.split('@').first,
          'email': user.email ?? normalizedEmail,
          'phoneNumber': '',
          'address': '',
          'role': 'Customer',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } on FirebaseException catch (_) {
      await _auth.signOut();
      rethrow;
    }

    return cred;
  }

  /// Update the lastLoginAt field for a given uid (call after sign-in if needed)
  Future<void> updateLastLoginAt(String uid) async {
    await _firestore.collection('users').doc(uid).set({
      'lastLoginAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Send password reset link to user email
  Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  /// Fetch user profile role and information
  Future<Map<String, dynamic>?> getUserProfile(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    return doc.data();
  }

  /// Stream of current user's profile
  Stream<DocumentSnapshot<Map<String, dynamic>>> streamCurrentUserProfile() {
    final uid = currentUid;
    if (uid == null) {
      return const Stream.empty();
    }
    return streamUserProfile(uid);
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> streamUserProfile(String uid) {
    return _firestore.collection('users').doc(uid).snapshots();
  }

  /// Update user profile
  Future<void> updateUserProfile({
    required String uid,
    String? name,
    String? mobile,
    String? address,
    String? profileImage,
  }) async {
    final Map<String, dynamic> data = {
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (name != null) {
      data['fullName'] = name.trim();
      data['name'] = name.trim();
    }
    if (mobile != null) {
      data['phoneNumber'] = mobile.trim();
      data['mobile'] = mobile.trim();
      data['phone'] = mobile.trim();
    }
    if (address != null) data['address'] = address.trim();
    if (profileImage != null) data['profileImage'] = profileImage;

    await _firestore.collection('users').doc(uid).update(data);
  }

  /// Stream all registered users (For Admin User Management)
  Stream<QuerySnapshot<Map<String, dynamic>>> streamAllUsers() {
    return _firestore.collection('users').snapshots();
  }

  /// Activate or deactivate user account
  Future<void> toggleUserActiveStatus(String uid, bool isActive) async {
    await _firestore.collection('users').doc(uid).update({
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Sign out current user
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // =========================================================================
  // 2. PRODUCTS (CRUD)
  // =========================================================================

  /// Stream of products from Firestore
  Stream<List<Product>> streamProducts() {
    return _firestore
        .collection('products')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Product.fromFirestore(doc.id, doc.data()))
              .toList(),
        );
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> streamProduct(
    String productId,
  ) {
    return _firestore.collection('products').doc(productId).snapshots();
  }

  /// Add a product to Firestore
  Future<DocumentReference<Map<String, dynamic>>> addProduct({
    required String name,
    required String category,
    required double numericPrice,
    required int stock,
    required String description,
    String? image,
    Uint8List? imageBytes,
    String? imageContentType,
    String specifications = '',
    Map<String, dynamic> manufacturingDetails = const {},
    String material = 'High Grade Steel',
    String size = 'Standard',
    String brand = 'BuildTech',
  }) async {
    if (imageBytes == null && (image == null || image.trim().isEmpty)) {
      throw ArgumentError('A product image is required.');
    }
    if (imageBytes != null &&
        (imageBytes.isEmpty ||
            imageContentType == null ||
            !imageContentType.startsWith('image/'))) {
      throw ArgumentError('Select a valid product image.');
    }

    final productRef = _firestore.collection('products').doc();
    var productImage = image?.trim();
    if (imageBytes != null) {
      final imageRef = _storage.ref().child(
        'products/${productRef.id}/product-image',
      );
      final uploadedImage = await imageRef.putData(
        imageBytes,
        SettableMetadata(contentType: imageContentType),
      );
      productImage = await uploadedImage.ref.getDownloadURL();
    }

    await productRef.set({
      'productId': productRef.id,
      'productName': name.trim(),
      'category': category.trim(),
      'brand': brand.trim(),
      'price': numericPrice,
      'stockQuantity': stock,
      'productImage': productImage,
      'specifications': specifications.trim(),
      'manufacturingDetails': manufacturingDetails.isEmpty
          ? {'material': material, 'size': size}
          : manufacturingDetails,
      'description': description.trim(),
      'shortInfo': description.trim().split('\n').first,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return productRef;
  }

  /// Update an existing product
  Future<void> updateProduct(
    String productId,
    Map<String, dynamic> data,
  ) async {
    for (final imageField in ['productImage', 'imageUrl', 'image']) {
      if (data.containsKey(imageField) &&
          (data[imageField] is! String ||
              (data[imageField] as String).trim().isEmpty)) {
        throw ArgumentError('A valid product image is required.');
      }
    }
    await _firestore.collection('products').doc(productId).update({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Delete a product
  Future<void> deleteProduct(String productId) async {
    await _firestore.collection('products').doc(productId).delete();
  }

  // =========================================================================
  // 3. CATEGORIES
  // =========================================================================

  /// Stream categories from Firestore
  Stream<QuerySnapshot<Map<String, dynamic>>> streamCategories() {
    return _firestore.collection('categories').snapshots();
  }

  /// Add Category
  Future<void> addCategory({
    required String categoryName,
    required String description,
    String? imageUrl,
  }) async {
    await _firestore.collection('categories').add({
      'categoryName': categoryName.trim(),
      'description': description.trim(),
      'imageUrl': imageUrl ?? '',
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Delete Category
  Future<void> deleteCategory(String categoryId) async {
    await _firestore.collection('categories').doc(categoryId).delete();
  }

  // =========================================================================
  // 4. CARTS (Document ID: User UID)
  // =========================================================================

  CollectionReference<Map<String, dynamic>> _cartItems(String uid) =>
      _firestore.collection('carts').doc(uid).collection('items');

  Future<void> addCartProduct(Product product, int quantity) async {
    final uid = requireCurrentUid();
    if (quantity < 1) throw ArgumentError.value(quantity, 'quantity');
    final cartRef = _firestore.collection('carts').doc(uid);
    final itemRef = _cartItems(uid).doc(product.id);
    final productRef = _firestore.collection('products').doc(product.id);

    await _firestore.runTransaction((transaction) async {
      final productSnapshot = await transaction.get(productRef);
      final itemSnapshot = await transaction.get(itemRef);
      if (!productSnapshot.exists) {
        throw StateError('This product is no longer available.');
      }

      final currentProduct = Product.fromFirestore(
        productSnapshot.id,
        productSnapshot.data()!,
      );
      final currentQuantity =
          (itemSnapshot.data()?['quantity'] as num?)?.toInt() ?? 0;
      final nextQuantity = currentQuantity + quantity;
      if (currentProduct.stockQuantity < nextQuantity) {
        throw StateError('Not enough stock for ${currentProduct.name}.');
      }
      final now = FieldValue.serverTimestamp();

      transaction.set(cartRef, {
        'userId': uid,
        'updatedAt': now,
      }, SetOptions(merge: true));
      transaction.set(itemRef, {
        ..._cartProductData(currentProduct),
        'userId': uid,
        'quantity': nextQuantity,
        'subtotal': currentProduct.numericPrice * nextQuantity,
        'addedAt': itemSnapshot.data()?['addedAt'] ?? now,
        'updatedAt': now,
      });
    });
  }

  Future<void> updateCartQuantity(String productId, int quantity) async {
    final uid = requireCurrentUid();
    if (quantity < 1) throw ArgumentError.value(quantity, 'quantity');
    final itemRef = _cartItems(uid).doc(productId);
    final productRef = _firestore.collection('products').doc(productId);

    await _firestore.runTransaction((transaction) async {
      final itemSnapshot = await transaction.get(itemRef);
      final productSnapshot = await transaction.get(productRef);
      if (!itemSnapshot.exists || !productSnapshot.exists) {
        throw StateError('This cart product is no longer available.');
      }
      final currentProduct = Product.fromFirestore(
        productSnapshot.id,
        productSnapshot.data()!,
      );
      if (quantity > currentProduct.stockQuantity) {
        throw StateError('Not enough stock for ${currentProduct.name}.');
      }
      transaction.update(itemRef, {
        'quantity': quantity,
        'price': currentProduct.numericPrice,
        'subtotal': currentProduct.numericPrice * quantity,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> removeCartProduct(String productId) async {
    final uid = requireCurrentUid();
    await _cartItems(uid).doc(productId).delete();
  }

  Stream<List<CartItem>> streamUserCart() {
    final uid = requireCurrentUid();
    return _cartItems(uid).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return CartItem(
          product: Product.fromFirestore(doc.id, data),
          quantity: (data['quantity'] as num?)?.toInt() ?? 0,
        );
      }).toList();
    });
  }

  Map<String, dynamic> _cartProductData(Product product) => {
    'productId': product.id,
    'productName': product.name,
    'productImage': product.image,
    'price': product.numericPrice,
    'description': product.description,
    'category': product.category,
    'brand': product.brand,
    'stockQuantity': product.stockQuantity,
    'specifications': product.specifications,
    'manufacturingDetails': product.manufacturingDetails,
  };

  // =========================================================================
  // 5. WISHLISTS (Document ID: User UID)
  // =========================================================================

  CollectionReference<Map<String, dynamic>> _wishlistItems(String uid) =>
      _firestore.collection('wishlists').doc(uid).collection('items');

  Future<void> toggleWishlist(String productId) async {
    final uid = requireCurrentUid();
    final wishlistRef = _firestore.collection('wishlists').doc(uid);
    final itemRef = _wishlistItems(uid).doc(productId);
    final productRef = _firestore.collection('products').doc(productId);

    await _firestore.runTransaction((transaction) async {
      final itemSnapshot = await transaction.get(itemRef);
      if (itemSnapshot.exists) {
        transaction.delete(itemRef);
        transaction.set(wishlistRef, {
          'userId': uid,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        return;
      }

      final productSnapshot = await transaction.get(productRef);
      if (!productSnapshot.exists) {
        throw StateError('This product is no longer available.');
      }
      final product = Product.fromFirestore(
        productSnapshot.id,
        productSnapshot.data()!,
      );
      transaction.set(wishlistRef, {
        'userId': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      transaction.set(itemRef, {
        ..._cartProductData(product),
        'userId': uid,
        'addedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> setWishlistById(String productId, bool wished) async {
    final uid = requireCurrentUid();
    final wishlistRef = _firestore.collection('wishlists').doc(uid);
    final itemRef = _wishlistItems(uid).doc(productId);
    final productRef = _firestore.collection('products').doc(productId);

    await _firestore.runTransaction((transaction) async {
      final itemSnapshot = await transaction.get(itemRef);
      if (!wished) {
        if (itemSnapshot.exists) transaction.delete(itemRef);
        transaction.set(wishlistRef, {
          'userId': uid,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        return;
      }

      final productSnapshot = await transaction.get(productRef);
      if (!productSnapshot.exists) {
        throw StateError('This product is no longer available.');
      }
      final product = Product.fromFirestore(
        productSnapshot.id,
        productSnapshot.data()!,
      );
      transaction.set(wishlistRef, {
        'userId': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      transaction.set(itemRef, {
        ..._cartProductData(product),
        'userId': uid,
        'addedAt':
            itemSnapshot.data()?['addedAt'] ?? FieldValue.serverTimestamp(),
      });
    });
  }

  Stream<List<Product>> streamWishlistProducts() {
    final uid = requireCurrentUid();
    return _wishlistItems(uid).snapshots().map(
      (snapshot) => snapshot.docs
          .map((doc) => Product.fromFirestore(doc.id, doc.data()))
          .toList(),
    );
  }

  // =========================================================================
  // 6. ORDERS (CRUD)
  // =========================================================================

  /// Place an order and save in Firestore
  Future<String> placeOrder({
    required String customerName,
    required String phone,
    required String address,
    required String paymentLabel,
    required List<CartItem> items,
  }) async {
    final uid = requireCurrentUid();
    if (items.isEmpty) throw StateError('Your cart is empty.');
    final uniqueProductIds = items.map((item) => item.product.id).toSet();
    if (uniqueProductIds.length != items.length) {
      throw StateError('The cart contains duplicate products.');
    }

    final orders = _firestore.collection('orders');
    final orderRef = orders.doc();
    final cartRef = _firestore.collection('carts').doc(uid);

    await _firestore.runTransaction((transaction) async {
      final productSnapshots =
          <String, DocumentSnapshot<Map<String, dynamic>>>{};
      final transactionItems = <Map<String, dynamic>>[];
      var computedSubtotal = 0.0;
      for (final item in items) {
        final productRef = _firestore
            .collection('products')
            .doc(item.product.id);
        final cartItemRef = _cartItems(uid).doc(item.product.id);
        final productSnapshot = await transaction.get(productRef);
        final cartItemSnapshot = await transaction.get(cartItemRef);
        if (!productSnapshot.exists || !cartItemSnapshot.exists) {
          throw StateError(
            'A cart item is no longer available. Refresh your cart.',
          );
        }
        if ((cartItemSnapshot.data()?['quantity'] as num?)?.toInt() !=
            item.quantity) {
          throw StateError('Your cart changed. Review it before ordering.');
        }
        productSnapshots[item.product.id] = productSnapshot;
      }

      for (final item in items) {
        final productSnapshot = productSnapshots[item.product.id]!;
        final productData = productSnapshot.data()!;
        final product = Product.fromFirestore(productSnapshot.id, productData);
        if (item.quantity < 1 || item.quantity > product.stockQuantity) {
          throw StateError('Insufficient stock for ${product.name}.');
        }
        final lineTotal = product.numericPrice * item.quantity;
        computedSubtotal += lineTotal;
        transactionItems.add({
          'productId': product.id,
          'productName': product.name,
          'productImage': product.image,
          'price': product.numericPrice,
          'quantity': item.quantity,
          'subtotal': lineTotal,
        });
      }

      final computedTax = computedSubtotal * 0.18;
      final computedShipping = computedSubtotal > 500 ? 0.0 : 40.0;
      final computedTotal = computedSubtotal + computedTax + computedShipping;
      final stockUpdates = <String, int>{
        for (final item in items) item.product.id: item.quantity,
      };
      transaction.set(orderRef, {
        'orderId': orderRef.id,
        'userId': uid,
        'customerName': customerName.trim(),
        'phone': phone.trim(),
        'deliveryAddress': address.trim(),
        'paymentMethod': paymentLabel,
        'paymentStatus': 'Pending',
        'orderStatus': 'Processing',
        'status': 'Processing',
        'totalAmount': computedTotal,
        'subtotal': computedSubtotal,
        'tax': computedTax,
        'shipping': computedShipping,
        'total': computedTotal,
        'items': transactionItems,
        'stockUpdates': stockUpdates,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      for (final item in items) {
        final product = Product.fromFirestore(
          item.product.id,
          productSnapshots[item.product.id]!.data()!,
        );
        transaction
            .update(_firestore.collection('products').doc(item.product.id), {
              'stockQuantity': product.stockQuantity - item.quantity,
              'lastStockOrderId': orderRef.id,
              'updatedAt': FieldValue.serverTimestamp(),
            });
        transaction.delete(_cartItems(uid).doc(item.product.id));
      }
      transaction.set(cartRef, {
        'userId': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
    return orderRef.id;
  }

  /// Update order status
  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    await _firestore.collection('orders').doc(orderId).update({
      'orderStatus': newStatus,
      'status': newStatus,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> assignOrder({
    required String orderId,
    required String staffUid,
    required String staffName,
  }) async {
    await _firestore.collection('orders').doc(orderId).update({
      'assignedStaffUid': staffUid,
      'assignedStaff': staffName,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Stream all orders for Admin
  Stream<QuerySnapshot<Map<String, dynamic>>> streamAllOrders() {
    return _firestore
        .collection('orders')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  /// Stream orders for current customer
  Stream<QuerySnapshot<Map<String, dynamic>>> streamCustomerOrders() {
    final uid = currentUid;
    if (uid == null) return const Stream.empty();
    return _firestore
        .collection('orders')
        .where('userId', isEqualTo: uid)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamAssignedOrders() {
    final uid = requireCurrentUid();
    return _firestore
        .collection('orders')
        .where('assignedStaffUid', isEqualTo: uid)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> streamDeliveryStaff() {
    return _firestore
        .collection('users')
        .where('role', isEqualTo: 'Delivery')
        .snapshots();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> streamOrder(String orderId) {
    return _firestore.collection('orders').doc(orderId).snapshots();
  }

  // =========================================================================
  // 8. NOTIFICATIONS & REVIEWS
  // =========================================================================

  Stream<QuerySnapshot<Map<String, dynamic>>> streamNotifications() {
    final uid = currentUid;
    if (uid == null) return const Stream.empty();
    return _firestore
        .collection('notifications')
        .where('userId', whereIn: [uid, 'all'])
        .snapshots();
  }

  Future<void> addNotification({
    required String title,
    required String message,
    String? targetUserId,
  }) async {
    final uid = requireCurrentUid();
    await _firestore.collection('notifications').add({
      'title': title,
      'message': message,
      'userId': targetUserId ?? uid,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> markNotificationRead(String notificationId, bool isRead) async {
    await _firestore.collection('notifications').doc(notificationId).update({
      'isRead': isRead,
    });
  }

  Future<void> markAllNotificationsRead() async {
    final uid = requireCurrentUid();
    final notifications = await _firestore
        .collection('notifications')
        .where('userId', isEqualTo: uid)
        .get();
    final batch = _firestore.batch();
    for (final notification in notifications.docs) {
      batch.update(notification.reference, {
        'isRead': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }
}
