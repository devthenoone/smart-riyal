import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_constants.dart';
import '../../services/api_service.dart';

class CurrencyScreen extends StatefulWidget {
  const CurrencyScreen({super.key});
  @override
  State<CurrencyScreen> createState() => _CurrencyScreenState();
}

class _CurrencyScreenState extends State<CurrencyScreen> {
  final _amountCtrl = TextEditingController(text: '1000');
  List<Map<String, dynamic>> _currencies = [];
  String _fromCurrency = 'QAR';
  String _toCurrency = 'USD';
  double? _result;
  bool _isConverting = false;
  bool _isLoadingCurrencies = true;

  static const _popularPairs = [
    {'from': 'QAR', 'to': 'USD', 'flag': '🇺🇸'},
    {'from': 'QAR', 'to': 'EUR', 'flag': '🇪🇺'},
    {'from': 'QAR', 'to': 'GBP', 'flag': '🇬🇧'},
    {'from': 'QAR', 'to': 'INR', 'flag': '🇮🇳'},
    {'from': 'QAR', 'to': 'PKR', 'flag': '🇵🇰'},
    {'from': 'QAR', 'to': 'PHP', 'flag': '🇵🇭'},
    {'from': 'QAR', 'to': 'EGP', 'flag': '🇪🇬'},
    {'from': 'QAR', 'to': 'AED', 'flag': '🇦🇪'},
  ];

  @override
  void initState() {
    super.initState();
    _loadCurrencies();
  }

  @override
  void dispose() { _amountCtrl.dispose(); super.dispose(); }

  Future<void> _loadCurrencies() async {
    try {
      final data = await ApiService.instance.get('/currencies');
      if (mounted && data != null) {
        setState(() => _currencies = (data as List).cast<Map<String, dynamic>>());
      }
    } catch (_) {} finally {
      if (mounted) setState(() => _isLoadingCurrencies = false);
    }
  }

  Future<void> _convert() async {
    final amount = double.tryParse(_amountCtrl.text.replaceAll(',', ''));
    if (amount == null || amount <= 0) return;
    setState(() { _isConverting = true; _result = null; });
    try {
      final data = await ApiService.instance.get(
        '/convert?from=$_fromCurrency&to=$_toCurrency&amount=$amount',
      );
      if (mounted && data != null) {
        final r = (data as Map<String, dynamic>)['result'] as num?;
        setState(() => _result = r?.toDouble());
      }
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message), backgroundColor: kBrand));
    } catch (_) {} finally {
      if (mounted) setState(() => _isConverting = false);
    }
  }

  void _swap() => setState(() {
    final tmp = _fromCurrency;
    _fromCurrency = _toCurrency;
    _toCurrency = tmp;
    _result = null;
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? kBgDark : kBgLight,
      appBar: AppBar(title: const Text('Currency Converter'), centerTitle: false),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(kPaddingPage),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Hero card
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFC42454), kBrand], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(kRadiusCard),
            ),
            child: Column(children: [
              // Amount input
              TextField(
                controller: _amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
                style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800),
                decoration: InputDecoration(
                  border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none,
                  filled: false,
                  hintText: '0',
                  hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.4), fontSize: 32, fontWeight: FontWeight.w800),
                ),
                onChanged: (_) => setState(() => _result = null),
              ),
              const SizedBox(height: 16),
              // Currency pair row
              Row(children: [
                Expanded(child: _CurrencyDropdown(
                  value: _fromCurrency,
                  currencies: _currencies,
                  onChanged: (v) { if (v != null) setState(() { _fromCurrency = v; _result = null; }); },
                )),
                GestureDetector(
                  onTap: _swap,
                  child: Container(
                    width: 44, height: 44, margin: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), shape: BoxShape.circle),
                    child: const Icon(Icons.swap_horiz_rounded, color: Colors.white),
                  ),
                ),
                Expanded(child: _CurrencyDropdown(
                  value: _toCurrency,
                  currencies: _currencies,
                  onChanged: (v) { if (v != null) setState(() { _toCurrency = v; _result = null; }); },
                )),
              ]),
              const SizedBox(height: 20),
              // Result
              if (_result != null) Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(kRadiusButton)),
                child: Column(children: [
                  Text('$_fromCurrency ${_amountCtrl.text}  =', style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 14)),
                  const SizedBox(height: 4),
                  Text('$_toCurrency ${_result!.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
                ]),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity, height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white, foregroundColor: kBrand,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadiusButton)),
                  ),
                  onPressed: _isConverting ? null : _convert,
                  child: _isConverting
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: kBrand))
                      : const Text('Convert', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                ),
              ),
            ]),
          ),

          const SizedBox(height: 28),

          // Quick pair buttons
          Text('Popular Conversions', style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: _popularPairs.map((pair) {
            final isActive = _fromCurrency == pair['from'] && _toCurrency == pair['to'];
            return GestureDetector(
              onTap: () => setState(() {
                _fromCurrency = pair['from']!;
                _toCurrency = pair['to']!;
                _result = null;
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isActive ? kBrand : (isDark ? kCardDark : Colors.white),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: isActive ? kBrand : (isDark ? Colors.white.withValues(alpha: 0.1) : Colors.black.withValues(alpha: 0.08))),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(pair['flag']!, style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 6),
                  Text('QAR → ${pair['to']}',
                    style: TextStyle(color: isActive ? Colors.white : (isDark ? Colors.white70 : Colors.black54), fontSize: 12, fontWeight: isActive ? FontWeight.w700 : FontWeight.normal)),
                ]),
              ),
            );
          }).toList()),
        ]),
      ),
    );
  }
}

class _CurrencyDropdown extends StatelessWidget {
  const _CurrencyDropdown({required this.value, required this.currencies, required this.onChanged});
  final String value;
  final List<Map<String, dynamic>> currencies;
  final ValueChanged<String?> onChanged;

  static const _fallback = ['QAR', 'USD', 'EUR', 'GBP', 'INR', 'PKR', 'PHP', 'EGP', 'AED', 'SAR', 'KWD', 'BHD', 'OMR', 'JOD', 'CAD', 'AUD', 'CHF', 'JPY', 'CNY'];

  List<String> get _codes {
    if (currencies.isNotEmpty) return currencies.map((c) => c['code']?.toString() ?? '').where((s) => s.isNotEmpty).toList();
    return _fallback;
  }

  @override
  Widget build(BuildContext context) {
    final codes = _codes;
    final safe = codes.contains(value) ? value : (codes.isNotEmpty ? codes[0] : 'QAR');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(kRadiusButton)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: safe,
          dropdownColor: kBrand,
          iconEnabledColor: Colors.white,
          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
          items: codes.map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)))).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
