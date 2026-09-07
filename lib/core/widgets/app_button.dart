/// مكوّنات صغيرة مشتركة — عملة + أزرار (مونوكروم)
library;

import 'package:flutter/material.dart';
import '../../core/l10n/app_l10n.dart';

import '../theme/tokens.dart';

/// كبسة عملة (₺ / $)
class CurrencyChip extends StatelessWidget {
  final String currency;
  final ValueChanged<String> onChanged;
  const CurrencyChip({
    required this.currency,
    required this.onChanged,
    super.key,
  });

  @override
  Widget build(BuildContext ctx) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: ['₺', '\$'].map((c) {
        final active = c == currency;
        return Padding(
          padding: EdgeInsets.only(left: 6),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => onChanged(c),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: active ? AppTokens.inkOf(ctx) : AppTokens.glassFillOf(ctx),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTokens.hairlineOf(ctx)),
              ),
              child: Text(
                c == '₺' ? ctx.tr('currency_try') : ctx.tr('currency_usd_label'),
                style: TextStyle(
                  fontFamily: AppTokens.font,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: active ? AppTokens.bgOf(ctx) : AppTokens.inkOf(ctx),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// زر أسود صلب (primary) — مع blur خفيف حوله للعمق
class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool disabled;
  const AppButton({
    required this.label,
    this.onPressed,
    this.disabled = false,
    super.key,
  });

  @override
  Widget build(BuildContext ctx) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: disabled ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTokens.inkOf(ctx),
          foregroundColor: AppTokens.bgOf(ctx),
          disabledBackgroundColor: AppTokens.inkSoftOf(ctx),
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTokens.rField),
          ),
          textStyle: TextStyle(
            fontFamily: AppTokens.font,
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
        child: Text(label),
      ),
    );
  }
}