import 'package:flutter/foundation.dart';

import '../../core/database/database_helper.dart';
import '../../data/backup/backup_service.dart';

/// Wraps [BackupService] for UI loading state.
class BackupProvider extends ChangeNotifier {
  BackupProvider({DatabaseHelper? databaseHelper})
      : _service = BackupService(databaseHelper ?? DatabaseHelper.instance);

  final BackupService _service;

  bool _busy = false;
  bool get isBusy => _busy;

  /// Saves a backup under app documents (encrypted when [passphrase] is set);
  /// returns the absolute file path.
  Future<String> exportToDocumentsFile({String? passphrase}) async {
    _busy = true;
    notifyListeners();
    try {
      return await _service.exportToDocumentsFile(passphrase: passphrase);
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> importFromJsonString(
    String jsonString, {
    String? passphrase,
  }) async {
    _busy = true;
    notifyListeners();
    try {
      await _service.importFromJsonString(jsonString, passphrase: passphrase);
    } finally {
      _busy = false;
      notifyListeners();
    }
  }
}
