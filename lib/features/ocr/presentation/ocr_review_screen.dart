import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Placeholder for OCR Review Screen - processes receipt image and shows editable form
class OcrReviewScreen extends ConsumerStatefulWidget {
  final String? imagePath;
  final String? rawText;

  const OcrReviewScreen({
    super.key,
    this.imagePath,
    this.rawText,
  });

  @override
  ConsumerState<OcrReviewScreen> createState() => _OcrReviewScreenState();
}

class _OcrReviewScreenState extends ConsumerState<OcrReviewScreen> {
  bool _isProcessing = true;
  
  // Form fields (would be populated by OCR service)
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _merchantController;
  late TextEditingController _dateController;
  late TextEditingController _totalController;
  late TextEditingController _taxController;
  late TextEditingController _subtotalController;
  
  @override
  void initState() {
    super.initState();
    _merchantController = TextEditingController();
    _dateController = TextEditingController();
    _totalController = TextEditingController();
    _taxController = TextEditingController();
    _subtotalController = TextEditingController();
    
    _processReceipt();
  }
  
  Future<void> _processReceipt() async {
    setState(() => _isProcessing = true);
    
    // Simulate OCR processing delay
    await Future.delayed(const Duration(seconds: 2));
    
    // In real implementation, call OCR service here
    // For now, just set placeholder values
    if (widget.rawText != null && widget.rawText!.isNotEmpty) {
      // Parse the raw text (would use OcrService in production)
    }
    
    setState(() => _isProcessing = false);
  }
  
  @override
  void dispose() {
    _merchantController.dispose();
    _dateController.dispose();
    _totalController.dispose();
    _taxController.dispose();
    _subtotalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Review Extracted Data'),
        actions: [
          IconButton(
            onPressed: () {
              // Save receipt logic
            },
            icon: const Icon(Icons.check),
          ),
        ],
      ),
      body: _isProcessing
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Processing receipt...'),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Receipt image thumbnail
                    if (widget.imagePath != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          File(widget.imagePath!),
                          height: 200,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                    const SizedBox(height: 24),
                    
                    // Merchant Name
                    TextFormField(
                      controller: _merchantController,
                      decoration: const InputDecoration(
                        labelText: 'Merchant Name',
                        prefixIcon: Icon(Icons.store),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter merchant name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    // Date
                    TextFormField(
                      controller: _dateController,
                      decoration: const InputDecoration(
                        labelText: 'Date',
                        prefixIcon: Icon(Icons.calendar_today),
                      ),
                      onTap: () async {
                        // Show date picker
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    // Row for Subtotal and Tax
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _subtotalController,
                            decoration: const InputDecoration(
                              labelText: 'Subtotal',
                              prefixText: '\$ ',
                            ),
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextFormField(
                            controller: _taxController,
                            decoration: const InputDecoration(
                              labelText: 'Tax',
                              prefixText: '\$ ',
                            ),
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    
                    // Total
                    TextFormField(
                      controller: _totalController,
                      decoration: const InputDecoration(
                        labelText: 'Total',
                        prefixText: '\$ ',
                        prefixStyle: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    
                    // Confidence indicator
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline, color: Colors.green),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Tap any field to correct the extracted data before saving.',
                              style: TextStyle(color: Colors.green[700]),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
