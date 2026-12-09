// Money handling: whole minor units (cents/paise) in storage and ledger math.
//
// The database stores every amount as an INTEGER count of minor units, so
// sums, balance updates and comparisons are exact. Models and the UI still
// work in major units as a [double] (`12.34`); [toMinor] and [fromMinor]
// convert at the storage boundary, and [sumMoney] adds amounts without float
// drift. Every supported currency uses at most 2 decimal places.

/// Number of minor units in one major unit.
const int kMinorPerMajor = 100;

/// Converts a major-unit [value] (e.g. `12.34`) to minor units (`1234`).
///
/// Rounds half away from zero, so `19.99` (stored as 19.989999…) becomes
/// `1999`.
int toMinor(double value) => (value * kMinorPerMajor).round();

/// Converts stored minor units to a major-unit double for display.
///
/// Accepts a [num] because SQLite may hand back an integer-valued REAL.
double fromMinor(num minor) => minor.round() / kMinorPerMajor;

/// Sum of [values] computed in whole minor units, returned in major units.
double sumMoney(Iterable<double> values) =>
    fromMinor(values.fold<int>(0, (total, v) => total + toMinor(v)));

/// Rounds [value] to whole cents/paise.
double roundMoney(double value) => fromMinor(toMinor(value));
