import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/alert_service.dart';
import '../models/gold_price.dart';
import '../theme/app_theme.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});
  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  List<GoldAlert> _alerts = [];
  Map<String, double> _livePrices = {};

  static const Map<String, String> _karatAr = {
    '24K': 'عيار 24', '21K': 'عيار 21', '18K': 'عيار 18', '14K': 'عيار 14',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final alerts = await AlertService.loadAlerts();
    final prices = await GoldPriceService.fetchPrices();
    setState(() {
      _alerts = alerts;
      _livePrices = {for (var p in prices) p.karat: p.sellPrice};
    });
  }

  Future<void> _save() async {
    await AlertService.saveAlerts(_alerts);
  }

  void _toggleAlert(int index) {
    setState(() => _alerts[index].isActive = !_alerts[index].isActive);
    _save();
  }

  void _deleteAlert(String id) {
    setState(() => _alerts.removeWhere((a) => a.id == id));
    _save();
  }

  // Manually check alerts right now
  Future<void> _checkNow() async {
    await AlertService.checkAlerts();
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('تم فحص الأسعار', style: TextStyle(color: Colors.black)),
        backgroundColor: AppTheme.gold,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      body: CustomScrollView(
        slivers: [
          _buildAppBar(),
          SliverToBoxAdapter(child: _buildInfoCard()),
          if (_alerts.isEmpty)
            SliverToBoxAdapter(child: _buildEmptyState())
          else ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                child: Row(children: [
                  const Text('التنبيهات النشطة',
                      style: TextStyle(fontSize: 13, color: AppTheme.textMuted, fontWeight: FontWeight.w500)),
                  const Spacer(),
                  Text('${_alerts.length} تنبيه',
                      style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                ]),
              ),
            ),
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (ctx, i) => _buildAlertCard(_alerts[i], i),
                childCount: _alerts.length,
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
                child: const Icon(Icons.notifications_outlined, color: AppTheme.gold, size: 16),
              ),
              const SizedBox(width: 10),
              const Text('التنبيهات',
                  style: TextStyle(color: AppTheme.gold, fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
              const Spacer(),
              GestureDetector(
                onTap: _checkNow,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.bgCard,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: const Row(children: [
                    Icon(Icons.refresh_rounded, color: AppTheme.gold, size: 13),
                    SizedBox(width: 5),
                    Text('فحص الآن', style: TextStyle(fontSize: 11, color: AppTheme.gold, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF0D1A0D),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.up.withOpacity(0.25)),
      ),
      child: Row(children: [
        const Icon(Icons.info_outline_rounded, color: AppTheme.up, size: 15),
        const SizedBox(width: 10),
        const Expanded(
          child: Text(
            'يتم فحص الأسعار عند فتح التطبيق. اضغط "فحص الآن" للتحقق يدوياً.',
            style: TextStyle(fontSize: 11, color: AppTheme.up, height: 1.5),
          ),
        ),
      ]),
    );
  }

  Widget _buildAlertCard(GoldAlert alert, int index) {
    final fmt          = NumberFormat('#,###', 'ar');
    final currentPrice = _livePrices[alert.karat] ?? 0;
    final diff         = (currentPrice - alert.targetPrice).abs();
    final reached      = alert.isAbove
        ? currentPrice >= alert.targetPrice
        : currentPrice <= alert.targetPrice;

    return Dismissible(
      key: Key(alert.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        decoration: BoxDecoration(
          color: AppTheme.down.withOpacity(0.15),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.down.withOpacity(0.3)),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: AppTheme.down, size: 22),
      ),
      onDismissed: (_) => _deleteAlert(alert.id),
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        decoration: BoxDecoration(
          color: AppTheme.bgCard,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: reached
                ? AppTheme.gold.withOpacity(0.5)
                : alert.isActive
                    ? AppTheme.border
                    : AppTheme.border.withOpacity(0.4),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Row(children: [
              // Karat circle
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: alert.isActive ? AppTheme.goldFaint : AppTheme.bgCardAlt,
                  border: Border.all(
                    color: alert.isActive ? AppTheme.borderGold : AppTheme.border,
                  ),
                ),
                child: Center(
                  child: Text(alert.karat,
                      style: TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w800,
                          color: alert.isActive ? AppTheme.gold : AppTheme.textMuted)),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(alert.karatAr,
                      style: TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600,
                          color: alert.isActive ? AppTheme.textPrimary : AppTheme.textMuted)),
                  const SizedBox(height: 3),
                  Text(
                    '${alert.conditionAr} ${fmt.format(alert.targetPrice)} جنيه',
                    style: TextStyle(
                        fontSize: 11,
                        color: alert.isActive ? AppTheme.textSecondary : AppTheme.textMuted),
                  ),
                ]),
              ),
              // Toggle
              GestureDetector(
                onTap: () => _toggleAlert(index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 44, height: 24,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: alert.isActive ? AppTheme.gold : AppTheme.bgCardAlt,
                    border: Border.all(
                      color: alert.isActive ? AppTheme.gold : AppTheme.border,
                    ),
                  ),
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 200),
                    alignment: alert.isActive ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      width: 18, height: 18,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: alert.isActive ? Colors.black : AppTheme.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ]),

            const SizedBox(height: 12),
            Container(height: 0.5, color: AppTheme.border),
            const SizedBox(height: 12),

            // Price progress row
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('السعر الحالي', style: TextStyle(fontSize: 10, color: AppTheme.textMuted)),
                  const SizedBox(height: 3),
                  Text('${fmt.format(currentPrice)} ج',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                ]),
              ),
              // Direction arrow + diff
              Column(children: [
                Icon(
                  alert.isAbove ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                  color: alert.isAbove ? AppTheme.up : AppTheme.down, size: 14,
                ),
                Text(
                  '${fmt.format(diff)} ج',
                  style: TextStyle(
                      fontSize: 10,
                      color: alert.isAbove ? AppTheme.up : AppTheme.down),
                ),
              ]),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  const Text('السعر المستهدف', style: TextStyle(fontSize: 10, color: AppTheme.textMuted)),
                  const SizedBox(height: 3),
                  Text('${fmt.format(alert.targetPrice)} ج',
                      style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600,
                          color: reached ? AppTheme.gold : AppTheme.textSecondary)),
                ]),
              ),
            ]),

            // Progress bar toward target
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: currentPrice > 0
                    ? (currentPrice / alert.targetPrice).clamp(0.0, 1.0)
                    : 0,
                backgroundColor: AppTheme.bgCardAlt,
                valueColor: AlwaysStoppedAnimation<Color>(
                  reached ? AppTheme.gold : alert.isAbove ? AppTheme.up : AppTheme.down,
                ),
                minHeight: 4,
              ),
            ),

            if (reached) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: BoxDecoration(
                  color: AppTheme.goldFaint,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.borderGold),
                ),
                child: const Text('🎯 تم الوصول للسعر المستهدف!',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: AppTheme.gold, fontWeight: FontWeight.w600)),
              ),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return SizedBox(
      height: 360,
      child: Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.goldFaint,
              border: Border.all(color: AppTheme.borderGold),
            ),
            child: const Center(child: Text('🔔', style: TextStyle(fontSize: 32))),
          ),
          const SizedBox(height: 20),
          const Text('لا توجد تنبيهات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
          const SizedBox(height: 8),
          const Text('أضف تنبيهاً لتعرف متى يصل\nسعر الذهب للسعر الذي تريده',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppTheme.textMuted, height: 1.6)),
          const SizedBox(height: 28),
          GestureDetector(
            onTap: () => _showAddSheet(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 13),
              decoration: BoxDecoration(color: AppTheme.gold, borderRadius: BorderRadius.circular(14)),
              child: const Text('+ أضف تنبيه', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w700, fontSize: 14)),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildFAB() {
    return FloatingActionButton.extended(
      onPressed: _showAddSheet,
      backgroundColor: AppTheme.gold,
      foregroundColor: Colors.black,
      elevation: 0,
      icon: const Icon(Icons.add_alert_rounded, size: 20),
      label: const Text('تنبيه جديد', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
    );
  }

  void _showAddSheet() {
    String selectedKarat = '21K';
    bool isAbove = true;
    final targetCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.bgSecondary,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final livePrice = _livePrices[selectedKarat] ?? 0;
          final target    = double.tryParse(targetCtrl.text) ?? 0;
          final fmt       = NumberFormat('#,###', 'ar');

          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Center(child: Container(
                    width: 36, height: 4,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(color: AppTheme.border, borderRadius: BorderRadius.circular(2)))),

                const Text('تنبيه جديد',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.gold)),
                const SizedBox(height: 20),

                // Karat selector
                const Text('العيار', style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                const SizedBox(height: 8),
                Row(
                  children: _karatAr.entries.map((e) {
                    final sel = e.key == selectedKarat;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setS(() => selectedKarat = e.key),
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
                            Text(e.key, textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                                    color: sel ? AppTheme.gold : AppTheme.textSecondary)),
                            Text('${fmt.format(_livePrices[e.key] ?? 0)} ج',
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 9, color: sel ? AppTheme.goldDark : AppTheme.textMuted)),
                          ]),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),

                // Direction toggle
                const Text('نوع التنبيه', style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setS(() => isAbove = true),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: isAbove ? AppTheme.up.withOpacity(0.1) : AppTheme.bgCard,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: isAbove ? AppTheme.up.withOpacity(0.5) : AppTheme.border, width: isAbove ? 1.5 : 0.5),
                        ),
                        child: Column(children: [
                          Icon(Icons.trending_up_rounded, color: isAbove ? AppTheme.up : AppTheme.textMuted, size: 22),
                          const SizedBox(height: 4),
                          Text('عند الارتفاع', textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                                  color: isAbove ? AppTheme.up : AppTheme.textMuted)),
                          Text('نبّهني إذا ارتفع فوق', textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 10, color: isAbove ? AppTheme.up.withOpacity(0.7) : AppTheme.textMuted)),
                        ]),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setS(() => isAbove = false),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: !isAbove ? AppTheme.down.withOpacity(0.1) : AppTheme.bgCard,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: !isAbove ? AppTheme.down.withOpacity(0.5) : AppTheme.border, width: !isAbove ? 1.5 : 0.5),
                        ),
                        child: Column(children: [
                          Icon(Icons.trending_down_rounded, color: !isAbove ? AppTheme.down : AppTheme.textMuted, size: 22),
                          const SizedBox(height: 4),
                          Text('عند الانخفاض', textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                                  color: !isAbove ? AppTheme.down : AppTheme.textMuted)),
                          Text('نبّهني إذا انخفض عن', textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 10, color: !isAbove ? AppTheme.down.withOpacity(0.7) : AppTheme.textMuted)),
                        ]),
                      ),
                    ),
                  ),
                ]),
                const SizedBox(height: 18),

                // Target price input
                const Text('السعر المستهدف (جنيه/جرام)', style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                const SizedBox(height: 8),
                TextField(
                  controller: targetCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                  onChanged: (_) => setS(() {}),
                  decoration: InputDecoration(
                    hintText: '${fmt.format(livePrice)} (السعر الحالي)',
                    hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
                    suffixText: 'جنيه',
                    suffixStyle: const TextStyle(color: AppTheme.textMuted),
                    filled: true, fillColor: AppTheme.bgCard,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.border)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.border)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.gold, width: 1.5)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  ),
                ),

                // Preview sentence
                if (target > 0) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.goldFaint,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.borderGold),
                    ),
                    child: Text(
                      '🔔 سأنبّهك عندما يصل ${_karatAr[selectedKarat]} إلى ${fmt.format(target)} جنيه/جرام\nالسعر الحالي: ${fmt.format(livePrice)} جنيه/جرام',
                      style: const TextStyle(fontSize: 12, color: AppTheme.gold, height: 1.6),
                    ),
                  ),
                ],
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
                      final t = double.tryParse(targetCtrl.text) ?? 0;
                      if (t <= 0) return;
                      final alert = GoldAlert(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        karat: selectedKarat,
                        karatAr: _karatAr[selectedKarat]!,
                        targetPrice: t,
                        isAbove: isAbove,
                      );
                      setState(() => _alerts.add(alert));
                      _save();
                      Navigator.pop(ctx);
                    },
                    child: const Text('حفظ التنبيه', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  ),
                ),
              ]),
            ),
          );
        },
      ),
    );
  }
}
