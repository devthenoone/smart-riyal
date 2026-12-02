import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_constants.dart';
import '../../services/api_service.dart';
import '../../services/secure_storage_service.dart';

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key});
  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  List<Map<String, dynamic>> _projects = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final userId = await SecureStorageService.instance.getUserId();
    if (userId == null || !mounted) return;
    setState(() { _isLoading = true; _error = null; });
    try {
      final data = await ApiService.instance.get('/users/$userId/projects');
      if (mounted) setState(() => _projects = (data as List? ?? []).cast<Map<String, dynamic>>());
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Failed to load projects');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _addProject() => showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _AddProjectSheet(),
  ).then((_) => _load());

  Future<void> _addPayment(Map<String, dynamic> proj) async {
    final userId = await SecureStorageService.instance.getUserId();
    if (userId == null || !mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddPaymentSheet(project: proj, userId: userId),
    );
    _load();
  }

  Future<void> _delete(Map<String, dynamic> proj) async {
    final userId = await SecureStorageService.instance.getUserId();
    if (userId == null) return;
    final id = proj['id'];
    try {
      await ApiService.instance.delete('/users/$userId/projects/$id');
      setState(() => _projects.removeWhere((p) => p['id'] == id));
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: kBrand),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fmt = NumberFormat('#,##0.##', 'en_US');

    final totalContract = _projects.fold<double>(0, (s, p) => s + ((p['contract_amount'] as num?)?.toDouble() ?? 0));
    final totalReceived = _projects.fold<double>(0, (s, p) => s + ((p['amount_received'] as num?)?.toDouble() ?? 0));
    final totalPending  = _projects.fold<double>(0, (s, p) => s + ((p['pending'] as num?)?.toDouble() ?? 0));

    return Scaffold(
      backgroundColor: isDark ? kBgDark : kBgLight,
      appBar: AppBar(
        title: const Text('Projects'),
        actions: [
          IconButton(icon: const Icon(Icons.add_rounded), onPressed: _addProject),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: kBrand, strokeWidth: 2))
          : _error != null
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(_error!, style: const TextStyle(color: kAccentPink)),
                  const SizedBox(height: 16),
                  TextButton(onPressed: _load, child: const Text('Retry')),
                ]))
              : RefreshIndicator(
                  onRefresh: _load,
                  color: kBrand,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      // Summary cards
                      if (_projects.isNotEmpty) SliverToBoxAdapter(child: Padding(
                        padding: const EdgeInsets.fromLTRB(kPaddingPage, 16, kPaddingPage, 8),
                        child: Row(children: [
                          _SummaryCard(label: 'Contracted', value: '${fmt.format(totalContract)} QAR', color: kAccentGold, isDark: isDark),
                          const SizedBox(width: 10),
                          _SummaryCard(label: 'Received', value: '${fmt.format(totalReceived)} QAR', color: kAccentGreen, isDark: isDark),
                          const SizedBox(width: 10),
                          _SummaryCard(label: 'Pending', value: '${fmt.format(totalPending)} QAR', color: kBrand, isDark: isDark),
                        ]),
                      )),

                      _projects.isEmpty
                          ? SliverFillRemaining(child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                              const Text('🏗️', style: TextStyle(fontSize: 48)),
                              const SizedBox(height: 12),
                              Text('No projects yet', style: TextStyle(color: isDark ? Colors.white54 : Colors.black45, fontSize: 15)),
                              const SizedBox(height: 20),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(backgroundColor: kBrand, foregroundColor: Colors.white),
                                onPressed: _addProject,
                                icon: const Icon(Icons.add_rounded, size: 16),
                                label: const Text('Add Project'),
                              ),
                            ])))
                          : SliverPadding(
                              padding: const EdgeInsets.fromLTRB(kPaddingPage, 8, kPaddingPage, 100),
                              sliver: SliverList(delegate: SliverChildBuilderDelegate(
                                (_, i) => _ProjectCard(
                                  project: _projects[i],
                                  isDark: isDark,
                                  onAddPayment: () => _addPayment(_projects[i]),
                                  onDelete: () => _delete(_projects[i]),
                                ),
                                childCount: _projects.length,
                              )),
                            ),
                    ],
                  ),
                ),
    );
  }
}

