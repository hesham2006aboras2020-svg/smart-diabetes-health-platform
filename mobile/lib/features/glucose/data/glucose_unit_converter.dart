class GlucoseUnitConverter {
  const GlucoseUnitConverter._();

  static const mmolLToMgDl = 18.0182;

  static double toMgDl(double value, String unit) {
    return unit == 'MmolL' ? value * mmolLToMgDl : value;
  }

  static String label(String unit) => unit == 'MmolL' ? 'mmol/L' : 'mg/dL';
}
