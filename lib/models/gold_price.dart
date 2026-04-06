import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class GoldPrice {
  final String karat;
  final String karatAr;
  final double sellPrice;
  final double buyPrice;
  final double changePercent;
  final bool isUp;
  final double? prevPrice;

  const GoldPrice({
    required this.karat,
    required this.karatAr,
    required this.sellPrice,
    required this.buyPrice,
    required this.changePercent,
    required this.isUp,
    this.prevPrice,
  });

  double get midPrice => (sellPrice + buyPrice) / 2;
}

class GoldPriceService {
  // ── Your server URL — change to Railway URL after deployment ────────────────
  // For local testing use: 'http://10.0.2.2:3000' (Android emulator)
  // For real device on same WiFi use: 'http://YOUR_PC_LOCAL_IP:3000'
  // After Railway deploy use: 'https://your-app.railway.app'
  static const String serverUrl = 'https://my-dahab-production.up.railway.app';

  static const Map<String, String> _karatAr = {
    '24K': 'عيار 24', '21K': 'عيار 21',
    '18K': 'عيار 18', '14K': 'عيار 14',
  };

  static Map<String, double>? _lastPrices;
  static DateTime? _lastFetch;

  // ── Fetch from YOUR server ──────────────────────────────────────────────────
  static Future<List<GoldPrice>> fetchPrices() async {
    try {
      final res = await http
          .get(Uri.parse('$serverUrl/api/prices/latest'))
          .timeout(const Duration(seconds: 10));

      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        final List data = body['data'];

        final prices = data.map<GoldPrice>((item) {
          final karat = item['karat'] as String;
          final sell  = (item['sellPrice'] as num).toDouble();
          final buy   = (item['buyPrice']  as num).toDouble();
          final prev  = _lastPrices?[karat];
          final isUp  = prev != null ? sell > prev : true;

          return GoldPrice(
            karat: karat,
            karatAr: _karatAr[karat] ?? karat,
            sellPrice: sell,
            buyPrice: buy,
            changePercent: prev != null && prev > 0
                ? ((sell - prev) / prev * 100).abs()
                : 0,
            isUp: isUp,
            prevPrice: prev,
          );
        }).toList();

        // Update cache
        _lastPrices = {for (var p in prices) p.karat: p.sellPrice};
        _lastFetch  = DateTime.now();

        // Save history for chart
        await _saveHistory(_lastPrices!);

        return prices;
      }
      throw Exception('Server error: ${res.statusCode}');
    } catch (e) {
      print('[GoldPriceService] fetchPrices error: $e');
      return _mockPrices();
    }
  }

  // ── Fetch chart history from server ────────────────────────────────────────
  static Future<List<double>> chartDataAsync(String karat, {int hours = 24}) async {
    try {
      final res = await http
          .get(Uri.parse('$serverUrl/api/prices/history/$karat?hours=$hours'))
          .timeout(const Duration(seconds: 8));

      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        final List data = body['data'];
        if (data.length < 2) return _mockChart(karat);
        return data
            .map<double>((item) => (item['sellPrice'] as num).toDouble())
            .toList();
      }
    } catch (e) {
      print('[GoldPriceService] chartDataAsync error: $e');
    }
    return _mockChart(karat);
  }

  // ── Local history storage (backup) ─────────────────────────────────────────
  static const int _maxHistory = 48;
  static const String _historyVersion = 'v3';

  static Future<void> _saveHistory(Map<String, double> prices) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString('history_version') != _historyVersion) {
      for (final k in prices.keys) { await prefs.remove('chart_history_$k'); }
      await prefs.setString('history_version', _historyVersion);
    }
    for (final e in prices.entries) {
      final key     = 'chart_history_${e.key}';
      final history = prefs.getStringList(key) ?? [];
      history.add(e.value.toStringAsFixed(0));
      if (history.length > _maxHistory) history.removeAt(0);
      await prefs.setStringList(key, history);
    }
  }

  static String get cacheNote => '';

  static List<double> chartData(String karat) => _mockChart(karat);

  static List<double> _mockChart(String karat) {
    final base = _lastPrices?[karat];
    if (base == null) {
      switch (karat) {
        case '24K': return [7600, 7680, 7720, 7800, 7850, 7900, 7914];
        case '21K': return [6650, 6720, 6780, 6820, 6870, 6900, 6924];
        case '18K': return [5700, 5760, 5800, 5840, 5880, 5910, 5935];
        case '14K': return [4430, 4470, 4500, 4530, 4560, 4590, 4616];
        default:    return [6650, 6720, 6780, 6820, 6870, 6900, 6924];
      }
    }
    return List.generate(7, (i) {
      final factor = 0.991 + (i / 6) * 0.009;
      return double.parse((base * factor).toStringAsFixed(0));
    });
  }

  static List<GoldPrice> _mockPrices() => const [
    GoldPrice(karat: '24K', karatAr: 'عيار 24', sellPrice: 7914, buyPrice: 7858, changePercent: 0, isUp: true),
    GoldPrice(karat: '21K', karatAr: 'عيار 21', sellPrice: 6924, buyPrice: 6875, changePercent: 0, isUp: true),
    GoldPrice(karat: '18K', karatAr: 'عيار 18', sellPrice: 5935, buyPrice: 5893, changePercent: 0, isUp: true),
    GoldPrice(karat: '14K', karatAr: 'عيار 14', sellPrice: 4616, buyPrice: 4583, changePercent: 0, isUp: true),
  ];
}