// ---------------------------------------------------------------------------
// Project card
// ---------------------------------------------------------------------------
class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.project, required this.isDark, required this.onAddPayment, required this.onDelete});
  final Map<String, dynamic> project;
  final bool isDark;
  final VoidCallback onAddPayment, onDelete;

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.##', 'en_US');
    final contract  = (project['contract_amount'] as num?)?.toDouble() ?? 0.0;
    final received  = (project['amount_received'] as num?)?.toDouble() ?? 0.0;
    final spent     = (project['amount_spent'] as num?)?.toDouble() ?? 0.0;
    final profit    = (project['profit'] as num?)?.toDouble() ?? (received - spent);
    final pending   = (project['pending'] as num?)?.toDouble() ?? (contract - received);
    final name      = project['project_name']?.toString() ?? 'Project';
    final client    = project['client_name']?.toString() ?? '';
    final status    = project['status']?.toString() ?? 'active';
    final deadline  = project['deadline']?.toString() ?? '';
    final progress  = contract > 0 ? (received / contract).clamp(0.0, 1.0) : 0.0;
    final isComplete = status == 'completed';
    final isOverdue = !isComplete && deadline.isNotEmpty &&
        DateTime.tryParse(deadline)?.isBefore(DateTime.now()) == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: isDark ? kCardDark : Colors.white,
        borderRadius: BorderRadius.circular(kRadiusCard),
        border: Border.all(
          color: isComplete
              ? kAccentGreen.withValues(alpha: 0.3)
              : isOverdue
                  ? kBrand.withValues(alpha: 0.4)
                  : (isDark ? Colors.white.withValues(alpha: 0.07) : Colors.black.withValues(alpha: 0.06)),
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isComplete ? [kAccentGreen, const Color(0xFF15803D)] : [const Color(0xFFC42454), kBrand],
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : 'P',
                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
              )),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 16, fontWeight: FontWeight.w700)),
              if (client.isNotEmpty) Text(client, style: TextStyle(color: isDark ? Colors.white54 : Colors.black45, fontSize: 13)),
              if (deadline.isNotEmpty) Row(children: [
                Icon(Icons.calendar_today_rounded, size: 11, color: isOverdue ? kAccentPink : (isDark ? Colors.white38 : Colors.black38)),
                const SizedBox(width: 4),
                Text('Deadline: ${deadline.split('T')[0]}',
                  style: TextStyle(color: isOverdue ? kAccentPink : (isDark ? Colors.white38 : Colors.black38), fontSize: 11)),
              ]),
            ])),
            _StatusBadge(status: status),
          ]),
        ),

        // Financial stats
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            _FinStat(label: 'Contract', value: '${fmt.format(contract)} QAR', color: kAccentGold, isDark: isDark),
            const SizedBox(width: 8),
            _FinStat(label: 'Received', value: '${fmt.format(received)} QAR', color: kAccentGreen, isDark: isDark),
            const SizedBox(width: 8),
            _FinStat(label: profit >= 0 ? 'Profit' : 'Loss', value: '${fmt.format(profit.abs())} QAR', color: profit >= 0 ? kAccentGreen : kBrand, isDark: isDark),
          ]),
        ),

        // Progress bar
        if (contract > 0) Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Payment progress', style: TextStyle(color: isDark ? Colors.white54 : Colors.black45, fontSize: 11)),
              Text('${(progress * 100).toStringAsFixed(0)}%', style: TextStyle(color: kBrand, fontSize: 11, fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.07),
                valueColor: AlwaysStoppedAnimation<Color>(isComplete ? kAccentGreen : kBrand),
              ),
            ),
            if (pending > 0) Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('${fmt.format(pending)} QAR still pending',
                style: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontSize: 11)),
            ),
          ]),
        ),

        // Actions
        if (!isComplete) Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: kAccentGreen, side: BorderSide(color: kAccentGreen.withValues(alpha: 0.5)),
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('Add Payment', style: TextStyle(fontSize: 12)),
              onPressed: onAddPayment,
            )),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, size: 20),
              color: isDark ? Colors.white38 : Colors.black38,
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Delete project?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                      TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: Color(0xFFEF4444)))),
                    ],
                  ),
                );
                if (ok == true) onDelete();
              },
            ),
          ]),
        ),
        if (isComplete) const SizedBox(height: 12),

        // Payment history
        if ((project['payments'] as List?)?.isNotEmpty == true)
          _PaymentHistory(payments: (project['payments'] as List).cast<Map<String, dynamic>>(), isDark: isDark),
      ]),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final String status;
  @override
  Widget build(BuildContext context) {
    final isComplete = status == 'completed';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isComplete ? kAccentGreen.withValues(alpha: 0.15) : kAccentGold.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        isComplete ? 'Completed ✓' : 'Active',
        style: TextStyle(color: isComplete ? kAccentGreen : kAccentGold, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _FinStat extends StatelessWidget {
  const _FinStat({required this.label, required this.value, required this.color, required this.isDark});
  final String label, value; final Color color; final bool isDark;
  @override
  Widget build(BuildContext context) => Expanded(child: Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(color: color.withValues(alpha: 0.75), fontSize: 10, fontWeight: FontWeight.w500)),
      const SizedBox(height: 2),
      Text(value, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
    ]),
  ));
}

