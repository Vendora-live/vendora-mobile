import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'skeleton.dart';

/// Last item of a paged list while more pages exist. Building it requests the
/// next page ([onLoadMore]), so a first page shorter than the viewport still
/// fills up; after a failure it shows a retry button instead of looping.
class PagedFooter extends StatefulWidget {
  const PagedFooter({
    super.key,
    required this.onLoadMore,
    this.hasError = false,
  });

  final VoidCallback onLoadMore;
  final bool hasError;

  @override
  State<PagedFooter> createState() => _PagedFooterState();
}

class _PagedFooterState extends State<PagedFooter> {
  @override
  void initState() {
    super.initState();
    if (!widget.hasError) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onLoadMore();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.hasError) {
      return Center(
        child: TextButton.icon(
          key: const Key('paged.retry'),
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: widget.onLoadMore,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: Text('common.retry'.tr()),
        ),
      );
    }
    return const Skeleton(shape: SkeletonShape.listTile);
  }
}
