import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hardware_manufacturing/main.dart';
import 'package:hardware_manufacturing/screen/cart_store.dart';
import 'package:hardware_manufacturing/screen/common_widgets.dart';
import 'package:hardware_manufacturing/screen/product_model.dart';

void main() {
  test('Firestore product fields map to the product model', () {
    final product = Product.fromFirestore('p-1', {
      'productName': 'Bearing',
      'price': 12.5,
      'category': 'Components',
      'brand': 'BuildTech',
      'stockQuantity': 7,
      'productImage': 'https://example.test/bearing.png',
      'description': 'Industrial bearing',
      'specifications': 'Steel',
      'manufacturingDetails': {'grade': 'A2'},
    });

    expect(product.id, 'p-1');
    expect(product.name, 'Bearing');
    expect(product.numericPrice, 12.5);
    expect(product.category, 'Components');
    expect(product.stockQuantity, 7);
    expect(product.image, 'https://example.test/bearing.png');
    expect(product.manufacturingDetails['grade'], 'A2');
  });

  test('Cart item subtotal uses product price and quantity', () {
    const product = Product(
      id: 'p-1',
      name: 'Bearing',
      price: '12.50',
      numericPrice: 12.5,
      image: '',
      shortInfo: '',
      description: '',
      specifications: '',
      category: 'Components',
      stock: 'In Stock',
    );

    expect(const CartItem(product: product, quantity: 3).totalPrice, 37.5);
  });

  testWidgets('empty product image displays a visible fallback', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SizedBox(width: 100, height: 100, child: AppAssetImage(path: '')),
      ),
    );

    expect(find.byIcon(Icons.image_not_supported_outlined), findsOneWidget);
  });

  testWidgets('login form validates required Firebase credentials', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Please enter email'), findsOneWidget);
  });
}
