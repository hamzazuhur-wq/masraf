/// شريط علوي مشترك — زر رجوع + عنوان + أيقونات يمين/يسار (مونوكروم)
library;

import 'package:flutter/material.dart';
import '../../core/l10n/app_l10n.dart';

import '../theme/tokens.dart';

class AppTopBar extends StatelessWidget {
  final String? title;
  final Widget? trailing; // يمين (البروفايل عادة)
  final VoidCallback? onBell;
  final VoidCallback? onProfile;
  final VoidCallback? onBack;
  final bool showBack;
  final int? unreadCount;

  const AppTopBar({
    this.title,
    this.trailing,
    this.onBell,
    this.onProfile,
    this.onBack,
    this.showBack = false,
    this.unreadCount,
    super.key,
  });

  @override
  Widget build(BuildContext ctx) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
      child: Row(
        children: [
          // زر رجوع (يسار بـ RTL — يظهر فقط لو showBack=true أو يمكن pop)
          if (showBack || (onBack != null && Navigator.canPop(ctx)))
            IconButton(
              tooltip: ctx.tr('back'),
              icon: Icon(Icons.arrow_back_ios_new, color: AppTokens.inkOf(ctx)),
              onPressed: onBack ?? () => Navigator.maybePop(ctx),
            )
          else
            // placeholder ليحافظ على layout
            const SizedBox(width: 48),
          // 🔔 يسار (RTL) — يظهر لو الـ leading ما اتحجز بزر رجوع
          if (!(showBack || (onBack != null && Navigator.canPop(ctx))))
            Stack(
              children: [
                IconButton(
                  icon: Icon(
                    Icons.notifications_outlined,
                    color: AppTokens.inkOf(ctx),
                  ),
                  onPressed: onBell,
                ),
                if (unreadCount != null && unreadCount! > 0)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: AppTokens.inkOf(ctx),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            )
          else
            const SizedBox(width: 48),
          if (title != null)
            Expanded(
              child: Text(
                title!,
                style: AppTokens.h1,
                textAlign: TextAlign.center,
              ),
            )
          else
            const Spacer(),
          // 👤 يمين (RTL)
          trailing ??
              (onProfile == null
                  ? const SizedBox.shrink()
                  : IconButton(
                      tooltip: ctx.tr('profile'),
                      onPressed: onProfile,
                      icon: Icon(
                        Icons.person_outline,
                        color: AppTokens.inkOf(ctx),
                      ),
                    )),
        ],
      ),
    );
  }
}