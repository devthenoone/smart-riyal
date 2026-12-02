import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pin_code_fields/pin_code_fields.dart';

import '../../core/constants/app_constants.dart';
import '../../services/auth_service.dart';
import '../../services/api_service.dart';

class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  late String _phone;
  bool _phoneLoaded = false;

  final TextEditingController _otpController = TextEditingController();
  bool _isVerifying = false;
  bool _isResending = false;
  String? _error;

  int _resendSeconds = 60;
  Timer? _resendTimer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_phoneLoaded) {
      _phone = (ModalRoute.of(context)?.settings.arguments as String?) ?? '';
      _phoneLoaded = true;
      _startResendTimer();
    }
  }

  void _startResendTimer() {
    _resendSeconds = 60;
    _resendTimer?.cancel();
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _resendSeconds--);
      if (_resendSeconds <= 0) t.cancel();
    });
  }

  Future<void> _verify(String otp) async {
    if (otp.length < 6) return;
    setState(() {
      _isVerifying = true;
      _error = null;
    });

    try {
      final result = await AuthService.instance.verifyOtp(_phone, otp);
      if (!mounted) return;

      // Backend may return token here if OTP serves as login.
      final hasToken = result.containsKey('token');
      if (hasToken) {
        Navigator.of(context).pushReplacementNamed('/dashboard');
      } else {
        Navigator.of(context).pushReplacementNamed('/login');
      }
    } on ApiException catch (e) {
      setState(() => _error = e.message);
      _otpController.clear();
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  Future<void> _resend() async {
    if (_resendSeconds > 0 || _isResending) return;
    setState(() {
      _isResending = true;
      _error = null;
    });
    try {
      await AuthService.instance.sendOtp(_phone);
      _startResendTimer();
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  String _maskPhone(String phone) {
    if (phone.length <= 5) return phone;
    return '${phone.substring(0, phone.length - 5)}XXXXX';
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A040F), Color(0xFF0F0A0C)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: kPaddingPage),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 24),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded,
                      color: Colors.white),
                  padding: EdgeInsets.zero,
                ),
                const SizedBox(height: 40),

                // Title
                const Text(
                  'Verify your\nnumber',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 10),
                RichText(
                  text: TextSpan(
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.65),
                      fontSize: 15,
                    ),
                    children: [
                      const TextSpan(text: 'We sent a code to '),
                      TextSpan(
                        text: _maskPhone(_phone),
                        style: TextStyle(
                          color: kAccentPink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 40),

                // OTP input
                PinCodeTextField(
                  appContext: context,
                  length: 6,
                  controller: _otpController,
                  autoFocus: true,
                  keyboardType: TextInputType.number,
                  animationType: AnimationType.scale,
                  pinTheme: PinTheme(
                    shape: PinCodeFieldShape.box,
                    borderRadius: BorderRadius.circular(10),
                    fieldHeight: 56,
                    fieldWidth: 46,
                    activeColor: kBrand,
                    activeFillColor: kBrand.withValues(alpha: 0.15),
                    inactiveColor: Colors.white.withValues(alpha: 0.2),
                    inactiveFillColor: Colors.white.withValues(alpha: 0.05),
                    selectedColor: kAccentPink,
                    selectedFillColor: kAccentPink.withValues(alpha: 0.1),
                  ),
                  enableActiveFill: true,
                  textStyle: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                  onCompleted: _verify,
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                ),

                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    style: const TextStyle(
                      color: Color(0xFFFF6B8A),
                      fontSize: 13,
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                // Verify button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kBrand,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(kRadiusButton),
                      ),
                    ),
                    onPressed: _isVerifying
                        ? null
                        : () => _verify(_otpController.text),
                    child: _isVerifying
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Verify Code',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 24),

                // Resend
                Center(
                  child: GestureDetector(
                    onTap: _resendSeconds == 0 ? _resend : null,
                    child: RichText(
                      text: TextSpan(
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.55),
                          fontSize: 14,
                        ),
                        children: [
                          const TextSpan(text: "Didn't receive it? "),
                          if (_resendSeconds > 0)
                            TextSpan(
                              text: 'Resend in ${_resendSeconds}s',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.4),
                              ),
                            )
                          else
                            TextSpan(
                              text: _isResending ? 'Sending...' : 'Resend Code',
                              style: TextStyle(
                                color: kAccentPink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
