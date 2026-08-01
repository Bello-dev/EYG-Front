import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../trainning/model/training_models.dart';
import '../../../trainning/ui/module_content_preview.dart';
import '../../provider/admin_provider.dart';

/// Fetches signed module access and polls Bunny until the asset is READY.
class AdminModuleLivePreview extends ConsumerStatefulWidget {
  const AdminModuleLivePreview({
    super.key,
    required this.courseId,
    required this.module,
  });

  final String courseId;
  final ModuleModel module;

  @override
  ConsumerState<AdminModuleLivePreview> createState() =>
      _AdminModuleLivePreviewState();
}

class _AdminModuleLivePreviewState
    extends ConsumerState<AdminModuleLivePreview> {
  ModuleModel? _module;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _module = widget.module;
    Future.microtask(_refreshAccess);
  }

  @override
  void didUpdateWidget(covariant AdminModuleLivePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.module.id != widget.module.id ||
        oldWidget.module.assetStatus != widget.module.assetStatus) {
      _module = widget.module;
      Future.microtask(_refreshAccess);
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _refreshAccess() async {
    if (widget.module.type == 'TEXT_ARTICLE') return;

    try {
      final refreshed = await ref
          .read(adminRepositoryProvider)
          .refreshModuleAccess(
            courseId: widget.courseId,
            module: _module ?? widget.module,
          );
      if (!mounted) return;
      setState(() => _module = refreshed);
      _schedulePoll(refreshed);
    } catch (_) {
      if (!mounted) return;
      setState(() => _module = widget.module);
    }
  }

  void _schedulePoll(ModuleModel module) {
    _pollTimer?.cancel();
    if (module.type != 'VIDEO_MP4' || module.isAssetReady) {
      return;
    }
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _refreshAccess();
    });
  }

  @override
  Widget build(BuildContext context) => ModuleContentPreview(
    module: _module ?? widget.module,
    courseId: widget.courseId,
  );
}
