import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_constants.dart';
import '../../services/api_service.dart';
import '../../services/secure_storage_service.dart';

class LoansScreen extends StatefulWidget {
  const LoansScreen({super.key});
  @override
  State<LoansScreen> createState() => _LoansScreenState();
}

class _LoansScreenState extends State<LoansScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  List<Map<String, dynamic>> _loans = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final userId = await SecureStorageService.instance.getUserId();
    if (userId == null || !mounted) return;
    setState(() { _isLoading = true; _error = null; });
    try {
      final data = await ApiService.instance.get('/users/$userId/loans');
      if (mounted) {
        setState(() => _loans = (data as List? ?? []).cast<Map<String, dynamic>>());
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Failed to load loans');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // loan_type values from backend: "taken" (I borrowed) or "given" (I lent)
  List<Map<String, dynamic>> get _borrowed =>
      _loans.where((l) => l['loan_type']?.toString() == 'taken').toList();
  List<Map<String, dynamic>> get _lent =>
      _loans.where((l) => l['loan_type']?.toString() == 'given').toList();

  void _addLoan() => showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _AddLoanSheet(),
  ).then((_) => _load());

  Future<void> _delete(Map<String, dynamic> loan) async {
    final userId = await SecureStorageService.instance.getUserId();
    if (userId == null) return;
    final id = loan['id'];
    try {
      await ApiService.instance.delete('/users/$userId/loans/$id');
      setState(() => _loans.removeWhere((l) => l['id'] == id));
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: kBrand),
      );
    }
  }

  Future<void> _recordPayment(Map<String, dynamic> loan) async {
    final userId = await SecureStorageService.instance.getUserId();
    if (userId == null) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PaymentSheet(loan: loan, userId: userId),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? kBgDark : kBgLight,
      appBar: AppBar(
        title: const Text('Loans & Debts'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: _addLoan,
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: kBrand,
          labelColor: kBrand,
          unselectedLabelColor: isDark ? Colors.white54 : Colors.black45,
          tabs: const [
            Tab(icon: Icon(Icons.arrow_downward_rounded, size: 16), text: 'I Borrowed'),
            Tab(icon: Icon(Icons.arrow_upward_rounded, size: 16), text: 'I Lent'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: kBrand, strokeWidth: 2))
          : _error != null
              ? _ErrorView(error: _error!, onRetry: _load)
              : TabBarView(
                  controller: _tabs,
                  children: [
                    _LoanList(
                      loans: _borrowed,
                      isDark: isDark,
                      onAdd: _addLoan,
                      onDelete: _delete,
                      onPay: _recordPayment,
                      isBorrowed: true,
                    ),
                    _LoanList(
                      loans: _lent,
                      isDark: isDark,
                      onAdd: _addLoan,
                      onDelete: _delete,
                      onPay: _recordPayment,
                      isBorrowed: false,
                    ),
                  ],
                ),
    );
  }
}

// ---------------------------------------------------------------------------
// Loan list
// ---------------------------------------------------------------------------
class _LoanList extends StatelessWidget {
  const _LoanList({
    required this.loans,
    required this.isDark,
    required this.onAdd,
    required this.onDelete,
    required this.onPay,
    required this.isBorrowed,
  });
  final List<Map<String, dynamic>> loans;
  final bool isDark;
  final VoidCallback onAdd;
  final Future<void> Function(Map<String, dynamic>) onDelete;
  final Future<void> Function(Map<String, dynamic>) onPay;
  final bool isBorrowed;

