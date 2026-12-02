import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../../services/secure_storage_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  int _step = 0; // 0 = step 1, 1 = step 2, 2 = step 3

  // Step 1 fields
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscure1 = true;
  bool _obscure2 = true;

  // Step 2 fields
  final _salaryCtrl = TextEditingController();
  final _rentCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _internetCtrl = TextEditingController();

  // Step 3 fields
  String _lifestyle = 'middle';
  final _goalCtrl = TextEditingController();

  final _form1Key = GlobalKey<FormState>();
  final _form2Key = GlobalKey<FormState>();
  final _form3Key = GlobalKey<FormState>();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    _salaryCtrl.dispose();
    _rentCtrl.dispose();
    _mobileCtrl.dispose();
    _internetCtrl.dispose();
    _goalCtrl.dispose();
    super.dispose();
  }

  void _next() {
    if (_step == 0) {
      if (!(_form1Key.currentState?.validate() ?? false)) return;
    } else if (_step == 1) {
      if (!(_form2Key.currentState?.validate() ?? false)) return;
    } else {
      if (!(_form3Key.currentState?.validate() ?? false)) return;
      _submit();
      return;
    }
    setState(() => _step++);
  }

  void _back() {
    if (_step > 0) setState(() => _step--);
  }

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();

    // Get the phone saved during OTP flow (or fall back to a placeholder).
    final storedPhone = await SecureStorageService.instance.getPhone();
    final phone = storedPhone ?? '+974${_emailCtrl.text.hashCode.abs() % 10000000}';

    final ok = await auth.register(
      name: _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      password: _passwordCtrl.text,
      phone: phone,
      salary: double.tryParse(_salaryCtrl.text) ?? 0,
      rent: double.tryParse(_rentCtrl.text),
      mobileBill: double.tryParse(_mobileCtrl.text),
      internetBill: double.tryParse(_internetCtrl.text),
      lifestyleType: _lifestyle,
      goalSavings: double.tryParse(_goalCtrl.text),
    );

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pushReplacementNamed('/dashboard');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.error ?? 'Registration failed'),
          backgroundColor: kBrand,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kRadiusButton)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      body: Column(
        children: [
          // ── Brand gradient top ────────────────────────────────────────────
          Container(
            height: 200,
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFC42454), kBrand, Color(0xFF1A040F)],
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  // Back button
                  Align(
                    alignment: Alignment.topLeft,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new_rounded,
                          color: Colors.white),
                      onPressed: _step == 0
                          ? () => Navigator.of(context).pop()
                          : _back,
                    ),
                  ),
                  const Spacer(),

                  // Step indicator text
                  Text(
                    'Step ${_step + 1} of 3',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.65),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _stepTitle(_step),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Progress dots
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(
                      3,
                      (i) => AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: i == _step ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: i <= _step
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),

          // ── Form sheet ────────────────────────────────────────────────────
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(kRadiusSheet),
                  topRight: Radius.circular(kRadiusSheet),
                ),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(kPaddingPage),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (child, anim) => SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0.15, 0),
                      end: Offset.zero,
                    ).animate(CurvedAnimation(
                        parent: anim, curve: Curves.easeOut)),
                    child: FadeTransition(opacity: anim, child: child),
                  ),
                  child: _buildStep(auth),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _stepTitle(int step) {
    switch (step) {
      case 0:
        return 'Create your account';
      case 1:
        return 'Your finances';
      case 2:
        return 'Your lifestyle';
      default:
        return '';
    }
  }

  Widget _buildStep(AuthProvider auth) {
    switch (_step) {
      case 0:
        return _Step1(
          key: const ValueKey('step1'),
          nameCtrl: _nameCtrl,
          emailCtrl: _emailCtrl,
          passwordCtrl: _passwordCtrl,
          confirmCtrl: _confirmCtrl,
          obscure1: _obscure1,
          obscure2: _obscure2,
          onToggle1: () => setState(() => _obscure1 = !_obscure1),
          onToggle2: () => setState(() => _obscure2 = !_obscure2),
          formKey: _form1Key,
          onNext: _next,
          isLoading: auth.isLoading,
        );
      case 1:
        return _Step2(
          key: const ValueKey('step2'),
          salaryCtrl: _salaryCtrl,
          rentCtrl: _rentCtrl,
          mobileCtrl: _mobileCtrl,
          internetCtrl: _internetCtrl,
          formKey: _form2Key,
          onNext: _next,
          isLoading: auth.isLoading,
        );
      case 2:
        return _Step3(
          key: const ValueKey('step3'),
          lifestyle: _lifestyle,
          goalCtrl: _goalCtrl,
          onLifestyleChanged: (v) => setState(() => _lifestyle = v),
          formKey: _form3Key,
          onNext: _next,
          isLoading: auth.isLoading,
        );
      default:
        return const SizedBox.shrink();
    }
  }
}