class _PaymentHistory extends StatelessWidget {
  const _PaymentHistory({required this.payments, required this.isDark});
  final List<Map<String, dynamic>> payments;
  final bool isDark;
  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.##', 'en_US');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(color: isDark ? Colors.white.withValues(alpha: 0.07) : Colors.black.withValues(alpha: 0.07)),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Text('Payment History', style: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.5)),
        ),
        ...payments.take(3).map((p) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(children: [
            const Icon(Icons.check_circle_rounded, size: 14, color: kAccentGreen),
            const SizedBox(width: 8),
            Expanded(child: Text(p['note']?.toString().isNotEmpty == true ? p['note'] : 'Payment received',
              style: TextStyle(color: isDark ? Colors.white54 : Colors.black45, fontSize: 12))),
            Text('${fmt.format((p['amount'] as num?)?.toDouble() ?? 0)} QAR',
              style: const TextStyle(color: kAccentGreen, fontSize: 12, fontWeight: FontWeight.w700)),
          ]),
        )),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.label, required this.value, required this.color, required this.isDark});
  final String label, value; final Color color; final bool isDark;
  @override
  Widget build(BuildContext context) => Expanded(child: Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: isDark ? kCardDark : Colors.white,
      borderRadius: BorderRadius.circular(kRadiusCard),
      border: Border.all(color: color.withValues(alpha: 0.2)),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(color: isDark ? Colors.white54 : Colors.black45, fontSize: 11)),
      const SizedBox(height: 4),
      Text(value, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w800), overflow: TextOverflow.ellipsis),
    ]),
  ));
}

// ---------------------------------------------------------------------------
// Add payment sheet
// ---------------------------------------------------------------------------
class _AddPaymentSheet extends StatefulWidget {
  const _AddPaymentSheet({required this.project, required this.userId});
  final Map<String, dynamic> project;
  final String userId;
  @override
  State<_AddPaymentSheet> createState() => _AddPaymentSheetState();
}
class _AddPaymentSheetState extends State<_AddPaymentSheet> {
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() { _amountCtrl.dispose(); _noteCtrl.dispose(); super.dispose(); }

  Future<void> _submit() async {
    final amount = double.tryParse(_amountCtrl.text);
    if (amount == null || amount <= 0) return;
    setState(() => _isLoading = true);
    try {
      await ApiService.instance.patch(
        '/users/${widget.userId}/projects/${widget.project['id']}/payment',
        {'amount': amount, 'note': _noteCtrl.text.trim()},
      );
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message), backgroundColor: kBrand));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fmt = NumberFormat('#,##0.##', 'en_US');
    final pending = (widget.project['pending'] as num?)?.toDouble() ?? 0.0;

    return Container(
      decoration: BoxDecoration(color: isDark ? kCardDark : Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(kRadiusSheet))),
      padding: EdgeInsets.only(left: kPaddingPage, right: kPaddingPage, top: 16, bottom: MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: isDark ? Colors.white.withValues(alpha: 0.2) : Colors.black.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: 20),
        Text('Add Payment Received', style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text('${widget.project['project_name']} • Pending: ${fmt.format(pending)} QAR',
          style: TextStyle(color: isDark ? Colors.white54 : Colors.black45, fontSize: 13)),
        const SizedBox(height: 20),
        TextField(
          controller: _amountCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Amount Received (QAR)', prefixIcon: Icon(Icons.payments_rounded)),
          style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _noteCtrl,
          decoration: const InputDecoration(labelText: 'Note (optional, e.g. "Milestone 1")'),
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
        ),
        const SizedBox(height: 24),
        Row(children: [
          Expanded(child: OutlinedButton(
            onPressed: () => _amountCtrl.text = pending.toStringAsFixed(2),
            child: Text('Full (${fmt.format(pending)})'),
          )),
          const SizedBox(width: 12),
          Expanded(child: DecoratedBox(
            decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFC42454), kBrand], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(kRadiusButton)),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadiusButton))),
              onPressed: _isLoading ? null : _submit,
              child: _isLoading ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Save', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          )),
        ]),
      ])),
    );
  }
}

