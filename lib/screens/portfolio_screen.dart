import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/gold_price.dart';
import '../theme/app_theme.dart';

class GoldItem {
  final String id;
  final String name;
  final String karat;
  final double weight;
  final double buyPrice; // total paid price (not per gram)
  final DateTime buyDate;

  GoldItem({
    required this.id,
    required this.name,
    required this.karat,
    required this.weight,
    required this.buyPrice,
    required this.buyDate,
  });

  // Current price is passed in from live data
  double totalBuyValue()              => buyPrice; // user entered total paid
  double totalNowValue(double liveP)  => weight * liveP;
  double profit(double liveP)         => totalNowValue(liveP) - totalBuyValue();
  double profitPercent(double liveP)  => totalBuyValue() > 0 ? (profit(liveP) / totalBuyValue()) * 100 : 0;
  bool   isProfit(double liveP)       => profit(liveP) >= 0;
  double buyPricePerGram()            => weight > 0 ? buyPrice / weight : 0;

  Map<String, dynamic> toJson() => {
    'id': id, 'name': name, 'karat': karat,
    'weight': weight, 'buyPrice': buyPrice,
    'buyDate': buyDate.toIso8601String(),
  };

  factory GoldItem.fromJson(Map<String, dynamic> j) => GoldItem(
    id: j['id'], name: j['name'], karat: j['karat'],
    weight: j['weight'].toDouble(),
    buyPrice: j['buyPrice'].toDouble(),
    buyDate: DateTime.parse(j['buyDate']),
  );
}

class PortfolioScreen extends StatefulWidget {
  const PortfolioScreen({super.key});
  @override
  State<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends State<PortfolioScreen> with TickerProviderStateMixin {
  List<GoldItem> _items = [];
  Map<String, double> _livePrices = {};
  bool _loadingPrices = true;
  late AnimationController _headerAnim;
  late AnimationController _listAnim;

  // Default karat prices as fallback
  static const Map<String, double> _fallbackPrices = {
    '24K': 7858, '21K': 6875, '18K': 5893, '14K': 4583,
  };

  @override
  void initState() {
    super.initState();
    _headerAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
    _listAnim   = AnimationController(vsync: this, duration: const Duration(milliseconds: 600))..forward();
    _loadItems();
    _loadLivePrices();
  }

  @override
  void dispose() {
    _headerAnim.dispose();
    _listAnim.dispose();
    super.dispose();
  }

  Future<void> _loadLivePrices() async {
    setState(() => _loadingPrices = true);
    try {
      final prices = await GoldPriceService.fetchPrices();
      setState(() {
        _livePrices = { for (var p in prices) p.karat: p.buyPrice }; // buyPrice = what user receives when selling
        _loadingPrices = false;
      });
    } catch (_) {
      setState(() { _livePrices = _fallbackPrices; _loadingPrices = false; });
    }
  }

  Future<void> _loadItems() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('portfolio') ?? [];
    setState(() {
      _items = raw.map((e) => GoldItem.fromJson(jsonDecode(e))).toList();
    });
  }