// ---------------------------------------------------------------------------
// Step 1 — Account details
// ---------------------------------------------------------------------------

class _Step1 extends StatelessWidget {
  const _Step1({
    super.key,
    required this.nameCtrl,
    required this.emailCtrl,
    required this.passwordCtrl,
    required this.confirmCtrl,
    required this.obscure1,
    required this.obscure2,
    required this.onToggle1,
    required this.onToggle2,
    required this.formKey,
    required this.onNext,
    required this.isLoading,
  });

  final TextEditingController nameCtrl;
  final TextEditingController emailCtrl;
  final TextEditingController passwordCtrl;
  final TextEditingController confirmCtrl;
  final bool obscure1;
  final bool obscure2;
  final VoidCallback onToggle1;
  final VoidCallback onToggle2;
  final GlobalKey<FormState> formKey;
  final VoidCallback onNext;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _field(nameCtrl, 'Full Name', Icons.person_outline),
          const SizedBox(height: 14),
          _field(emailCtrl, 'Email address', Icons.email_outlined,
              keyboard: TextInputType.emailAddress,
              validator: (v) =>
                  (v == null || !v.contains('@')) ? 'Invalid email' : null),
          const SizedBox(height: 14),
          TextFormField(
            controller: passwordCtrl,
            obscureText: obscure1,
            style: const TextStyle(color: Color(0xFF1F1215)),
            decoration: InputDecoration(
              labelText: 'Password',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(obscure1
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined),
                onPressed: onToggle1,
              ),
            ),
            validator: (v) =>
                (v == null || v.length < 8) ? 'Min 8 characters' : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: confirmCtrl,
            obscureText: obscure2,
            style: const TextStyle(color: Color(0xFF1F1215)),
            decoration: InputDecoration(
              labelText: 'Confirm Password',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(obscure2
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined),
                onPressed: onToggle2,
              ),
            ),
            validator: (v) =>
                v != passwordCtrl.text ? 'Passwords do not match' : null,
          ),
          const SizedBox(height: 28),
          BrandGradientButton(
              label: 'Continue', onPressed: onNext, isLoading: isLoading),
        ],
      ),
    );
  }

  static Widget _field(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    TextInputType? keyboard,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboard,
      style: const TextStyle(color: Color(0xFF1F1215)),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
      ),
      validator: validator ??
          (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
    );
  }
}

// ---------------------------------------------------------------------------
// Step 2 — Finances
// ---------------------------------------------------------------------------

class _Step2 extends StatelessWidget {
  const _Step2({
    super.key,
    required this.salaryCtrl,
    required this.rentCtrl,
    required this.mobileCtrl,
    required this.internetCtrl,
    required this.formKey,
    required this.onNext,
    required this.isLoading,
  });

