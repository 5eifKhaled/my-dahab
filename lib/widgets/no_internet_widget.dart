import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class NoInternetWidget extends StatefulWidget {
  final VoidCallback onRetry;
  const NoInternetWidget({super.key, required this.onRetry});
  @override
  State<NoInternetWidget> createState() => _NoInternetWidgetState();
}

class _NoInternetWidgetState extends State<NoInternetWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<double> _slide;
  bool _retrying = false;

  @override
  void initState() {
    super.initState();
    _ctrl  = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _fade  = Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _slide = Tween<double>(begin: 40, end: 0).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    _ctrl.forward();
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  Future<void> _retry() async {
    setState(() => _retrying = true);
    await Future.delayed(const Duration(milliseconds: 800));
    widget.onRetry();
    if (mounted) setState(() => _retrying = false);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) => Opacity(
        opacity: _fade.value,
        child: Transform.translate(offset: Offset(0, _slide.value), child: child),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // Icon
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF1a1a1a),
                border: Border.all(color: const Color(0xFF2a2a2a)),
              ),
              child: const Icon(Icons.wifi_off_rounded, color: Color(0xFF555555), size: 36),
            ),
            const SizedBox(height: 24),
            const Text('لا يوجد اتصال بالإنترنت',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            const Text('تأكد من اتصالك بالإنترنت\nأو شبكة Wi-Fi وحاول مرة أخرى',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF666666), fontSize: 13, height: 1.6)),
            const SizedBox(height: 32),
            GestureDetector(
              onTap: _retrying ? null : _retry,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                decoration: BoxDecoration(
                  color: _retrying ? const Color(0xFF1a1a1a) : AppTheme.gold,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: _retrying
                    ? const SizedBox(
                        width: 20, height: 20,
                        child: CircularProgressIndicator(color: AppTheme.gold, strokeWidth: 2),
                      )
                    : const Text('إعادة المحاولة',
                        style: TextStyle(color: Colors.black, fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
