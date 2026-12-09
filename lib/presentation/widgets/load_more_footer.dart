import 'package:flutter/material.dart';

/// Spinner row at the end of a paged list.
///
/// A lazy list only builds this row once it scrolls near the end, so building
/// it is the cue to fetch the next page: [onVisible] runs once per instance.
/// Give each page a distinct key (for example the loaded row count) so the
/// next page's footer fires again.
class LoadMoreFooter extends StatefulWidget {
  const LoadMoreFooter({super.key, required this.onVisible});

  final VoidCallback onVisible;

  @override
  State<LoadMoreFooter> createState() => _LoadMoreFooterState();
}

class _LoadMoreFooterState extends State<LoadMoreFooter> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onVisible();
    });
  }

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}
