import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_constants.dart';
import '../../services/api_service.dart';

class DealsScreen extends StatefulWidget {
  const DealsScreen({super.key});
  @override
  State<DealsScreen> createState() => _DealsScreenState();
}

class _DealsScreenState extends State<DealsScreen> {
  List<Map<String, dynamic>> _areas = [];
  Map<String, dynamic>? _selectedArea;
  List<Map<String, dynamic>> _deals = [];
  bool _isLoadingAreas = true;
  bool _isLoadingDeals = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAreas();
  }

  Future<void> _loadAreas() async {
    setState(() { _isLoadingAreas = true; _error = null; });
    try {
      final data = await ApiService.instance.get('/areas');
      if (mounted) {
        final areas = (data as List? ?? []).cast<Map<String, dynamic>>();
        setState(() { _areas = areas; });
        if (areas.isNotEmpty) _selectArea(areas[0]);
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Failed to load areas');
    } finally {
      if (mounted) setState(() => _isLoadingAreas = false);
    }
  }

  Future<void> _selectArea(Map<String, dynamic> area) async {
    setState(() { _selectedArea = area; _isLoadingDeals = true; _deals = []; });
    try {
      final areaId = area['id']?.toString() ?? area['area_id']?.toString() ?? '';
      final data = await ApiService.instance.get('/location-deals/area/$areaId');
      if (mounted) {
        // Backend returns { restaurants: [...], gyms: [...], groceries: [...] }
        final all = <Map<String, dynamic>>[];
        final map = data as Map<String, dynamic>? ?? {};
        for (final key in ['restaurants', 'gyms', 'groceries', 'deals']) {
          final list = map[key];
          if (list is List) {
            all.addAll(list.cast<Map<String, dynamic>>().map((d) => {...d, '_type': key}));
          }
        }
        // If backend returns a flat list
        if (all.isEmpty && data is List) {
          all.addAll((data as List).cast<Map<String, dynamic>>());
        }
        setState(() => _deals = all);
      }
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message), backgroundColor: kBrand));
    } catch (_) {} finally {
      if (mounted) setState(() => _isLoadingDeals = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? kBgDark : kBgLight,
      appBar: AppBar(
        title: const Text('Qatar Deals'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _loadAreas),
        ],
      ),
      body: _isLoadingAreas
          ? const Center(child: CircularProgressIndicator(color: kBrand, strokeWidth: 2))
          : _error != null
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(_error!, style: const TextStyle(color: kAccentPink), textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  TextButton(onPressed: _loadAreas, child: const Text('Retry')),
                ]))
              : Column(children: [
                  // Area chips
                  if (_areas.isNotEmpty) Container(
                    color: isDark ? kCardDark : Colors.white,
                    height: 56,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: kPaddingPage, vertical: 10),
                      itemCount: _areas.length,
                      itemBuilder: (_, i) {
                        final area = _areas[i];
                        final name = area['name']?.toString() ?? area['area_name']?.toString() ?? 'Area ${i+1}';
                        final isSelected = _selectedArea?['id'] == area['id'];
                        return GestureDetector(
                          onTap: () => _selectArea(area),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              color: isSelected ? kBrand : (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06)),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Center(child: Text(name,
                              style: TextStyle(
                                color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black54),
                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.normal,
                                fontSize: 13,
                              ),
                            )),
                          ),
                        );
                      },
                    ),
                  ),

                  Expanded(child: _isLoadingDeals
                      ? const Center(child: CircularProgressIndicator(color: kBrand, strokeWidth: 2))
                      : _deals.isEmpty
                          ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                              const Text('🏪', style: TextStyle(fontSize: 48)),
                              const SizedBox(height: 12),
                              Text(
                                _selectedArea != null ? 'No deals in this area yet' : 'Select an area to see deals',
                                style: TextStyle(color: isDark ? Colors.white54 : Colors.black45, fontSize: 15),
                              ),
                            ]))
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(kPaddingPage, 16, kPaddingPage, 100),
                              itemCount: _deals.length,
                              itemBuilder: (_, i) => _DealCard(deal: _deals[i], isDark: isDark),
                            ),
                  ),
                ]),
    );
  }
}

// ---------------------------------------------------------------------------
// Deal card
// ---------------------------------------------------------------------------
class _DealCard extends StatelessWidget {
  const _DealCard({required this.deal, required this.isDark});
  final Map<String, dynamic> deal;
  final bool isDark;

  String get _typeIcon {
    final t = deal['_type']?.toString() ?? '';
    if (t == 'restaurants') return '🍽️';
    if (t == 'gyms') return '🏋️';
    if (t == 'groceries') return '🛒';
    return deal['icon']?.toString() ?? '🏪';
  }

  @override
  Widget build(BuildContext context) {
    final name    = deal['name']?.toString() ?? deal['restaurant_name']?.toString() ?? deal['gym_name']?.toString() ?? 'Deal';
    final desc    = deal['description']?.toString() ?? deal['offer']?.toString() ?? '';
    final loc     = deal['location']?.toString() ?? deal['address']?.toString() ?? '';
    final discount = deal['discount']?.toString() ?? deal['deal']?.toString() ?? '';
    final url     = deal['url']?.toString() ?? deal['link']?.toString();
    final phone   = deal['phone']?.toString() ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? kCardDark : Colors.white,
        borderRadius: BorderRadius.circular(kRadiusCard),
        border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.07) : Colors.black.withValues(alpha: 0.06)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 52, height: 52,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFFC42454), kBrand], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(child: Text(_typeIcon, style: const TextStyle(fontSize: 24))),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(name, style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 15, fontWeight: FontWeight.w700))),
            if (discount.isNotEmpty) Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: kAccentGold.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
              child: Text(discount, style: const TextStyle(color: kAccentGold, fontSize: 11, fontWeight: FontWeight.w700)),
            ),
          ]),
          if (desc.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(desc, style: TextStyle(color: isDark ? Colors.white54 : Colors.black45, fontSize: 12), maxLines: 2, overflow: TextOverflow.ellipsis),
          ],
          if (loc.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(children: [
              Icon(Icons.location_on_rounded, size: 12, color: isDark ? Colors.white38 : Colors.black38),
              const SizedBox(width: 4),
              Expanded(child: Text(loc, style: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis)),
            ]),
          ],
          if (url != null || phone.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(children: [
              if (phone.isNotEmpty) TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: kBrand, padding: EdgeInsets.zero, minimumSize: const Size(0, 28)),
                icon: const Icon(Icons.call_rounded, size: 14),
                label: const Text('Call', style: TextStyle(fontSize: 12)),
                onPressed: () => launchUrl(Uri.parse('tel:$phone')),
              ),
              if (url != null) TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: kBrand, padding: EdgeInsets.zero, minimumSize: const Size(0, 28)),
                icon: const Icon(Icons.open_in_new_rounded, size: 14),
                label: const Text('View', style: TextStyle(fontSize: 12)),
                onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
              ),
            ]),
          ],
        ])),
      ]),
    );
  }
}
