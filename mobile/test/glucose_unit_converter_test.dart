import 'package:flutter_test/flutter_test.dart';
import 'package:smart_diabetes_mobile/features/glucose/data/glucose_unit_converter.dart';

void main() {
  test('converts mmol/L readings to mg/dL for chart display', () {
    expect(GlucoseUnitConverter.toMgDl(5.5, 'MmolL'), closeTo(99.1, 0.1));
  });

  test('does not convert mg/dL readings a second time', () {
    expect(GlucoseUnitConverter.toMgDl(126, 'MgDl'), 126);
  });

  test('formats units using the reading unit', () {
    expect(GlucoseUnitConverter.label('MmolL'), 'mmol/L');
    expect(GlucoseUnitConverter.label('MgDl'), 'mg/dL');
  });
}
