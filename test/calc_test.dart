import 'package:flutter_test/flutter_test.dart';
import 'package:baytna/core/widgets/amount_keypad.dart';

void main() {
  test('evaluateCalcExpression integers only', () {
    expect(evaluateCalcExpression('100+50'), 150);
    expect(evaluateCalcExpression('100+50+25'), 175);
    expect(evaluateCalcExpression('1000-200'), 800);
    expect(evaluateCalcExpression('10×5'), 50);
    expect(evaluateCalcExpression('100÷4'), 25);
    expect(evaluateCalcExpression('100+50×2'), 200); // * first
    expect(evaluateCalcExpression('6000'), 6000);
    expect(evaluateCalcExpression('6000+50'), 6050);
    expect(evaluateCalcExpression(''), isNull);
    expect(evaluateCalcExpression('100+'), isNull);
    expect(evaluateCalcExpression('100÷0'), isNull);
  });

  test('6000 bug — must stay 6000 not 330', () {
    // كان يظهر 330 بسبب قسمة أو نقطتين — الآن يبقى صحيح
    final v = evaluateCalcExpression('6000')!;
    expect(v, 6000);
    expect(evaluateCalcExpression('6000+50'), 6050);
  });
}
