import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

import '../../core/constants/design_constants.dart';
import '../../core/legal/legal_documents.dart';

/// Scrollable Markdown loaded from a bundled asset (Terms / Privacy).
class LegalDocumentScreen extends StatefulWidget {
  const LegalDocumentScreen({
    super.key,
    required this.title,
    required this.assetPath,
  });

  final String title;
  final String assetPath;

  @override
  State<LegalDocumentScreen> createState() => _LegalDocumentScreenState();
}

class _LegalDocumentScreenState extends State<LegalDocumentScreen> {
  late Future<String> _markdownFuture;

  @override
  void initState() {
    super.initState();
    _markdownFuture = rootBundle
        .loadString(widget.assetPath)
        .then(fillLegalUrls);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final baseStyle = Theme.of(context).textTheme.bodyMedium;

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(
        top: false,
        child: FutureBuilder<String>(
          future: _markdownFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError || snapshot.data == null) {
              return Center(
                child: Padding(
                  padding: DesignConstants.paddingLg,
                  child: Text(
                    'Could not load document.',
                    textAlign: TextAlign.center,
                    style: baseStyle?.copyWith(color: scheme.error),
                  ),
                ),
              );
            }

            return Markdown(
              padding: const EdgeInsets.fromLTRB(
                DesignConstants.spacingLg,
                DesignConstants.spacingMd,
                DesignConstants.spacingLg,
                DesignConstants.spacingXxl,
              ),
              selectable: true,
              onTapLink: (text, href, title) {
                final uri = href == null ? null : Uri.tryParse(href);
                if (uri != null) unawaited(launchInAppBrowser(uri));
              },
              data: snapshot.data!,
              styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context))
                  .copyWith(
                    h1: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    h2: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    h3: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    p: baseStyle?.copyWith(height: 1.45),
                    blockquote: baseStyle?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
                    blockquoteDecoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(color: scheme.primary, width: 4),
                      ),
                    ),
                  ),
            );
          },
        ),
      ),
    );
  }
}
