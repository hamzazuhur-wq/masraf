/// لوحة أرقام + آلة حاسبة — One UI 8.5 ستايل
/// المراجع:
/// - SammyFans: Samsung Calculator to get a glow-up in One UI 8.5 (Dec 2025)
///   https://www.sammyfans.com/2025/12/04/samsung-calculator-to-get-a-glow-up-in-one-ui-8-5/
///   → depth effect: soft shadow makes keys slightly raised + glow on press (colour adapts to light/dark/mode)
/// - SammyGuru: One UI 8 Calculator App Gets Flexible Layout and New Animations (May 2025)
///   https://sammyguru.com/one-ui-8-calculator-app-gets-flexible-layout-and-new-animations/
///   → history animation changed from up-down to left-right, smoother modern feel
/// - Samsung Developer: Motion basics — One UI Basic Path Interpolator [0.22,0.25,0.00,1.00], duration 100-500ms
///   https://developer.samsung.com/one-ui/motion/basic.html
/// - Shunting Yard refs for evaluator (see evaluateCalcExpression)
library;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

int? evaluateCalcExpression(String expr) {
  if (expr.isEmpty) return null;
  var s = expr.replaceAll('×', '*').replaceAll('÷', '/').replaceAll('−', '-').trim();
  if (s.isEmpty) return null;
  if (RegExp(r'[+\-*/]$').hasMatch(s)) return null;
  if (RegExp(r'^[+*/]').hasMatch(s)) return null;
  final tokens = <String>[];
  var buf = '';
  for (var i = 0; i < s.length; i++) {
    final c = s[i];
    if (c == '+' || c == '-' || c == '*' || c == '/') {
      if (buf.isNotEmpty) {
        tokens.add(buf);
        buf = '';
      }
      if (c == '-' && (tokens.isEmpty || ['+', '-', '*', '/'].contains(tokens.last))) {
        buf = '-';
      } else {
        tokens.add(c);
      }
    } else if (RegExp(r'[0-9]').hasMatch(c)) {
      buf += c;
    } else {
      return null;
    }
  }
  if (buf.isNotEmpty) tokens.add(buf);
  if (tokens.isEmpty) return null;
  const prec = {'+': 1, '-': 1, '*': 2, '/': 2};
  final output = <String>[];
  final ops = <String>[];
  for (final t in tokens) {
    if (RegExp(r'^-?[0-9]+$').hasMatch(t)) {
      output.add(t);
    } else if (prec.containsKey(t)) {
      while (ops.isNotEmpty && prec.containsKey(ops.last) && prec[ops.last]! >= prec[t]!) {
        output.add(ops.removeLast());
      }
      ops.add(t);
    } else {
      return null;
    }
  }
  while (ops.isNotEmpty) {
    final o = ops.removeLast();
    if (!prec.containsKey(o)) return null;
    output.add(o);
  }
  final stack = <int>[];
  for (final t in output) {
    if (RegExp(r'^-?[0-9]+$').hasMatch(t)) {
      stack.add(int.parse(t));
    } else {
      if (stack.length < 2) return null;
      final b = stack.removeLast();
      final a = stack.removeLast();
      int res;
      switch (t) {
        case '+':
          res = a + b;
          break;
        case '-':
          res = a - b;
          break;
        case '*':
          res = a * b;
          break;
        case '/':
          if (b == 0) return null;
          res = a ~/ b;
          break;
        default:
          return null;
      }
      stack.add(res);
    }
  }
  if (stack.length != 1) return null;
  return stack.first;
}

/// One UI 8.5 Basic interpolator — يُسرّع بسرعة ثم يتباطأ ويستقر بلطف
/// Samsung: [0.22, 0.25, 0.00, 1.00] — https://developer.samsung.com/one-ui/motion/basic.html
const _oneUiCurve = Cubic(0.22, 0.25, 0.0, 1.0);

/// عرض الآلة الحاسبة — One UI 8.5: انزلاق يسار→يمين (حتى في الـ history صارت left-right)
/// مع fade + scale، مدة 260ms ضمن 100-500ms حسب سامسونج
class CalcAnimatedDisplay extends StatelessWidget {
  final String text;
  final TextStyle style;
  const CalcAnimatedDisplay({required this.text, required this.style, super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 170),
      switchInCurve: _oneUiCurve,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (currentChild, previousChildren) {
        return Stack(
          alignment: Alignment.centerRight,
          children: <Widget>[...previousChildren, ...?currentChild == null ? null : [currentChild]],
        );
      },
      transitionBuilder: (child, animation) {
        // Samsung/Apple-inspired digit entry: short vertical lift + fade.
        // The display stays stable; only the changed value moves.
        final curved = CurvedAnimation(parent: animation, curve: _oneUiCurve);
        final slide = Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(curved);
        final fade = CurvedAnimation(parent: animation, curve: Curves.easeOut);
        final scale = Tween<double>(begin: 0.985, end: 1.0).animate(curved);
        return SlideTransition(
          position: slide,
          child: FadeTransition(
            opacity: fade,
            child: ScaleTransition(scale: scale, child: child),
          ),
        );
      },
      child: Align(
        key: ValueKey<String>(text),
        alignment: Alignment.centerRight,
        child: Text(
          text,
          textDirection: TextDirection.ltr,
          style: style,
          maxLines: 1,
          textAlign: TextAlign.right,
          overflow: TextOverflow.fade,
          softWrap: false,
        ),
      ),
    );
  }
}

