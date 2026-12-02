import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_constants.dart';
import '../../services/api_service.dart';
import '../../services/secure_storage_service.dart';

class ReportsTab extends StatefulWidget {
  const ReportsTab({super.key});

  @override
  State<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<ReportsTab> {
  Map<String, dynamic>? _report;
  bool _isLoading = true;
  String? _error;

  late int _selectedMonth;
  late int _selectedYear;

  static const _months = [
    'Jan','Feb','Mar','Apr','May','Jun',
    'Jul','Aug','Sep','Oct','Nov','Dec',
  ];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = now.month;
    _selectedYear  = now.year;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadReport());
  }

  Future<void> _loadReport() async {
    final userId = await SecureStorageService.instance.getUserId();
    if (userId == null || !mounted) return;
    setState(() { _isLoading = true; _error = null; });
    try {
      final data = await ApiService.instance.get(
        '/users/$userId/report?month=$_selectedMonth&year=$_selectedYear',
      );
      if (mounted) setState(() => _report = data as Map<String, dynamic>?);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Failed to load report');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _prevMonth() {
    setState(() {
      if (_selectedMonth == 1) { _selectedMonth = 12; _selectedYear--; }
      else _selectedMonth--;
    });
    _loadReport();
  }

  void _nextMonth() {
    final now = DateTime.now();
    if (_selectedYear == now.year && _selectedMonth == now.month) return;
    setState(() {
      if (_selectedMonth == 12) { _selectedMonth = 1; _selectedYear++; }
      else _selectedMonth++;
    });
    _loadReport();
  }

  double _num(String key) {
    if (_report == null) return 0;
    // Check top level first, then monthly_summary
    final ms = _report!['monthly_summary'] as Map<String, dynamic>? ?? {};
    final v = _report![key] ?? ms[key];
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return double.tryParse(v?.toString() ?? '') ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fmt = NumberFormat('#,##0.##', 'en_US');

    final ms = (_report?['monthly_summary'] as Map<String, dynamic>?) ?? {};
    final projSummary = (_report?['projects_summary'] as Map<String, dynamic>?) ?? {};

    final salary = (ms['salary'] as num?)?.toDouble() ?? 0;
    final projectsIncome = (projSummary['total_earned'] as num?)?.toDouble() ?? 0;
    final income = salary + projectsIncome;
    final spent = (ms['total_spent'] as num?)?.toDouble() ?? 0;
    final saved = (ms['total_savings'] as num?)?.toDouble() ?? 0;
    final score = (_report?['score'] as num?)?.toInt() ?? 0;

    // Build categories list from by_category map
    final byCategory = (ms['by_category'] as Map<String, dynamic>?) ?? {};
    final categories = byCategory.entries
        .where((e) => (e.value as num? ?? 0) > 0)
        .map((e) => <String, dynamic>{'name': e.key, 'spent': e.value})
        .toList()
      ..sort((a, b) => ((b['spent'] as num) - (a['spent'] as num)).toInt());

    final isCurrentMonth = _selectedMonth == DateTime.now().month && _selectedYear == DateTime.now().year;

    return Scaffold(
      backgroundColor: isDark ? kBgDark : kBgLight,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left_rounded),
              onPressed: _isLoading ? null : _prevMonth,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            const SizedBox(width: 4),
            GestureDetector(
              onTap: _isLoading ? null : () async {
                final now = DateTime.now();
                final picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime(_selectedYear, _selectedMonth),
                  firstDate: DateTime(now.year - 3),
                  lastDate: DateTime(now.year, now.month),
                  initialEntryMode: DatePickerEntryMode.calendarOnly,
                  builder: (ctx, child) => Theme(
                    data: Theme.of(ctx).copyWith(colorScheme: Theme.of(ctx).colorScheme.copyWith(primary: kBrand)),
                    child: child!,
                  ),
                );
                if (picked != null && mounted) {
                  setState(() { _selectedMonth = picked.month; _selectedYear = picked.year; });
                  _loadReport();
                }
              },
              child: Text(
                '${_months[_selectedMonth - 1]} $_selectedYear',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              icon: Icon(Icons.chevron_right_rounded,
                  color: isCurrentMonth ? Colors.grey.withValues(alpha: 0.4) : null),
              onPressed: (_isLoading || isCurrentMonth) ? null : _nextMonth,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: RefreshIndicator(
        onRefresh: _loadReport,
        color: kBrand,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: kBrand, strokeWidth: 2))
            : _error != null
                ? Center(child: Text(_error!, style: const TextStyle(color: kAccentPink)))
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(kPaddingPage, 16, kPaddingPage, 100),
                    children: [
                      // ── Summary cards ─────────────────────────────────────
                      Row(
                        children: [
                          _SummaryCard(
                            label: 'Income',
                            value: 'QAR ${fmt.format(income)}',
                            icon: '\u{1F4B0}',
                            color: kAccentGreen,
                            isDark: isDark,
                          ),
                          const SizedBox(width: 12),
                          _SummaryCard(
                            label: 'Spent',
                            value: 'QAR ${fmt.format(spent)}',
                            icon: '\u{1F6D2}',
                            color: const Color(0xFFFF6B8A),
                            isDark: isDark,
                          ),
                          const SizedBox(width: 12),
                          _SummaryCard(
                            label: 'Saved',
                            value: 'QAR ${fmt.format(saved)}',
                            icon: '\u{1F4B8}',
                            color: kAccentGold,
                            isDark: isDark,
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // ── Score card ────────────────────────────────────────
                      _ScoreCard(score: score, isDark: isDark),

                      const SizedBox(height: 20),

                      // ── Donut chart ───────────────────────────────────────
                      if (categories.isNotEmpty) ...[
                        _SectionHeader(title: 'Spending by Category', isDark: isDark),
                        const SizedBox(height: 12),
                        _DonutChartCard(categories: categories, total: spent, isDark: isDark),
                        const SizedBox(height: 20),
                      ],

                      // ── Category breakdown ────────────────────────────────
                      if (categories.isNotEmpty) ...[
                        _SectionHeader(title: 'Category Breakdown', isDark: isDark),
                        const SizedBox(height: 12),
                        ...categories.map((cat) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _CategoryRow(
                                cat: cat,
                                total: spent,
                                fmt: fmt,
                                isDark: isDark,
                              ),
                            )),
                      ],

                      // ── Empty state ───────────────────────────────────────
                      if (categories.isEmpty && !_isLoading)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 40),
                            child: Text(
                              'No report data yet.\nAdd some expenses to see insights!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: isDark ? Colors.white38 : Colors.black38,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Widgets
// ---------------------------------------------------------------------------

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.isDark});
  final String title;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        color: isDark ? Colors.white : Colors.black87,
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.isDark,
  });

  final String label;
  final String value;
  final String icon;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? kCardDark : Colors.white,
          borderRadius: BorderRadius.circular(kRadiusCard),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(icon, style: const TextStyle(fontSize: 22)),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: isDark ? Colors.white54 : Colors.black45,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _ScoreCard extends StatelessWidget {
  const _ScoreCard({required this.score, required this.isDark});
  final int score;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final color = score >= 70 ? kAccentGreen : score >= 40 ? kAccentGold : const Color(0xFFFF6B8A);
    final label = score >= 70 ? 'Excellent' : score >= 40 ? 'Fair' : 'Needs Improvement';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1a040f), kBrand],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(kRadiusCard),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Financial Score',
                  style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 6),
                Text(
                  '$score / 100',
                  style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 80,
            height: 80,
            child: CustomPaint(painter: _ScorePainter(score: score, color: color)),
          ),
        ],
      ),
    );
  }
}

