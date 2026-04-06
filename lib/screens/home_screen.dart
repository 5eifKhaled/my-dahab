import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../models/gold_price.dart';
import '../theme/app_theme.dart';
import '../widgets/banner_ad_widget.dart';
import '../widgets/price_chart.dart';
import 'market_screen.dart';
import 'portfolio_screen.dart';
import 'alerts_screen.dart';
import '../services/share_service.dart';
import '../widgets/no_internet_widget.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  List<GoldPrice> _prices     = [];
  List<GoldPrice> _prevPrices = [];
  bool _loading               = true;
  DateTime? _lastUpdated;
  int _navIndex               = 0;
  String _heroKarat           = '21K';
  List<double> _chartData     = [];
  bool _hasError = false;
  int _chartDays = 7;
  Timer? _refreshTimer;

  // Animation controllers
  late AnimationController _headerAnim;
  late AnimationController _heroAnim;
  late AnimationController _cardsAnim;
  late AnimationController _pulseAnim;
  late AnimationController _shimmerAnim;
  late AnimationController _numberAnim;
  late AnimationController _navAnim;

  // Animations
  late Animation<double> _headerSlide;
  late Animation<double> _headerFade;
  late Animation<double> _heroScale;
  late Animation<double> _heroFade;
  late Animation<double> _heroSlide;
  late Animation<double> _pulse;
  late Animation<double> _shimmer;
  late Animation<double> _numberScale;

  TextStyle get _numFont    => GoogleFonts.cairo(fontWeight: FontWeight.w900);
  TextStyle get _numFontMed => GoogleFonts.cairo(fontWeight: FontWeight.w600);

  // Track which prices changed for flash animation
  final Map<String, AnimationController> _flashControllers = {};
  final Map<String, Animation<Color?>> _flashAnims = {};

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _loadPrices();
    _refreshTimer = Timer.periodic(const Duration(seconds: 60), (_) => _loadPrices());
  }

  void _setupAnimations() {
    _headerAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _heroAnim   = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _cardsAnim  = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _pulseAnim  = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000))..repeat(reverse: true);
    _shimmerAnim= AnimationController(vsync: this, duration: const Duration(milliseconds: 2500))..repeat();
    _numberAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
    _navAnim    = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));

    _headerSlide = Tween<double>(begin: -60, end: 0).animate(
        CurvedAnimation(parent: _headerAnim, curve: Curves.easeOutCubic));
    _headerFade  = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _headerAnim, curve: const Interval(0, 0.6)));

    _heroScale = Tween<double>(begin: 0.92, end: 1.0).animate(
        CurvedAnimation(parent: _heroAnim, curve: Curves.easeOutBack));
    _heroFade  = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _heroAnim, curve: const Interval(0, 0.5)));
    _heroSlide = Tween<double>(begin: 40, end: 0).animate(
        CurvedAnimation(parent: _heroAnim, curve: Curves.easeOutCubic));

    _pulse    = Tween<double>(begin: 0.5, end: 1.0).animate(
        CurvedAnimation(parent: _pulseAnim, curve: Curves.easeInOut));
    _shimmer  = Tween<double>(begin: -1.5, end: 2.5).animate(
        CurvedAnimation(parent: _shimmerAnim, curve: Curves.easeInOut));
    _numberScale = Tween<double>(begin: 1.08, end: 1.0).animate(
        CurvedAnimation(parent: _numberAnim, curve: Curves.easeOutBack));
  }

  Future<void> _loadPrices() async {
    try {
      final prices = await GoldPriceService.fetchPrices();
      final chart  = await GoldPriceService.chartDataAsync(_heroKarat);
      if (!mounted) return;

      // Detect changed prices and trigger flash
      for (final p in prices) {
        final prev = _prices.where((x) => x.karat == p.karat);
        if (prev.isNotEmpty && prev.first.sellPrice != p.sellPrice) {
          _triggerPriceFlash(p.karat, p.isUp);
        }
      }

      setState(() {
        _prevPrices  = List.from(_prices);
        _prices      = prices;
        _loading     = false;
        _lastUpdated = DateTime.now();
        _chartData   = chart;
      });

      if (!_headerAnim.isCompleted) _headerAnim.forward();
      _heroAnim.forward(from: 0);
      _cardsAnim.forward(from: 0);
      _numberAnim.forward(from: 0);
    } catch (_) {
      if (mounted) setState(() { _loading = false; _hasError = true; });
    }
  }

  void _triggerPriceFlash(String karat, bool isUp) {
    _flashControllers[karat]?.dispose();
    final ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    final color = ColorTween(
      begin: isUp ? Colors.green.withOpacity(0.3) : Colors.red.withOpacity(0.3),
      end: Colors.transparent,
    ).animate(CurvedAnimation(parent: ctrl, curve: Curves.easeOut));
    _flashControllers[karat] = ctrl;
    _flashAnims[karat] = color;
    ctrl.forward();
  }

  Future<void> _switchHero(String karat) async {
    HapticFeedback.lightImpact();
    setState(() => _heroKarat = karat);
    _heroAnim.forward(from: 0);
    final chart = await GoldPriceService.chartDataAsync(karat);
    if (!mounted) return;
    setState(() => _chartData = chart);
  }

  GoldPrice? get _heroPrice => _prices.isEmpty ? null
      : _prices.firstWhere((p) => p.karat == _heroKarat, orElse: () => _prices.first);
  List<GoldPrice> get _secPrices =>
      _prices.where((p) => p.karat != _heroKarat).toList();
  double get _goldPoundPrice {
    if (_prices.isEmpty) return 0;
    final p21 = _prices.where((p) => p.karat == '21K');
    return p21.isEmpty ? 0 : p21.first.sellPrice * 8;
  }

  String _formatTime(DateTime dt) => DateFormat('hh:mm a').format(dt);
  final _fmt = NumberFormat('#,###');
  String _f(double v) => _fmt.format(v);

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _headerAnim.dispose();
    _heroAnim.dispose();
    _cardsAnim.dispose();
    _pulseAnim.dispose();
    _shimmerAnim.dispose();
    _numberAnim.dispose();
    _navAnim.dispose();
    for (final c in _flashControllers.values) c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      body: SafeArea(child: Column(children: [
        _buildHeader(),
        Expanded(child: IndexedStack(index: _navIndex, children: [
          _buildHomeTab(),
          const MarketScreen(),
          const PortfolioScreen(),
          const AlertsScreen(),
        ])),
        const BannerAdWidget(),
        _buildNavBar(),
      ])),
    );
  }

  // ── Header ───────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return AnimatedBuilder(
      animation: _headerAnim,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, _headerSlide.value),
        child: Opacity(opacity: _headerFade.value.clamp(0.0, 1.0), child: child),
      ),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1e1600), Color(0xFF150f00), Color(0xFF0d0d0d)],
          ),
          border: Border(bottom: BorderSide(color: Color(0x22FFD700), width: 1)),
        ),
        child: Stack(children: [
          // Radial glow
          Positioned(
            top: -40, right: -20,
            child: Container(
              width: 200, height: 200,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [Color(0x15FFD700), Colors.transparent]),
              ),
            ),
          ),
          // Shimmer overlay on header
          AnimatedBuilder(
            animation: _shimmerAnim,
            builder: (_, __) => Positioned.fill(
              child: ClipRect(
                child: CustomPaint(painter: _ShimmerPainter(_shimmer.value)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
            child: Column(children: [
              // Top row
              Row(children: [
                // Logo
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: AppTheme.gold,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: Text('ذ', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 20)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('My Dahab',
                      style: TextStyle(color: AppTheme.gold, fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
                  const Text('أسعار الذهب في مصر',
                      style: TextStyle(color: Color(0xFFB8860B), fontSize: 10)),
                ])),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  // Pulsing live badge
                  AnimatedBuilder(
                    animation: _pulseAnim,
                    builder: (_, __) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Color.lerp(const Color(0xFF0a2a0a), const Color(0xFF0d350d), _pulse.value),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.green.withOpacity(0.3 + _pulse.value * 0.2)),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Container(
                          width: 5, height: 5,
                          decoration: BoxDecoration(
                            color: Colors.green.withOpacity(_pulse.value),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text('مباشر',
                            style: TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.w700)),
                      ]),
                    ),
                  ),
                  if (_lastUpdated != null) ...[
                    const SizedBox(height: 4),
                    Text(_formatTime(_lastUpdated!),
                        style: const TextStyle(color: Color(0xFF555555), fontSize: 9)),
                  ],
                ]),
              ]),

            ]),
          ),
        ]),
      ),
    );
  }



  // ── Home tab ─────────────────────────────────────────────────────────────────
  Widget _buildHomeTab() {
    if (_hasError && _prices.isEmpty) {
      return NoInternetWidget(onRetry: () {
        setState(() { _hasError = false; _loading = true; });
        _loadPrices();
      });
    }
    if (_loading) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        _buildLoadingSpinner(),
        const SizedBox(height: 20),
        Text('جاري تحميل الأسعار...', style: _numFontMed.copyWith(color: AppTheme.textMuted, fontSize: 13)),
      ]));
    }
    return RefreshIndicator(
      color: AppTheme.gold,
      backgroundColor: AppTheme.bgCard,
      onRefresh: _loadPrices,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
        physics: const BouncingScrollPhysics(),
        children: [
          _buildSwitcher(),
          const SizedBox(height: 12),
          _buildHeroCard(),
          const SizedBox(height: 12),
          _buildSecondaryGrid(),
          const SizedBox(height: 12),
          _buildGoldPoundCard(),
          const SizedBox(height: 12),
          _buildChart(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildLoadingSpinner() {
    return AnimatedBuilder(
      animation: _pulseAnim,
      builder: (_, __) => Container(
        width: 60, height: 60,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppTheme.gold.withOpacity(_pulse.value), width: 2),
        ),
        child: const Center(child: CircularProgressIndicator(color: AppTheme.gold, strokeWidth: 2)),
      ),
    );
  }

  // ── Switcher ─────────────────────────────────────────────────────────────────
  Widget _buildSwitcher() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF161616),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF2a2a2a), width: 0.5),
      ),
      padding: const EdgeInsets.all(3),
      child: Row(children: ['21K', '24K'].map((k) {
        final active = _heroKarat == k;
        return Expanded(
          child: GestureDetector(
            onTap: () => _switchHero(k),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOutCubic,
              padding: const EdgeInsets.symmetric(vertical: 9),
              decoration: BoxDecoration(
                color: active ? AppTheme.gold : Colors.transparent,
                borderRadius: BorderRadius.circular(11),
                boxShadow: active ? [BoxShadow(color: AppTheme.gold.withOpacity(0.3), blurRadius: 12, spreadRadius: 0)] : [],
              ),
              child: Text(k == '21K' ? 'عيار 21' : 'عيار 24',
                textAlign: TextAlign.center,
                style: _numFont.copyWith(fontSize: 14, color: active ? Colors.black : AppTheme.textMuted),
              ),
            ),
          ),
        );
      }).toList()),
    );
  }

  // ── Hero card ─────────────────────────────────────────────────────────────────
  Widget _buildHeroCard() {
    final p = _heroPrice;
    if (p == null) return const SizedBox.shrink();
    final isUp  = p.isUp;
    final color = isUp ? Colors.green : Colors.red;
    final arrow = isUp ? '▲' : '▼';
    final flash = _flashAnims[p.karat];

    return AnimatedBuilder(
      animation: _heroAnim,
      builder: (_, child) => Transform.scale(
        scale: _heroScale.value,
        child: Transform.translate(
          offset: Offset(0, _heroSlide.value),
          child: Opacity(opacity: _heroFade.value.clamp(0.0, 1.0), child: child),
        ),
      ),
      child: AnimatedBuilder(
        animation: flash ?? _heroAnim,
        builder: (_, child) => Container(
          decoration: BoxDecoration(
            color: flash != null
                ? Color.lerp(const Color(0xFF161616), flash.value, 1) ?? const Color(0xFF161616)
                : const Color(0xFF161616),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF2a2a2a)),
          ),
          child: child,
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            // Top row
            Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: color.withOpacity(0.25)),
                ),
                child: Column(children: [
                  Text('$arrow ${p.changePercent.toStringAsFixed(1)}٪',
                      style: _numFontMed.copyWith(color: color, fontSize: 14)),
                  Text('اليوم', style: TextStyle(color: color.withOpacity(0.4), fontSize: 9)),
                ]),
              ),
              const Spacer(),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(p.karatAr,
                    style: const TextStyle(color: Color(0xFFB8860B), fontSize: 13, fontWeight: FontWeight.w700)),
                const Text('الأكثر تداولاً في مصر',
                    style: TextStyle(color: Color(0xFF444444), fontSize: 10)),
              ]),
            ]),
            const SizedBox(height: 16),
            // Two white price boxes
            AnimatedBuilder(
              animation: _numberAnim,
              builder: (_, child) => Transform.scale(scale: _numberScale.value, child: child),
              child: IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Expanded(child: _heroPriceBox('سعر البيع', _f(p.sellPrice), isRed: true)),
                  const SizedBox(width: 10),
                  Expanded(child: _heroPriceBox('سعر الشراء', _f(p.buyPrice), isRed: false)),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _heroPriceBox(String label, String value, {required bool isRed}) {
    final accentColor = isRed ? Colors.red : Colors.green;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 14),
      decoration: BoxDecoration(
        color: const Color(0xFF1e1e1e),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF2a2a2a)),
      ),
      child: Stack(children: [
        // Bottom accent line
        Positioned(
          bottom: 0, left: 0, right: 0,
          child: Container(
            height: 2,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(14), bottomRight: Radius.circular(14)),
              gradient: LinearGradient(
                colors: [Colors.transparent, accentColor.withOpacity(0.5), Colors.transparent],
              ),
            ),
          ),
        ),
        Column(children: [
          Text(label, style: TextStyle(color: accentColor.withOpacity(0.6), fontSize: 10, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          FittedBox(child: Text(value, style: _numFont.copyWith(fontSize: 28, color: Colors.white))),
          const SizedBox(height: 5),
          Text('جنيه / جرام', style: TextStyle(color: Colors.white.withOpacity(0.2), fontSize: 9)),
        ]),
      ]),
    );
  }

  // ── Secondary grid ────────────────────────────────────────────────────────────
  Widget _buildSecondaryGrid() {
    return AnimatedBuilder(
      animation: _cardsAnim,
      builder: (_, child) => Opacity(
        opacity: _cardsAnim.value.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(0, (1 - _cardsAnim.value) * 20), child: child),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: _secPrices.asMap().entries.map((e) {
            final isLast = e.key == _secPrices.length - 1;
            return Expanded(child: Padding(
              padding: EdgeInsets.only(right: isLast ? 0 : 8),
              child: _secCard(e.value),
            ));
          }).toList(),
        ),
      ),
    );
  }

  Widget _secCard(GoldPrice p) {
    final flash = _flashAnims[p.karat];
    return AnimatedBuilder(
      animation: flash ?? _cardsAnim,
      builder: (_, child) => Container(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
        decoration: BoxDecoration(
          color: flash != null
              ? Color.lerp(const Color(0xFF161616), flash.value, 1) ?? const Color(0xFF161616)
              : const Color(0xFF161616),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF2a2a2a), width: 0.5),
        ),
        child: child,
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.start, children: [
        // Gold top accent
        Container(
          height: 1.5,
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Colors.transparent, Color(0x44FFD700), Colors.transparent]),
          ),
        ),
        const SizedBox(height: 10),
        Text(p.karatAr,
            style: const TextStyle(color: AppTheme.gold, fontSize: 11, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Expanded(child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF1e1e1e),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: const Color(0xFF2a2a2a)),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('بيع', style: TextStyle(color: Colors.red.withOpacity(0.5), fontSize: 9, fontWeight: FontWeight.w700)),
            const SizedBox(height: 3),
            FittedBox(child: Text(_f(p.sellPrice), style: _numFont.copyWith(fontSize: 14, color: Colors.white))),
          ]),
        )),
        const SizedBox(height: 6),
        Expanded(child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF1e1e1e),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: const Color(0xFF2a2a2a)),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('شراء', style: TextStyle(color: Colors.green.withOpacity(0.5), fontSize: 9, fontWeight: FontWeight.w700)),
            const SizedBox(height: 3),
            FittedBox(child: Text(_f(p.buyPrice), style: _numFont.copyWith(fontSize: 14, color: Colors.white))),
          ]),
        )),
      ]),
    );
  }

  // ── Gold pound ────────────────────────────────────────────────────────────────
  Widget _buildGoldPoundCard() {
    final pound = _goldPoundPrice;
    return AnimatedBuilder(
      animation: _cardsAnim,
      builder: (_, child) => Opacity(
        opacity: _cardsAnim.value.clamp(0.0, 1.0),
        child: child,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF161616),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF2a2a2a), width: 0.5),
        ),
        child: Row(children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: const Color(0x15FFD700),
              border: Border.all(color: const Color(0x30FFD700)),
            ),
            child: const Center(child: Text('🪙', style: TextStyle(fontSize: 22))),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            const Text('الجنيه الذهب',
                style: TextStyle(color: Color(0xFFB8860B), fontSize: 13, fontWeight: FontWeight.w700)),
            const Text('عيار 21 × 8 جرام',
                style: TextStyle(color: Color(0xFF444444), fontSize: 10)),
            const SizedBox(height: 4),
            AnimatedBuilder(
              animation: _numberAnim,
              builder: (_, child) => Transform.scale(scale: _numberScale.value, alignment: Alignment.centerRight, child: child),
              child: pound > 0
                  ? RichText(text: TextSpan(children: [
                      TextSpan(text: _f(pound), style: _numFont.copyWith(fontSize: 26, color: Colors.white)),
                      const TextSpan(text: ' جنيه', style: TextStyle(color: Color(0xFF555555), fontSize: 12)),
                    ]))
                  : const Text('—', style: TextStyle(color: Color(0xFF444444), fontSize: 20)),
            ),
          ])),
        ]),
      ),
    );
  }

  // ── Chart ─────────────────────────────────────────────────────────────────────
  Widget _buildChart() {
    final data = _chartData.isEmpty ? GoldPriceService.chartData(_heroKarat) : _chartData;
    return AnimatedBuilder(
      animation: _cardsAnim,
      builder: (_, child) => Opacity(opacity: _cardsAnim.value.clamp(0.0, 1.0), child: child),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF161616),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF2a2a2a), width: 0.5),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Row(children: [
            // Share button
            GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                if (_prices.isNotEmpty) ShareService.sharePrices(_prices, context);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF1a1a1a),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFF2a2a2a)),
                ),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.share_rounded, color: AppTheme.gold, size: 14),
                  SizedBox(width: 4),
                  Text('مشاركة', style: TextStyle(color: AppTheme.gold, fontSize: 11, fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
            const SizedBox(width: 8),
            _chartTabBtn('7 أيام', 7),
            const SizedBox(width: 6),
            _chartTabBtn('30 يوم', 30),
            const Spacer(),
            Text('${_heroKarat == '21K' ? 'عيار 21' : 'عيار 24'} — آخر $_chartDays يوم',
                style: const TextStyle(color: Color(0xFF555555), fontSize: 11)),
          ]),
          const SizedBox(height: 14),
          PriceChart(data: data),
        ]),
      ),
    );
  }

  Widget _chartTabBtn(String label, int days) {
    final active = _chartDays == days;
    return GestureDetector(
      onTap: () async {
        if (_chartDays == days) return;
        HapticFeedback.lightImpact();
        setState(() => _chartDays = days);
        final chart = await GoldPriceService.chartDataAsync(_heroKarat, hours: days * 24);
        if (mounted) setState(() => _chartData = chart);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: active ? AppTheme.goldFaint : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: active ? AppTheme.borderGold : const Color(0xFF2a2a2a)),
        ),
        child: Text(label, style: TextStyle(
          color: active ? AppTheme.gold : const Color(0xFF555555),
          fontSize: 11, fontWeight: FontWeight.w700,
        )),
      ),
    );
  }

  // ── Nav bar ──────────────────────────────────────────────────────────────────
  Widget _buildNavBar() {
    final items = [
      {'icon': Icons.bar_chart_rounded,     'label': 'الأسعار'},
      {'icon': Icons.bar_chart_outlined,    'label': 'السوق'},
      {'icon': Icons.diamond_rounded,       'label': 'محفظتي'},
      {'icon': Icons.notifications_rounded, 'label': 'التنبيهات'},
    ];
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0d0d0d),
        border: Border(top: BorderSide(color: Color(0xFF1e1e1e), width: 1)),
      ),
      child: Row(children: List.generate(items.length, (i) {
        final active = _navIndex == i;
        return Expanded(child: GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            setState(() => _navIndex = i);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              AnimatedScale(
                scale: active ? 1.2 : 1.0,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutBack,
                child: Icon(items[i]['icon'] as IconData,
                    color: active ? AppTheme.gold : const Color(0xFF444444), size: 22),
              ),
              const SizedBox(height: 3),
              Text(items[i]['label'] as String,
                  style: TextStyle(
                    fontSize: 10,
                    color: active ? AppTheme.gold : const Color(0xFF444444),
                    fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                  )),
              const SizedBox(height: 3),
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutBack,
                width: active ? 16 : 0,
                height: active ? 3 : 0,
                decoration: BoxDecoration(
                  color: AppTheme.gold,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ]),
          ),
        ));
      })),
    );
  }
}

// ── Shimmer painter for header ────────────────────────────────────────────────
class _ShimmerPainter extends CustomPainter {
  final double position;
  _ShimmerPainter(this.position);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Colors.transparent,
          const Color(0xFFFFD700).withOpacity(0.04),
          Colors.transparent,
        ],
        stops: [
          (position - 0.3).clamp(0.0, 1.0),
          position.clamp(0.0, 1.0),
          (position + 0.3).clamp(0.0, 1.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);
  }

  @override
  bool shouldRepaint(_ShimmerPainter old) => old.position != position;
}
