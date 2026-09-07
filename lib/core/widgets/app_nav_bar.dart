/// شريط تنقّل سفلي — طبقة Glass وظيفية مع عنصر raised مختار.
library;

import 'package:flutter/material.dart';

import '../l10n/app_l10n.dart';
import '../theme/tokens.dart';
import 'glass_card.dart';

class AppNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const AppNavBar({required this.currentIndex, required this.onTap, super.key});

  static const _items = [
    (icon: Icons.home_outlined, key: 'nav_home'),
    (icon: Icons.receipt_long_outlined, key: 'nav_operations'),
    (icon: Icons.bar_chart_outlined, key: 'nav_analytics'),
    (icon: Icons.settings_outlined, key: 'nav_settings'),
  ];

  @override
  Widget build(BuildContext ctx) {
    return GlassCard(
      margin: EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: List.generate(_items.length, (i) {
          final active = i == currentIndex;
          final item = _items[i];
          return Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 3),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => onTap(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: active ? AppTokens.inkOf(ctx) : Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: active ? AppTokens.raisedShadow : null,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          item.icon,
                          color: active ? AppTokens.bgOf(ctx) : AppTokens.inkSoftOf(ctx),
                          size: 23,
                        ),
                        SizedBox(height: 3),
                        Text(
                          ctx.tr(item.key),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTokens.font,
                            fontWeight: active
                                ? FontWeight.w700
                                : FontWeight.w500,
                            fontSize: 11,
                            color: active ? AppTokens.bgOf(ctx) : AppTokens.inkSoftOf(ctx),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}