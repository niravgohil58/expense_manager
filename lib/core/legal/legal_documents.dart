import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

/// The legal pages hosted on Blogger. The same text is bundled under
/// `assets/legal/` and shown when the web page cannot be reached.
enum LegalDocument {
  privacy(
    'https://ng-expensetracker.blogspot.com/p/privacy-policy.html',
    '/privacy',
  ),
  terms(
    'https://ng-expensetracker.blogspot.com/p/terms-and-conditions.html',
    '/terms',
  ),
  // Offline, account deletion is section 7 of the bundled privacy policy.
  deleteAccount(
    'https://ng-expensetracker.blogspot.com/p/delete-account.html',
    '/privacy',
  );

  const LegalDocument(this.url, this.offlineRoute);

  /// Public web address, also used in the Play Console.
  final String url;

  /// In-app route that shows the bundled copy.
  final String offlineRoute;
}

/// Replaces the `{{PRIVACY_URL}}`-style placeholders in the bundled
/// Markdown with the real web addresses.
String fillLegalUrls(String markdown) => markdown
    .replaceAll('{{PRIVACY_URL}}', LegalDocument.privacy.url)
    .replaceAll('{{TERMS_URL}}', LegalDocument.terms.url)
    .replaceAll('{{DELETE_URL}}', LegalDocument.deleteAccount.url);

/// Whether [uri] answers within a few seconds.
Future<bool> isUrlReachable(Uri uri) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
  try {
    final request = await client
        .headUrl(uri)
        .timeout(const Duration(seconds: 4));
    final response = await request.close().timeout(const Duration(seconds: 4));
    await response.drain<void>();
    return response.statusCode < 400;
  } on Exception catch (e) {
    debugPrint('[Legal] $uri not reachable: $e');
    return false;
  } finally {
    client.close(force: true);
  }
}

/// Opens [uri] in an in-app browser tab (Custom Tabs / Safari view).
Future<bool> launchInAppBrowser(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
  } on Exception catch (e) {
    debugPrint('[Legal] could not open $uri: $e');
    return false;
  }
}

/// Opens the web version of [doc]; without internet (or if no browser can
/// open it) shows the copy bundled in the app instead, so onboarding and
/// login never get stuck.
Future<void> openLegalDocument(
  BuildContext context,
  LegalDocument doc, {
  Future<bool> Function(Uri) isReachable = isUrlReachable,
  Future<bool> Function(Uri) launch = launchInAppBrowser,
}) async {
  final router = GoRouter.of(context);
  final uri = Uri.parse(doc.url);
  if (await isReachable(uri) && await launch(uri)) return;
  unawaited(router.push(doc.offlineRoute));
}
