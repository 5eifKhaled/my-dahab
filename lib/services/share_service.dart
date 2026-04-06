import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/gold_price.dart';

class ShareService {
  // Key attached to the widget we want to capture
  static final GlobalKey previewKey = GlobalKey();

  static Future<void> sharePrices(List<GoldPrice> prices, BuildContext context) async {
    try {
      // Build the share card widget offscreen
      final p21 = prices.firstWhere((p) => p.karat == '21K');
      final p24 = prices.firstWhere((p) => p.karat == '24K');
      final p18 = prices.firstWhere((p) => p.karat == '18K');

      // Render to image
      final image = await _renderShareCard(p21, p24, p18);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) return;

      // Save to temp file
      final dir  = await getTemporaryDirectory();
      final file = File('${dir.path}/dahab_prices.png');
      await file.writeAsBytes(bytes.buffer.asUint8List());

      // Share
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'أسعار الذهب الآن 💛\nعيار 21: ${p21.sellPrice.toStringAsFixed(0)} جنيه\nعيار 24: ${p24.sellPrice.toStringAsFixed(0)} جنيه\n\nمن تطبيق My Dahab',
      );
    } catch (e) {
      debugPrint('[ShareService] Error: $e');
    }
  }

  static Future<ui.Image> _renderShareCard(
      GoldPrice p21, GoldPrice p24, GoldPrice p18) async {
    final recorder = ui.PictureRecorder();
    final canvas   = Canvas(recorder);
    final size     = const Size(800, 500);

    final paint = Paint();

    // Background
    paint.color = const Color(0xFF0D0D0D);
    canvas.drawRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height), const Radius.circular(32)), paint);

    // Gold gradient header strip
    final headerPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF1e1600), Color(0xFF150f00)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, 120));
    canvas.drawRRect(RRect.fromRectAndCorners(
        const Rect.fromLTWH(0, 0, 800, 120),
        topLeft: const Radius.circular(32),
        topRight: const Radius.circular(32)), headerPaint);

    // Gold border
    paint
      ..color = const Color(0x33FFD700)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(0.75, 0.75, size.width - 1.5, size.height - 1.5),
        const Radius.circular(31.25)), paint);
    paint.style = PaintingStyle.fill;

    // App name
    _drawText(canvas, 'My Dahab', 40, 38, color: const Color(0xFFFFD700),
        fontSize: 32, bold: true);
    _drawText(canvas, 'أسعار الذهب الآن في مصر', 40, 78, color: const Color(0xFF888888), fontSize: 16);

    // Date
    final now = DateTime.now();
    final dateStr = '${now.day}/${now.month}/${now.year}  ${now.hour}:${now.minute.toString().padLeft(2, '0')}';
    _drawText(canvas, dateStr, size.width - 40, 55,
        color: const Color(0xFF666666), fontSize: 14, rightAlign: true);

    // Divider
    paint.color = const Color(0xFF222222);
    canvas.drawLine(const Offset(40, 136), Offset(size.width - 40, 136), paint);

    // Karat cards
    _drawKaratCard(canvas, 'عيار 21', p21.sellPrice, p21.buyPrice, 40, 160, 220);
    _drawKaratCard(canvas, 'عيار 24', p24.sellPrice, p24.buyPrice, 290, 160, 220);
    _drawKaratCard(canvas, 'عيار 18', p18.sellPrice, p18.buyPrice, 540, 160, 220);

    // Gold pound
    final pound = p21.sellPrice * 8;
    _drawText(canvas, 'الجنيه الذهب:  ${pound.toStringAsFixed(0)} جنيه',
        size.width / 2, 410, color: const Color(0xFFB8860B), fontSize: 18,
        bold: true, centered: true);

    // Footer
    paint.color = const Color(0xFF1a1a1a);
    canvas.drawRRect(RRect.fromRectAndRadius(
        const Rect.fromLTWH(40, 440, 720, 40), const Radius.circular(10)), paint);
    _drawText(canvas, 'حمّل تطبيق My Dahab الآن على Google Play', size.width / 2, 460,
        color: const Color(0xFF555555), fontSize: 13, centered: true);

    return recorder.endRecording().toImage(size.width.toInt(), size.height.toInt());
  }

  static void _drawKaratCard(Canvas canvas, String karat, double sell, double buy,
      double x, double y, double width) {
    final paint = Paint()..color = const Color(0xFF1a1a1a);
    canvas.drawRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, width, 220), const Radius.circular(16)), paint);

    // Gold top line
    paint.shader = LinearGradient(
      colors: [Colors.transparent, const Color(0xFFFFD700).withOpacity(0.5), Colors.transparent],
    ).createShader(Rect.fromLTWH(x, y, width, 2));
    canvas.drawRect(Rect.fromLTWH(x, y, width, 2), paint);
    paint.shader = null;

    _drawText(canvas, karat, x + width / 2, y + 28,
        color: const Color(0xFFFFD700), fontSize: 16, bold: true, centered: true);

    // Sell
    paint.color = const Color(0xFF1f0808);
    canvas.drawRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(x + 12, y + 54, width - 24, 70), const Radius.circular(10)), paint);
    _drawText(canvas, 'بيع', x + width / 2, y + 72,
        color: const Color(0x99EF5350), fontSize: 12, centered: true);
    _drawText(canvas, '${sell.toStringAsFixed(0)}', x + width / 2, y + 100,
        color: Colors.white, fontSize: 22, bold: true, centered: true);

    // Buy
    paint.color = const Color(0xFF081f08);
    canvas.drawRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(x + 12, y + 138, width - 24, 70), const Radius.circular(10)), paint);
    _drawText(canvas, 'شراء', x + width / 2, y + 156,
        color: const Color(0x994CAF50), fontSize: 12, centered: true);
    _drawText(canvas, '${buy.toStringAsFixed(0)}', x + width / 2, y + 184,
        color: Colors.white, fontSize: 22, bold: true, centered: true);
  }

  static void _drawText(Canvas canvas, String text, double x, double y, {
    Color color = Colors.white,
    double fontSize = 16,
    bool bold = false,
    bool centered = false,
    bool rightAlign = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: fontSize,
            fontWeight: bold ? FontWeight.w900 : FontWeight.w400),
      ),
      textDirection: TextDirection.rtl,
      textAlign: centered ? TextAlign.center : (rightAlign ? TextAlign.right : TextAlign.left),
    );
    tp.layout(minWidth: 0, maxWidth: 400);
    final dx = centered ? x - tp.width / 2 : (rightAlign ? x - tp.width : x);
    tp.paint(canvas, Offset(dx, y - tp.height / 2));
  }
}