  @override
  Widget build(BuildContext context) {
    if (loans.isEmpty) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(isBorrowed ? '💳' : '🤝', style: const TextStyle(fontSize: 48)),
        const SizedBox(height: 12),
        Text(
          isBorrowed ? "You haven't borrowed anything" : "You haven't lent anything",
          style: TextStyle(color: isDark ? Colors.white54 : Colors.black45, fontSize: 15),
        ),
        const SizedBox(height: 20),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(backgroundColor: kBrand, foregroundColor: Colors.white),
          onPressed: onAdd,
          icon: const Icon(Icons.add_rounded, size: 16),
          label: Text(isBorrowed ? 'Add Borrowed' : 'Add Lent'),
        ),
      ]));
    }

    final fmt = NumberFormat('#,##0.##', 'en_US');
    final totalAmount = loans.fold<double>(0, (s, l) => s + ((l['amount'] as num?)?.toDouble() ?? 0));
    final totalRemaining = loans.fold<double>(0, (s, l) => s + ((l['remaining'] as num?)?.toDouble() ?? 0));

    return RefreshIndicator(
      onRefresh: () => Future.value(),
      color: kBrand,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // Summary banner
          SliverToBoxAdapter(child: Container(
            margin: const EdgeInsets.fromLTRB(kPaddingPage, 16, kPaddingPage, 8),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isBorrowed
                    ? [const Color(0xFFB91C1C), kBrand]
                    : [const Color(0xFF15803D), kAccentGreen],
                begin: Alignment.topLeft, end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(kRadiusCard),
            ),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Total ${isBorrowed ? "Owed" : "Receivable"}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
                Text('${fmt.format(totalRemaining)} QAR',
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
              ])),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${loans.length} ${loans.length == 1 ? 'loan' : 'loans'}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
                Text('of ${fmt.format(totalAmount)} QAR total',
                  style: const TextStyle(color: Colors.white70, fontSize: 13)),
              ]),
            ]),
          )),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(kPaddingPage, 8, kPaddingPage, 100),
            sliver: SliverList(delegate: SliverChildBuilderDelegate(
              (_, i) => _LoanCard(
                loan: loans[i], isDark: isDark, isBorrowed: isBorrowed,
                onDelete: () => onDelete(loans[i]),
                onPay: () => onPay(loans[i]),
              ),
              childCount: loans.length,
            )),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Single loan card
// ---------------------------------------------------------------------------
class _LoanCard extends StatelessWidget {
  const _LoanCard({
    required this.loan, required this.isDark, required this.isBorrowed,
    required this.onDelete, required this.onPay,
  });
  final Map<String, dynamic> loan;
  final bool isDark, isBorrowed;
  final VoidCallback onDelete, onPay;

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.##', 'en_US');
    final amount = (loan['amount'] as num?)?.toDouble() ?? 0.0;
    final paid = (loan['amount_paid'] as num?)?.toDouble() ?? 0.0;
    final remaining = (loan['remaining'] as num?)?.toDouble() ?? (amount - paid);
    final person = loan['person_name']?.toString() ?? 'Unknown';
    final desc = loan['description']?.toString() ?? '';
    final dueDate = loan['due_date']?.toString() ?? '';
    final status = loan['status']?.toString() ?? 'pending';
    final isPaid = status == 'paid' || remaining <= 0;
    final isOverdue = !isPaid && dueDate.isNotEmpty &&
        DateTime.tryParse(dueDate)?.isBefore(DateTime.now()) == true;
    final progress = amount > 0 ? (paid / amount).clamp(0.0, 1.0) : 0.0;
    final color = isBorrowed ? kBrand : kAccentGreen;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? kCardDark : Colors.white,
        borderRadius: BorderRadius.circular(kRadiusCard),
        border: Border.all(
          color: isPaid
              ? kAccentGreen.withValues(alpha: 0.3)
              : isOverdue
                  ? kBrand.withValues(alpha: 0.4)
                  : (isDark ? Colors.white.withValues(alpha: 0.07) : Colors.black.withValues(alpha: 0.06)),
        ),
      ),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: color.withValues(alpha: 0.15),
              child: Text(
                person.isNotEmpty ? person[0].toUpperCase() : '?',
                style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(person,
                  style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 15, fontWeight: FontWeight.w700))),
                if (isPaid)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: kAccentGreen.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                    child: const Text('Paid ✓', style: TextStyle(color: kAccentGreen, fontSize: 11, fontWeight: FontWeight.w700)),
                  )
                else if (isOverdue)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: kBrand.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                    child: const Text('Overdue!', style: TextStyle(color: kAccentPink, fontSize: 11, fontWeight: FontWeight.w700)),
                  ),
              ]),
              if (desc.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(desc, style: TextStyle(color: isDark ? Colors.white54 : Colors.black45, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
              if (dueDate.isNotEmpty) ...[
                const SizedBox(height: 3),
                Row(children: [
                  Icon(Icons.calendar_today_rounded, size: 11, color: isOverdue ? kAccentPink : (isDark ? Colors.white38 : Colors.black38)),
                  const SizedBox(width: 4),
                  Text('Due: ${dueDate.split('T')[0]}',
                    style: TextStyle(color: isOverdue ? kAccentPink : (isDark ? Colors.white38 : Colors.black38), fontSize: 11)),
                ]),
              ],
            ])),
            const SizedBox(width: 8),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('${fmt.format(remaining)} QAR',
                style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.w800)),
              Text('of ${fmt.format(amount)} QAR',
                style: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontSize: 11)),
            ]),
          ]),
        ),
        // Progress bar
        if (amount > 0) Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.07),
              valueColor: AlwaysStoppedAnimation<Color>(isPaid ? kAccentGreen : color),
              minHeight: 6,
            ),
          ),
        ),
        // Action buttons
        if (!isPaid) Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: color, side: BorderSide(color: color.withValues(alpha: 0.5)),
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.payment_rounded, size: 16),
              label: const Text('Record Payment', style: TextStyle(fontSize: 12)),
              onPressed: onPay,
            )),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, size: 20),
              color: isDark ? Colors.white38 : Colors.black38,
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Delete loan?'),
                    content: const Text('This cannot be undone.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                      TextButton(onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Delete', style: TextStyle(color: Color(0xFFEF4444)))),
                    ],
                  ),
                );
                if (ok == true) onDelete();
              },
            ),
          ]),
        ),
        if (isPaid) const SizedBox(height: 12),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// Payment sheet