  final TextEditingController salaryCtrl;
  final TextEditingController rentCtrl;
  final TextEditingController mobileCtrl;
  final TextEditingController internetCtrl;
  final GlobalKey<FormState> formKey;
  final VoidCallback onNext;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _qarField(salaryCtrl, 'Monthly Salary', required: true,
              validator: (v) {
            if (v == null || v.trim().isEmpty) return 'Required';
            if ((double.tryParse(v) ?? 0) <= 0) return 'Enter a valid amount';
            return null;
          }),
          const SizedBox(height: 14),
          _qarField(rentCtrl, 'Monthly Rent (optional)'),
          const SizedBox(height: 14),
          _qarField(mobileCtrl, 'Mobile Bill (optional)'),
          const SizedBox(height: 14),
          _qarField(internetCtrl, 'Internet Bill (optional)'),
          const SizedBox(height: 28),
          BrandGradientButton(
              label: 'Continue', onPressed: onNext, isLoading: isLoading),
        ],
      ),
    );
  }

  static Widget _qarField(
    TextEditingController ctrl,
    String label, {
    bool required = false,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: ctrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
      ],
      style: const TextStyle(color: Color(0xFF1F1215)),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.currency_exchange_rounded),
        prefixText: 'QAR  ',
        prefixStyle: const TextStyle(
          color: kBrand,
          fontWeight: FontWeight.w600,
        ),
      ),
      validator: validator,
    );
  }
}

// ---------------------------------------------------------------------------
// Step 3 — Lifestyle & goal
// ---------------------------------------------------------------------------

class _Step3 extends StatelessWidget {
  const _Step3({
    super.key,
    required this.lifestyle,
    required this.goalCtrl,
    required this.onLifestyleChanged,
    required this.formKey,
    required this.onNext,
    required this.isLoading,
  });

  final String lifestyle;
  final TextEditingController goalCtrl;
  final void Function(String) onLifestyleChanged;
  final GlobalKey<FormState> formKey;
  final VoidCallback onNext;
  final bool isLoading;

  static const _lifestyles = [
    _LifestyleOption('budget', 'Budget', '🟢', 'Spend smart, save more'),
    _LifestyleOption('middle', 'Middle', '🔵', 'Balanced lifestyle'),
    _LifestyleOption('premium', 'Premium', '🟣', 'Quality over price'),
    _LifestyleOption('luxury', 'Luxury', '🟡', 'The best of Qatar'),
  ];

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'How do you live?',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1F1215),
            ),
          ),
          const SizedBox(height: 12),

          // Lifestyle chips
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _lifestyles.map((opt) {
              final selected = lifestyle == opt.value;
              return GestureDetector(
                onTap: () => onLifestyleChanged(opt.value),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: selected ? kBrand : const Color(0xFFF0E0E4),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: selected ? kBrand : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(opt.emoji,
                          style: const TextStyle(fontSize: 24)),
                      const SizedBox(height: 4),
                      Text(
                        opt.label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: selected ? Colors.white : kBrand,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        opt.description,
                        style: TextStyle(
                          fontSize: 10,
                          color: selected
                              ? Colors.white.withValues(alpha: 0.7)
                              : const Color(0xFF9F7E85),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 24),

          const Text(
            'Monthly savings goal',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1F1215),
            ),
          ),
          const SizedBox(height: 12),

          TextFormField(
            controller: goalCtrl,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
            ],
            style: const TextStyle(color: Color(0xFF1F1215)),
            decoration: const InputDecoration(
              labelText: 'Savings goal (QAR)',
              prefixIcon: Icon(Icons.savings_outlined),
              prefixText: 'QAR  ',
              prefixStyle: TextStyle(
                color: kBrand,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          const SizedBox(height: 28),

          BrandGradientButton(
            label: 'Create Account',
            onPressed: onNext,
            isLoading: isLoading,
          ),

          const SizedBox(height: 16),

          Center(
            child: Text(
              'By creating an account you agree to our\nTerms of Service and Privacy Policy',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 11, color: const Color(0xFF1F1215).withValues(alpha: 0.4)),
            ),
          ),
        ],
      ),
    );
  }
}

class _LifestyleOption {
  const _LifestyleOption(
      this.value, this.label, this.emoji, this.description);
  final String value;
  final String label;
  final String emoji;
  final String description;
}
