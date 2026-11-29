class Product {
  const Product({
    required this.id,
    required this.name,
    required this.price,
    required this.numericPrice,
    required this.image,
    required this.shortInfo,
    required this.description,
    required this.specifications,
    required this.category,
    required this.stock,
    this.material = 'High Grade Steel',
    this.size = 'Standard',
    this.threadType = 'Standard Metric',
    this.headType = 'Standard',
    this.finish = 'Zinc Plated',
    this.grade = '8.8 Industrial',
    this.application = 'Structural & Manufacturing Engineering',
    this.brand = '',
    this.stockQuantity = 0,
    this.manufacturingDetails = const {},
  });

  factory Product.fromFirestore(String id, Map<String, dynamic> data) {
    final priceValue = data['price'];
    final numericPrice =
        (data['numericPrice'] as num?)?.toDouble() ??
        (priceValue is num ? priceValue.toDouble() : 0.0);
    final stockQuantity =
        (data['stockQuantity'] as num?)?.toInt() ??
        (data['stockCount'] as num?)?.toInt() ??
        0;
    final details = data['manufacturingDetails'];
    final manufacturingDetails = details is Map
        ? Map<String, dynamic>.from(details)
        : <String, dynamic>{};

    return Product(
      id: id,
      name: (data['productName'] ?? data['name'] ?? '').toString(),
      price: priceValue is String
          ? priceValue
          : 'Rs. ${numericPrice.toStringAsFixed(2)}',
      numericPrice: numericPrice,
      image: (data['productImage'] ?? data['imageUrl'] ?? data['image'] ?? '')
          .toString(),
      shortInfo: (data['shortInfo'] ?? '').toString(),
      description: (data['description'] ?? '').toString(),
      specifications: data['specifications'] is String
          ? data['specifications'] as String
          : manufacturingDetails.entries
                .map((entry) => '${entry.key}: ${entry.value}')
                .join('\n'),
      category: (data['category'] ?? data['categoryId'] ?? '').toString(),
      stock: stockQuantity > 0
          ? 'In Stock ($stockQuantity pcs)'
          : 'Out of Stock',
      material: (manufacturingDetails['material'] ?? data['material'] ?? '')
          .toString(),
      size: (manufacturingDetails['size'] ?? data['size'] ?? '').toString(),
      threadType:
          (manufacturingDetails['threadType'] ?? data['threadType'] ?? '')
              .toString(),
      headType: (manufacturingDetails['headType'] ?? data['headType'] ?? '')
          .toString(),
      finish: (manufacturingDetails['finish'] ?? data['finish'] ?? '')
          .toString(),
      grade: (manufacturingDetails['grade'] ?? data['grade'] ?? '').toString(),
      application:
          (manufacturingDetails['application'] ?? data['application'] ?? '')
              .toString(),
      brand: (data['brand'] ?? '').toString(),
      stockQuantity: stockQuantity,
      manufacturingDetails: manufacturingDetails,
    );
  }

  final String id;
  final String name;
  final String price;
  final double numericPrice;
  final String image;
  final String shortInfo;
  final String description;
  final String specifications;
  final String category;
  final String stock;
  final String material;
  final String size;
  final String threadType;
  final String headType;
  final String finish;
  final String grade;
  final String application;
  final String brand;
  final int stockQuantity;
  final Map<String, dynamic> manufacturingDetails;
}