  Future<void> _saveItems() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('portfolio', _items.map((e) => jsonEncode(e.toJson())).toList());
  }

  void _deleteItem(String id) {
    setState(() => _items.removeWhere((i) => i.id == id));
    _saveItems();
  }

  double _livePrice(String karat) => _livePrices[karat] ?? _fallbackPrices[karat] ?? 0;

  double get _totalInvested => _items.fold(0, (s, i) => s + i.totalBuyValue());
  double get _totalNow      => _items.fold(0, (s, i) => s + i.totalNowValue(_livePrice(i.karat)));
  double get _totalProfit   => _totalNow - _totalInvested;
  double get _totalProfitPct => _totalInvested > 0 ? (_totalProfit / _totalInvested) * 100 : 0;

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0', 'ar');

    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(child: _buildSummaryCard(fmt)),
          if (_items.isEmpty)
            SliverToBoxAdapter(child: _buildEmptyState())
          else ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                child: Row(
                  children: [
                    const Text('قطعك الذهبية', style: TextStyle(fontSize: 13, color: AppTheme.textMuted, fontWeight: FontWeight.w500)),
                    const Spacer(),
                    Text('${_items.length} قطعة', style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                  ],
                ),
              ),
            ),
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (ctx, i) => _buildItemCard(_items[i], i),
                childCount: _items.length,
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ],
      ),
      floatingActionButton: _buildFAB(),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      pinned: true,
      backgroundColor: AppTheme.bgPrimary,
      expandedHeight: 70,
      automaticallyImplyLeading: false,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            color: AppTheme.bgPrimary,
            border: Border(bottom: BorderSide(color: AppTheme.border, width: 0.5)),
          ),
          alignment: Alignment.bottomLeft,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                width: 32, height: 32,
                decoration: BoxDecoration(
                  color: AppTheme.goldFaint,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.borderGold),
                ),
                child: const Icon(Icons.diamond_outlined, color: AppTheme.gold, size: 16),
              ),
              const SizedBox(width: 10),
              const Text('محفظتي', style: TextStyle(color: AppTheme.gold, fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
              const Spacer(),
              // Live prices indicator
              GestureDetector(
                onTap: _loadLivePrices,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _loadingPrices ? AppTheme.bgCard : AppTheme.up.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _loadingPrices ? AppTheme.border : AppTheme.up.withOpacity(0.35)),
                  ),
                  child: _loadingPrices
                      ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 1.5, color: AppTheme.gold))
                      : Row(children: [
                          Container(width: 5, height: 5, decoration: const BoxDecoration(color: AppTheme.up, shape: BoxShape.circle)),
                          const SizedBox(width: 5),
                          const Text('أسعار محدّثة', style: TextStyle(fontSize: 10, color: AppTheme.up, fontWeight: FontWeight.w600)),
                        ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(NumberFormat fmt) {
    return FadeTransition(
      opacity: _headerAnim,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 20, 16, 0),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppTheme.borderGold.withOpacity(0.6)),
        ),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('إجمالي القيمة الحالية', style: TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text('${fmt.format(_totalNow)} جنيه',
                            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppTheme.gold)),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _totalProfit >= 0 ? AppTheme.up.withOpacity(0.12) : AppTheme.down.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _totalProfit >= 0 ? AppTheme.up.withOpacity(0.4) : AppTheme.down.withOpacity(0.4)),
                  ),
                  child: Column(children: [
                    Icon(_totalProfit >= 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                        color: _totalProfit >= 0 ? AppTheme.up : AppTheme.down, size: 18),
                    const SizedBox(height: 2),
                    Text(
                      '${_totalProfitPct >= 0 ? '+' : ''}${_totalProfitPct.toStringAsFixed(1)}٪',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                          color: _totalProfit >= 0 ? AppTheme.up : AppTheme.down),
                    ),
                  ]),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(height: 0.5, color: AppTheme.borderGold.withOpacity(0.3)),
            const SizedBox(height: 18),
            Row(children: [
              _summaryStatCol('رأس المال', '${fmt.format(_totalInvested)} ج', AppTheme.textSecondary),
              _verticalDivider(),
              _summaryStatCol(
                _totalProfit >= 0 ? 'الأرباح' : 'الخسارة',
                '${_totalProfit >= 0 ? '+' : ''}${fmt.format(_totalProfit)} ج',
                _totalProfit >= 0 ? AppTheme.up : AppTheme.down,
              ),
              _verticalDivider(),
              _summaryStatCol('عدد القطع', '${_items.length}', AppTheme.textSecondary),
            ]),
            if (_totalInvested > 0) ...[
              const SizedBox(height: 18),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (_totalNow / (_totalNow + _totalInvested)).clamp(0.0, 1.0),
                  backgroundColor: AppTheme.bgCardAlt,
                  valueColor: AlwaysStoppedAnimation<Color>(_totalProfit >= 0 ? AppTheme.up : AppTheme.down),
                  minHeight: 5,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _summaryStatCol(String label, String value, Color valueColor) {
    return Expanded(child: Column(children: [
      Text(label, style: const TextStyle(fontSize: 10, color: AppTheme.textMuted)),
      const SizedBox(height: 4),
      Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: valueColor)),
    ]));
  }

  Widget _verticalDivider() => Container(width: 0.5, height: 30, color: AppTheme.border);

  Widget _buildItemCard(GoldItem item, int index) {
    final fmt       = NumberFormat('#,##0', 'ar');
    final liveP     = _livePrice(item.karat);
    final nowVal    = item.totalNowValue(liveP);
    final buyVal    = item.totalBuyValue();
    final prof      = item.profit(liveP);
    final profPct   = item.profitPercent(liveP);
    final isProfit  = item.isProfit(liveP);

    return SlideTransition(
      position: Tween<Offset>(begin: const Offset(0.3, 0), end: Offset.zero)
          .animate(CurvedAnimation(parent: _listAnim, curve: Interval((index * 0.1).clamp(0.0, 1.0), 1.0, curve: Curves.easeOut))),
      child: FadeTransition(
        opacity: _listAnim,
        child: Dismissible(
          key: Key(item.id),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 24),
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            decoration: BoxDecoration(
              color: AppTheme.down.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.down.withOpacity(0.3)),
            ),
            child: const Icon(Icons.delete_outline_rounded, color: AppTheme.down, size: 22),
          ),
          onDismissed: (_) => _deleteItem(item.id),
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            decoration: BoxDecoration(
              color: AppTheme.bgCard,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.border),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => _showItemSheet(item),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(children: [
                    Row(children: [
                      Container(
                        width: 46, height: 46,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: AppTheme.goldFaint, border: Border.all(color: AppTheme.borderGold)),
                        child: Center(child: Text(item.karat, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppTheme.gold))),
                      ),
                      const SizedBox(width: 14),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(item.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                        const SizedBox(height: 3),
                        Text('${item.weight} جرام  •  ${DateFormat('d MMM yyyy', 'ar').format(item.buyDate)}',
                            style: const TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                        Text('سعر الشراء/جرام: ${NumberFormat('#,##0', 'ar').format(item.buyPricePerGram())} ج',
                            style: const TextStyle(fontSize: 10, color: AppTheme.textMuted)),
                      ])),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: isProfit ? AppTheme.up.withOpacity(0.1) : AppTheme.down.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: isProfit ? AppTheme.up.withOpacity(0.35) : AppTheme.down.withOpacity(0.35)),
                        ),
                        child: Text(
                          '${isProfit ? '+' : ''}${fmt.format(prof)} ج',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: isProfit ? AppTheme.up : AppTheme.down),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('سعر الشراء', style: TextStyle(fontSize: 10, color: AppTheme.textMuted)),
                        const SizedBox(height: 3),
                        Text('${fmt.format(buyVal)} ج', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textSecondary)),
                      ])),
                      Icon(Icons.arrow_forward_rounded, color: AppTheme.textMuted.withOpacity(0.4), size: 16),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        const Text('تقدر تبيع بـ', style: TextStyle(fontSize: 10, color: AppTheme.textMuted)),
                        const SizedBox(height: 3),
                        Text('${fmt.format(nowVal)} ج', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                      ])),
                    ]),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (buyVal / (buyVal + prof.abs() + 1)).clamp(0.0, 1.0),
                        backgroundColor: AppTheme.bgCardAlt,
                        valueColor: AlwaysStoppedAnimation<Color>(isProfit ? AppTheme.up : AppTheme.down),
                        minHeight: 4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text('${isProfit ? '+' : ''}${profPct.toStringAsFixed(1)}٪',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: isProfit ? AppTheme.up : AppTheme.down)),
                      const Text('اسحب للحذف', style: TextStyle(fontSize: 10, color: AppTheme.textMuted)),
                    ]),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return SizedBox(
      height: 380,
      child: Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(shape: BoxShape.circle, color: AppTheme.goldFaint, border: Border.all(color: AppTheme.borderGold)),
            child: const Center(child: Text('💎', style: TextStyle(fontSize: 32))),
          ),
          const SizedBox(height: 20),
          const Text('محفظتك فارغة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
          const SizedBox(height: 8),
          const Text('أضف قطعتك الذهبية الأولى\nواتابع قيمتها بمرور الوقت',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: AppTheme.textMuted, height: 1.6)),
          const SizedBox(height: 28),
          GestureDetector(
            onTap: () => _showItemSheet(null),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 13),
              decoration: BoxDecoration(color: AppTheme.gold, borderRadius: BorderRadius.circular(14)),
              child: const Text('+ أضف قطعة', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w700, fontSize: 14)),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildFAB() {
    return FloatingActionButton.extended(
      onPressed: () => _showItemSheet(null),
      backgroundColor: AppTheme.gold,
      foregroundColor: Colors.black,
      elevation: 0,
      icon: const Icon(Icons.add_rounded, size: 20),
      label: const Text('إضافة قطعة', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
    );
  }

  void _showItemSheet(GoldItem? existing) {
    final nameCtrl     = TextEditingController(text: existing?.name ?? '');
    final weightCtrl   = TextEditingController(text: existing?.weight.toString() ?? '');
    final buyPriceCtrl = TextEditingController(text: existing?.buyPrice.toString() ?? '');
    String selectedKarat = existing?.karat ?? '21K';
    DateTime buyDate     = existing?.buyDate ?? DateTime.now();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.bgSecondary,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          // Live preview of current value
          final liveP    = _livePrice(selectedKarat);
          final weight   = double.tryParse(weightCtrl.text) ?? 0;
          final buyP     = double.tryParse(buyPriceCtrl.text) ?? 0;
          final nowVal   = weight * liveP;
          final prof     = nowVal - buyP; // buyP is total paid
          final isPro    = prof >= 0;

          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Center(child: Container(width: 36, height: 4, margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(color: AppTheme.border, borderRadius: BorderRadius.circular(2)))),
                Text(existing == null ? 'إضافة قطعة جديدة' : 'تعديل القطعة',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.gold)),
                const SizedBox(height: 20),

                _sheetField('اسم القطعة', 'مثال: خاتم زفاف', nameCtrl),
                const SizedBox(height: 14),

                const Text('العيار', style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                const SizedBox(height: 8),
                Row(
                  children: ['24K','21K','18K','14K'].map((k) {
                    final sel = k == selectedKarat;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setS(() => selectedKarat = k),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: sel ? AppTheme.goldFaint : AppTheme.bgCard,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: sel ? AppTheme.gold : AppTheme.border, width: sel ? 1.5 : 0.5),
                          ),
                          child: Column(children: [
                            Text(k, textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                                    color: sel ? AppTheme.gold : AppTheme.textSecondary)),
                            Text('${NumberFormat('#,###','ar').format(_livePrice(k))} ج (شراء)',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 9, color: sel ? AppTheme.goldDark : AppTheme.textMuted)),
                          ]),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),

                Row(children: [
                  Expanded(child: _sheetField('الوزن (جرام)', '0.00', weightCtrl, isNum: true, onChanged: () => setS(() {}))),
                  const SizedBox(width: 12),
                  Expanded(child: _sheetField('السعر الكلي المدفوع', '0', buyPriceCtrl, isNum: true, onChanged: () => setS(() {}))),
                ]),
                const SizedBox(height: 14),

                // Live preview card — no input needed for current price
                if (weight > 0 && buyP > 0)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isPro ? AppTheme.up.withOpacity(0.07) : AppTheme.down.withOpacity(0.07),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: isPro ? AppTheme.up.withOpacity(0.3) : AppTheme.down.withOpacity(0.3)),
                    ),
                    child: Row(children: [
                      Icon(isPro ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                          color: isPro ? AppTheme.up : AppTheme.down, size: 20),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('القيمة عند البيع (سعر الشراء)', style: TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                        const SizedBox(height: 3),
                        Text('${NumberFormat('#,##0','ar').format(nowVal)} جنيه',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                      ])),
                      Text(
                        '${isPro ? '+' : ''}${NumberFormat('#,##0','ar').format(prof)} ج',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: isPro ? AppTheme.up : AppTheme.down),
                      ),
                    ]),
                  ),

                const SizedBox(height: 14),

                // Date picker
                GestureDetector(
                  onTap: () async {
                    final d = await showDatePicker(
                      context: ctx, initialDate: buyDate,
                      firstDate: DateTime(2000), lastDate: DateTime.now(),
                      builder: (c, child) => Theme(
                        data: ThemeData.dark().copyWith(colorScheme: const ColorScheme.dark(primary: AppTheme.gold, surface: AppTheme.bgCard)),
                        child: child!,
                      ),
                    );
                    if (d != null) setS(() => buyDate = d);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(color: AppTheme.bgCard, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.border)),
                    child: Row(children: [
                      const Icon(Icons.calendar_today_outlined, color: AppTheme.gold, size: 16),
                      const SizedBox(width: 10),
                      Text('تاريخ الشراء: ${DateFormat('d MMM yyyy', 'ar').format(buyDate)}',
                          style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
                    ]),
                  ),
                ),
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.gold, foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    onPressed: () {
                      final name   = nameCtrl.text.trim();
                      final w      = double.tryParse(weightCtrl.text) ?? 0;
                      final buyP2  = double.tryParse(buyPriceCtrl.text) ?? 0;
                      if (name.isEmpty || w <= 0 || buyP2 <= 0) return; // buyP2 is total paid

                      final item = GoldItem(
                        id: existing?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
                        name: name, karat: selectedKarat,
                        weight: w, buyPrice: buyP2, buyDate: buyDate,
                      );
                      setState(() {
                        if (existing != null) {
                          final idx = _items.indexWhere((i) => i.id == existing.id);
                          if (idx != -1) _items[idx] = item;
                        } else {
                          _items.add(item);
                        }
                      });
                      _saveItems();
                      Navigator.pop(ctx);
                    },
                    child: Text(existing == null ? 'حفظ القطعة' : 'حفظ التعديلات',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  ),
                ),
              ]),
            ),
          );
        },
      ),
    );
  }

  Widget _sheetField(String label, String hint, TextEditingController ctrl, {bool isNum = false, VoidCallback? onChanged}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
      const SizedBox(height: 6),
      TextField(
        controller: ctrl,
        keyboardType: isNum ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
        style: const TextStyle(fontSize: 14, color: AppTheme.textPrimary),
        onChanged: onChanged != null ? (_) => onChanged() : null,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
          filled: true, fillColor: AppTheme.bgCard,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.border)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.border)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.gold, width: 1.5)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        ),
      ),
    ]);
  }
}
