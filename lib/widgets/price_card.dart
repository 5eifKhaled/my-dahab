import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/gold_price.dart';
import '../theme/app_theme.dart';

class PriceCard extends StatelessWidget {
  final GoldPrice price;
  final bool isSelected;
  final VoidCallback onTap;

  const PriceCard({super.key, required this.price, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,###', 'ar');

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.goldFaint : AppTheme.bgCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppTheme.gold : AppTheme.border,
            width: isSelected ? 1.5 : 0.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          mainAxisSize: MainAxisSize.max,
          children: [
            // Karat label + change %
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(price.karatAr,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 11,
                          color: isSelected ? AppTheme.gold : AppTheme.textMuted,
                          fontWeight: FontWeight.w500)),
                ),
                Row(children: [
                  Icon(
                    price.isUp ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                    size: 10,
                    color: price.isUp ? AppTheme.up : AppTheme.down,
                  ),
                  const SizedBox(width: 2),
                  Text('${price.changePercent.toStringAsFixed(1)}٪',
                      style: TextStyle(fontSize: 9, color: price.isUp ? AppTheme.up : AppTheme.down)),
                ]),
              ],
            ),

            // Main sell price
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(fmt.format(price.sellPrice),
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
            ),

            // Buy / Sell tags — always fit in one row
            Row(
              children: [
                Expanded(child: _priceTag('بيع', fmt.format(price.sellPrice), AppTheme.down)),
                const SizedBox(width: 4),
                Expanded(child: _priceTag('شراء', fmt.format(price.buyPrice), AppTheme.up)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _priceTag(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              style: TextStyle(fontSize: 8, color: color, fontWeight: FontWeight.w600)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value,
                style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
