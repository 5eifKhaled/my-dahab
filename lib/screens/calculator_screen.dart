import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../models/gold_price.dart';
import '../theme/app_theme.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});
  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen>
    with SingleTickerProviderStateMixin {
  String _selectedKarat = '21K';
  double _weight        = 0;
  double _masna3ia      = 0; // workmanship per gram
  double _damgha        = 0; // hallmark flat fee
  List<GoldPrice> _prices = [];

  late AnimationController _animCtrl;
  late Animation<double> _fade;

  final _weightCtrl   = TextEditingController();
  final _masna3iaCtrl = TextEditingController();
  final _damghaCtrl   = TextEditingController();

  TextStyle get _numFont => GoogleFonts.cairo(fontWeight: FontWeight.w900);

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _fade = Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    _animCtrl.forward();
    _loadPrices();
  }

  Future<void> _loadPrices() async {
    final p = await GoldPriceService.fetchPrices();
    if (mounted) setState(() => _prices = p);
  }

  double get _currentSellPrice {
    if (_prices.isEmpty) return 0;
    final match = _prices.where((p) => p.karat == _selectedKarat);
    return match.isEmpty ? 0 : match.first.sellPrice;
  }

  double get _goldValue    => _weight * _currentSellPrice;
  double get _masna3iaTotal => _weight * _masna3ia;
  double get _totalPrice   => _goldValue + _masna3iaTotal + _damgha;

  final _fmt = NumberFormat('#,###');
  String _f(double v) => _fmt.format(v);

  void _update() => setState(() {
    _weight   = double.tryParse(_weightCtrl.text) ?? 0;
    _masna3ia = double.tryParse(_masna3iaCtrl.text) ?? 0;
    _damgha   = double.tryParse(_damghaCtrl.text) ?? 0;
  });

  @override
  void dispose() {
    _animCtrl.dispose();
    _weightCtrl.dispose();
    _masna3iaCtrl.dispose();
    _damghaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        physics: const BouncingScrollPhysics(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SizedBox(height: 4),

          // Title
          const Text('حاسبة الذهب', textAlign: TextAlign.right,
              style: TextStyle(color: AppTheme.gold, fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text('احسب سعر قطعتك بالمصنعية والدمغة', textAlign: TextAlign.right,
              style: TextStyle(color: AppTheme.textMuted, fontSize: 12)),
          const SizedBox(height: 20),

          // Karat selector
          _sectionLabel('اختر العيار'),
          const SizedBox(height: 8),
          _karatSelector(),
          const SizedBox(height: 16),

          // Live price display
          if (_currentSellPrice > 0) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF1a1400),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0x22FFD700)),
              ),
              child: Row(children: [
                const Icon(Icons.info_outline_rounded, color: AppTheme.gold, size: 16),
                const SizedBox(width: 8),
                Expanded(child: Text(
                  'سعر جرام $_selectedKarat الآن: ${_f(_currentSellPrice)} جنيه',
                  textAlign: TextAlign.right,
                  style: _numFont.copyWith(color: AppTheme.gold, fontSize: 13),
                )),
              ]),
            ),
            const SizedBox(height: 16),
          ],

          // Weight input
          _sectionLabel('الوزن بالجرام'),
          const SizedBox(height: 8),
          _inputField(_weightCtrl, 'مثال: 5.5', suffix: 'جرام'),
          const SizedBox(height: 16),

          // Masna3ia input
          _sectionLabel('المصنعية (للجرام الواحد)'),
          const SizedBox(height: 4),
          const Text('تتراوح بين 120-250 جنيه للجرام عيار 21',
              textAlign: TextAlign.right,
              style: TextStyle(color: AppTheme.textMuted, fontSize: 11)),
          const SizedBox(height: 8),
          _inputField(_masna3iaCtrl, 'مثال: 150', suffix: 'جنيه/جرام'),
          const SizedBox(height: 16),

          // Damgha input
          _sectionLabel('الدمغة (ثابتة للقطعة)'),
          const SizedBox(height: 4),
          const Text('رسوم الدمغة تتراوح بين 20-100 جنيه',
              textAlign: TextAlign.right,
              style: TextStyle(color: AppTheme.textMuted, fontSize: 11)),
          const SizedBox(height: 8),
          _inputField(_damghaCtrl, 'مثال: 50', suffix: 'جنيه'),
          const SizedBox(height: 24),

          // Results
          if (_weight > 0 && _currentSellPrice > 0) ...[
            _buildResultCard(),
            const SizedBox(height: 16),
          ],
        ]),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Text(text, textAlign: TextAlign.right,
        style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600));
  }

  Widget _inputField(TextEditingController ctrl, String hint, {String? suffix}) {
    return TextField(
      controller: ctrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textAlign: TextAlign.right,
      style: _numFont.copyWith(fontSize: 18, color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF444444), fontSize: 14),
        suffixText: suffix,
        suffixStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
        filled: true,
        fillColor: const Color(0xFF161616),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF2a2a2a)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF2a2a2a)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.gold, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      onChanged: (_) => _update(),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))],
    );
  }

  Widget _karatSelector() {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFF161616),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF2a2a2a)),
      ),
      child: Row(
        children: ['24K', '21K', '18K', '14K'].map((k) {
          final active = _selectedKarat == k;
          return Expanded(child: GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              setState(() => _selectedKarat = k);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOutCubic,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: active ? AppTheme.gold : Colors.transparent,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Text(k.replaceAll('K', ''),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w800,
                  color: active ? Colors.black : AppTheme.textMuted,
                ),
              ),
            ),
          ));
        }).toList(),
      ),
    );
  }

  Widget _buildResultCard() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1a1400),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x44FFD700)),
      ),
      child: Column(children: [
        const Text('تفاصيل السعر', textAlign: TextAlign.right,
            style: TextStyle(color: AppTheme.gold, fontSize: 15, fontWeight: FontWeight.w700)),
        const SizedBox(height: 16),
        _resultRow('قيمة الذهب الخام', _f(_goldValue)),
        if (_masna3ia > 0) _resultRow('المصنعية (${_f(_weight)} × ${_f(_masna3ia)})', _f(_masna3iaTotal)),
        if (_damgha > 0) _resultRow('الدمغة', _f(_damgha)),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Divider(color: Color(0xFF2a2a2a)),
        ),
        Row(children: [
          FittedBox(
            child: Text(_f(_totalPrice),
                style: _numFont.copyWith(fontSize: 30, color: AppTheme.gold)),
          ),
          const SizedBox(width: 6),
          const Text('جنيه', style: TextStyle(color: AppTheme.textMuted, fontSize: 14)),
          const Spacer(),
          const Text('الإجمالي', style: TextStyle(color: AppTheme.gold, fontSize: 14, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 8),
        Text('لـ ${_weight}ج عيار $_selectedKarat',
            textAlign: TextAlign.right,
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
      ]),
    );
  }

  Widget _resultRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Text(value,
            style: _numFont.copyWith(fontSize: 15, color: Colors.white)),
        const Spacer(),
        Text(label, style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
      ]),
    );
  }
}
