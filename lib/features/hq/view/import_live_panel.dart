import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

/// Counters are authoritative; only the visual insertion of new rows is paced.
class ImportLivePanel extends StatefulWidget {
  const ImportLivePanel({
    required this.job,
    required this.connected,
    super.key,
  });
  final Map<String, dynamic> job;
  final bool connected;

  @override
  State<ImportLivePanel> createState() => _ImportLivePanelState();
}

class _ImportLivePanelState extends State<ImportLivePanel> {
  final _rows = <Map<String, dynamic>>[];
  final _pending = <Map<String, dynamic>>[];
  Timer? _timer;

  List<Map<String, dynamic>> get _incoming =>
      (widget.job['recent'] as List? ?? [])
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList();

  @override
  void initState() {
    super.initState();
    _rows.addAll(_incoming);
  }

  @override
  void didUpdateWidget(covariant ImportLivePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final incoming = _incoming;
    final latest = {for (final row in incoming) row['number']: row};
    for (var i = 0; i < _rows.length; i++) {
      _rows[i] = latest[_rows[i]['number']] ?? _rows[i];
    }
    _rows.sort(
      (a, b) =>
          '${b['updated_at'] ?? ''}'.compareTo('${a['updated_at'] ?? ''}'),
    );
    // Keep the animation backlog bounded if a large batch arrives at once.
    _pending
      ..clear()
      ..addAll(
        incoming.reversed.where(
          (row) => !_rows.any((item) => item['number'] == row['number']),
        ),
      );
    if (_pending.isNotEmpty && _timer == null) {
      _timer = Timer.periodic(const Duration(milliseconds: 55), (_) {
        if (!mounted || _pending.isEmpty) {
          _timer?.cancel();
          _timer = null;
          return;
        }
        setState(() {
          _rows.insert(0, _pending.removeAt(0));
          if (_rows.length > 50) _rows.removeLast();
        });
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final job = widget.job;
    final total = (job['total'] as num? ?? 0).toInt();
    final processed = (job['processed'] as num? ?? 0).toInt();
    final invalid = (job['invalid'] as num? ?? 0).toInt();
    final failed = (job['failed'] as num? ?? 0).toInt();
    final status = '${job['status']}';
    final validating = ['UPLOADED', 'VALIDATING'].contains(status);
    if (validating || status == 'READY') {
      return Container(
        padding: const EdgeInsets.all(20),
        color: const Color(0xFFEAF2F8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr('field_import.verification_title'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text('${job['filename']}'),
            const SizedBox(height: 12),
            Text(
              context.tr(
                widget.connected
                    ? 'field_import.live'
                    : 'field_import.reconnecting',
              ),
            ),
            const SizedBox(height: 16),
            LinearProgressIndicator(value: validating ? null : 1, minHeight: 8),
            const SizedBox(height: 16),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Text(
                context.tr(
                  'field_import.checked_rows',
                  namedArgs: {'count': '$total'},
                ),
                key: ValueKey(total),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              context.tr(
                validating
                    ? 'field_import.verification_running'
                    : invalid == 0 && total > 0
                    ? 'field_import.verification_ok'
                    : 'field_import.verification_errors',
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 20,
              runSpacing: 8,
              children: [
                Text(
                  context.tr(
                    'field_import.valid_rows',
                    namedArgs: {'count': '${total - invalid}'},
                  ),
                ),
                Text(
                  context.tr(
                    'field_import.live_errors',
                    namedArgs: {'count': '$invalid'},
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(context.tr('field_import.verification_safe')),
          ],
        ),
      );
    }
    final progress = (processed / (total - invalid).clamp(1, 1000000000)).clamp(
      0.0,
      1.0,
    );
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF103E62), Color(0xFF176D91)],
            ),
          ),
          child: DefaultTextStyle(
            style: const TextStyle(color: Colors.white),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Icon(
                      widget.connected ? Icons.sensors : Icons.sync,
                      color: Colors.white,
                      size: 20,
                    ),
                    Text(
                      context.tr(
                        widget.connected
                            ? 'field_import.live'
                            : 'field_import.reconnecting',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  '${job['filename']}',
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr(
                    job['kind'] == 'MENTEE_ASSIGNMENT' && status == 'RUNNING'
                        ? 'field_import.mentee_running'
                        : 'field_import.status_$status',
                  ),
                ),
                const SizedBox(height: 20),
                TweenAnimationBuilder<double>(
                  tween: Tween(end: progress),
                  duration: Duration(milliseconds: reduceMotion ? 0 : 350),
                  builder: (context, value, _) => LinearProgressIndicator(
                    value: validating ? null : value,
                    minHeight: 10,
                    color: const Color(0xFF79DFC9),
                    backgroundColor: Colors.white24,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  validating
                      ? context.tr('field_import.validating_live')
                      : context.tr(
                          'field_import.live_progress',
                          namedArgs: {
                            'done': '$processed',
                            'total': '${total - invalid}',
                            'percent': '${(progress * 100).round()}',
                          },
                        ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 20,
                  runSpacing: 12,
                  children: [
                    Text(
                      context.tr(
                        'field_import.live_success',
                        namedArgs: {'count': '${processed - failed}'},
                      ),
                    ),
                    Text(
                      context.tr(
                        'field_import.live_errors',
                        namedArgs: {'count': '${failed + invalid}'},
                      ),
                    ),
                    Text(
                      context.tr(
                        'field_import.live_remaining',
                        namedArgs: {
                          'count':
                              '${(total - invalid - processed).clamp(0, total)}',
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          context.tr('field_import.activity_title'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 6),
        Text(context.tr('field_import.activity_help')),
        const SizedBox(height: 12),
        if (_rows.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(context.tr('field_import.activity_waiting')),
          ),
        for (final row in _rows)
          _ActivityRow(
            key: ValueKey(row['number']),
            row: row,
            reduceMotion: reduceMotion,
          ),
      ],
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({
    required this.row,
    required this.reduceMotion,
    super.key,
  });
  final Map<String, dynamic> row;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final failed = ['FAILED', 'INVALID'].contains(row['status']);
    final color = failed ? const Color(0xFFAF3D29) : const Color(0xFF177765);
    final data = row['data'] as Map? ?? {};
    final date = DateTime.tryParse('${row['updated_at']}')?.toLocal();
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: reduceMotion ? 0 : 260),
      builder: (context, value, child) => ClipRect(
        child: Align(
          heightFactor: value,
          child: Opacity(
            opacity: value,
            child: Transform.translate(
              offset: Offset(0, (1 - value) * -12),
              child: child,
            ),
          ),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.06),
          border: Border(left: BorderSide(color: color, width: 3)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              failed
                  ? Icons.error_outline
                  : row['status'] == 'DONE'
                  ? Icons.check_circle_outline
                  : Icons.pending_outlined,
              color: color,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '#${row['number']} · ${data['mentee_prenom'] ?? data['prenom'] ?? ''} ${data['mentee_nom'] ?? data['nom'] ?? ''}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    context.tr(
                      row['status'] == 'VALID'
                          ? 'field_import.processing_row'
                          : 'field_import.row_${row['status']}',
                    ),
                    style: TextStyle(color: color),
                  ),
                  if (row['user_id'] != null)
                    Text(
                      context.tr(
                        row['created_account'] == true
                            ? 'field_import.account_created'
                            : 'field_import.account_reused',
                      ),
                    ),
                  if (row['delivery_status'] != null)
                    Text(
                      context.tr('field_import.mail_${row['delivery_status']}'),
                    ),
                  if ('${row['error'] ?? ''}'.isNotEmpty)
                    Text('${row['error']}'),
                  if (date != null)
                    Text(
                      DateFormat.Hms(
                        context.locale.toLanguageTag(),
                      ).format(date),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
