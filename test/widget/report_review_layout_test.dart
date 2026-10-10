import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:omundu/core/theme/app_theme.dart';
import 'package:omundu/features/reporting/widgets/report_review_layout.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const sizes = <String, Size>{
    'phone-narrow': Size(320, 640),
    'phone': Size(390, 844),
    'tablet': Size(768, 1024),
    'desktop': Size(1280, 800),
  };

  for (final entry in sizes.entries) {
    testWidgets('report reply layout fits ${entry.key}', (tester) async {
      await _pumpReport(tester, entry.value, textScale: 1);
      await _save(tester, '/tmp/omundu-report-${entry.key}.png');
      await _expectReadableActions(tester, entry.value.width);
    });

    testWidgets('report reply layout fits ${entry.key} with large text', (
      tester,
    ) async {
      await _pumpReport(tester, entry.value, textScale: 1.4);
      expect(tester.takeException(), isNull);
      final approve = tester.getSize(
        find.widgetWithText(FilledButton, 'Approuver'),
      );
      expect(approve.height, greaterThanOrEqualTo(48));
    });
  }
}

Future<void> _pumpReport(
  WidgetTester tester,
  Size size, {
  required double textScale,
}) async {
  await tester.binding.setSurfaceSize(size);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.binding.setSurfaceSize(null);
  });
  final reply = TextEditingController(
    text:
        'La séance de mercredi est bien notée. Merci de préciser l\'absence de la filleule de Bamenda avant vendredi.',
  );
  addTearDown(reply.dispose);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.lightTheme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: RepaintBoundary(
        key: const Key('shot'),
        child: Scaffold(
          backgroundColor: const Color(0xFFF7FBFE),
          appBar: AppBar(title: const Text('Rapport')),
          body: ReportMessagePage(
            children: [
              const Text(
                'Aminata Ngo Mbarga, mentor du secteur de Bafoussam',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              const Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('2026-10-05'),
                  ReportStatusChip(label: 'Validé', status: 'APPROVED'),
                ],
              ),
              const SizedBox(height: 16),
              const ReportInfoCard(
                title: 'Compte rendu',
                body:
                    'Trois séances cette semaine. Deux filleules présentes, une absente sans motif. Le trajet jusqu\'au centre a pris plus de temps à cause de la pluie.',
              ),
              const SizedBox(height: 16),
              const Text(
                'Filleules de la semaine',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              const ReportSessionLine(
                name: 'Béatrice Fotso, quartier Djeleng',
                status: 'Présente',
              ),
              const ReportSessionLine(
                name: 'Clarisse Mballa',
                status: 'Absente',
              ),
              const SizedBox(height: 8),
              const ReportInfoCard(
                title: 'Réponse reçue',
                subtitle: 'Par le chef de secteur Jordan',
                body:
                    'Merci pour le compte rendu. Confirme l\'absence de Clarisse et propose un rattrapage.',
                accent: Color(0xFF259F4A),
              ),
              const SizedBox(height: 12),
              const Text(
                'Le mentor voit déjà cette réponse. Modifiez-la si besoin, puis validez, rejetez ou laissez une mention.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reply,
                minLines: 3,
                maxLines: 6,
                decoration: InputDecoration(
                  labelText: 'Réponse',
                  hintText: 'Écrivez votre retour au mentor',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ReportDecisionActions(
                approveLabel: 'Approuver',
                rejectLabel: 'Rejeter',
                mentionLabel: 'Laisser une mention',
                onApprove: () {},
                onReject: () {},
                onMention: () {},
              ),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  expect(tester.takeException(), isNull);
}

Future<void> _expectReadableActions(WidgetTester tester, double width) async {
  final reading = tester.getSize(find.byKey(const Key('reading-width')));
  final approveFinder = find.widgetWithText(FilledButton, 'Approuver');
  final mentionFinder = find.widgetWithText(
    OutlinedButton,
    'Laisser une mention',
  );
  final approve = tester.getSize(approveFinder);
  final mention = tester.getSize(mentionFinder);
  final screen = MediaQuery.sizeOf(tester.element(approveFinder));
  expect(approve.width, greaterThan(80));
  expect(
    mention.width,
    greaterThan(approve.width * 1.4),
    reason:
        'approve=$approve mention=$mention screen=$screen reading=$reading requested=$width',
  );
}

Future<void> _save(WidgetTester tester, String path) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const Key('shot')),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}
