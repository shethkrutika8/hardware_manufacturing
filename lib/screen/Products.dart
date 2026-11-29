import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hardware_manufacturing/screen/cart_store.dart';
import 'package:hardware_manufacturing/screen/common_widgets.dart';
import 'package:hardware_manufacturing/screen/product_model.dart';
import 'package:hardware_manufacturing/screen/firebase_service.dart';

class ProductsPage extends StatefulWidget {
  const ProductsPage({super.key});

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  final TextEditingController _searchController = TextEditingController();
  String selectedCategory = 'All Categories';
  String sortMode = 'Sort';
  bool _appliedArg = false;
  String _searchQuery = '';
  String? _pendingCategory;
  List<String> _categories = ['All Categories'];
  StreamSubscription<List<Product>>? _categorySubscription;
  Object? _categoriesError;

  static const List<String> _sorts = [
    'Sort',
    'Price: Low to High',
    'Price: High to Low',
    'Name A-Z',
  ];

  @override
  void dispose() {
    _categorySubscription?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _categorySubscription = FirebaseService.instance.streamProducts().listen(
      (products) {
        final categories =
            products
                .map((product) => product.category.trim())
                .where((category) => category.isNotEmpty)
                .toSet()
                .toList()
              ..sort();
        if (!mounted) return;
        setState(() {
          _categories = ['All Categories', ...categories];
          _categoriesError = null;
          if (_pendingCategory != null &&
              _categories.any(
                (category) =>
                    category.toLowerCase() == _pendingCategory!.toLowerCase(),
              )) {
            selectedCategory = _categories.firstWhere(
              (category) =>
                  category.toLowerCase() == _pendingCategory!.toLowerCase(),
            );
            _pendingCategory = null;
          } else if (!_categories.contains(selectedCategory)) {
            selectedCategory = 'All Categories';
          }
        });
      },
      onError: (Object error) {
        if (mounted) setState(() => _categoriesError = error);
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_appliedArg) return;
    _appliedArg = true;
    final arg = ModalRoute.of(context)?.settings.arguments;
    if (arg is String && arg.isNotEmpty) {
      _pendingCategory = arg;
      final match = _categories.where(
        (category) => category.toLowerCase() == arg.toLowerCase(),
      );
      if (match.isNotEmpty) selectedCategory = match.first;
    }
  }

  void _openFilterDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Filter', style: TextStyle(fontSize: 15)),
          content: RadioGroup<String>(
            groupValue: selectedCategory,
            onChanged: (value) {
              setState(() => selectedCategory = value ?? 'All Categories');
              Navigator.pop(context);
            },
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final category in _categories)
                    RadioListTile<String>(
                      value: category,
                      activeColor: kIndigo,
                      dense: true,
                      title: Text(
                        category,
                        style: const TextStyle(fontSize: 12),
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

  @override
  Widget build(BuildContext context) {
    return BluePageScaffold(
      body: Column(
        children: [
          const PageHeading('Products'),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value.trim()),
              decoration: InputDecoration(
                hintText: 'Search products',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                        icon: const Icon(Icons.close),
                      ),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            child: Row(
              children: [
                _chip(
                  onTap: _openFilterDialog,
                  child: Row(
                    children: const [
                      Icon(
                        Icons.filter_list,
                        size: 14,
                        color: Color(0xff33475c),
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Filter',
                        style: TextStyle(
                          fontSize: 10,
                          color: Color(0xff5c6b76),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _chip(
                    onTap: null,
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedCategory,
                        isExpanded: true,
                        icon: const Icon(
                          Icons.search,
                          size: 14,
                          color: Color(0xff33475c),
                        ),
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xff5c6b76),
                        ),
                        items: [
                          for (final category in _categories)
                            DropdownMenuItem(
                              value: category,
                              child: Text(category),
                            ),
                        ],
                        onChanged: (value) => setState(
                          () => selectedCategory = value ?? 'All Categories',
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _chip(
                  onTap: null,
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: sortMode,
                      icon: const Icon(
                        Icons.tune,
                        size: 14,
                        color: Color(0xff33475c),
                      ),
                      style: const TextStyle(
                        fontSize: 10,
                        color: Color(0xff5c6b76),
                      ),
                      selectedItemBuilder: (context) {
                        return _sorts.map((s) {
                          final label = s == 'Price: Low to High'
                              ? 'Low to High'
                              : s == 'Price: High to Low'
                              ? 'High to Low'
                              : s;
                          return Center(
                            child: Text(
                              label,
                              style: const TextStyle(
                                fontSize: 10,
                                color: Color(0xff5c6b76),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList();
                      },
                      items: [
                        for (final sort in _sorts)
                          DropdownMenuItem(
                            value: sort,
                            child: Text(
                              sort,
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                      ],
                      onChanged: (value) =>
                          setState(() => sortMode = value ?? 'Sort'),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_categoriesError != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Text(
                'Unable to load product categories: $_categoriesError',
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          Expanded(
            child: StreamBuilder<List<Product>>(
              stream: FirebaseService.instance.streamProducts(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Unable to load products from Firebase:\n${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final sourceList = snapshot.data!;
                if (sourceList.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No products have been added to the catalog yet. '
                        'An administrator must add products in the Admin Panel.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white, fontSize: 14),
                      ),
                    ),
                  );
                }

                final list = sourceList.where((p) {
                  final matchesCategory =
                      selectedCategory == 'All Categories' ||
                      p.category.toLowerCase() ==
                          selectedCategory.toLowerCase();
                  final query = _searchQuery.toLowerCase();
                  final matchesSearch =
                      query.isEmpty ||
                      p.name.toLowerCase().contains(query) ||
                      p.description.toLowerCase().contains(query) ||
                      p.brand.toLowerCase().contains(query);
                  return matchesCategory && matchesSearch;
                }).toList();

                switch (sortMode) {
                  case 'Price: Low to High':
                    list.sort(
                      (a, b) => a.numericPrice.compareTo(b.numericPrice),
                    );
                    break;
                  case 'Price: High to Low':
                    list.sort(
                      (a, b) => b.numericPrice.compareTo(a.numericPrice),
                    );
                    break;
                  case 'Name A-Z':
                    list.sort((a, b) => a.name.compareTo(b.name));
                    break;
                }

                if (list.isEmpty) {
                  return const Center(
                    child: Text(
                      'No matching products found',
                      style: TextStyle(color: Colors.white, fontSize: 14),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 18),
                  itemCount: list.length,
                  itemBuilder: (context, index) {
                    return _productItemCard(list[index]);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip({required Widget child, VoidCallback? onTap}) {
    return Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xfffbfbfd),
        borderRadius: BorderRadius.circular(4),
      ),
      child: onTap == null
          ? Center(child: child)
          : InkWell(
              onTap: onTap,
              child: Center(child: child),
            ),
    );
  }

  Widget _productItemCard(Product product) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xfff7f9fc),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () {
            Navigator.pushNamed(context, '/product-detail', arguments: product);
          },
          child: Row(
            children: [
              SizedBox(
                width: 84,
                child: Column(
                  children: [
                    SizedBox(
                      height: 74,
                      width: 84,
                      child: AppAssetImage(
                        path: product.image,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      product.numericPrice.toStringAsFixed(2),
                      style: const TextStyle(
                        fontSize: 8,
                        color: Color(0xff8fa8c8),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xff22303c),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${product.size} | ${product.material}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 9,
                        color: Color(0xff5c6b76),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      product.price,
                      style: const TextStyle(
                        fontSize: 9,
                        color: Color(0xff5c6b76),
                      ),
                    ),
                    const SizedBox(height: 6),
                    StockPill(
                      product.stock.startsWith('In Stock')
                          ? 'In Stock'
                          : product.stock,
                    ),
                  ],
                ),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  WishlistHeartButton(productId: product.id, size: 18),
                  InkWell(
                    onTap: product.stockQuantity < 1
                        ? null
                        : () async {
                            try {
                              await CartStore.addProduct(product, 1);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '${product.name} added to cart',
                                    ),
                                    duration: const Duration(seconds: 1),
                                    action: SnackBarAction(
                                      label: 'View Cart',
                                      onPressed: () =>
                                          Navigator.pushNamed(context, '/cart'),
                                    ),
                                  ),
                                );
                              }
                            } catch (error) {
                              if (mounted) {
                                showFirebaseOperationError(context, error);
                              }
                            }
                          },
                    child: Icon(
                      Icons.add_box_outlined,
                      color: Colors.grey.shade600,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
