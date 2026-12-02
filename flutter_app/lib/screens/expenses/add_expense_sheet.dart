import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_constants.dart';
import '../../services/api_service.dart';
import '../../services/secure_storage_service.dart';

class AddExpenseSheet extends StatefulWidget {
  const AddExpenseSheet({super.key});

  @override
  State<AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<AddExpenseSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  String? _selectedCategory;
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;
  List<Map<String, dynamic>> _categories = [];

  static const _fallbackCategories = [
    {'id': 'food', 'name': 'Food & Dining', 'icon': '\u{1F354}'},
    {'id': 'transport', 'name': 'Transport', 'icon': '\u{1F697}'},
    {'id': 'housing', 'name': 'Housing & Rent', 'icon': '\u{1F3E0}'},
    {'id': 'health', 'name': 'Health', 'icon': '\u{1F48A}'},
    {'id': 'entertainment', 'name': 'Entertainment', 'icon': '\u{1F3AE}'},
    {'id': 'mobile', 'name': 'Mobile & Internet', 'icon': '\u{1F4F1}'},
    {'id': 'grocery', 'name': 'Groceries', 'icon': '\u{1F6D2}'},
    {'id': 'shopping', 'name': 'Shopping', 'icon': '\u{1F6CD}'},
    {'id': 'education', 'name': 'Education', 'icon': '\u{1F4DA}'},
    {'id': 'other', 'name': 'Other', 'icon': '\u{1F4B8}'},
  ];

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final data = await ApiService.instance.get('/categories');
      if (mounted && data != null) {
        setState(() => _categories = (data as List).cast<Map<String, dynamic>>());
      }
    } catch (_) {
      if (mounted) {
        setState(() => _categories = List<Map<String, dynamic>>.from(_fallbackCategories));
      }
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx).colorScheme.copyWith(primary: kBrand),
        ),
        child: child!,
      ),
    );
    if (picked != null && mounted) setState(() => _selectedDate = picked);
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a category'), backgroundColor: kBrand),
      );
      return;
    }

    final userId = await SecureStorageService.instance.getUserId();
    if (userId == null || !mounted) return;

    setState(() => _isLoading = true);
    try {
      await ApiService.instance.post('/users/$userId/expenses', {
        'amount': double.parse(_amountCtrl.text.replaceAll(',', '')),
        'description': _descCtrl.text.trim(),
        'category': _selectedCategory,
        'date': DateFormat('yyyy-MM-dd').format(_selectedDate),
      });
      if (mounted) {
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Expense added successfully'),
            backgroundColor: kAccentGreen,
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: kBrand),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? kCardDark : Colors.white;
    final displayCategories = _categories.isNotEmpty
        ? _categories
        : List<Map<String, dynamic>>.from(_fallbackCategories);

    return Container(
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(kRadiusSheet)),
      ),
      padding: EdgeInsets.only(
        left: kPaddingPage,
        right: kPaddingPage,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withValues(alpha: 0.2) : Colors.black.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              Text(
                'Add Expense',
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 20),

              // Amount
              TextFormField(
                controller: _amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                autofocus: true,
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
                decoration: const InputDecoration(
                  labelText: 'Amount (QAR)',
                  prefixIcon: Icon(Icons.currency_exchange_rounded),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Enter amount';
                  final n = double.tryParse(v.replaceAll(',', ''));
                  if (n == null || n <= 0) return 'Enter a valid amount';
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // Description
              TextFormField(
                controller: _descCtrl,
                style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                decoration: const InputDecoration(
                  labelText: 'Description',
                  prefixIcon: Icon(Icons.edit_outlined),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter description' : null,
              ),
              const SizedBox(height: 14),

              // Date picker
              GestureDetector(
                onTap: _pickDate,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF2A1A1F) : const Color(0xFFF0E0E4),
                    borderRadius: BorderRadius.circular(kRadiusButton),
                    border: Border.all(
                      color: isDark ? const Color(0xFF3A2028) : const Color(0xFFD6BBBF),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.calendar_today_rounded,
                        size: 20,
                        color: isDark ? Colors.white.withValues(alpha: 0.5) : Colors.black45,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        DateFormat('MMMM d, yyyy').format(_selectedDate),
                        style: TextStyle(
                          color: isDark ? Colors.white.withValues(alpha: 0.85) : Colors.black87,
                          fontSize: 16,
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        Icons.arrow_drop_down_rounded,
                        color: isDark ? Colors.white.withValues(alpha: 0.5) : Colors.black45,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Category label
              Text(
                'Category',
                style: TextStyle(
                  color: isDark ? Colors.white.withValues(alpha: 0.7) : Colors.black54,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),

              // Category grid
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: displayCategories.map((cat) {
                  final id = cat['id']?.toString() ?? cat['name']?.toString() ?? '';
                  final name = cat['name']?.toString() ?? id;
                  final icon = cat['icon']?.toString() ?? '\u{1F4B8}';
                  final selected = _selectedCategory == id;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedCategory = id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected ? kBrand : (isDark ? Colors.white.withValues(alpha: 0.07) : Colors.black.withValues(alpha: 0.04)),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected ? kBrand : (isDark ? Colors.white.withValues(alpha: 0.12) : Colors.black.withValues(alpha: 0.1)),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(icon, style: const TextStyle(fontSize: 14)),
                          const SizedBox(width: 6),
                          Text(
                            name,
                            style: TextStyle(
                              color: selected ? Colors.white : (isDark ? Colors.white.withValues(alpha: 0.75) : Colors.black.withValues(alpha: 0.7)),
                              fontSize: 12,
                              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),

              // Submit
              SizedBox(
                width: double.infinity,
                height: 52,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFC42454), kBrand],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(kRadiusButton),
                    boxShadow: [
                      BoxShadow(
                        color: kBrand.withValues(alpha: 0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(kRadiusButton),
                      ),
                    ),
                    onPressed: _isLoading ? null : _submit,
                    child: _isLoading
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                          )
                        : const Text(
                            'Save Expense',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