/// زر One UI 8.5: depth shadow + glow عند الضغط + scale feedback
class _CalcKey extends StatefulWidget {
  final String label;
  final bool isOp;
  final bool isClear;
  final bool isDelete;
  final VoidCallback onTap;
  const _CalcKey({
    required this.label,
    required this.isOp,
    required this.isClear,
    required this.isDelete,
    required this.onTap,
  });

  @override
  State<_CalcKey> createState() => _CalcKeyState();
}

class _CalcKeyState extends State<_CalcKey> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // One UI 8.5 glow colour adapts to mode — نستخدم ink مع alpha خفيف
    final glowColor = widget.isOp
        ? (isDark ? const Color(0x66FFFFFF) : const Color(0x330A0A0A))
        : (isDark ? const Color(0x40FFFFFF) : const Color(0x2A0A0A0A));

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 80),
        curve: _oneUiCurve,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: _oneUiCurve,
          width: 66,
          height: 66,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.isOp
                ? AppTokens.inkOf(context)
                : (widget.isClear ? const Color(0xFFE8E8E6) : AppTokens.glassFillOf(context, strong: true)),
            border: Border.fromBorderSide(
              BorderSide(color: widget.isOp ? AppTokens.inkOf(context) : AppTokens.glassBorderOf(context), width: 1.2),
            ),
            boxShadow: [
              // One UI 8.5 depth: soft shadow makes keys slightly raised
              const BoxShadow(color: Color(0x1A0A0A0A), blurRadius: 12, offset: Offset(0, 7)),
              const BoxShadow(color: Color(0x0D0A0A0A), blurRadius: 3, offset: Offset(0, 2)),
              // glow on press
              if (_pressed)
                BoxShadow(color: glowColor, blurRadius: 18, spreadRadius: 2, offset: Offset.zero),
            ],
          ),
          child: Center(
            child: widget.isDelete
                ? Icon(Icons.backspace_outlined, color: AppTokens.inkOf(context), size: 22)
                : Text(
                    widget.label,
                    style: TextStyle(
                      fontFamily: AppTokens.font,
                      fontWeight: FontWeight.w800,
                      fontSize: widget.isOp ? 22 : 24,
                      color: widget.isOp ? AppTokens.bgOf(context) : AppTokens.inkOf(context),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class AmountKeypad extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const AmountKeypad({required this.value, required this.onChanged, super.key});

  static const _keys = [
    '7', '8', '9', '÷',
    '4', '5', '6', '×',
    '1', '2', '3', '−',
    'C', '0', '⌫', '+',
  ];

  bool _isOp(String c) => c == '+' || c == '−' || c == '×' || c == '÷';

  void _press(String key) {
    if (key == 'C') {
      onChanged('');
      return;
    }
    if (key == '⌫') {
      if (value.isNotEmpty) onChanged(value.substring(0, value.length - 1));
      return;
    }
    if (key == '=') {
      final res = evaluateCalcExpression(value);
      if (res != null) onChanged(res.toString());
      return;
    }
    if (_isOp(key)) {
      if (value.isEmpty) return;
      final last = value[value.length - 1];
      if (_isOp(last)) {
        onChanged(value.substring(0, value.length - 1) + key);
        return;
      }
      onChanged('$value$key');
      return;
    }
    if (value.isEmpty) {
      onChanged(key);
      return;
    }
    final lastSegment = _isOp(value[value.length - 1]) ? '' : value.split(RegExp(r'[+\-×÷]')).last;
    if (lastSegment == '0') {
      onChanged(value.substring(0, value.length - 1) + key);
      return;
    }
    if (value.length >= 24) return;
    onChanged('$value$key');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.05,
          children: _keys.map((key) {
            final isOp = _isOp(key);
            final isDelete = key == '⌫';
            final isClear = key == 'C';
            return Semantics(
              button: true,
              label: key,
              child: _CalcKey(
                label: key,
                isOp: isOp,
                isClear: isClear,
                isDelete: isDelete,
                onTap: () => _press(key),
              ),
            );
          }).toList(),
        ),
        SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: _CalcEqualButton(onTap: () => _press('=')),
        ),
      ],
    );
  }
}

class _CalcEqualButton extends StatefulWidget {
  final VoidCallback onTap;
  const _CalcEqualButton({required this.onTap});
  @override
  State<_CalcEqualButton> createState() => _CalcEqualButtonState();
}

class _CalcEqualButtonState extends State<_CalcEqualButton> {
  bool _pressed = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 70),
        curve: _oneUiCurve,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: _oneUiCurve,
          decoration: BoxDecoration(
            color: AppTokens.inkOf(context),
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              ...AppTokens.compactShadow,
              if (_pressed) const BoxShadow(color: Color(0x330A0A0A), blurRadius: 20, spreadRadius: 1),
            ],
          ),
          child: Center(
            child: Text(
              '=',
              style: TextStyle(
                fontFamily: AppTokens.font,
                fontWeight: FontWeight.w900,
                fontSize: 28,
                color: AppTokens.bgOf(context),
              ),
            ),
          ),
        ),
      ),
    );
  }
}