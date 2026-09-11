/// شريط تنقّل سفلي — شريط متحرك ينزلق بين الـtabs
library;

import 'package:flutter/material.dart';

import '../l10n/app_l10n.dart';
import '../theme/tokens.dart';
import '../motion/motion_theme.dart';
import 'glass_card.dart';

class AppNavBar extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const AppNavBar({
    required this.currentIndex,
    required this.onTap,
    super.key,
  });

  @override
  State<AppNavBar> createState() => _AppNavBarState();
}

class _AppNavBarState extends State<AppNavBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late Animation<double> _indexAnim;
  late Animation<Color?> _pillColorAnim;

  // Keys to measure each tab item position
  final List<GlobalKey> _itemKeys =
      List.generate(4, (_) => GlobalKey());

  // Cached positions (left, width) for the 4 tabs
  List<double> _lefts = [];
  List<double> _widths = [];

  int _prevIndex = 0;

  static const _itemDefs = [
    (icon: Icons.home_outlined, key: 'nav_home'),
    (icon: Icons.receipt_long_outlined, key: 'nav_operations'),
    (icon: Icons.bar_chart_outlined, key: 'nav_analytics'),
    (icon: Icons.settings_outlined, key: 'nav_settings'),
  ];

  static const _iconActive = Icons.new_releases_rounded; // unused, keep for ref

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
          vsync: this,
          duration: MotionTheme.pageTransitionDuration,
        );
    _indexAnim = AlwaysStoppedAnimation(widget.currentIndex.toDouble());
    _pillColorAnim = AlwaysStoppedAnimation(Colors.black);
    _prevIndex = widget.currentIndex;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant AppNavBar old) {
    super.didUpdateWidget(old);
    if (old.currentIndex != widget.currentIndex) {
      _prevIndex = old.currentIndex;
      _indexAnim = Tween<double>(
        begin: old.currentIndex.toDouble(),
        end: widget.currentIndex.toDouble(),
      ).animate(CurvedAnimation(
        parent: _ctrl,
        curve: Curves.easeInOutCubic,
      ));
      _pillColorAnim = ColorTween(
        begin: AppTokens.inkOf(context),
        end: AppTokens.inkOf(context),
      ).animate(CurvedAnimation(
        parent: _ctrl,
        curve: Curves.easeInOutCubic,
      ));
      _ctrl
        ..reset()
        ..forward();
    }
  }

  /// Measure each tab item's position after layout
  void _measureItems() {
    _lefts = [];
    _widths = [];
    for (final key in _itemKeys) {
      final rb = key.currentContext?.findRenderObject() as RenderBox?;
      if (rb != null) {
        _lefts.add(rb.localToGlobal(Offset.zero).dx);
        _widths.add(rb.size.width);
      } else {
        // Fallback: equal distribution
        _lefts.add(0);
        _widths.add(100);
      }
    }
  }

  @override
  Widget build(BuildContext ctx) {
    return LayoutBuilder(
      builder: (ctx, constraints) {
        return GlassCard(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // --- Tab items row (build first so keys are available) ---
              Row(
                children: List.generate(_itemDefs.length, (i) {
                  final item = _itemDefs[i];
                  return Expanded(
                    key: _itemKeys[i],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => widget.onTap(i),
                          child: _TabItem(
                            item: item,
                            index: i,
                            isActive: i == widget.currentIndex,
                            ctrl: _ctrl,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Individual tab item — implicit animations for color + subtle scale
class _TabItem extends StatelessWidget {
  final ({IconData icon, String key}) item;
  final int index;
  final bool isActive;
  final AnimationController ctrl;

  const _TabItem({
    required this.item,
    required this.index,
    required this.isActive,
    required this.ctrl,
  });

  @override
  Widget build(BuildContext ctx) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: isActive ? 1.0 : 0.0),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOutCubic,
      builder: (ctx, t, _) {
        // Color interpolation: active = ink, inactive = inkSoft
        final activeColor = AppTokens.inkOf(ctx);
        final inactiveColor = AppTokens.inkSoftOf(ctx);
        final color = Color.lerp(inactiveColor, activeColor, t)!;
        final bgColor = Color.lerp(Colors.transparent, activeColor, t)!;

        // Subtle scale: 1.0 → 0.95 at peak → 1.0
        final scale = 1.0 - 0.05 * (t > 0.5 ? (1.0 - t) * 2 : t * 2);

        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: isActive ? AppTokens.raisedShadow : null,
          ),
          child: Transform.scale(
            scale: scale,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  item.icon,
                  color: isActive ? AppTokens.bgOf(ctx) : color,
                  size: 23,
                ),
                const SizedBox(height: 3),
                Text(
                  ctx.tr(item.key),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppTokens.font,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 11,
                    color: isActive ? AppTokens.bgOf(ctx) : color,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
