import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../services/secure_storage_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Map<String, dynamic>? _profile;
  bool _isLoading = true;
  bool _biometricAvailable = false;

  final _localAuth = LocalAuthentication();

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await Future.wait([_loadProfile(), _checkBiometric()]);
  }

  Future<void> _loadProfile() async {
    final userId = await SecureStorageService.instance.getUserId();
    if (userId == null || !mounted) return;
    try {
      // Backend: GET /users/{user_id} returns the full user object
      final data = await ApiService.instance.get('/users/$userId');
      if (mounted) setState(() => _profile = data as Map<String, dynamic>?);
    } catch (_) {}
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _checkBiometric() async {
    try {
      final available = await _localAuth.canCheckBiometrics;
      if (mounted) setState(() => _biometricAvailable = available);
    } catch (_) {}
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('You will be returned to the login screen.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign out', style: TextStyle(color: Color(0xFFEF4444)))),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await context.read<AuthProvider>().logout();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }

  void _editProfile() {
    if (_profile == null) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditProfileSheet(profile: _profile!),
    ).then((_) => _loadProfile());
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final name   = _profile?['name']?.toString() ?? '';
    final email  = _profile?['email']?.toString() ?? '';
    final phone  = _profile?['phone']?.toString() ?? '';
    final salary = (_profile?['salary'] as num?)?.toDouble() ?? 0.0;
    final lifestyle = _profile?['lifestyle_type']?.toString() ?? '';

    return Scaffold(
      backgroundColor: isDark ? kBgDark : kBgLight,
      appBar: AppBar(title: const Text('Settings'), centerTitle: false),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: kBrand, strokeWidth: 2))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(kPaddingPage),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // Profile card
                GestureDetector(
                  onTap: _editProfile,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFFC42454), kBrand], begin: Alignment.topLeft, end: Alignment.bottomRight),
                      borderRadius: BorderRadius.circular(kRadiusCard),
                    ),
                    child: Row(children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: Colors.white.withValues(alpha: 0.2),
                        child: Text(
                          name.isNotEmpty ? name[0].toUpperCase() : '?',
                          style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(child: Text(name, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700))),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(8)),
                            child: const Text('Edit', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                          ),
                        ]),
                        const SizedBox(height: 2),
                        Text(email, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                        if (phone.isNotEmpty) Text(phone, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                        const SizedBox(height: 8),
                        Row(children: [
                          _ProfileChip('${salary.toStringAsFixed(0)} QAR/mo'),
                          const SizedBox(width: 8),
                          if (lifestyle.isNotEmpty) _ProfileChip(lifestyle),
                        ]),
                      ])),
                    ]),
                  ),
                ),

                const SizedBox(height: 28),
                _SectionTitle('Security', isDark),
                if (_biometricAvailable) _TapTile(
                  icon: Icons.fingerprint_rounded,
                  label: 'Biometric Login',
                  subtitle: 'Use Face ID / Touch ID',
                  trailing: Switch(
                    value: false,
                    onChanged: (_) {},
                    activeThumbColor: kBrand,
                  ),
                  isDark: isDark, onTap: () {},
                ),
                _TapTile(
                  icon: Icons.lock_outline_rounded,
                  label: 'Change Password',
                  isDark: isDark,
                  onTap: () => _showChangePassword(),
                ),

                const SizedBox(height: 20),
                _SectionTitle('Budget Setup', isDark),
                _TapTile(
                  icon: Icons.attach_money_rounded,
                  label: 'Salary & Bills',
                  subtitle: '${salary.toStringAsFixed(0)} QAR / month',
                  isDark: isDark, onTap: _editProfile,
                ),
                _TapTile(
                  icon: Icons.category_rounded,
                  label: 'Expense Categories',
                  isDark: isDark, onTap: () {},
                ),

                const SizedBox(height: 20),
                _SectionTitle('App', isDark),
                _TapTile(
                  icon: Icons.notifications_outlined,
                  label: 'Notifications',
                  isDark: isDark, onTap: () {},
                ),
                _TapTile(
                  icon: Icons.currency_exchange_rounded,
                  label: 'Currency Converter',
                  isDark: isDark,
                  onTap: () => Navigator.pushNamed(context, '/currency'),
                ),
                _TapTile(
                  icon: Icons.language_rounded,
                  label: 'Language',
                  trailing: Text('English', style: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontSize: 14)),
                  isDark: isDark, onTap: () {},
                ),

                const SizedBox(height: 20),
                _SectionTitle('About', isDark),
                _TapTile(
                  icon: Icons.info_outline_rounded,
                  label: 'App Version',
                  trailing: Text(kAppVersion, style: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontSize: 14)),
                  isDark: isDark, onTap: () {},
                ),
                _TapTile(icon: Icons.privacy_tip_outlined, label: 'Privacy Policy', isDark: isDark, onTap: () {}),

                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity, height: 52,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFEF4444),
                      side: const BorderSide(color: Color(0xFFEF4444)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadiusButton)),
                    ),
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text('Sign Out', style: TextStyle(fontWeight: FontWeight.w700)),
                    onPressed: _logout,
                  ),
                ),
                const SizedBox(height: 80),
              ]),
            ),
    );
  }

  void _showChangePassword() => ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Use "Forgot Password" on the login screen to reset your password.')),
  );
}

