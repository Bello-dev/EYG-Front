import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/neo/neo.dart';
import '../../../core/network/api_exceptions.dart';
import '../model/report_model.dart';
import '../widgets/neo_report_body.dart';

class MyReportDetailView extends ConsumerStatefulWidget {
  const MyReportDetailView({super.key, required this.reportId});

  final String reportId;

  @override
  ConsumerState<MyReportDetailView> createState() => _MyReportDetailViewState();
}

class _MyReportDetailViewState extends ConsumerState<MyReportDetailView> {
  ReportModel? _report;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final report = await ref
          .read(reportRepositoryProvider)
          .getMyReport(widget.reportId);
      if (!mounted) return;
      setState(() {
        _report = report;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = _report;
    return NeoPageScaffold(
      eyebrow: context.tr('reporting.reports_title'),
      title: context.tr('reporting.report_detail_title'),
      navIndex: 1,
      onRefresh: _load,
      children: [
        if (_loading && report == null)
          NeoLoadingState(label: context.tr('reporting.report_loading'))
        else if (_error != null && report == null)
          NeoErrorState(message: _error!, onRetry: _load)
        else if (report != null)
          NeoReportBody(report: report),
      ],
    );
  }
}
