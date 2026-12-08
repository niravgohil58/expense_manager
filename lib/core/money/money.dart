/// Rounds [value] to whole cents/paise.
///
/// Amounts are stored as SQLite REAL. Rounding every balance write keeps
/// binary floating-point error (0.1 + 0.2 = 0.30000000000000004) from
/// accumulating across thousands of ledger updates. Every supported currency
/// uses at most 2 decimal places.
double roundMoney(double value) => (value * 100).roundToDouble() / 100;