class _ScorePainter extends CustomPainter {
  const _ScorePainter({required this.score, required this.color});
  final int score;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final radius = math.min(cx, cy) - 6;
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: radius);

    // Background arc
    final bgPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi, false, bgPaint);

    // Score arc
    final fgPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * (score / 100), false, fgPaint);
  }

  @override
  bool shouldRepaint(_ScorePainter old) => old.score != score;
}

// ---------------------------------------------------------------------------
// Donut chart with CustomPainter
// ---------------------------------------------------------------------------

class _DonutChartCard extends StatelessWidget {
  const _DonutChartCard({
    required this.categories,
    required this.total,
    required this.isDark,
  });

  final List<Map<String, dynamic>> categories;
  final double total;
  final bool isDark;

  static const _palette = [
    kBrand,
    kAccentGold,
    kAccentPink,
    kAccentGreen,
    Color(0xFF7B5BF5),
    Color(0xFF0EA5E9),
    Color(0xFFEF4444),
    Color(0xFFF59E0B),
  ];

  @override
  Widget build(BuildContext context) {
    final segments = <_ChartSegment>[];
    for (int i = 0; i < categories.length && i < _palette.length; i++) {
      final cat = categories[i];
      final amt = (cat['spent'] as num?)?.toDouble() ?? (cat['amount'] as num?)?.toDouble() ?? 0.0;
      if (amt > 0) {
        segments.add(_ChartSegment(
          color: _palette[i % _palette.length],
          value: amt,
          label: cat['name']?.toString() ?? 'Other',
        ));
      }
    }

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
        children: [
          SizedBox(
            height: 200,
            child: Row(
              children: [
                Expanded(
                  child: CustomPaint(
                    painter: _DonutPainter(segments: segments),
                    child: const SizedBox.expand(),
                  ),
                ),
                const SizedBox(width: 16),
                // Legend
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: segments.map((s) {
                      final pct = total > 0 ? (s.value / total * 100).toStringAsFixed(1) : '0';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Container(width: 10, height: 10, decoration: BoxDecoration(color: s.color, shape: BoxShape.circle)),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                s.label,
                                style: TextStyle(
                                  color: isDark ? Colors.white.withValues(alpha: 0.75) : Colors.black87,
                                  fontSize: 11,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              '$pct%',
                              style: TextStyle(
                                color: s.color,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartSegment {
  const _ChartSegment({required this.color, required this.value, required this.label});
  final Color color;
  final double value;
  final String label;
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({required this.segments});
  final List<_ChartSegment> segments;

  @override
  void paint(Canvas canvas, Size size) {
    final total = segments.fold<double>(0, (s, e) => s + e.value);
    if (total == 0) return;

    final cx = size.width / 2;
    final cy = size.height / 2;
    final outerRadius = math.min(cx, cy) - 8;
    final innerRadius = outerRadius * 0.55;

    double startAngle = -math.pi / 2;
    final gap = 0.02; // radians gap between segments

    for (final seg in segments) {
      final sweep = (seg.value / total) * 2 * math.pi - gap;
      final paint = Paint()
        ..color = seg.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = outerRadius - innerRadius
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, cy), radius: (outerRadius + innerRadius) / 2),
        startAngle + gap / 2,
        sweep,
        false,
        paint,
      );
      startAngle += sweep + gap;
    }

    // Centre text
    final tp = TextPainter(
      text: TextSpan(
        children: [
          const TextSpan(text: 'Spent\n', style: TextStyle(color: Colors.grey, fontSize: 10)),
          TextSpan(
            text: '${(total / 1000).toStringAsFixed(1)}K',
            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ],
      ),
      textDirection: ui.TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();
    tp.paint(canvas, Offset(cx - tp.width / 2, cy - tp.height / 2));
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.segments != segments;
}

// ---------------------------------------------------------------------------
// Category row in breakdown
// ---------------------------------------------------------------------------

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.cat,
    required this.total,
    required this.fmt,
    required this.isDark,
  });

  final Map<String, dynamic> cat;
  final double total;
  final NumberFormat fmt;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final name = cat['name']?.toString() ?? 'Other';
    final amt = (cat['spent'] as num?)?.toDouble() ?? (cat['amount'] as num?)?.toDouble() ?? 0.0;
    final pct = total > 0 ? (amt / total * 100) : 0.0;
    final emoji = _categoryEmoji(name);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? kCardDark : Colors.white,
        borderRadius: BorderRadius.circular(kRadiusCard),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.05),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  name,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'QAR ${fmt.format(amt)}',
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black87,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${pct.toStringAsFixed(1)}%',
                    style: TextStyle(
                      color: isDark ? Colors.white54 : Colors.black45,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct / 100,
              minHeight: 5,
              backgroundColor: isDark ? Colors.white.withValues(alpha: 0.07) : Colors.black.withValues(alpha: 0.07),
              color: kBrand,
            ),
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
    if (n.contains('shopping')) return '\u{1F6CD}';
    return '\u{1F4B8}';
  }
}
