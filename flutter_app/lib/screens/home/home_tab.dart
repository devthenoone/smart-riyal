import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../services/secure_storage_service.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  Map<String, dynamic>? _report;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadReport());
  }

  Future<void> _loadReport() async {
    final userId = await SecureStorageService.instance.getUserId();
    if (userId == null || !mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = await ApiService.instance.get('/users/$userId/report');
      if (mounted) setState(() => _report = data as Map<String, dynamic>?);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'Failed to load report');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fmt = NumberFormat('#,##0.##', 'en_US');

    final balance = _num('available_balance') ?? _num('balance') ?? 0.0;
    final score = (_num('financial_score') ?? _num('score') ?? 0.0).toInt();
    final spent = _num('total_spent') ?? _num('spent') ?? 0.0;
    final saved = _num('total_saved') ?? _num('saved') ?? 0.0;
    final salary = _num('salary') ?? user?.salary ?? 0.0;
    final projectsIncome = _num('projects_income') ?? _num('extra_income') ?? 0.0;
    final budgetPct = salary > 0 ? ((spent / salary) * 100).clamp(0.0, 100.0) : 0.0;
    final remaining = salary - spent;

    final categories = (_report?['categories'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final transactions = (_report?['recent_transactions'] as List?) ??
        (_report?['transactions'] as List?) ??
        _demoTransactions;

    return RefreshIndicator(
      onRefresh: _loadReport,
      color: kBrand,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // ── Hero card ───────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF1a040f), kBrand],
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(kPaddingPage, 16, kPaddingPage, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top row
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _greeting(),
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.65),
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Hi, ${user?.firstName ?? 'there'} \u{1F44B}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Settings icon
                          IconButton(
                            onPressed: () => Navigator.pushNamed(context, '/settings'),
                            icon: const Icon(Icons.settings_rounded, color: Colors.white),
                          ),
                          // Avatar
                          GestureDetector(
                            onTap: () => Navigator.pushNamed(context, '/settings'),
                            child: CircleAvatar(
                              radius: 22,
                              backgroundColor: Colors.white.withValues(alpha: 0.18),
                              child: Text(
                                (user?.firstName ?? '?').substring(0, 1).toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 28),

                      // Balance + Score row
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Available This Month',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.65),
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                _isLoading
                                    ? Container(
                                        height: 40,
                                        width: 180,
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                      )
                                    : RichText(
                                        text: TextSpan(
                                          children: [
                                            TextSpan(
                                              text: 'QAR ',
                                              style: TextStyle(
                                                color: Colors.white.withValues(alpha: 0.75),
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            TextSpan(
                                              text: fmt.format(balance),
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 36,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: -1,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                              ],
                            ),
                          ),
                          _ScoreCircle(score: score, isLoading: _isLoading),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // 4 stat pills
                      Row(
                        children: [
                          _StatPill(label: 'Salary', value: fmt.format(salary), color: kAccentGreen),
                          const SizedBox(width: 8),
                          _StatPill(label: 'Projects', value: fmt.format(projectsIncome), color: kAccentGold),
                          const SizedBox(width: 8),
                          _StatPill(label: 'Spent', value: fmt.format(spent), color: const Color(0xFFFF6B8A)),
                          const SizedBox(width: 8),
                          _StatPill(label: 'Saved', value: fmt.format(saved), color: kAccentPink),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ── Quick Actions ────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(kPaddingPage, 24, 0, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: kPaddingPage),
                    child: Text(
                      'Quick Actions',
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black87,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 90,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.only(right: kPaddingPage),
                      children: [
                        _QuickAction(
                          emoji: '\u{1F4B8}',
                          label: 'Add\nExpense',
                          color: kBrand,
                          onTap: () => Navigator.pushNamed(context, '/expenses'),
                        ),
                        _QuickAction(
                          emoji: '\u{1F4F7}',
                          label: 'Scan\nReceipt',
                          color: kAccentGold,
                          onTap: () => Navigator.pushNamed(context, '/scanner'),
                        ),
                        _QuickAction(
                          emoji: '\u{1F916}',
                          label: 'AI\nChat',
                          color: kAccentPink,
                          onTap: () {},
                        ),
                        _QuickAction(
                          emoji: '\u{1F4CA}',
                          label: 'Reports',
                          color: kAccentGreen,
                          onTap: () {},
                        ),
                        _QuickAction(
                          emoji: '\u{1F3B0}',
                          label: 'Deals',
                          color: const Color(0xFF7B5BF5),
                          onTap: () => Navigator.pushNamed(context, '/deals'),
                        ),
                        _QuickAction(
                          emoji: '\u{1F3D7}',
                          label: 'Projects',
                          color: const Color(0xFF0EA5E9),
                          onTap: () => Navigator.pushNamed(context, '/projects'),
                        ),
                        _QuickAction(
                          emoji: '\u{1F4B3}',
                          label: 'Loans',
                          color: const Color(0xFFEF4444),
                          onTap: () => Navigator.pushNamed(context, '/loans'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Budget Tracker ───────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(kPaddingPage, 20, kPaddingPage, 0),
              child: _BudgetTrackerCard(
                spent: spent,
                budget: salary,
                remaining: remaining,
                pct: budgetPct,
                categories: categories,
                isLoading: _isLoading,
                isDark: isDark,
              ),
            ),
          ),

          // ── Recent Transactions ──────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(kPaddingPage, 20, kPaddingPage, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Recent Transactions',
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black87,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton(
                    onPressed: () {},
                    child: const Text('See all', style: TextStyle(color: kAccentPink, fontSize: 13)),
                  ),
                ],
              ),
            ),
          ),

          if (_isLoading)
            const SliverToBoxAdapter(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(color: kBrand, strokeWidth: 2),
                ),
              ),
            )
          else if (_error != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: kPaddingPage),
                child: Text(_error!, style: const TextStyle(color: kAccentPink)),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (ctx, i) {
                  final list = transactions;
                  if (i >= list.length) return null;
                  final tx = list[i] as Map<String, dynamic>? ?? {};
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(kPaddingPage, 0, kPaddingPage, 10),
                    child: _TransactionTile(tx: tx, isDark: isDark),
                  );
                },
                childCount: transactions.length > 5 ? 5 : transactions.length,
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }

  double? _num(String key) {
    if (_report == null) return null;
    final v = _report![key];
    if (v == null) return null;
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return double.tryParse(v.toString());
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }
}

// ---------------------------------------------------------------------------
// Demo data
// ---------------------------------------------------------------------------

const _demoTransactions = [
  {'description': 'Carrefour', 'category': 'Groceries', 'amount': -142.50, 'date': '2026-06-25', 'icon': '\u{1F6D2}'},
  {'description': 'Ooredoo', 'category': 'Mobile', 'amount': -89.00, 'date': '2026-06-24', 'icon': '\u{1F4F1}'},
  {'description': 'Salary', 'category': 'Income', 'amount': 15000.00, 'date': '2026-06-23', 'icon': '\u{1F4B0}'},
  {'description': 'IKEA Qatar', 'category': 'Shopping', 'amount': -370.00, 'date': '2026-06-22', 'icon': '\u{1F6CD}'},
  {'description': 'Shake Shack', 'category': 'Dining', 'amount': -68.00, 'date': '2026-06-21', 'icon': '\u{1F354}'},
];

// ---------------------------------------------------------------------------
// Sub-widgets
// ---------------------------------------------------------------------------

class _ScoreCircle extends StatelessWidget {
  const _ScoreCircle({required this.score, required this.isLoading});
  final int score;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.1),
        ),
      );
    }
    final color = score >= 70 ? kAccentGreen : score >= 40 ? kAccentGold : const Color(0xFFFF6B8A);
    return Container(
      width: 68,
      height: 68,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.15),
        border: Border.all(color: color.withValues(alpha: 0.45), width: 2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '$score',
            style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.w800),
          ),
          Text(
            'Score',
            style: TextStyle(color: color.withValues(alpha: 0.7), fontSize: 10, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(color: color.withValues(alpha: 0.75), fontSize: 10, fontWeight: FontWeight.w500)),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.emoji,
    required this.label,
    required this.color,
    required this.onTap,
  });
  final String emoji;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: color.withValues(alpha: 0.25)),
              ),
              child: Center(child: Text(emoji, style: const TextStyle(fontSize: 24))),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white.withValues(alpha: 0.7)
                    : Colors.black.withValues(alpha: 0.6),
                fontSize: 10,
                fontWeight: FontWeight.w500,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BudgetTrackerCard extends StatelessWidget {
  const _BudgetTrackerCard({
    required this.spent,
    required this.budget,
    required this.remaining,
    required this.pct,
    required this.categories,
    required this.isLoading,
    required this.isDark,
  });

  final double spent;
  final double budget;
  final double remaining;
  final double pct;
  final List<Map<String, dynamic>> categories;
  final bool isLoading;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0.##', 'en_US');
    final progress = budget > 0 ? (spent / budget).clamp(0.0, 1.0) : 0.0;
    final progressColor = progress > 0.85
        ? const Color(0xFFFF6B8A)
        : progress > 0.65
            ? kAccentGold
            : kAccentGreen;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? kCardDark : Colors.white,
        borderRadius: BorderRadius.circular(kRadiusCard),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.07) : Colors.black.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Budget Tracker',
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: progressColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${pct.toInt()}% used',
                  style: TextStyle(color: progressColor, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (isLoading)
            const LinearProgressIndicator(color: kBrand)
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.08),
                valueColor: AlwaysStoppedAnimation<Color>(progressColor),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'QAR ${fmt.format(spent)} spent',
                  style: TextStyle(
                    color: isDark ? Colors.white.withValues(alpha: 0.5) : Colors.black54,
                    fontSize: 12,
                  ),
                ),
                Text(
                  'QAR ${fmt.format(remaining)} left',
                  style: TextStyle(
                    color: progressColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            if (categories.isNotEmpty) ...[
              const SizedBox(height: 16),
              ...categories.take(4).map((cat) {
                final name = cat['name']?.toString() ?? cat['category']?.toString() ?? 'Other';
                final catSpent = (cat['spent'] as num?)?.toDouble() ?? (cat['amount'] as num?)?.toDouble() ?? 0.0;
                final catPct = budget > 0 ? (catSpent / budget * 100).clamp(0.0, 100.0) : 0.0;
                final emoji = _categoryEmoji(name);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Text(emoji, style: const TextStyle(fontSize: 16)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(name,
                                    style: TextStyle(
                                      color: isDark ? Colors.white.withValues(alpha: 0.8) : Colors.black87,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    )),
                                Text('QAR ${fmt.format(catSpent)}',
                                    style: TextStyle(
                                      color: isDark ? Colors.white.withValues(alpha: 0.6) : Colors.black54,
                                      fontSize: 12,
                                    )),
                              ],
                            ),
                            const SizedBox(height: 4),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: catPct / 100,
                                minHeight: 4,
                                backgroundColor: isDark ? Colors.white.withValues(alpha: 0.07) : Colors.black.withValues(alpha: 0.07),
                                color: kBrand,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        ],
      ),
    );
  }

  String _categoryEmoji(String name) {
    final n = name.toLowerCase();
    if (n.contains('food') || n.contains('dining') || n.contains('restaurant')) return '\u{1F354}';
    if (n.contains('transport') || n.contains('car') || n.contains('fuel')) return '\u{1F697}';
    if (n.contains('house') || n.contains('rent') || n.contains('housing')) return '\u{1F3E0}';
    if (n.contains('health') || n.contains('medical') || n.contains('pharmacy')) return '\u{1F48A}';
    if (n.contains('entertainment') || n.contains('game')) return '\u{1F3AE}';
    if (n.contains('mobile') || n.contains('phone') || n.contains('telecom')) return '\u{1F4F1}';
    if (n.contains('grocery') || n.contains('groceries') || n.contains('supermarket')) return '\u{1F6D2}';
    if (n.contains('shopping') || n.contains('clothes')) return '\u{1F6CD}';
    if (n.contains('education') || n.contains('school')) return '\u{1F4DA}';
    return '\u{1F4B8}';
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({required this.tx, required this.isDark});
  final Map<String, dynamic> tx;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final amount = (tx['amount'] as num?)?.toDouble() ?? 0.0;
    final isIncome = amount > 0;
    final fmt = NumberFormat('#,##0.##', 'en_US');
    final emoji = tx['icon']?.toString() ?? _categoryEmoji(tx['category']?.toString() ?? '');

    return Container(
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
                  tx['description']?.toString() ?? 'Transaction',
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tx['category']?.toString() ?? '',
                  style: TextStyle(
                    color: isDark ? Colors.white.withValues(alpha: 0.45) : Colors.black45,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isIncome ? '+' : '-'} ${fmt.format(amount.abs())} QAR',
                style: TextStyle(
                  color: isIncome ? kAccentGreen : (isDark ? Colors.white : Colors.black87),
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                tx['date']?.toString() ?? '',
                style: TextStyle(
                  color: isDark ? Colors.white.withValues(alpha: 0.35) : Colors.black38,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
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