// ---------------------------------------------------------------------------
class _PaymentSheet extends StatefulWidget {
  const _PaymentSheet({required this.loan, required this.userId});
  final Map<String, dynamic> loan;
  final String userId;
  @override
  State<_PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<_PaymentSheet> {
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() { _amountCtrl.dispose(); _noteCtrl.dispose(); super.dispose(); }

  Future<void> _submit() async {
    final amount = double.tryParse(_amountCtrl.text);
    if (amount == null || amount <= 0) return;
    final loanId = widget.loan['id'];
    final newPaid = ((widget.loan['amount_paid'] as num?)?.toDouble() ?? 0.0) + amount;

    setState(() => _isLoading = true);
    try {
      await ApiService.instance.patch(
        '/users/${widget.userId}/loans/$loanId',
        {
          'amount_paid': newPaid,
          'status': newPaid >= ((widget.loan['amount'] as num?)?.toDouble() ?? 0) ? 'paid' : 'pending',
          'note': _noteCtrl.text.trim(),
        },
      );
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: kBrand),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final remaining = (widget.loan['remaining'] as num?)?.toDouble() ?? 0.0;
    final person = widget.loan['person_name']?.toString() ?? '';
    final fmt = NumberFormat('#,##0.##', 'en_US');

    return Container(
      decoration: BoxDecoration(
        color: isDark ? kCardDark : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(kRadiusSheet)),
      ),
      padding: EdgeInsets.only(left: kPaddingPage, right: kPaddingPage, top: 16, bottom: MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(
          color: isDark ? Colors.white.withValues(alpha: 0.2) : Colors.black.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(2),
        ))),
        const SizedBox(height: 20),
        Text('Record Payment', style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text('To: $person  •  Remaining: ${fmt.format(remaining)} QAR',
          style: TextStyle(color: isDark ? Colors.white54 : Colors.black45, fontSize: 13)),
        const SizedBox(height: 20),
        TextField(
          controller: _amountCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Amount Paid (QAR)', prefixIcon: Icon(Icons.payments_rounded)),
          style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _noteCtrl,
          decoration: const InputDecoration(labelText: 'Note (optional)'),
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
        ),
        const SizedBox(height: 24),
        Row(children: [
          Expanded(child: OutlinedButton(
            onPressed: () => _amountCtrl.text = remaining.toStringAsFixed(2),
            child: Text('Full (${fmt.format(remaining)})'),
          )),
          const SizedBox(width: 12),
          Expanded(child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFC42454), kBrand], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(kRadiusButton),
            ),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadiusButton))),
              onPressed: _isLoading ? null : _submit,
              child: _isLoading
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Save', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          )),
        ]),
      ])),
    );
  }
}

// ---------------------------------------------------------------------------
// Add loan sheet
// ---------------------------------------------------------------------------
class _AddLoanSheet extends StatefulWidget {
  const _AddLoanSheet();
  @override
  State<_AddLoanSheet> createState() => _AddLoanSheetState();
}

class _AddLoanSheetState extends State<_AddLoanSheet> {
  final _personCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _loanType = 'taken';
  DateTime? _dueDate;
  bool _isLoading = false;

