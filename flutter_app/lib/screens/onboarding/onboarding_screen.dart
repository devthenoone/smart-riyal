import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import '../../core/constants/app_constants.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _currentPage = 0;

  static const _pages = [
    _OnboardingPage(
      icon: Icons.bar_chart_rounded,
      title: 'Track Every Riyal',
      body:
          'AI-powered expense tracking for Qatar. Know exactly where your money goes.',
      accent: kBrand,
      gradientColors: [Color(0xFF8D1B3D), Color(0xFF1A040F)],
    ),
    _OnboardingPage(
      icon: Icons.document_scanner_rounded,
      title: 'Scan & Save',
      body:
          'Scan receipts in seconds. Our AI reads the amount, merchant, and category automatically.',
      accent: kAccentGold,
      gradientColors: [Color(0xFF4A3000), Color(0xFF0F0A0C)],
    ),
    _OnboardingPage(
      icon: Icons.trending_up_rounded,
      title: 'Grow Your Wealth',
      body:
          'Get personalised savings advice, find the cheapest deals in Qatar, and reach your goals faster.',
      accent: kAccentGreen,
      gradientColors: [Color(0xFF052010), Color(0xFF0F0A0C)],
    ),
  ];

  void _next() {
    if (_currentPage < _pages.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      _goToPhone();
    }
  }

  void _goToPhone() {
    Navigator.of(context).pushReplacementNamed('/phone');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // ── Page view ────────────────────────────────────────────────────
          PageView.builder(
            controller: _controller,
            itemCount: _pages.length,
            onPageChanged: (i) => setState(() => _currentPage = i),
            itemBuilder: (_, i) => _OnboardingPageView(page: _pages[i]),
          ),

          // ── Skip button (top-right) ───────────────────────────────────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            right: 16,
            child: TextButton(
              onPressed: _goToPhone,
              child: Text(
                'Skip',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),

          // ── Bottom controls ───────────────────────────────────────────────
          Positioned(
            bottom: MediaQuery.of(context).padding.bottom + 32,
            left: kPaddingPage,
            right: kPaddingPage,
            child: Column(
              children: [
                // Dots
                SmoothPageIndicator(
                  controller: _controller,
                  count: _pages.length,
                  effect: ExpandingDotsEffect(
                    activeDotColor: _pages[_currentPage].accent,
                    dotColor: Colors.white.withValues(alpha: 0.25),
                    dotHeight: 8,
                    dotWidth: 8,
                    expansionFactor: 3,
                    spacing: 6,
                  ),
                ),
                const SizedBox(height: 28),

                // Next / Get Started button
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: _currentPage == _pages.length - 1
                      ? _GradientOnboardButton(
                          key: const ValueKey('start'),
                          label: 'Get Started',
                          onPressed: _next,
                          color: kAccentGreen,
                        )
                      : _GradientOnboardButton(
                          key: const ValueKey('next'),
                          label: 'Next',
                          onPressed: _next,
                          color: _pages[_currentPage].accent,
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

// ---------------------------------------------------------------------------
// Individual page
// ---------------------------------------------------------------------------

class _OnboardingPage {
  const _OnboardingPage({
    required this.icon,
    required this.title,
    required this.body,
    required this.accent,
    required this.gradientColors,
  });

  final IconData icon;
  final String title;
  final String body;
  final Color accent;
  final List<Color> gradientColors;
}

class _OnboardingPageView extends StatelessWidget {
  const _OnboardingPageView({required this.page});
  final _OnboardingPage page;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: page.gradientColors,
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: kPaddingPage),
          child: Column(
            children: [
              const Spacer(flex: 2),

              // Icon circle
              Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: page.accent.withValues(alpha: 0.15),
                  border: Border.all(
                    color: page.accent.withValues(alpha: 0.35),
                    width: 2,
                  ),
                ),
                child: Icon(
                  page.icon,
                  size: 64,
                  color: page.accent,
                ),
              )
                  .animate()
                  .scale(
                    begin: const Offset(0.7, 0.7),
                    duration: 500.ms,
                    curve: Curves.elasticOut,
                  )
                  .fadeIn(duration: 300.ms),

              const SizedBox(height: 40),

              // Title
              Text(
                page.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              )
                  .animate()
                  .fadeIn(delay: 150.ms, duration: 400.ms)
                  .slideY(begin: 0.15, end: 0, delay: 150.ms, duration: 400.ms),

              const SizedBox(height: 16),

              // Body
              Text(
                page.body,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontSize: 16,
                  height: 1.55,
                  fontWeight: FontWeight.w400,
                ),
              )
                  .animate()
                  .fadeIn(delay: 250.ms, duration: 400.ms)
                  .slideY(begin: 0.15, end: 0, delay: 250.ms, duration: 400.ms),

              const Spacer(flex: 3),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Gradient button
// ---------------------------------------------------------------------------

class _GradientOnboardButton extends StatelessWidget {
  const _GradientOnboardButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.color,
  });

  final String label;
  final VoidCallback onPressed;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(kRadiusButton),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.4),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kRadiusButton),
            ),
          ),
          onPressed: onPressed,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
