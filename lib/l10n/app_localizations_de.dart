// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get drawerMoneyTitle => 'Finanzen';

  @override
  String get drawerTransfer => 'Umbuchung';

  @override
  String get drawerTransferHistory => 'Umbuchungsverlauf';

  @override
  String get drawerManageCategories => 'Kategorien verwalten';

  @override
  String get drawerAddAccount => 'Konto hinzufügen';

  @override
  String get drawerBudgets => 'Budgets';

  @override
  String get drawerDataTitle => 'Daten & Tools';

  @override
  String get drawerRecurring => 'Daueraufträge';

  @override
  String get drawerSettings => 'Einstellungen';

  @override
  String get drawerSecurityTitle => 'Sicherheit';

  @override
  String get drawerSetPin => 'App-PIN';

  @override
  String get drawerFooterTitle => 'Hilfe';

  @override
  String get drawerOnboarding => 'Einführung';

  @override
  String get drawerAbout => 'Über uns';

  @override
  String get drawerTermsConditions => 'Allgemeine Geschäftsbedingungen';

  @override
  String get drawerPrivacyPolicy => 'Datenschutzerklärung';

  @override
  String get drawerHeaderTitle => 'Ausgaben-Manager';

  @override
  String get drawerTotalBalanceLabel => 'Gesamtsaldo';

  @override
  String get aboutTitle => 'Über uns';

  @override
  String get aboutBody =>
      'Der Ausgaben-Manager speichert Ihre Ausgaben offline auf diesem Gerät. Sichern Sie Ihre Daten regelmäßig unter Einstellungen.';

  @override
  String get onboardingTitle => 'Willkommen';

  @override
  String get onboardingSubtitle =>
      'Ihre Ausgaben, Einnahmen und Schulden werden nur auf diesem Telefon gespeichert. Melden Sie sich zum Start einmal an; in der Cloud wird nur Ihr Basisprofil (Name, E-Mail und Foto) gespeichert.';

  @override
  String get onboardingNext => 'Weiter';

  @override
  String get onboardingStart => 'Loslegen';

  @override
  String get onboardingBack => 'Zurück';

  @override
  String get onboardingSlide1Bullet1 =>
      'Erfassen Sie Ausgaben und Einnahmen über mehrere Konten.';

  @override
  String get onboardingSlide1Bullet2 =>
      'Verwenden Sie Kategorien und Diagramme, um zu sehen, wohin Ihr Geld fließt.';

  @override
  String get onboardingSlide1Bullet3 =>
      'Verfolgen Sie informelle Schulden (IOUs) – wer wem Geld geliehen hat und was noch offen ist.';

  @override
  String get onboardingSlide1Bullet4 =>
      'Funktioniert nach der Anmeldung auch offline.';

  @override
  String get onboardingSlide2Title => 'Alles an einem Ort';

  @override
  String get onboardingSlide2Body =>
      'Passen Sie die App an Ihre tatsächliche Verwaltung von Bargeld, Karten und informellen Schulden an.';

  @override
  String get onboardingSlide2Bullet1 =>
      'Verschieben Sie Salden zwischen Konten mit Umbuchungen.';

  @override
  String get onboardingSlide2Bullet2 =>
      'Optionale Budgets pro Kategorie und Vorlagen für wiederkehrende Transaktionen.';

  @override
  String get onboardingSlide2Bullet3 =>
      'Fügen Sie Fotos von Quittungen zu Ausgaben hinzu, wenn Sie einen Nachweis benötigen.';

  @override
  String get onboardingSlide2Bullet4 =>
      'Erfassen Sie Schulden und Rückzahlungen, die mit einem Konto verknüpft sind.';

  @override
  String get onboardingSlide3Title => 'Ihre Daten gehören Ihnen';

  @override
  String get onboardingSlide3Body =>
      'Privacy-First-Design – exportieren Sie Ihre Daten jederzeit als Backup oder Tabelle.';

  @override
  String get onboardingSlide3Bullet1 =>
      'Aufzeichnungen verbleiben auf diesem Gerät, sofern Sie sie nicht exportieren.';

  @override
  String get onboardingSlide3Bullet2 =>
      'Sichern Sie Ihre Daten in den Einstellungen, wenn Sie bereit sind.';

  @override
  String get onboardingSlide3Bullet3 =>
      'Optionale App-PIN, damit nur Sie die App öffnen können.';

  @override
  String get onboardingSlide3Bullet4 =>
      'CSV-Export zur Analyse an anderer Stelle.';

  @override
  String get commonSkip => 'Überspringen';

  @override
  String get budgetsTitle => 'Budgets';

  @override
  String get budgetsMonthHint =>
      'Legen Sie optionale monatliche Limits pro Kategorie fest.';

  @override
  String get budgetsSave => 'Budgets speichern';

  @override
  String get recurringTitle => 'Daueraufträge';

  @override
  String get recurringSubtitle =>
      'Speichern Sie häufige Einträge und buchen Sie diese bei Fälligkeit. Aktivieren Sie wöchentliche Erinnerungen in den Einstellungen.';

  @override
  String get settingsRemindersTitle => 'Erinnerungen';

  @override
  String get settingsRemindersUnavailable =>
      'Lokale Erinnerungen sind auf Android- und iOS-Geräten verfügbar.';

  @override
  String get settingsRecurringReminderTitle =>
      'Wöchentliche wiederkehrende Erinnerung';

  @override
  String get settingsRecurringReminderSubtitle =>
      'Erinnerung, Daueraufträge zu überprüfen und bei Fälligkeit zu buchen.';

  @override
  String get settingsBackupReminderTitle => 'Wöchentliche Backup-Erinnerung';

  @override
  String get settingsBackupReminderSubtitle =>
      'Erinnerung, ein Backup in den Einstellungen zu exportieren.';

  @override
  String get settingsReminderPickWeekday => 'Tag';

  @override
  String get settingsReminderPermissionDenied =>
      'Für Erinnerungen ist die Benachrichtigungsberechtigung erforderlich.';

  @override
  String get recurringPostNow => 'Jetzt buchen';

  @override
  String get recurringAdd => 'Vorlage hinzufügen';

  @override
  String get recurringKindExpense => 'Ausgabe';

  @override
  String get recurringKindIncome => 'Einnahme';

  @override
  String get errorGoHome => 'Zum Startbildschirm';

  @override
  String get reportNetMonthlyTitle => 'Netto-Cashflow (Einnahmen − Ausgaben)';

  @override
  String get emptyUdharTitle => 'Noch keine Schulden';

  @override
  String get emptyUdharSubtitle =>
      'Tippen Sie auf +, um geliehenes oder verliehenes Geld zu erfassen.';

  @override
  String get commonGotIt => 'Verstanden';

  @override
  String get iouTipsTitle => 'Über Schulden (IOUs)';

  @override
  String get iouTipsBody =>
      '• Verfolgen Sie Kredite (man schuldet Ihnen) und Schulden (Sie schulden).\n• Die Summen oben zeigen ausstehende Beträge aus offenen Schulden.\n• Tippen Sie auf eine Zeile für Verlauf und Rückzahlungen.\n• Hinzufügen oder Ausgleichen aktualisiert das verknüpfte Kontoguthaben.';

  @override
  String get iouTipsHide => 'Ausblenden';

  @override
  String get iouTipsShowTooltip => 'Tipps anzeigen';

  @override
  String get loginTitle => 'Anmelden';

  @override
  String get loginRegisterTitle => 'Konto erstellen';

  @override
  String get loginSubtitle =>
      'Melden Sie sich an, um Ihr Profil sicher mit Firebase zu synchronisieren.';

  @override
  String get loginEmailLabel => 'E-Mail';

  @override
  String get loginPasswordLabel => 'Passwort';

  @override
  String get loginEmailInvalid => 'Geben Sie eine gültige E-Mail-Adresse ein.';

  @override
  String get loginPasswordTooShort =>
      'Das Passwort muss mindestens 6 Zeichen lang sein.';

  @override
  String get loginPrimarySignIn => 'Anmelden';

  @override
  String get loginPrimaryRegister => 'Konto erstellen';

  @override
  String get loginToggleToRegister => 'Konto benötigt? Registrieren';

  @override
  String get loginToggleToSignIn => 'Bereits ein Konto? Anmelden';

  @override
  String get loginGoogle => 'Mit Google fortfahren';

  @override
  String get loginErrorGeneric =>
      'Etwas ist schiefgelaufen. Versuchen Sie es erneut.';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileNotSignedIn => 'Nicht angemeldet.';

  @override
  String get profileNoDisplayName => 'Benutzer';

  @override
  String get profileUserIdLabel => 'Benutzer-ID';

  @override
  String get profileSignOut => 'Abmelden';

  @override
  String get drawerProfile => 'Profil';

  @override
  String get titleAddAccount => 'Konto hinzufügen';

  @override
  String get titleAddCategory => 'Kategorie hinzufügen';

  @override
  String get titleEditCategory => 'Kategorie bearbeiten';

  @override
  String get titleAddExpense => 'Ausgabe hinzufügen';

  @override
  String get titleEditExpense => 'Ausgabe bearbeiten';

  @override
  String get titleAddIncome => 'Einnahme hinzufügen';

  @override
  String get titleEditIncome => 'Einnahme bearbeiten';

  @override
  String get titleAddIou => 'Schulden hinzufügen';

  @override
  String get titleExpenses => 'Ausgaben';

  @override
  String get titleIncomes => 'Einnahmen';

  @override
  String get titleManageCategories => 'Kategorien verwalten';

  @override
  String get titleNotificationSettings => 'Erinnerungseinstellungen';

  @override
  String get titleAddTemplate => 'Vorlage hinzufügen';

  @override
  String get titleRemoveAds => 'Werbung entfernen';

  @override
  String get titleMonthlyReport => 'Monatsbericht';

  @override
  String get titleSelectLanguage => 'Sprache wählen';

  @override
  String get titleLanguageSettings => 'Spracheinstellungen';

  @override
  String get titleAppSecurityPin => 'Sicherheits-PIN';

  @override
  String get titleSettings => 'Einstellungen';

  @override
  String get titleTransferHistory => 'Umbuchungsverlauf';

  @override
  String get titleTransferBalance => 'Guthaben umbuchen';

  @override
  String get titleIouDetails => 'Schuldendetails';

  @override
  String get titleIouDebtTracker => 'Schuldenverwaltung';

  @override
  String get commonCancel => 'Abbrechen';

  @override
  String get commonDelete => 'Löschen';

  @override
  String get commonSave => 'Speichern';

  @override
  String get commonContinue => 'Fortfahren';

  @override
  String get commonAllow => 'Erlauben';

  @override
  String get notifDialogTitle => 'Benachrichtigungen aktivieren';

  @override
  String get notifDialogBody =>
      'Expense Manager benötigt die Berechtigung für Benachrichtigungen, um Ihnen tägliche Ausgabenerinnerungen, Budgetwarnungen und ausstehende Schuldenbenachrichtigungen zu senden. Dies hilft Ihnen, Ihre Finanzen im Blick zu behalten.';

  @override
  String get drawerRemoveAdsSubtitle => 'Einmaliger Kauf';

  @override
  String get drawerCheckUpdate => 'Auf Updates prüfen';

  @override
  String get drawerRateApp => 'App bewerten';

  @override
  String get selectLanguageWelcome => 'Willkommen beim Expense Manager';

  @override
  String get selectLanguageInstruction =>
      'Bitte wählen Sie Ihre bevorzugte Sprache aus, um fortzufahren.';

  @override
  String get navHome => 'Heim';

  @override
  String get navIncome => 'Einkommen';

  @override
  String get navExpenses => 'Kosten';

  @override
  String get navIous => 'Schuldscheine';

  @override
  String get navReports => 'Berichte';

  @override
  String get categoryFood => 'Essen';

  @override
  String get categoryTravel => 'Reisen';

  @override
  String get categoryRent => 'Mieten';

  @override
  String get categoryShopping => 'Einkaufen';

  @override
  String get categoryOther => 'Andere';

  @override
  String get accountTypeCash => 'Kasse';

  @override
  String get accountTypeBank => 'Bank';

  @override
  String get udharTypeLent => 'Fastenzeit (sie schulden dir etwas)';

  @override
  String get udharTypeBorrowed => 'Geliehen (du schuldest)';

  @override
  String get udharTypeReceivable => 'Forderungen';

  @override
  String get udharTypePayable => 'Zahlbar';

  @override
  String get udharStatusPending => 'Ausstehend';

  @override
  String get udharStatusPartial => 'Teilweise';

  @override
  String get udharStatusCompleted => 'Vollendet';

  @override
  String get frequencyMonthly => 'Monatlich';

  @override
  String get frequencyWeekly => 'Wöchentlich';

  @override
  String get homeTitle => 'Ausgabenbudget-Tracker';

  @override
  String get homeAccounts => 'Konten';

  @override
  String get homeAddAccount => 'KONTO HINZUFÜGEN';

  @override
  String get homeQuickActions => 'Schnelle Aktionen';

  @override
  String get homeThisMonth => 'Diesen Monat';

  @override
  String get homeSpent => 'Ausgegeben';

  @override
  String get homeEarned => 'Verdient';

  @override
  String get homeNetThisMonth => 'Netto diesen Monat';

  @override
  String get homeRenameAccount => 'Konto umbenennen';

  @override
  String get homeAddMoney => 'Geld hinzufügen';

  @override
  String get homeAccountName => 'Kontoname';

  @override
  String get homeAccountNameHint => 'z.B. HDFC-Bank';

  @override
  String homeAddBalanceTo(String accountName) {
    return 'Addieren Sie den Restbetrag zu$accountName';
  }

  @override
  String get homeAmount => 'Menge';

  @override
  String get settingsAppearance => 'Aussehen';

  @override
  String get settingsSystem => 'System';

  @override
  String get settingsLight => 'Licht';

  @override
  String get settingsDark => 'Dunkel';

  @override
  String get settingsNotificationSubtitle =>
      'Verwalten Sie alle Erinnerungen und Benachrichtigungen';

  @override
  String get settingsLanguageSubtitle =>
      'Ändern Sie die Anzeigesprache der App';

  @override
  String get settingsRegionSecurity => 'Region & Sicherheit';

  @override
  String get settingsCurrency => 'Währung';

  @override
  String get settingsRequirePin => 'PIN erforderlich';

  @override
  String get settingsRequirePinSubtitle =>
      'Sperrt beim Zurückkehren aus dem Hintergrund';

  @override
  String get settingsChangePin => 'PIN ändern';

  @override
  String get settingsChangePinSubtitle =>
      'Legen Sie eine neue PIN fest (erfordert aktivierte Sperre)';

  @override
  String get settingsTurnOffAppLock => 'App-Sperre deaktivieren?';

  @override
  String get settingsTurnOffAppLockConfirm =>
      'Die PIN wird aus dem sicheren Speicher entfernt.';

  @override
  String get settingsTurnOff => 'Ausschalten';

  @override
  String get settingsData => 'Daten';

  @override
  String get settingsBackupDescription =>
      'Das Backup enthält Konten, Kategorien, Ausgaben, Überweisungen, Einnahmen, Schuldscheine und Abrechnungen. Die Wiederherstellung ersetzt alles lokal.';

  @override
  String get settingsExportBackup => 'Backup exportieren';

  @override
  String get settingsExportBackupSubtitle =>
      'Speichert JSON im App-Ordner – Pfad kopieren oder über Dateien/Laufwerk hochladen';

  @override
  String get settingsExportCsv =>
      'CSV exportieren (Konten, Ausgaben, Einnahmen)';

  @override
  String get settingsExportCsvSubtitle =>
      'Drei durch Kommas getrennte Dateien in App-Dokumenten';

  @override
  String get settingsRestoreBackup => 'Aus Backup wiederherstellen';

  @override
  String get settingsRestoreBackupSubtitle =>
      'Wählen Sie Ihre Sicherungsdatei (JSON). Ersetzt lokale Daten';

  @override
  String get settingsBackupSaved => 'Sicherung gespeichert';

  @override
  String get settingsBackupSavedSubtitle =>
      'Die Datei befindet sich im App-Speicher. Kopieren Sie den Pfad unten, um ihn über Dateien, Google Drive hochzuladen oder manuell zu teilen.';

  @override
  String get settingsCopyPath => 'Pfad kopieren';

  @override
  String get settingsPathCopied => 'Pfad in die Zwischenablage kopiert';

  @override
  String settingsExportFailed(String error) {
    return 'Export fehlgeschlagen:$error';
  }

  @override
  String get settingsRestoreBackupTitle => 'Backup wiederherstellen?';

  @override
  String get settingsRestoreBackupConfirm =>
      'Dadurch werden ALLE Daten auf diesem Gerät durch die Sicherungsdatei ersetzt. Laufende Ausgaben, Konten, Schuldscheine und Einnahmen werden überschrieben. Dies kann nicht rückgängig gemacht werden.';

  @override
  String get settingsReplaceData => 'Daten ersetzen';

  @override
  String get settingsFilePickerUnavailable => 'Dateiauswahl nicht verfügbar.';

  @override
  String get settingsCouldNotReadFile => 'Datei konnte nicht gelesen werden';

  @override
  String get settingsBackupRestored => 'Sicherung wiederhergestellt';

  @override
  String get backupEncryptTitle => 'Sicherung mit Passphrase schützen?';

  @override
  String get backupEncryptBody =>
      'Die Sicherung wird verschlüsselt. Sie benötigen diese Passphrase zur Wiederherstellung. Wenn Sie sie vergessen, kann die Sicherung nicht wiederhergestellt werden.';

  @override
  String get backupPassphraseLabel => 'Passphrase';

  @override
  String get backupPassphraseConfirmLabel => 'Passphrase bestätigen';

  @override
  String backupPassphraseTooShort(int min) {
    return 'Verwenden Sie mindestens $min Zeichen.';
  }

  @override
  String get backupPassphraseMismatch =>
      'Die Passphrasen stimmen nicht überein.';

  @override
  String get backupEncryptAction => 'Verschlüsseln und speichern';

  @override
  String get backupSaveUnencrypted => 'Ohne Verschlüsselung speichern';

  @override
  String get backupEnterPassphraseTitle => 'Verschlüsselte Sicherung';

  @override
  String get backupEnterPassphraseBody =>
      'Geben Sie die Passphrase ein, die Sie beim Erstellen dieser Sicherung gewählt haben.';

  @override
  String get backupWrongPassphrase =>
      'Falsche Passphrase oder die Datei wurde verändert.';

  @override
  String get backupDecryptAction => 'Entsperren und wiederherstellen';

  @override
  String settingsInvalidBackup(String error) {
    return 'Ungültige Sicherung:$error';
  }

  @override
  String settingsRestoreFailed(String error) {
    return 'Wiederherstellung fehlgeschlagen:$error';
  }

  @override
  String get settingsCsvExportSaved => 'CSV-Export gespeichert';

  @override
  String get settingsThreeFilesSaved => 'Drei Dateien in App-Dokumenten:';

  @override
  String get settingsAccountsLabel => 'Konten:';

  @override
  String get settingsExpensesLabel => 'Kosten:';

  @override
  String get settingsIncomesLabel => 'Einkommen:';

  @override
  String settingsCsvExportFailed(String error) {
    return 'CSV-Export fehlgeschlagen:$error';
  }

  @override
  String get settingsPurchases => 'Einkäufe';

  @override
  String get settingsRestorePurchases => 'Einkäufe wiederherstellen';

  @override
  String get settingsAdsAlreadyRemoved => 'Anzeigen bereits entfernt';

  @override
  String get settingsRecoverAdFree =>
      'Erhalten Sie Ihren werbefreien Kauf zurück';

  @override
  String get settingsPurchaseRestored => 'Kauf wiederhergestellt!';

  @override
  String get settingsNoPurchaseFound => 'Kein vorheriger Kauf gefunden.';

  @override
  String get settingsWorking => 'Arbeiten…';

  @override
  String get listFilters => 'Filter';

  @override
  String get listDateRange => 'Datumsbereich';

  @override
  String get listAllDates => 'Alle Termine';

  @override
  String get listThisMonth => 'Diesen Monat';

  @override
  String get listLast30Days => 'Letzte 30 Tage';

  @override
  String get listAllCategories => 'Alle Kategorien';

  @override
  String get listAllAccounts => 'Alle Konten';

  @override
  String get listSortNewest => 'Datum · Neueste';

  @override
  String get listSortOldest => 'Datum · ältestes';

  @override
  String get listSortHigh => 'Betrag · hoch';

  @override
  String get listSortLow => 'Betrag · niedrig';

  @override
  String get listClearAll => 'Alles löschen';

  @override
  String get listApply => 'Anwenden';

  @override
  String get listClearFilters => 'Filter löschen';

  @override
  String get listDeleteIncomeTitle => 'Einkommen löschen';

  @override
  String get listDeleteExpenseTitle => 'Ausgabe löschen';

  @override
  String get listDeleteIncomeConfirm =>
      'Sind Sie sicher, dass Sie dieses Einkommen löschen möchten?';

  @override
  String get listDeleteExpenseConfirm =>
      'Sind Sie sicher, dass Sie diese Ausgabe löschen möchten?';

  @override
  String get listNoIncomesYet => 'Noch kein Einkommen';

  @override
  String get listNoExpensesYet => 'Noch keine Ausgaben';

  @override
  String get listTapToRecordIncome =>
      'Tippen Sie auf +, um das Einkommen aufzuzeichnen';

  @override
  String get listTapToRecordExpense =>
      'Tippen Sie auf +, um die Ausgaben zu erfassen';

  @override
  String get listIncomeDeleted => 'Einnahmen erfolgreich gelöscht';

  @override
  String get listExpenseDeleted => 'Ausgabe erfolgreich gelöscht';

  @override
  String get listIncomeDeleteFailed => 'Einkommen konnte nicht gelöscht werden';

  @override
  String get listExpenseDeleteFailed =>
      'Die Kosten konnten nicht gelöscht werden';

  @override
  String get formAmount => 'Menge';

  @override
  String get formEnterAmount => 'Bitte Betrag eingeben';

  @override
  String get formEnterValidAmount =>
      'Bitte geben Sie einen gültigen Betrag ein';

  @override
  String get formAttachReceipt => 'Quittung beifügen';

  @override
  String get formRemove => 'Entfernen';

  @override
  String formAttachImageError(String error) {
    return 'Bild konnte nicht angehängt werden:$error';
  }

  @override
  String get formSelectAccount => 'Bitte wählen Sie ein Konto aus';

  @override
  String get formSelectCategory => 'Bitte wählen Sie eine Kategorie aus';

  @override
  String get formExpenseUpdated => 'Ausgaben erfolgreich aktualisiert';

  @override
  String get formExpenseAdded => 'Ausgabe erfolgreich hinzugefügt';

  @override
  String get formExpenseUpdateFailed =>
      'Kosten konnten nicht aktualisiert werden';

  @override
  String get formExpenseAddFailed => 'Kosten konnten nicht hinzugefügt werden';

  @override
  String get formIncomeUpdated => 'Einkommen erfolgreich aktualisiert';

  @override
  String get formIncomeAdded => 'Einkommen erfolgreich hinzugefügt';

  @override
  String get formIncomeUpdateFailed =>
      'Das Einkommen konnte nicht aktualisiert werden';

  @override
  String get formIncomeAddFailed => 'Einkommen konnte nicht hinzugefügt werden';

  @override
  String get formCategory => 'Kategorie';

  @override
  String get formPaymentFrom => 'Zahlung von';

  @override
  String get formDepositTo => 'Einzahlung an';

  @override
  String get formDate => 'Datum';

  @override
  String get formNoteOptional => 'Hinweis (optional)';

  @override
  String get formAddNoteHint => 'Eine Notiz hinzufügen...';

  @override
  String get formUpdateExpense => 'Ausgaben aktualisieren';

  @override
  String get formSaveExpense => 'Kosten sparen';

  @override
  String get formUpdateIncome => 'Einkommen aktualisieren';

  @override
  String get formSaveIncome => 'Sparen Sie Einkommen';

  @override
  String get formDeleteExpenseTitle => 'Ausgabe löschen';

  @override
  String get formDeleteIncomeTitle => 'Einkommen löschen';

  @override
  String get formDeleteExpenseConfirm =>
      'Sind Sie sicher, dass Sie diese Ausgabe löschen möchten?';

  @override
  String get formDeleteIncomeConfirm =>
      'Sind Sie sicher, dass Sie dieses Einkommen löschen möchten?';

  @override
  String get formManage => 'Verwalten';

  @override
  String get transferSelectBoth => 'Bitte wählen Sie beide Konten aus';

  @override
  String get transferSameAccount =>
      'Eine Übertragung auf dasselbe Konto ist nicht möglich';

  @override
  String get transferSuccess => 'Übertragung erfolgreich abgeschlossen';

  @override
  String get transferFailed => 'Die Übertragung ist fehlgeschlagen';

  @override
  String get transferFromAccount => 'Vom Konto';

  @override
  String get transferToAccount => 'Zum Konto';

  @override
  String get transferButton => 'Überweisen';

  @override
  String get transferNoTransfersYet => 'Noch keine Überweisungen';

  @override
  String udharLentOn(String date) {
    return 'Verliehen am$date';
  }

  @override
  String udharBorrowedOn(String date) {
    return 'Ausgeliehen am$date';
  }

  @override
  String udharSettled(String amount) {
    return 'Abgerechnet:$amount';
  }

  @override
  String get udharPersonNameRequired =>
      'Bitte geben Sie den Namen der Person ein';

  @override
  String get udharPersonNameLabel => 'Personenname';

  @override
  String get udharEnterNameHint => 'Namen eingeben';

  @override
  String get udharMoneyGave => 'Geld, das du gegeben hast';

  @override
  String get udharMoneyTook => 'Geld, das du genommen hast';

  @override
  String get udharSaveIou => 'Sparen Sie Schuldscheine';

  @override
  String get udharSaved => 'Schuldschein gespeichert';

  @override
  String get udharAddSettlement => 'Siedlung hinzufügen';

  @override
  String get udharIouNotFound => 'Schuldschein nicht gefunden';

  @override
  String get udharTotalAmount => 'Gesamtbetrag';

  @override
  String get udharSettledLabel => 'Erledigt';

  @override
  String get udharPendingLabel => 'Ausstehend';

  @override
  String udharDetailDate(String date) {
    return 'Datum:$date';
  }

  @override
  String udharDetailNote(String note) {
    return 'Hinweis:$note';
  }

  @override
  String get udharSettlementHistory => 'Siedlungsgeschichte';

  @override
  String get udharNoSettlementsYet => 'Noch keine Siedlungen';

  @override
  String get reportTotalSpent => 'Gesamtausgaben';

  @override
  String get reportTotalEarned => 'Insgesamt verdient';

  @override
  String reportNetForYear(String year) {
    return 'Netto für$year';
  }

  @override
  String get reportIncomeVsExpensesByMonth =>
      'Einnahmen vs. Ausgaben pro Monat';

  @override
  String get reportNoExpenseData => 'Keine Spesendaten';

  @override
  String get reportExpensesByCategory => 'Ausgaben nach Kategorie';

  @override
  String get reportIouSummary => 'IOU-Zusammenfassung';

  @override
  String budgetsLimitLabel(String prefix) {
    return 'Limit ($prefix)';
  }

  @override
  String budgetsSpentProgress(String spent, String limit) {
    return '$spent/${limit}ausgegeben';
  }

  @override
  String get recurringPosted => 'Gepostet';

  @override
  String get recurringRemoved => 'ENTFERNT';

  @override
  String get recurringEnterValidAmount => 'Geben Sie einen gültigen Betrag ein';

  @override
  String get recurringSelectAccount => 'Wählen Sie ein Konto aus';

  @override
  String get recurringSelectCategory => 'Wählen Sie eine Kategorie aus';

  @override
  String get recurringEnterIncomeCategoryLabel =>
      'Geben Sie die Bezeichnung der Einkommenskategorie ein';

  @override
  String get recurringCategoryLabelHint =>
      'Kategoriebezeichnung (z. B. Gehalt)';

  @override
  String get recurringFrequency => 'Frequenz';

  @override
  String get recurringSaving => 'Sparen…';

  @override
  String get recurringSaveTemplate => 'Vorlage speichern';

  @override
  String get lockEnterDigits => 'Geben Sie mindestens 4 Ziffern ein';

  @override
  String get lockIncorrectPin => 'Falsche PIN';

  @override
  String get lockAppLocked => 'App gesperrt';

  @override
  String get lockEnterPinToContinue =>
      'Geben Sie Ihre PIN ein, um fortzufahren';

  @override
  String get lockUnlock => 'Entsperren';

  @override
  String lockAttemptsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'noch $count Versuche',
      one: 'noch 1 Versuch',
    );
    return 'Falsche PIN ($_temp0)';
  }

  @override
  String lockTooManyAttempts(String time) {
    return 'Zu viele falsche Versuche. Versuche es in $time erneut.';
  }

  @override
  String lockWait(String time) {
    return 'Warte $time';
  }

  @override
  String get pinAtLeast4Digits => 'Die PIN muss mindestens 4-stellig sein';

  @override
  String get pinDoNotMatch => 'PINs stimmen nicht überein';

  @override
  String get pinDescription =>
      'Wählen Sie eine numerische PIN (sicher auf dem Gerät gespeichert). Wird verwendet, wenn die App-Sperre aktiviert ist.';

  @override
  String get pinConfirmLabel => 'PIN bestätigen';

  @override
  String get pinSave => 'PIN speichern';

  @override
  String get pinSaving => 'Sparen…';

  @override
  String get pinLabel => 'STIFT';

  @override
  String get adsAdFree => 'Sie sind werbefrei!';

  @override
  String get adsHeroTitle => 'Genießen Sie ein werbefreies Erlebnis';

  @override
  String get adsHeroSubtitleActive =>
      'Vielen Dank für Ihre Unterstützung. Alle Anzeigen wurden endgültig entfernt.';

  @override
  String get adsHeroSubtitleOffer =>
      'Entfernen Sie alle Anzeigen mit einem einzigen einmaligen Kauf.';

  @override
  String get adsWhatYouGet => 'Was Sie bekommen';

  @override
  String get adsBenefitBanners => 'Keine Bannerwerbung';

  @override
  String get adsBenefitInterstitials => 'Keine Interstitial-Popups';

  @override
  String get adsBenefitAppOpen => 'Keine App-Open-Anzeigen';

  @override
  String get adsBenefitNative => 'Keine nativen Anzeigen in Listen';

  @override
  String get adsBenefitOneTime => 'Einmalkauf – einmal bezahlen, für immer';

  @override
  String get adsRestore => 'Vorherigen Kauf wiederherstellen';

  @override
  String get adsNoPurchaseFound => 'Kein vorheriger Kauf gefunden.';

  @override
  String get adsSuccessTitle => 'Alle Anzeigen wurden entfernt';

  @override
  String get adsSuccessBody =>
      'Ihr werbefreies Erlebnis ist aktiv. Dies gilt für Banner, Interstitials, native Anzeigen und App-Open-Anzeigen.';

  @override
  String get adsProcessing => 'Kauf wird bearbeitet…';

  @override
  String adsRemoveWithPrice(String price) {
    return 'Werbung entfernen –$price';
  }

  @override
  String get adsRemove => 'Werbung entfernen';

  @override
  String get adsPurchaseFailed => 'Der Kauf ist fehlgeschlagen.';

  @override
  String get listFrom => 'Aus';

  @override
  String get listTo => 'Zu';

  @override
  String get listAccountLabel => 'Konto';

  @override
  String get listSortLabel => 'Sortieren';

  @override
  String get listSearchHint => 'Suchen Sie nach Notizen, Kategorie, Menge ...';

  @override
  String get listNoIncomeMatches => 'Kein Einkommen entspricht Ihren Filtern';

  @override
  String get listNoIncomeToShow => 'Kein Einkommen nachweisbar';

  @override
  String get listNoExpenseMatches => 'Keine Ausgaben entsprechen Ihren Filtern';

  @override
  String get listNoExpenseToShow => 'Es sind keine Ausgaben vorzuweisen';

  @override
  String listDeleteIncomeConfirmDetail(String category) {
    return 'Diesen Einkommenseintrag „$category“ entfernen? Wenn durch die Löschung ein negativer Kontostand entstehen würde, wird die Löschung blockiert.';
  }

  @override
  String listDeleteExpenseConfirmDetail(String category) {
    return 'Diesen Aufwand von${category}entfernen? Der Betrag wird dem Konto wieder gutgeschrieben.';
  }

  @override
  String listDatesRangeSummary(String a, String b) {
    return 'Daten$a–$b';
  }

  @override
  String get udharToReceive => 'Empfangen';

  @override
  String get udharToReceiveSubtitle => 'Ihnen geschuldetes Geld';

  @override
  String get udharToPay => 'Zu bezahlen';

  @override
  String get udharToPaySubtitle => 'Geld, das du schuldest';

  @override
  String get udharOpenIous => 'Offene Schuldscheine';

  @override
  String get formCategoryHint => 'z.B. Gehalt, Freiberufler, Geschenk';

  @override
  String get formEnterCategory => 'Bitte Kategorie eingeben';

  @override
  String get formTypeLabel => 'Typ';

  @override
  String get udharLentLabel => 'Fastenzeit';

  @override
  String get udharBorrowedLabel => 'Entlehnt';

  @override
  String get commonAdd => 'Hinzufügen';

  @override
  String get accAddedSuccess => 'Konto erfolgreich hinzugefügt';

  @override
  String get accNameLabel => 'Kontoname';

  @override
  String get accNameHint => 'z.B. HDFC Bank, SBI Savings';

  @override
  String get accEnterName => 'Bitte geben Sie den Kontonamen ein';

  @override
  String get accTypeLabel => 'Kontotyp';

  @override
  String get accInitialBalance => 'Anfangssaldo';

  @override
  String get accEnterInitialBalance => 'Bitte geben Sie den Anfangssaldo ein';

  @override
  String get accEnterValidAmount => 'Bitte geben Sie einen gültigen Betrag ein';

  @override
  String get accCreateButton => 'Benutzerkonto erstellen';

  @override
  String get catUpdatedSuccess => 'Kategorie aktualisiert';

  @override
  String get catAddedSuccess => 'Kategorie erfolgreich hinzugefügt';

  @override
  String get catUpdateFailed => 'Kategorie konnte nicht aktualisiert werden';

  @override
  String get catAddFailed => 'Kategorie konnte nicht hinzugefügt werden';

  @override
  String get catNameLabel => 'Name';

  @override
  String get catNameHint => 'Kategoriename';

  @override
  String get catEnterName => 'Bitte geben Sie den Kategorienamen ein';

  @override
  String get catIconLabel => 'Symbol';

  @override
  String get catColorLabel => 'Farbe';

  @override
  String get catSaveButton => 'Kategorie speichern';

  @override
  String get commonEdit => 'Bearbeiten';

  @override
  String get catNoCategories => 'Keine Kategorien gefunden';

  @override
  String get catDeleteConfirmTitle => 'Kategorie löschen?';

  @override
  String get catDeleteBuiltInError =>
      'Integrierte Kategorien können nicht gelöscht werden.';

  @override
  String get catDeleteConfirmBody =>
      'Dies kann nicht rückgängig gemacht werden, wenn keine Ausgaben davon Gebrauch machen.';

  @override
  String get accountSwitchTitle => 'Daten eines anderen Kontos';

  @override
  String get accountSwitchBody =>
      'Auf diesem Gerät sind Ausgaben unter einem anderen Konto gespeichert. Wenn du dich mit diesem Konto anmeldest, werden sie von diesem Gerät gelöscht.';

  @override
  String get accountSwitchBackupAndContinue => 'Sichern und fortfahren';

  @override
  String get accountSwitchEraseAndContinue => 'Löschen und fortfahren';

  @override
  String get accountSwitchCancel => 'Abbrechen';

  @override
  String accountSwitchBackupSaved(String path) {
    return 'Sicherung gespeichert unter $path';
  }

  @override
  String get accountSwitchBackupFailed =>
      'Die Sicherung ist fehlgeschlagen, daher wurde nichts gelöscht. Bitte versuche es erneut.';

  @override
  String get notifPermissionTitle => 'Berechtigung erforderlich';

  @override
  String get notifPermissionBody =>
      'Bitte erteile in den Einstellungen die Benachrichtigungsberechtigung, um diese Erinnerung zu aktivieren.';

  @override
  String get notifOpenSettings => 'Einstellungen öffnen';

  @override
  String get notifUnavailable =>
      'Benachrichtigungen sind auf dieser Plattform nicht verfügbar.';

  @override
  String get notifSectionDaily => 'Tägliche Erinnerungen';

  @override
  String get notifSectionSmart => 'Intelligente Hinweise';

  @override
  String get notifMorningTitle => 'Morgenerinnerung';

  @override
  String get notifMorningSubtitle => 'Erfasse jeden Morgen deine Ausgaben';

  @override
  String get notifNightTitle => 'Abenderinnerung';

  @override
  String get notifNightSubtitle => 'Prüfe deine Tagesausgaben';

  @override
  String get notifIncomeTitle => 'Einnahmen-Erinnerung';

  @override
  String get notifIncomeSubtitle => 'Füge dein Gehalt am 1. jedes Monats hinzu';

  @override
  String get notifReportTitle => 'Berichtserinnerung';

  @override
  String notifReportSubtitle(int day) {
    return 'Sieh dir deinen Monatsbericht am $day. des Monats an';
  }

  @override
  String get notifWeeklyTitle => 'Wochenübersicht';

  @override
  String get notifWeeklySubtitle => 'Prüfe deine Wochenausgaben';

  @override
  String get notifRecurringTitle => 'Wiederkehrende Vorlagen';

  @override
  String get notifRecurringSubtitle =>
      'Wiederkehrende Ausgaben oder Einnahmen buchen';

  @override
  String get notifBackupTitle => 'Sicherungserinnerung';

  @override
  String get notifBackupSubtitle =>
      'Exportiere eine Sicherung, um deine Daten zu schützen';

  @override
  String get notifIouTitle => 'Erinnerung an offene Schulden';

  @override
  String get notifIouSubtitle =>
      'Begleiche, was du schuldest, und fordere Ausstehendes ein';

  @override
  String get notifBudgetTitle => 'Budget überschritten';

  @override
  String get notifBudgetSubtitle =>
      'Hinweis, wenn die Ausgaben das Budget überschreiten';

  @override
  String get notifInactivityTitle => 'Inaktivitätshinweis';

  @override
  String get notifInactivitySubtitle =>
      'Erinnere mich, wenn 2 Tage lang nichts erfasst wurde';

  @override
  String get profileDeleteAccount => 'Konto löschen';

  @override
  String get profileDeleteAccountBody =>
      'Möchtest du dein Konto wirklich löschen? Dein Cloud-Profil und deine Anmeldedaten werden dauerhaft gelöscht. Das Kassenbuch auf diesem Gerät bleibt erhalten.';

  @override
  String get profileDeletePermanently => 'Endgültig löschen';

  @override
  String get profileAccountDeleted => 'Konto erfolgreich gelöscht.';

  @override
  String get profileDeleteNeedsRecentLogin =>
      'Melde dich aus Sicherheitsgründen ab und wieder an, bevor du dein Konto löschst.';

  @override
  String profileDeleteFailed(String error) {
    return 'Konto konnte nicht gelöscht werden: $error';
  }

  @override
  String get tooltipMenu => 'Menü';

  @override
  String get tooltipVoiceAssistant => 'Sprachassistent';

  @override
  String get voiceParseAndGo => 'Auswerten und weiter';
}
