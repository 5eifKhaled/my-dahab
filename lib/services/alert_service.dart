import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import '../models/gold_price.dart';

// ── Alert model (local UI only — actual notifications sent by server) ─────────
class GoldAlert {
  final String id;
  final String karat;
  final String karatAr;
  final double targetPrice;
  final bool isAbove;
  bool isActive;

  GoldAlert({
    required this.id,
    required this.karat,
    required this.karatAr,
    required this.targetPrice,
    required this.isAbove,
    this.isActive = true,
  });

  String get directionAr   => isAbove ? 'يتجاوز' : 'ينخفض عن';
  String get directionIcon => isAbove ? '📈' : '📉';
  String get conditionAr   => isAbove ? 'عند الارتفاع فوق' : 'عند الانخفاض عن';

  Map<String, dynamic> toJson() => {
    'id': id, 'karat': karat, 'karatAr': karatAr,
    'targetPrice': targetPrice, 'isAbove': isAbove, 'isActive': isActive,
  };

  factory GoldAlert.fromJson(Map<String, dynamic> j) => GoldAlert(
    id: j['id'], karat: j['karat'], karatAr: j['karatAr'],
    targetPrice: (j['targetPrice'] as num).toDouble(),
    isAbove: j['isAbove'], isActive: j['isActive'],
  );
}

// ── Alert service — syncs alerts with server ──────────────────────────────────
class AlertService {
  static const String _localKey = 'gold_alerts';

  // No init needed anymore — FCM is handled by FCMService
  static Future<void> init() async {}
  static Future<void> checkAlerts() async {} // server handles this now

  // ── Load alerts from local storage ───────────────────────────────────────
  static Future<List<GoldAlert>> loadAlerts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw   = prefs.getStringList(_localKey) ?? [];
    return raw.map((e) => GoldAlert.fromJson(jsonDecode(e))).toList();
  }

  // ── Save alerts locally AND sync to server ────────────────────────────────
  static Future<void> saveAlerts(List<GoldAlert> alerts) async {
    // Save locally
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        _localKey, alerts.map((e) => jsonEncode(e.toJson())).toList());
  }

  // ── Add alert — saves locally and sends to server ─────────────────────────
  static Future<void> addAlert(GoldAlert alert, String fcmToken) async {
    // Save locally
    final alerts = await loadAlerts();
    alerts.add(alert);
    await saveAlerts(alerts);

    // Sync to server so server can send push notification when triggered
    try {
      await http.post(
        Uri.parse('${GoldPriceService.serverUrl}/api/users/alerts'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'fcmToken':    fcmToken,
          'karat':       alert.karat,
          'karatAr':     alert.karatAr,
          'targetPrice': alert.targetPrice,
          'isAbove':     alert.isAbove,
        }),
      ).timeout(const Duration(seconds: 8));
      print('[AlertService] Alert synced to server');
    } catch (e) {
      print('[AlertService] Server sync failed: $e');
    }
  }
}