// ---------------------------------------------------------------------------
// Add project sheet
// ---------------------------------------------------------------------------
class _AddProjectSheet extends StatefulWidget {
  const _AddProjectSheet();
  @override
  State<_AddProjectSheet> createState() => _AddProjectSheetState();
}
class _AddProjectSheetState extends State<_AddProjectSheet> {
  final _nameCtrl = TextEditingController();
  final _clientCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  DateTime? _deadline;
  bool _isLoading = false;

  @override
  void dispose() { _nameCtrl.dispose(); _clientCtrl.dispose(); _descCtrl.dispose(); _amountCtrl.dispose(); super.dispose(); }

  Future<void> _pickDeadline() async {
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
      builder: (ctx, child) => Theme(data: Theme.of(ctx).copyWith(colorScheme: Theme.of(ctx).colorScheme.copyWith(primary: kBrand)), child: child!),
    );
    if (d != null && mounted) setState(() => _deadline = d);
  }

  Future<void> _submit() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    final userId = await SecureStorageService.instance.getUserId();
    if (userId == null || !mounted) return;
    setState(() => _isLoading = true);
    try {
      await ApiService.instance.post('/users/$userId/projects', {
        'project_name': _nameCtrl.text.trim(),
        'client_name': _clientCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'contract_amount': double.tryParse(_amountCtrl.text) ?? 0.0,
        'start_date': DateTime.now().toIso8601String(),
        if (_deadline != null) 'deadline': _deadline!.toIso8601String(),
      });
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message), backgroundColor: kBrand));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(color: isDark ? kCardDark : Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(kRadiusSheet))),
      padding: EdgeInsets.only(left: kPaddingPage, right: kPaddingPage, top: 16, bottom: MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: isDark ? Colors.white.withValues(alpha: 0.2) : Colors.black.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: 20),
        Text('New Project', style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 20),
        TextField(controller: _nameCtrl, autofocus: true, decoration: const InputDecoration(labelText: 'Project name *', prefixIcon: Icon(Icons.work_rounded)), style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
        const SizedBox(height: 14),
        TextField(controller: _clientCtrl, decoration: const InputDecoration(labelText: 'Client name', prefixIcon: Icon(Icons.person_rounded)), style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
        const SizedBox(height: 14),
        TextField(
          controller: _amountCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Contract amount (QAR)', prefixIcon: Icon(Icons.currency_exchange_rounded)),
          style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 18, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 14),
        TextField(controller: _descCtrl, decoration: const InputDecoration(labelText: 'Description (optional)'), style: TextStyle(color: isDark ? Colors.white : Colors.black87), maxLines: 2),
        const SizedBox(height: 14),
        GestureDetector(
          onTap: _pickDeadline,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF2A1A1F) : const Color(0xFFF0E0E4),
              borderRadius: BorderRadius.circular(kRadiusButton),
              border: Border.all(color: isDark ? const Color(0xFF3A2028) : const Color(0xFFD6BBBF)),
            ),
            child: Row(children: [
              Icon(Icons.event_rounded, size: 18, color: isDark ? Colors.white54 : Colors.black45),
              const SizedBox(width: 12),
              Text(
                _deadline != null ? 'Deadline: ${DateFormat('dd MMM yyyy').format(_deadline!)}' : 'Set deadline (optional)',
                style: TextStyle(color: isDark ? Colors.white.withValues(alpha: 0.7) : Colors.black54, fontSize: 14),
              ),
              const Spacer(),
              if (_deadline != null) GestureDetector(
                onTap: () => setState(() => _deadline = null),
                child: Icon(Icons.close_rounded, size: 16, color: isDark ? Colors.white38 : Colors.black38),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity, height: 52,
          child: DecoratedBox(
            decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFC42454), kBrand], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(kRadiusButton)),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadiusButton))),
              onPressed: _isLoading ? null : _submit,
              child: _isLoading ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)) : const Text('Create Project', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
        ),
      ])),
    );
  }
}