  @override
  void dispose() { _personCtrl.dispose(); _amountCtrl.dispose(); _descCtrl.dispose(); super.dispose(); }

  Future<void> _pickDue() async {
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
      builder: (ctx, child) => Theme(data: Theme.of(ctx).copyWith(colorScheme: Theme.of(ctx).colorScheme.copyWith(primary: kBrand)), child: child!),
    );
    if (d != null && mounted) setState(() => _dueDate = d);
  }

  Future<void> _submit() async {
    if (_personCtrl.text.trim().isEmpty) return;
    final amount = double.tryParse(_amountCtrl.text);
    if (amount == null || amount <= 0) return;
    final userId = await SecureStorageService.instance.getUserId();
    if (userId == null || !mounted) return;

    setState(() => _isLoading = true);
    try {
      await ApiService.instance.post('/users/$userId/loans', {
        'loan_type': _loanType,
        'person_name': _personCtrl.text.trim(),
        'amount': amount,
        'description': _descCtrl.text.trim(),
        if (_dueDate != null) 'due_date': _dueDate!.toIso8601String(),
      });
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: kBrand),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? kCardDark : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(kRadiusSheet)),
      ),
      padding: EdgeInsets.only(left: kPaddingPage, right: kPaddingPage, top: 16, bottom: MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(
          color: isDark ? Colors.white.withValues(alpha: 0.2) : Colors.black.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(2),
        ))),
        const SizedBox(height: 20),
        Text('Track a Loan', style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 20),
        // Type toggle
        Row(children: [
          Expanded(child: _TypeBtn(label: '💳 I Borrowed', selected: _loanType == 'taken', color: kBrand, onTap: () => setState(() => _loanType = 'taken'))),
          const SizedBox(width: 12),
          Expanded(child: _TypeBtn(label: '🤝 I Lent', selected: _loanType == 'given', color: kAccentGreen, onTap: () => setState(() => _loanType = 'given'))),
        ]),
        const SizedBox(height: 16),
        TextField(
          controller: _personCtrl,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Person name'),
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _amountCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Amount (QAR)', prefixIcon: Icon(Icons.currency_exchange_rounded)),
          style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 18, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _descCtrl,
          decoration: const InputDecoration(labelText: 'Description / reason (optional)'),
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
        ),
        const SizedBox(height: 14),
        GestureDetector(
          onTap: _pickDue,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF2A1A1F) : const Color(0xFFF0E0E4),
              borderRadius: BorderRadius.circular(kRadiusButton),
              border: Border.all(color: isDark ? const Color(0xFF3A2028) : const Color(0xFFD6BBBF)),
            ),
            child: Row(children: [
              Icon(Icons.calendar_today_rounded, size: 18, color: isDark ? Colors.white54 : Colors.black45),
              const SizedBox(width: 12),
              Text(
                _dueDate != null ? 'Due: ${DateFormat('dd MMM yyyy').format(_dueDate!)}' : 'Set due date (optional)',
                style: TextStyle(color: isDark ? Colors.white.withValues(alpha: 0.7) : Colors.black54, fontSize: 14),
              ),
              const Spacer(),
              if (_dueDate != null) GestureDetector(
                onTap: () => setState(() => _dueDate = null),
                child: Icon(Icons.close_rounded, size: 16, color: isDark ? Colors.white38 : Colors.black38),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity, height: 52,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFC42454), kBrand], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(kRadiusButton),
            ),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadiusButton))),
              onPressed: _isLoading ? null : _submit,
              child: _isLoading
                  ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                  : const Text('Save Loan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
        ),
      ])),
    );
  }
}

class _TypeBtn extends StatelessWidget {
  const _TypeBtn({required this.label, required this.selected, required this.color, required this.onTap});
  final String label; final bool selected; final Color color; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 46,
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(kRadiusButton),
          border: Border.all(color: selected ? color : Colors.grey.withValues(alpha: 0.3), width: selected ? 1.5 : 1),
        ),
        child: Center(child: Text(label, style: TextStyle(color: selected ? color : Colors.grey, fontWeight: selected ? FontWeight.w700 : FontWeight.normal, fontSize: 13))),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.error, required this.onRetry});
  final String error; final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
    Text(error, style: const TextStyle(color: kAccentPink), textAlign: TextAlign.center),
    const SizedBox(height: 16),
    TextButton(onPressed: onRetry, child: const Text('Retry')),
  ]));
}
