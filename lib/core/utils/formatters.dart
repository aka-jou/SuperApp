/// Utilidades de formato para valores monetarios en MXN.
class CurrencyFormatter {
  CurrencyFormatter._();

  /// Formato simple: `$150.00`
  static String mxn(double value) => '\$${value.toStringAsFixed(2)}';

  /// Con sufijo de moneda: `$150.00 MXN`
  static String mxnWithSuffix(double value) => '${mxn(value)} MXN';

  /// Diferencia con signo, útil para deltas: `-$25.00` / `+$10.00`
  static String mxnDelta(double value) {
    final sign = value >= 0 ? '+' : '-';
    return '$sign\$${value.abs().toStringAsFixed(2)}';
  }
}