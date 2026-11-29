import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:hardware_manufacturing/screen/common_widgets.dart';
import 'package:hardware_manufacturing/screen/firebase_service.dart';

class AddProductPage extends StatefulWidget {
  const AddProductPage({super.key});

  @override
  State<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController productNameController = TextEditingController();
  final TextEditingController categoryController = TextEditingController();
  final TextEditingController priceController = TextEditingController();
  final TextEditingController stockController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController brandController = TextEditingController();
  final TextEditingController imageController = TextEditingController();
  final TextEditingController specificationsController =
      TextEditingController();
  final TextEditingController manufacturingController = TextEditingController();
  Uint8List? _selectedImageBytes;
  String? _selectedImageName;
  String? _selectedImageContentType;
  bool _isSaving = false;

  Future<void> _pickProductImage() async {
    try {
      final pickedImage = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );
      if (pickedImage == null) return;
      final bytes = await pickedImage.readAsBytes();
      final contentType = pickedImage.mimeType ?? _contentTypeFor(pickedImage);
      if (bytes.isEmpty || !contentType.startsWith('image/')) {
        throw StateError('The selected file is not a valid image.');
      }
      if (!mounted) return;
      setState(() {
        _selectedImageBytes = bytes;
        _selectedImageName = pickedImage.name;
        _selectedImageContentType = contentType;
        imageController.clear();
      });
    } catch (error) {
      if (mounted) showFirebaseOperationError(context, error);
    }
  }

  String _contentTypeFor(XFile file) {
    final name = file.name.toLowerCase();
    if (name.endsWith('.png')) return 'image/png';
    if (name.endsWith('.webp')) return 'image/webp';
    if (name.endsWith('.gif')) return 'image/gif';
    if (name.endsWith('.heic')) return 'image/heic';
    return 'image/jpeg';
  }

  Future<void> _validateImageSource(String source) async {
    if (source.startsWith('assets/')) {
      await rootBundle.load(source);
      return;
    }

    final uri = Uri.tryParse(source);
    if (uri == null ||
        !const ['http', 'https'].contains(uri.scheme.toLowerCase()) ||
        !uri.hasAuthority) {
      throw ArgumentError('Enter a valid image URL or choose an image file.');
    }

    final imageStream = NetworkImage(
      source,
    ).resolve(const ImageConfiguration());
    final completer = Completer<void>();
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (image, synchronousCall) {
        if (!completer.isCompleted) completer.complete();
      },
      onError: (Object error, StackTrace? stackTrace) {
        if (!completer.isCompleted) {
          completer.completeError(error, stackTrace);
        }
      },
    );
    imageStream.addListener(listener);
    try {
      await completer.future.timeout(const Duration(seconds: 20));
    } finally {
      imageStream.removeListener(listener);
    }
  }

  Future<void> saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      if (_selectedImageBytes == null) {
        await _validateImageSource(imageController.text.trim());
      }
      final price = double.parse(priceController.text);
      final stock = int.parse(stockController.text);

      await FirebaseService.instance.addProduct(
        name: productNameController.text,
        category: categoryController.text,
        numericPrice: price,
        stock: stock,
        description: descriptionController.text,
        brand: brandController.text,
        image: _selectedImageBytes == null ? imageController.text.trim() : null,
        imageBytes: _selectedImageBytes,
        imageContentType: _selectedImageContentType,
        specifications: specificationsController.text,
        manufacturingDetails: {'details': manufacturingController.text.trim()},
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Product saved to Firebase successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save product: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  void dispose() {
    productNameController.dispose();
    categoryController.dispose();
    priceController.dispose();
    stockController.dispose();
    descriptionController.dispose();
    brandController.dispose();
    imageController.dispose();
    specificationsController.dispose();
    manufacturingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AdminDrawer(),
      appBar: AppBar(
        backgroundColor: kAppBarBlue,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Add Product',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            tooltip: 'Save',
            onPressed: _isSaving ? null : saveProduct,
          ),
        ],
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF68A5D2), Color(0xFF365D7B)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildUploadBox(),
                  const SizedBox(height: 20),

                  _buildLabel('Product Name *'),
                  const SizedBox(height: 6),
                  _buildTextFormField(
                    controller: productNameController,
                    hintText: 'e.g. Hex Head Screw M8',
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Enter product name'
                        : null,
                  ),
                  const SizedBox(height: 16),

                  _buildLabel('Category *'),
                  const SizedBox(height: 6),
                  _buildTextFormField(
                    controller: categoryController,
                    hintText: 'e.g. Fasteners, Hand Tools',
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Enter category' : null,
                  ),
                  const SizedBox(height: 16),

                  _buildLabel('Brand'),
                  const SizedBox(height: 6),
                  _buildTextFormField(
                    controller: brandController,
                    hintText: 'Brand name',
                  ),
                  const SizedBox(height: 16),

                  _buildLabel('Product image URL or asset path *'),
                  const SizedBox(height: 6),
                  _buildTextFormField(
                    controller: imageController,
                    hintText: 'https://... or assets/images/...',
                    onChanged: (_) {
                      if (_selectedImageBytes != null) {
                        setState(() {
                          _selectedImageBytes = null;
                          _selectedImageName = null;
                          _selectedImageContentType = null;
                        });
                      }
                    },
                    validator: (value) {
                      if (_selectedImageBytes != null) return null;
                      return value == null || value.trim().isEmpty
                          ? 'Choose or provide a product image'
                          : null;
                    },
                  ),
                  const SizedBox(height: 16),

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('Price (Rs.) *'),
                            const SizedBox(height: 6),
                            _buildTextFormField(
                              controller: priceController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              hintText: '0.00',
                              validator: (v) {
                                final value = double.tryParse(v?.trim() ?? '');
                                return value == null || value <= 0
                                    ? 'Enter a price greater than zero'
                                    : null;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('Stock *'),
                            const SizedBox(height: 6),
                            _buildTextFormField(
                              controller: stockController,
                              keyboardType: TextInputType.number,
                              hintText: '0',
                              validator: (v) {
                                final value = int.tryParse(v?.trim() ?? '');
                                return value == null || value < 0
                                    ? 'Enter a non-negative stock amount'
                                    : null;
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  _buildLabel('Description'),
                  const SizedBox(height: 6),
                  _buildTextFormField(
                    controller: descriptionController,
                    hintText: 'Enter brief product specifications...',
                    maxLines: 3,
                  ),
                  const SizedBox(height: 16),

                  _buildLabel('Specifications'),
                  const SizedBox(height: 6),
                  _buildTextFormField(
                    controller: specificationsController,
                    hintText: 'Enter product specifications',
                    maxLines: 3,
                  ),
                  const SizedBox(height: 16),

                  _buildLabel('Manufacturing details'),
                  const SizedBox(height: 6),
                  _buildTextFormField(
                    controller: manufacturingController,
                    hintText: 'Material, grade, finish, and other details',
                    maxLines: 3,
                  ),
                  const SizedBox(height: 28),

                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : saveProduct,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF365D7B),
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text(
                              'Save Product',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUploadBox() {
    return Container(
      width: double.infinity,
      height: 130,
      decoration: BoxDecoration(
        color: const Color(0xFFF9F9FF),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (_selectedImageBytes == null)
            SizedBox(
              width: 45,
              height: 45,
              child: CustomPaint(painter: UploadCloudPainter()),
            )
          else
            SizedBox(
              width: 58,
              height: 45,
              child: Image.memory(
                _selectedImageBytes!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.broken_image_outlined,
                  color: Color(0xFF6253D4),
                ),
              ),
            ),
          const SizedBox(height: 7),
          Text(
            _selectedImageName ?? 'Choose an image or provide its URL below',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black, fontSize: 12),
          ),
          SizedBox(
            height: 30,
            child: TextButton.icon(
              onPressed: _isSaving ? null : _pickProductImage,
              icon: const Icon(Icons.upload_outlined, size: 16),
              label: const Text('Choose image', style: TextStyle(fontSize: 11)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _buildTextFormField({
    required TextEditingController controller,
    required String hintText,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? Function(String?)? validator,
    void Function(String)? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator,
      onChanged: onChanged,
      style: const TextStyle(fontSize: 14, color: Colors.black),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF6BA8DF), width: 1.5),
        ),
        errorStyle: const TextStyle(color: Colors.white),
      ),
    );
  }
}

class UploadCloudPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = const Color(0xFF6253D4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final Path cloud = Path();
    cloud.moveTo(11, 31);
    cloud.cubicTo(5, 31, 2, 27, 2, 22);
    cloud.cubicTo(2, 17, 5, 13, 10, 13);
    cloud.cubicTo(10, 7, 14, 3, 19, 3);
    cloud.cubicTo(23, 3, 27, 6, 28, 10);
    cloud.cubicTo(33, 9, 38, 13, 38, 19);
    cloud.cubicTo(38, 25, 34, 29, 29, 29);

    canvas.drawPath(cloud, paint);

    canvas.drawCircle(const Offset(20, 30), 10, paint);

    final Paint arrowPaint = Paint()
      ..color = const Color(0xFF6253D4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(const Offset(20, 36), const Offset(20, 25), arrowPaint);
    canvas.drawLine(const Offset(20, 25), const Offset(16.5, 29), arrowPaint);
    canvas.drawLine(const Offset(20, 25), const Offset(23.5, 29), arrowPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
