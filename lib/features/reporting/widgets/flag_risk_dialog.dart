import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/service_locator.dart';
import '../../../core/layout/responsive.dart';
import '../../../core/network/api_exceptions.dart';

Future<bool> showFlagRiskDialog({
  required BuildContext context,
  required WidgetRef ref,
  required String menteeId,
  required String menteeName,
}) async {
  var riskType = 'ABSENTEEISM';
  var severity = 'MEDIUM';
  final detailsController = TextEditingController();
  var saving = false;
  String? error;

  final saved = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) {
        final wide = !dialogContext.isCompactWidth;
        return Dialog(
          insetPadding: EdgeInsets.symmetric(
            horizontal: wide ? 32 : 16,
            vertical: 24,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 480,
              maxHeight: dialogContext.screenHeight * 0.9,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    tr(
                      'admin.flag_risk_title',
                      namedArgs: {'name': menteeName},
                    ),
                    style: Theme.of(dialogContext).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    key: ValueKey(riskType),
                    initialValue: riskType,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: tr('admin.flag_risk_type'),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'ABSENTEEISM',
                        child: Text(tr('admin.risk_absenteeism')),
                      ),
                      DropdownMenuItem(
                        value: 'DROPOUT',
                        child: Text(tr('admin.risk_dropout')),
                      ),
                      DropdownMenuItem(
                        value: 'GPS_MISMATCH',
                        child: Text(tr('admin.risk_gps_mismatch')),
                      ),
                    ],
                    onChanged: saving
                        ? null
                        : (value) {
                            if (value != null) {
                              setDialogState(() => riskType = value);
                            }
                          },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: ValueKey(severity),
                    initialValue: severity,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: tr('admin.flag_risk_severity'),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'LOW',
                        child: Text(tr('admin.severity_low')),
                      ),
                      DropdownMenuItem(
                        value: 'MEDIUM',
                        child: Text(tr('admin.severity_medium')),
                      ),
                      DropdownMenuItem(
                        value: 'HIGH',
                        child: Text(tr('admin.severity_high')),
                      ),
                      DropdownMenuItem(
                        value: 'CRITICAL',
                        child: Text(tr('admin.severity_critical')),
                      ),
                    ],
                    onChanged: saving
                        ? null
                        : (value) {
                            if (value != null) {
                              setDialogState(() => severity = value);
                            }
                          },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: detailsController,
                    minLines: 3,
                    maxLines: 5,
                    decoration: InputDecoration(
                      labelText: tr('admin.flag_risk_details'),
                      alignLabelWithHint: true,
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(dialogContext).colorScheme.error,
                        height: 1.35,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: saving
                        ? null
                        : () async {
                            setDialogState(() {
                              saving = true;
                              error = null;
                            });
                            try {
                              await ref
                                  .read(reportRepositoryProvider)
                                  .flagRisk(
                                    menteeId: menteeId,
                                    riskType: riskType,
                                    severity: severity,
                                    details: detailsController.text,
                                  );
                              if (dialogContext.mounted) {
                                Navigator.pop(dialogContext, true);
                              }
                            } on ApiException catch (exception) {
                              setDialogState(() {
                                saving = false;
                                error = exception.message;
                              });
                            } catch (exception) {
                              setDialogState(() {
                                saving = false;
                                error = exception.toString();
                              });
                            }
                          },
                    child: Text(
                      saving
                          ? tr('admin.flag_risk_sending')
                          : tr('admin.flag_risk'),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  TextButton(
                    onPressed: saving
                        ? null
                        : () => Navigator.pop(dialogContext, false),
                    child: Text(tr('common.cancel')),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
  detailsController.dispose();
  return saved == true;
}
