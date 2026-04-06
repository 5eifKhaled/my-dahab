import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  final PageController _pageCtrl = PageController();
  int _currentPage = 0;

  late AnimationController _iconAnim;
  late AnimationController _fadeAnim;
  late Animation<double> _iconScale;
  late Animation<double> _iconOpacity;
  late Animation<double> _fadeOpacity;

  final List<_OnboardPage> _pages = [
    _OnboardPage(
      icon: '📊',
      gradient: [Color(0xFF1A1200), Color(0xFF0D0D0D)],
      tag: 'أسعار لحظية',
      title: 'أسعار الذهب\nفي إيدك',
      subtitle: 'تابع أسعار عيار 24 و21 و18 و14\nبسعر الشراء والبيع لحظة بلحظة',
      features: ['تحديث كل دقيقة', 'سعر الشراء والبيع', 'مقارنة العيارات'],
    ),
    _OnboardPage(
      icon: '💎',
      gradient: [Color(0xFF001A0D), Color(0xFF0D0D0D)],
      tag: 'محفظتك الذهبية',
      title: 'تابع قيمة\nذهبك',
      subtitle: 'أضف قطعك الذهبية وشاهد\nأرباحك وخسائرك في الوقت الفعلي',
      features: ['إضافة القطع بسهولة', 'حساب الأرباح تلقائياً', 'سعر الشراء الكلي'],
    ),
    _OnboardPage(
      icon: '🔔',
      gradient: [Color(0xFF1A0D00), Color(0xFF0D0D0D)],
      tag: 'تنبيهات ذكية',
      title: 'لا تفوّت\nأي فرصة',
      subtitle: 'اضبط تنبيهات عند وصول السعر\nلهدفك واستلم إشعاراً فورياً',
      features: ['تنبيه عند الارتفاع', 'تنبيه عند الانخفاض', 'إشعار كل 100 جنيه'],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _iconAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _fadeAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));

    _iconScale   = Tween<double>(begin: 0.5, end: 1.0).animate(CurvedAnimation(parent: _iconAnim, curve: Curves.elasticOut));
    _iconOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _iconAnim, curve: const Interval(0.0, 0.4)));
    _fadeOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(_fadeAnim);

    _iconAnim.forward();
    _fadeAnim.forward();
  }

  void _onPageChanged(int index) {
    setState(() => _currentPage = index);
    _iconAnim.reset();
    _fadeAnim.reset();
    _iconAnim.forward();
    _fadeAnim.forward();
  }

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_done', true);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const HomeScreen(),
        transitionDuration: const Duration(milliseconds: 500),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    _iconAnim.dispose();
    _fadeAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final page = _pages[_currentPage];
    final isLast = _currentPage == _pages.length - 1;

    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: page.gradient,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // ── Skip button ───────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Page indicators
                    Row(
                      children: List.generate(_pages.length, (i) => _dot(i)),
                    ),
                    if (!isLast)
                      GestureDetector(
                        onTap: _finish,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                          decoration: BoxDecoration(
                            color: AppTheme.bgCard,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: const Text('تخطى',
                              style: TextStyle(fontSize: 13, color: AppTheme.textMuted)),
                        ),
                      )
                    else
                      const SizedBox(width: 60),
                  ],
                ),
              ),

              // ── PageView ──────────────────────────────────────────────
              Expanded(
                child: PageView.builder(
                  controller: _pageCtrl,
                  onPageChanged: _onPageChanged,
                  itemCount: _pages.length,
                  itemBuilder: (_, i) => _buildPage(_pages[i], size),
                ),
              ),

              // ── Bottom button ─────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                child: Column(children: [
                  SizedBox(
                    width: double.infinity,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.gold,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          elevation: 0,
                        ),
                        onPressed: () {
                          if (isLast) {
                            _finish();
                          } else {
                            _pageCtrl.nextPage(
                              duration: const Duration(milliseconds: 400),
                              curve: Curves.easeInOut,
                            );
                          }
                        },
                        child: Text(
                          isLast ? 'ابدأ الآن 🚀' : 'التالي',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPage(_OnboardPage page, Size size) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 20),

          // ── Animated icon ─────────────────────────────────────────────
          AnimatedBuilder(
            animation: _iconAnim,
            builder: (_, __) => Opacity(
              opacity: _iconOpacity.value,
              child: Transform.scale(
                scale: _iconScale.value,
                child: Container(
                  width: 130,
                  height: 130,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.bgCard,
                    border: Border.all(color: AppTheme.borderGold, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.gold.withOpacity(0.15),
                        blurRadius: 40,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(page.icon, style: const TextStyle(fontSize: 56)),
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 36),

          // ── Tag ───────────────────────────────────────────────────────
          FadeTransition(
            opacity: _fadeOpacity,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: AppTheme.goldFaint,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.borderGold),
              ),
              child: Text(page.tag,
                  style: const TextStyle(fontSize: 11, color: AppTheme.gold, fontWeight: FontWeight.w600)),
            ),
          ),

          const SizedBox(height: 18),

          // ── Title ─────────────────────────────────────────────────────
          FadeTransition(
            opacity: _fadeOpacity,
            child: ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                colors: [Color(0xFFFFE55C), Color(0xFFFFD700), Color(0xFFB8860B)],
              ).createShader(bounds),
              child: Text(
                page.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  height: 1.2,
                ),
              ),
            ),
          ),

          const SizedBox(height: 14),

          // ── Subtitle ──────────────────────────────────────────────────
          FadeTransition(
            opacity: _fadeOpacity,
            child: Text(
              page.subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondary,
                height: 1.7,
              ),
            ),
          ),

          const SizedBox(height: 32),

          // ── Feature chips ─────────────────────────────────────────────
          FadeTransition(
            opacity: _fadeOpacity,
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: page.features.map((f) => _featureChip(f)).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _featureChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 5, height: 5,
          decoration: const BoxDecoration(color: AppTheme.gold, shape: BoxShape.circle),
        ),
        const SizedBox(width: 7),
        Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
      ]),
    );
  }

  Widget _dot(int index) {
    final selected = index == _currentPage;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.only(right: 6),
      width: selected ? 24 : 6,
      height: 6,
      decoration: BoxDecoration(
        color: selected ? AppTheme.gold : AppTheme.bgCardAlt,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: selected ? AppTheme.gold : AppTheme.border),
      ),
    );
  }
}

class _OnboardPage {
  final String icon;
  final List<Color> gradient;
  final String tag;
  final String title;
  final String subtitle;
  final List<String> features;

  const _OnboardPage({
    required this.icon,
    required this.gradient,
    required this.tag,
    required this.title,
    required this.subtitle,
    required this.features,
  });
}
