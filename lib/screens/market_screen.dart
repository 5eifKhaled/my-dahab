import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../models/gold_price.dart';
import '../theme/app_theme.dart';

class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key});
  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen>
    with SingleTickerProviderStateMixin {
  Map<String, dynamic> _data = {};
  bool _loading = true;
  bool _error   = false;

  late AnimationController _animCtrl;
  late Animation<double>   _fade;
  late Animation<double>   _slide;

  TextStyle get _numFont    => GoogleFonts.cairo(fontWeight: FontWeight.w900);
  TextStyle get _numFontMed => GoogleFonts.cairo(fontWeight: FontWeight.w600);

  final _fmtInt = NumberFormat('#,###');
  final _fmtDec = NumberFormat('#,###.##');

  String _f(dynamic v, {bool decimal = false}) {
    if (v == null) return '—';
    final d = (v as num).toDouble();
    return decimal ? _fmtDec.format(d) : _fmtInt.format(d);
  }

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _fade  = Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    _slide = Tween<double>(begin: 30, end: 0).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = false; });
    try {
      final res = await http
          .get(Uri.parse('${GoldPriceService.serverUrl}/api/market/latest'))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        setState(() { _data = body; _loading = false; });
        _animCtrl.forward(from: 0);
      } else {
        setState(() { _loading = false; _error = true; });
      }
    } catch (_) {
      setState(() { _loading = false; _error = true; });
    }
  }

  @override
  void dispose() { _animCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: AppTheme.gold, strokeWidth: 2));
    }
    if (_error) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.wifi_off_rounded, color: Color(0xFF444444), size: 40),
        const SizedBox(height: 12),
        const Text('تعذّر تحميل البيانات', style: TextStyle(color: Color(0xFF666666), fontSize: 14)),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: _load,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            decoration: BoxDecoration(color: AppTheme.gold, borderRadius: BorderRadius.circular(12)),
            child: const Text('إعادة المحاولة', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w700)),
          ),
        ),
      ]));
    }

    return AnimatedBuilder(
      animation: _animCtrl,
      builder: (_, child) => Opacity(
        opacity: _fade.value,
        child: Transform.translate(offset: Offset(0, _slide.value), child: child),
      ),
      child: RefreshIndicator(
        color: AppTheme.gold,
        backgroundColor: AppTheme.bgCard,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
          physics: const BouncingScrollPhysics(),
          children: [
            // Title
            const Text('تحليل السوق', textAlign: TextAlign.right,
                style: TextStyle(color: AppTheme.gold, fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('بيانات مباشرة من السوق المصري', textAlign: TextAlign.right,
                style: TextStyle(color: AppTheme.textMuted, fontSize: 11)),
            const SizedBox(height: 16),

            _buildUSDCard(),
            const SizedBox(height: 12),
            _buildDayStats(),
            const SizedBox(height: 12),
            _buildMonthlyChange(),
            const SizedBox(height: 12),
            _buildOunceCard(),
            const SizedBox(height: 12),
            _buildMarketSnapshot(),
            const SizedBox(height: 12),
            _buildCurrenciesCard(),
          ],
        ),
      ),
    );
  }

  // ── USD/EGP ──────────────────────────────────────────────────────────────────
  Widget _buildUSDCard() {
    final usd = _data['currencies']?['USD'];
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Color(0xFF1e1600), Color(0xFF150f00), Color(0xFF0d0d0d)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x22FFD700)),
      ),
      child: Row(children: [
        const Text('💵', style: TextStyle(fontSize: 32)),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          const Text('الدولار الأمريكي', style: TextStyle(color: Color(0xFFB8860B), fontSize: 11, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(_f(usd, decimal: true), style: _numFont.copyWith(fontSize: 28, color: Colors.white)),
          const Text('جنيه مصري', style: TextStyle(color: Color(0xFF555555), fontSize: 10)),
        ])),
      ]),
    );
  }

  // ── Today high / low / ounce ──────────────────────────────────────────────────
  Widget _buildDayStats() {
    return Row(children: [
      Expanded(child: _statBox('أعلى اليوم', _f(_data['todayHigh']), AppTheme.gold)),
      const SizedBox(width: 8),
      Expanded(child: _statBox('أدنى اليوم', _f(_data['todayLow']), Colors.white)),
      const SizedBox(width: 8),
      Expanded(child: _statBox('الأونصة \$', _f(_data['ounceUSD']), AppTheme.gold)),
    ]);
  }

  Widget _statBox(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF161616),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF2a2a2a)),
      ),
      child: Column(children: [
        Text(label, style: const TextStyle(color: Color(0xFF555555), fontSize: 9), textAlign: TextAlign.center),
        const SizedBox(height: 6),
        FittedBox(child: Text(value, style: _numFont.copyWith(fontSize: 17, color: color))),
        const Text('عيار 21', style: TextStyle(color: Color(0xFF444444), fontSize: 8)),
      ]),
    );
  }

  // ── Monthly change bars ───────────────────────────────────────────────────────
  Widget _buildMonthlyChange() {
    final changes = Map<String, dynamic>.from(_data['monthlyChange'] ?? {});
    final karats  = ['24K', '21K', '18K', '14K'];
    final labels  = {'24K': 'عيار 24', '21K': 'عيار 21', '18K': 'عيار 18', '14K': 'عيار 14'};

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF161616),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2a2a2a)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        const Text('التغير خلال الشهر الحالي', textAlign: TextAlign.right,
            style: TextStyle(color: Color(0xFF888888), fontSize: 11)),
        const SizedBox(height: 14),
        ...karats.map((k) {
          final pctStr = changes[k]?.toString() ?? '0';
          final pct    = double.tryParse(pctStr) ?? 0;
          final isUp   = pct >= 0;
          final color  = isUp ? Colors.green : Colors.red;
          final barW   = (pct.abs() / 20).clamp(0.05, 1.0); // max ~20% = full bar

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(children: [
              // Percent badge
              Container(
                width: 56,
                padding: const EdgeInsets.symmetric(vertical: 3),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: color.withOpacity(0.25)),
                ),
                child: Text(
                  '${isUp ? '+' : ''}$pctStr٪',
                  textAlign: TextAlign.center,
                  style: _numFontMed.copyWith(fontSize: 11, color: color),
                ),
              ),
              const SizedBox(width: 10),
              // Bar
              Expanded(child: Stack(children: [
                Container(height: 6, decoration: BoxDecoration(
                  color: const Color(0xFF1e1e1e),
                  borderRadius: BorderRadius.circular(3),
                )),
                FractionallySizedBox(
                  widthFactor: barW,
                  child: Container(height: 6, decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [color.withOpacity(0.3), color],
                    ),
                    borderRadius: BorderRadius.circular(3),
                  )),
                ),
              ])),
              const SizedBox(width: 10),
              // Karat label
              Text(labels[k] ?? k,
                  style: const TextStyle(color: AppTheme.gold, fontSize: 12, fontWeight: FontWeight.w700)),
            ]),
          );
        }),
      ]),
    );
  }

  // ── Ounce card ────────────────────────────────────────────────────────────────
  Widget _buildOunceCard() {
    final oz = _data['ounceUSD'];
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: const Color(0xFF161616),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2a2a2a)),
      ),
      child: Row(children: [
        const Text('⚖️', style: TextStyle(fontSize: 28)),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          const Text('سعر الأونصة عالمياً', style: TextStyle(color: Color(0xFF888888), fontSize: 11)),
          const SizedBox(height: 4),
          RichText(text: TextSpan(children: [
            TextSpan(text: _f(oz, decimal: true), style: _numFont.copyWith(fontSize: 24, color: Colors.white)),
            const TextSpan(text: ' دولار', style: TextStyle(color: Color(0xFF555555), fontSize: 12)),
          ])),
        ])),
      ]),
    );
  }

  // ── Market snapshot ───────────────────────────────────────────────────────────
  Widget _buildMarketSnapshot() {
    final current    = _data['current21k'];
    final monthStart = _data['monthStartPrice'];
    double? change;
    double? changePct;
    if (current != null && monthStart != null && monthStart > 0) {
      change    = (current as num).toDouble() - (monthStart as num).toDouble();
      changePct = change / (monthStart as num).toDouble() * 100;
    }
    final isUp = (change ?? 0) >= 0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF161616),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2a2a2a)),
      ),
      child: Column(children: [
        const Text('لمحة السوق المصري', textAlign: TextAlign.right,
            style: TextStyle(color: Color(0xFF888888), fontSize: 11),),
        const SizedBox(height: 12),
        _snapshotRow('سعر عيار 21 الآن', _f(current), null),
        _snapshotRow('الجنيه الذهب', _f(_data['goldPound']), null),
        _snapshotRow('سعر بداية الشهر', _f(monthStart), null),
        if (change != null && changePct != null)
          _snapshotRow(
            'التغير من بداية الشهر',
            '${isUp ? '+' : ''}${_f(change)} جنيه',
            '${isUp ? '+' : ''}${changePct.toStringAsFixed(1)}٪',
            isUp: isUp,
          ),
      ]),
    );
  }

  Widget _snapshotRow(String label, String value, String? badge, {bool? isUp}) {
    final color = isUp == null ? null : (isUp ? Colors.green : Colors.red);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(children: [
        if (badge != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: (color ?? Colors.green).withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: (color ?? Colors.green).withOpacity(0.25)),
            ),
            child: Text(badge, style: _numFontMed.copyWith(fontSize: 11, color: color ?? Colors.green)),
          ),
          const SizedBox(width: 8),
        ],
        Text(value,
            style: _numFont.copyWith(fontSize: 15, color: color ?? Colors.white)),
        const Spacer(),
        Text(label, style: const TextStyle(color: Color(0xFF666666), fontSize: 12)),
        const SizedBox(width: 4),
        Container(width: 3, height: 3, decoration: const BoxDecoration(
          color: AppTheme.gold, shape: BoxShape.circle)),
      ]),
    );
  }

  // ── All currencies ────────────────────────────────────────────────────────────
  Widget _buildCurrenciesCard() {
    final currencies = Map<String, dynamic>.from(_data['currencies'] ?? {});
    final labels = {
      'USD': ('الدولار الأمريكي', '🇺🇸'),
      'EUR': ('اليورو', '🇪🇺'),
      'GBP': ('الجنيه الإسترليني', '🇬🇧'),
      'SAR': ('الريال السعودي', '🇸🇦'),
      'AED': ('الدرهم الإماراتي', '🇦🇪'),
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF161616),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2a2a2a)),
      ),
      child: Column(children: [
        const Text('أسعار العملات', textAlign: TextAlign.right,
            style: TextStyle(color: Color(0xFF888888), fontSize: 11)),
        const SizedBox(height: 12),
        ...labels.entries.map((e) {
          final val = currencies[e.key];
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              Text(_f(val, decimal: true),
                  style: _numFont.copyWith(fontSize: 16, color: Colors.white)),
              const Spacer(),
              Text(e.value.$1,
                  style: const TextStyle(color: Color(0xFF666666), fontSize: 12)),
              const SizedBox(width: 8),
              Text(e.value.$2, style: const TextStyle(fontSize: 16)),
            ]),
          );
        }),
      ]),
    );
  }
}
