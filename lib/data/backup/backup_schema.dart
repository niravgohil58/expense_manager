/// JSON backup format version (increment when fields/tables change).
const int kBackupSchemaVersion = 3;

/// First backup version whose money values are integer minor units.
///
/// Older backups hold decimal amounts (`12.34`) and are converted on import.
const int kBackupMinorUnitsSince = 3;

const String kBackupAppId = 'expense_app';