// ---------------------------------------------------------------------------
// Edit profile sheet
// ---------------------------------------------------------------------------
class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet({required this.profile});
  final Map<String, dynamic> profile;
  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}
class _EditProfileSheetState extends State<_EditProfileSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _salaryCtrl;
  late final TextEditingController _rentCtrl;
  late final TextEditingController _mobileCtrl;
  late final TextEditingController _internetCtrl;
  late final TextEditingController _savingsCtrl;
  String _lifestyle = 'middle';
  bool _isLoading = false;

  static const _lifestyles = [
    {'key': 'budget', 'label': '💰 Budget', 'desc': 'Frugal & careful'},
    {'key': 'middle', 'label': '🏡 Middle', 'desc': 'Balanced lifestyle'},
    {'key': 'luxury', 'label': '✨ Luxury', 'desc': 'Premium living'},
  ];

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _nameCtrl     = TextEditingController(text: p['name']?.toString() ?? '');
    _salaryCtrl   = TextEditingController(text: (p['salary'] as num?)?.toDouble().toStringAsFixed(0) ?? '');
    _rentCtrl     = TextEditingController(text: (p['rent'] as num?)?.toDouble().toStringAsFixed(0) ?? '');
    _mobileCtrl   = TextEditingController(text: (p['mobile'] as num? ?? p['mobile_bill'] as num?)?.toDouble().toStringAsFixed(0) ?? '');
    _internetCtrl = TextEditingController(text: (p['internet'] as num? ?? p['internet_bill'] as num?)?.toDouble().toStringAsFixed(0) ?? '');
    _savingsCtrl  = TextEditingController(text: (p['goal_savings'] as num?)?.toDouble().toStringAsFixed(0) ?? '');
    _lifestyle    = p['lifestyle_type']?.toString() ?? 'middle';
  }

  @override
  void dispose() {
    for (final c in [_nameCtrl, _salaryCtrl, _rentCtrl, _mobileCtrl, _internetCtrl, _savingsCtrl]) c.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final userId = await SecureStorageService.instance.getUserId();
    if (userId == null || !mounted) return;
    setState(() => _isLoading = true);
    try {
      await ApiService.instance.put('/users/$userId', {
        'name': _nameCtrl.text.trim(),
        'salary': double.tryParse(_salaryCtrl.text) ?? 0.0,
        'rent': double.tryParse(_rentCtrl.text) ?? 0.0,
        'mobile': double.tryParse(_mobileCtrl.text) ?? 0.0,
        'internet': double.tryParse(_internetCtrl.text) ?? 0.0,
        'goal_savings': double.tryParse(_savingsCtrl.text) ?? 0.0,
        'lifestyle_type': _lifestyle,
      });
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated!'), backgroundColor: kAccentGreen));
      }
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
        Text('Edit Profile', style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 20),
        _Field(ctrl: _nameCtrl, label: 'Full Name', icon: Icons.person_rounded, isDark: isDark),
        const SizedBox(height: 14),
        _Field(ctrl: _salaryCtrl, label: 'Monthly Salary (QAR)', icon: Icons.payments_rounded, isDark: isDark, number: true),
        const SizedBox(height: 14),
        _Field(ctrl: _rentCtrl, label: 'Rent (QAR/mo)', icon: Icons.home_rounded, isDark: isDark, number: true),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: _Field(ctrl: _mobileCtrl, label: 'Mobile Bill', icon: Icons.phone_android_rounded, isDark: isDark, number: true)),
          const SizedBox(width: 12),
          Expanded(child: _Field(ctrl: _internetCtrl, label: 'Internet Bill', icon: Icons.wifi_rounded, isDark: isDark, number: true)),
        ]),
        const SizedBox(height: 14),
        _Field(ctrl: _savingsCtrl, label: 'Monthly Savings Goal (QAR)', icon: Icons.savings_rounded, isDark: isDark, number: true),
        const SizedBox(height: 16),
        Text('Lifestyle', style: TextStyle(color: isDark ? Colors.white54 : Colors.black45, fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Row(children: _lifestyles.map((l) {
          final sel = _lifestyle == l['key'];
          return Expanded(child: GestureDetector(
            onTap: () => setState(() => _lifestyle = l['key']!),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: EdgeInsets.only(right: l['key'] == 'luxury' ? 0 : 8),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: sel ? kBrand.withValues(alpha: 0.15) : Colors.transparent,
                borderRadius: BorderRadius.circular(kRadiusButton),
                border: Border.all(color: sel ? kBrand : Colors.grey.withValues(alpha: 0.3)),
              ),
              child: Column(children: [
                Text(l['label']!.split(' ')[0], style: const TextStyle(fontSize: 18)),
                Text(l['label']!.split(' ').skip(1).join(' '),
                  style: TextStyle(color: sel ? kBrand : (isDark ? Colors.white54 : Colors.black45), fontSize: 11, fontWeight: sel ? FontWeight.w700 : FontWeight.normal)),
              ]),
            ),
          ));
        }).toList()),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity, height: 52,
          child: DecoratedBox(
            decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFC42454), kBrand], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(kRadiusButton)),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadiusButton))),
              onPressed: _isLoading ? null : _save,
              child: _isLoading ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)) : const Text('Save Changes', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
        ),
      ])),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.ctrl, required this.label, required this.icon, required this.isDark, this.number = false});
  final TextEditingController ctrl; final String label; final IconData icon; final bool isDark, number;
  @override
  Widget build(BuildContext context) => TextField(
    controller: ctrl,
    keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
    style: TextStyle(color: isDark ? Colors.white : Colors.black87),
    decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
  );
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------
class _ProfileChip extends StatelessWidget {
  const _ProfileChip(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(20)),
    child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, this.isDark);
  final String title; final bool isDark;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(title.toUpperCase(), style: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.2)),
  );
}

class _TapTile extends StatelessWidget {
  const _TapTile({required this.icon, required this.label, required this.isDark, required this.onTap, this.subtitle, this.trailing});
  final IconData icon; final String label; final bool isDark; final VoidCallback onTap;
  final String? subtitle; final Widget? trailing;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(kRadiusCard),
      border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.06) : Colors.black.withValues(alpha: 0.06)),
    ),
    child: Material(
      color: isDark ? kCardDark : Colors.white,
      borderRadius: BorderRadius.circular(kRadiusCard),
      child: ListTile(
        leading: Icon(icon, color: kBrand, size: 22),
        title: Text(label, style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 15, fontWeight: FontWeight.w600)),
        subtitle: subtitle != null ? Text(subtitle!, style: TextStyle(color: isDark ? Colors.white38 : Colors.black38, fontSize: 12)) : null,
        trailing: trailing ?? Icon(Icons.chevron_right_rounded, color: isDark ? Colors.white38 : Colors.black38),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadiusCard)),
      ),
    ),
  );
}
