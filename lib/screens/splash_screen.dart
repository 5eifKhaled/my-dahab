import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';
import 'onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {

  // Controllers
  late AnimationController _logoCtrl;
  late AnimationController _textCtrl;
  late AnimationController _barsCtrl;
  late AnimationController _shimmerCtrl;
  late AnimationController _exitCtrl;

  // Logo
  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;

  // MD Text
  late Animation<double> _mdOpacity;
  late Animation<Offset> _mdSlide;

  // Subtitle
  late Animation<double> _subOpacity;
  late Animation<Offset> _subSlide;

  // Gold bars
  late Animation<double> _barsOpacity;
  late Animation<Offset> _barsSlide;

  // Karat chips
  late Animation<double> _k24Opacity;
  late Animation<double> _k21Opacity;
  late Animation<double> _k18Opacity;

  // Shimmer line
  late Animation<double> _shimmerX;

  // Exit
  late Animation<double> _exitOpacity;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));

    _logoCtrl   = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _textCtrl   = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _barsCtrl   = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _shimmerCtrl= AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
    _exitCtrl   = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));

    _logoScale   = Tween<double>(begin: 0.6, end: 1.0).animate(CurvedAnimation(parent: _logoCtrl, curve: Curves.elasticOut));
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _logoCtrl, curve: const Interval(0.0, 0.5)));

    _mdOpacity  = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _textCtrl, curve: const Interval(0.0, 0.6)));
    _mdSlide    = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(CurvedAnimation(parent: _textCtrl, curve: Curves.easeOut));

    _subOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _textCtrl, curve: const Interval(0.4, 1.0)));
    _subSlide   = Tween<Offset>(begin: const Offset(0, 0.4), end: Offset.zero).animate(CurvedAnimation(parent: _textCtrl, curve: const Interval(0.4, 1.0, curve: Curves.easeOut)));

    _barsOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _barsCtrl, curve: const Interval(0.0, 0.6)));
    _barsSlide   = Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero).animate(CurvedAnimation(parent: _barsCtrl, curve: Curves.easeOut));

    _k24Opacity = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _barsCtrl, curve: const Interval(0.3, 0.7)));
    _k21Opacity = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _barsCtrl, curve: const Interval(0.5, 0.85)));
    _k18Opacity = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _barsCtrl, curve: const Interval(0.7, 1.0)));

    _shimmerX   = Tween<double>(begin: -1.0, end: 2.0).animate(CurvedAnimation(parent: _shimmerCtrl, curve: Curves.easeInOut));

    _exitOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(CurvedAnimation(parent: _exitCtrl, curve: Curves.easeIn));

    _runSequence();
  }

  Future<void> _runSequence() async {
    await Future.delayed(const Duration(milliseconds: 200));
    _logoCtrl.forward();

    await Future.delayed(const Duration(milliseconds: 500));
    _textCtrl.forward();

    await Future.delayed(const Duration(milliseconds: 300));
    _barsCtrl.forward();

    await Future.delayed(const Duration(milliseconds: 200));
    _shimmerCtrl.repeat();

    // Hold for a moment then exit
    await Future.delayed(const Duration(milliseconds: 1400));
    _shimmerCtrl.stop();

    await _exitCtrl.forward();
    if (!mounted) return;
    final prefs = await SharedPreferences.getInstance();
    final done  = prefs.getBool('onboarding_done') ?? false;
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => done ? const HomeScreen() : const OnboardingScreen(),
        transitionDuration: const Duration(milliseconds: 400),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _logoCtrl.dispose();
    _textCtrl.dispose();
    _barsCtrl.dispose();
    _shimmerCtrl.dispose();
    _exitCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return AnimatedBuilder(
      animation: _exitCtrl,
      builder: (_, __) => Opacity(
        opacity: _exitOpacity.value,
        child: Scaffold(
          backgroundColor: AppTheme.bgPrimary,
          body: SizedBox(
            width: size.width,
            height: size.height,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // ── Background radial glow ──────────────────────────────
                Positioned(
                  top: size.height * 0.25,
                  child: Container(
                    width: 280,
                    height: 280,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.gold.withOpacity(0.07),
                          blurRadius: 120,
                          spreadRadius: 60,
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Main content ────────────────────────────────────────
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Icon / Logo
                    AnimatedBuilder(
                      animation: _logoCtrl,
                      builder: (_, __) => Opacity(
                        opacity: _logoOpacity.value,
                        child: Transform.scale(
                          scale: _logoScale.value,
                          child: _buildLogo(),
                        ),
                      ),
                    ),

                    const SizedBox(height: 32),

                    // App name
                    AnimatedBuilder(
                      animation: _textCtrl,
                      builder: (_, __) => Column(children: [
                        FadeTransition(
                          opacity: _mdOpacity,
                          child: SlideTransition(
                            position: _mdSlide,
                            child: _buildAppName(),
                          ),
                        ),
                        const SizedBox(height: 8),
                        FadeTransition(
                          opacity: _subOpacity,
                          child: SlideTransition(
                            position: _subSlide,
                            child: _buildSubtitle(),
                          ),
                        ),
                      ]),
                    ),

                    const SizedBox(height: 40),

                    // Karat chips
                    AnimatedBuilder(
                      animation: _barsCtrl,
                      builder: (_, __) => FadeTransition(
                        opacity: _barsOpacity,
                        child: SlideTransition(
                          position: _barsSlide,
                          child: _buildKaratChips(),
                        ),
                      ),
                    ),
                  ],
                ),

                // ── Bottom tagline ──────────────────────────────────────
                Positioned(
                  bottom: 48,
                  child: AnimatedBuilder(
                    animation: _textCtrl,
                    builder: (_, __) => FadeTransition(
                      opacity: _subOpacity,
                      child: Column(children: [
                        // Shimmer loading bar
                        AnimatedBuilder(
                          animation: _shimmerCtrl,
                          builder: (_, __) => _buildShimmerBar(),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'تتبّع أسعار الذهب في مصر',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.textMuted,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ]),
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

  Widget _buildLogo() {
    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        color: const Color(0xFF111111),
        border: Border.all(color: AppTheme.borderGold, width: 1),
        boxShadow: [
          BoxShadow(color: AppTheme.gold.withOpacity(0.2), blurRadius: 30, spreadRadius: 2),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(27),
        child: Image.asset(
          'assets/icon.png',
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Center(
            child: Text('MD',
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  foreground: Paint()
                    ..shader = const LinearGradient(
                      colors: [Color(0xFFFFD700), Color(0xFFB8860B)],
                    ).createShader(const Rect.fromLTWH(0, 0, 100, 50)),
                )),
          ),
        ),
      ),
    );
  }

  Widget _buildAppName() {
    return ShaderMask(
      shaderCallback: (bounds) => const LinearGradient(
        colors: [Color(0xFFFFE55C), Color(0xFFFFD700), Color(0xFFB8860B)],
        stops: [0.0, 0.5, 1.0],
      ).createShader(bounds),
      child: const Text(
        'My Dahab',
        style: TextStyle(
          fontSize: 36,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          letterSpacing: 1.5,
        ),
      ),
    );
  }

  Widget _buildSubtitle() {
    return const Text(
      'ذهبك في إيدك',
      style: TextStyle(
        fontSize: 16,
        color: AppTheme.textMuted,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildKaratChips() {
    return AnimatedBuilder(
      animation: _barsCtrl,
      builder: (_, __) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _karatChip('24K', _k24Opacity),
          const SizedBox(width: 12),
          _karatChip('21K', _k21Opacity),
          const SizedBox(width: 12),
          _karatChip('18K', _k18Opacity),
        ],
      ),
    );
  }

  Widget _karatChip(String label, Animation<double> opacity) {
    return FadeTransition(
      opacity: opacity,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.borderGold.withOpacity(0.6)),
        ),
        child: Row(children: [
          Container(
            width: 6, height: 6,
            decoration: const BoxDecoration(color: AppTheme.gold, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(label,
              style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.gold,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5)),
        ]),
      ),
    );
  }

  Widget _buildShimmerBar() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        width: 120,
        height: 3,
        child: Stack(children: [
          Container(color: AppTheme.bgCard),
          FractionallySizedBox(
            widthFactor: 1.0,
            child: Transform.translate(
              offset: Offset(_shimmerX.value * 120, 0),
              child: Container(
                width: 60,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      AppTheme.gold.withOpacity(0.8),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
