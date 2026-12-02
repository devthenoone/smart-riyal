import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_constants.dart';
import '../../services/api_service.dart';
import '../../services/secure_storage_service.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  int _modeIndex = 0; // 0 = Receipt, 1 = Invoice
  File? _imageFile;
  bool _isScanning = false;
  Map<String, dynamic>? _scanResult;
  String? _error;

  final _picker = ImagePicker();

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(source: source, imageQuality: 85);
      if (picked == null || !mounted) return;
      setState(() {
        _imageFile = File(picked.path);
        _scanResult = null;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not access camera/gallery');
    }
  }

  Future<void> _scan() async {
    if (_imageFile == null) return;
    final userId = await SecureStorageService.instance.getUserId();
    if (userId == null || !mounted) return;

    setState(() {
      _isScanning = true;
      _error = null;
    });

    try {
      final bytes = await _imageFile!.readAsBytes();
      final endpoint = _modeIndex == 0 ? 'scan-receipt' : 'scan-invoice';

      final data = await ApiService.instance.uploadFile(
        '/users/$userId/$endpoint',
        fieldName: 'file',
        fileBytes: bytes,
        fileName: _modeIndex == 0 ? 'receipt.jpg' : 'invoice.pdf',
        mimeType: _modeIndex == 0 ? 'image/jpeg' : 'application/pdf',
      );
      if (mounted) setState(() => _scanResult = data as Map<String, dynamic>?);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Scan failed. Please try again.');
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  Future<void> _confirmExpense() async {
    if (_scanResult == null) return;
    final userId = await SecureStorageService.instance.getUserId();
    if (userId == null || !mounted) return;

    try {
      await ApiService.instance.post('/users/$userId/expenses', {
        'amount': _scanResult!['amount'] ?? 0,
        'description': _scanResult!['merchant']?.toString() ?? 'Scanned expense',
        'category': _scanResult!['category']?.toString() ?? 'Other',
        'date': _scanResult!['date']?.toString() ?? DateFormat('yyyy-MM-dd').format(DateTime.now()),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Expense saved!'), backgroundColor: kAccentGreen),
      );
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: kBrand),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fmt = NumberFormat('#,##0.##', 'en_US');

    return Scaffold(
      backgroundColor: isDark ? kBgDark : kBgLight,
      appBar: AppBar(title: const Text('Smart Scanner')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(kPaddingPage, 16, kPaddingPage, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Mode toggle
            Container(
              decoration: BoxDecoration(
                color: isDark ? kCardDark : Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: ['Receipt', 'Invoice'].asMap().entries.map((entry) {
                  final selected = _modeIndex == entry.key;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() {
                        _modeIndex = entry.key;
                        _scanResult = null;
                        _imageFile = null;
                        _error = null;
                      }),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: selected ? kBrand : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          entry.value,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: selected ? Colors.white : (isDark ? Colors.white54 : Colors.black45),
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 24),

            // Image area
            GestureDetector(
              onTap: () => _showImageSourceSheet(),
              child: Container(
                width: double.infinity,
                height: 240,
                decoration: BoxDecoration(
                  color: isDark ? kCardDark : Colors.white,
                  borderRadius: BorderRadius.circular(kRadiusCard),
                  border: Border.all(
                    color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.08),
                    style: BorderStyle.solid,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: _imageFile != null
                    ? Image.file(_imageFile!, fit: BoxFit.cover)
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: kAccentGold.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.document_scanner_rounded, color: kAccentGold, size: 36),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Tap to take or upload a photo',
                            style: TextStyle(
                              color: isDark ? Colors.white60 : Colors.black54,
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Supports receipts & invoices',
                            style: TextStyle(
                              color: isDark ? Colors.white38 : Colors.black38,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
              ),
            ),

            const SizedBox(height: 20),

            // Action buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickImage(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_rounded),
                    label: const Text('Camera'),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: kBrand.withValues(alpha: 0.5)),
                      foregroundColor: kBrand,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadiusButton)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickImage(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_rounded),
                    label: const Text('Gallery'),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: kBrand.withValues(alpha: 0.5)),
                      foregroundColor: kBrand,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadiusButton)),
                    ),
                  ),
                ),
              ],
            ),

            if (_imageFile != null) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [kAccentGold, Color(0xFFD97706)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(kRadiusButton),
                  ),
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadiusButton)),
                    ),
                    onPressed: _isScanning ? null : _scan,
                    icon: _isScanning
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.document_scanner_rounded),
                    label: Text(_isScanning ? 'Scanning...' : 'Scan ${_modeIndex == 0 ? 'Receipt' : 'Invoice'}'),
                  ),
                ),
              ),
            ],

            if (_error != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(kRadiusButton),
                  border: Border.all(color: const Color(0xFFEF4444).withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: Color(0xFFEF4444)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(_error!, style: const TextStyle(color: Color(0xFFEF4444), fontSize: 13)),
                    ),
                  ],
                ),
              ),
            ],

            // Scan result
            if (_scanResult != null) ...[
              const SizedBox(height: 24),
              Text(
                'Scan Result',
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? kCardDark : Colors.white,
                  borderRadius: BorderRadius.circular(kRadiusCard),
                  border: Border.all(color: kAccentGreen.withValues(alpha: 0.3)),
                ),
                child: Column(
                  children: [
                    _ResultRow(
                      label: 'Amount',
                      value: 'QAR ${fmt.format((_scanResult!['amount'] as num?)?.toDouble() ?? 0)}',
                      isDark: isDark,
                      highlight: true,
                    ),
                    const Divider(height: 20),
                    _ResultRow(
                      label: 'Merchant',
                      value: _scanResult!['merchant']?.toString() ?? '-',
                      isDark: isDark,
                    ),
                    const Divider(height: 20),
                    _ResultRow(
                      label: 'Category',
                      value: _scanResult!['category']?.toString() ?? '-',
                      isDark: isDark,
                    ),
                    const Divider(height: 20),
                    _ResultRow(
                      label: 'Date',
                      value: _scanResult!['date']?.toString() ?? '-',
                      isDark: isDark,
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kAccentGreen,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadiusButton)),
                        ),
                        onPressed: _confirmExpense,
                        icon: const Icon(Icons.check_circle_rounded),
                        label: const Text('Confirm & Save Expense', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).brightness == Brightness.dark ? kCardDark : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(kRadiusSheet)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(kPaddingPage),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Material(
                color: Colors.transparent,
                child: ListTile(
                  leading: const Icon(Icons.camera_alt_rounded, color: kBrand),
                  title: const Text('Take a photo'),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadiusCard)),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.camera);
                  },
                ),
              ),
              Material(
                color: Colors.transparent,
                child: ListTile(
                  leading: const Icon(Icons.photo_library_rounded, color: kBrand),
                  title: const Text('Choose from gallery'),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadiusCard)),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.gallery);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.label, required this.value, required this.isDark, this.highlight = false});
  final String label;
  final String value;
  final bool isDark;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: isDark ? Colors.white54 : Colors.black45,
            fontSize: 13,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: highlight ? kAccentGreen : (isDark ? Colors.white : Colors.black87),
            fontSize: highlight ? 18 : 14,
            fontWeight: highlight ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
