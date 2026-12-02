import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_constants.dart';
import '../../services/api_service.dart';
import '../../services/secure_storage_service.dart';
import 'add_expense_sheet.dart';

class ExpensesTab extends StatefulWidget {
  const ExpensesTab({super.key});

  @override
  State<ExpensesTab> createState() => _ExpensesTabState();
}

class _ExpensesTabState extends State<ExpensesTab> {
  List<Map<String, dynamic>> _expenses = [];
  bool _isLoading = true;
  String? _error;

  late int _month;
  late int _year;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = now.month;
    _year = now.year;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadExpenses());
  }

  Future<void> _loadExpenses() async {
    final userId = await SecureStorageService.instance.getUserId();
    if (userId == null || !mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = await ApiService.instance
          .get('/users/$userId/expenses?month=$_month&year=$_year');
      if (mounted) {
        final list = (data as List?)?.cast<Map<String, dynamic>>() ?? [];
        setState(() => _expenses = list);
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Failed to load expenses');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteExpense(String id) async {
    final userId = await SecureStorageService.instance.getUserId();
    if (userId == null || !mounted) return;
    try {
      await ApiService.instance.delete('/expenses/$id');
      setState(() => _expenses.removeWhere((e) => e['id']?.toString() == id));
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: kBrand),
      );
    }
  }

  void _prevMonth() {
    setState(() {
      if (_month == 1) {
        _month = 12;
        _year--;
      } else {
        _month--;
      }
    });
    _loadExpenses();
  }

  void _nextMonth() {
    final now = DateTime.now();
    if (_year >= now.year && _month >= now.month) return;
    setState(() {
      if (_month == 12) {
        _month = 1;
        _year++;
      } else {
        _month++;
      }
    });
    _loadExpenses();
  }

  Map<String, List<Map<String, dynamic>>> _grouped() {
    final Map<String, List<Map<String, dynamic>>> groups = {};
    final now = DateTime.now();
    final today = DateFormat('yyyy-MM-dd').format(now);
    final yesterday = DateFormat('yyyy-MM-dd').format(now.subtract(const Duration(days: 1)));

    for (final e in _expenses) {
      final rawDate = e['date']?.toString() ?? '';
      String label;
      if (rawDate.startsWith(today)) {
        label = 'Today';
      } else if (rawDate.startsWith(yesterday)) {
        label = 'Yesterday';
      } else {
        try {
          final dt = DateTime.parse(rawDate);
          label = DateFormat('MMMM d, yyyy').format(dt);
        } catch (_) {
          label = rawDate;
        }
      }
      groups.putIfAbsent(label, () => []).add(e);
    }
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final monthName = DateFormat('MMMM yyyy').format(DateTime(_year, _month));
    final grouped = _grouped();
    final groupKeys = grouped.keys.toList();

    return Scaffold(
      backgroundColor: isDark ? kBgDark : kBgLight,
      appBar: AppBar(
        title: const Text('Expenses'),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => const AddExpenseSheet(),
            ).then((_) => _loadExpenses()),
          ),
        ],
      ),
      body: Column(
        children: [
          // Month selector
          Container(
            color: isDark ? kCardDark : Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: kPaddingPage),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: _prevMonth,
                  icon: const Icon(Icons.chevron_left_rounded),
                  color: kBrand,
                ),
                Text(
                  monthName,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                IconButton(
                  onPressed: _nextMonth,
                  icon: const Icon(Icons.chevron_right_rounded),
                  color: kBrand,
                ),
              ],
            ),
          ),

          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadExpenses,
              color: kBrand,
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: kBrand, strokeWidth: 2))
                  : _error != null
                      ? Center(
                          child: Text(_error!, style: const TextStyle(color: kAccentPink)),
                        )
                      : _expenses.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('\u{1F4B8}', style: const TextStyle(fontSize: 48)),
                                  const SizedBox(height: 12),
                                  Text(
                                    'No expenses in $monthName',
                                    style: TextStyle(
                                      color: isDark ? Colors.white54 : Colors.black45,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.only(bottom: 100, top: 8),
                              itemCount: groupKeys.length,
                              itemBuilder: (ctx, gi) {
                                final key = groupKeys[gi];
                                final items = grouped[key]!;
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(kPaddingPage, 16, kPaddingPage, 8),
                                      child: Text(
                                        key,
                                        style: TextStyle(
                                          color: isDark ? Colors.white60 : Colors.black54,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ),
                                    ...items.map((expense) => _ExpenseTile(
                                          expense: expense,
                                          isDark: isDark,
                                          onDelete: () => _deleteExpense(
                                              expense['id']?.toString() ?? ''),
                                        )),
                                  ],
                                );
                              },
                            ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Expense tile with swipe to delete
// ---------------------------------------------------------------------------

class _ExpenseTile extends StatelessWidget {
  const _ExpenseTile({
    required this.expense,
    required this.isDark,
    required this.onDelete,
  });

  final Map<String, dynamic> expense;
  final bool isDark;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final amount = (expense['amount'] as num?)?.toDouble() ?? 0.0;
    final isIncome = amount > 0;
    final fmt = NumberFormat('#,##0.##', 'en_US');
    final emoji = expense['icon']?.toString() ?? _categoryEmoji(expense['category']?.toString() ?? '');

    return Dismissible(
      key: Key(expense['id']?.toString() ?? UniqueKey().toString()),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        color: const Color(0xFFEF4444),
        child: const Icon(Icons.delete_rounded, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Delete expense?'),
            content: const Text('This action cannot be undone.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Delete', style: TextStyle(color: Color(0xFFEF4444))),
              ),
            ],
          ),
        );
      },
      onDismissed: (_) => onDelete(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(kPaddingPage, 0, kPaddingPage, 8),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark ? kCardDark : Colors.white,
            borderRadius: BorderRadius.circular(kRadiusCard),
            border: Border.all(
              color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.06),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(child: Text(emoji, style: const TextStyle(fontSize: 20))),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      expense['description']?.toString() ?? 'Expense',
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black87,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      expense['category']?.toString() ?? '',
                      style: TextStyle(
                        color: isDark ? Colors.white.withValues(alpha: 0.45) : Colors.black45,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${isIncome ? '+' : '-'} ${fmt.format(amount.abs())} QAR',
                style: TextStyle(
                  color: isIncome ? kAccentGreen : (isDark ? Colors.white : Colors.black87),
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _categoryEmoji(String name) {
    final n = name.toLowerCase();
    if (n.contains('food') || n.contains('dining')) return '\u{1F354}';
    if (n.contains('transport') || n.contains('car')) return '\u{1F697}';
    if (n.contains('house') || n.contains('rent')) return '\u{1F3E0}';
    if (n.contains('health')) return '\u{1F48A}';
    if (n.contains('entertainment')) return '\u{1F3AE}';
    if (n.contains('mobile') || n.contains('phone')) return '\u{1F4F1}';
    if (n.contains('grocery') || n.contains('supermarket')) return '\u{1F6D2}';
    if (n.contains('income') || n.contains('salary')) return '\u{1F4B0}';
    return '\u{1F4B3}';
  }
}
