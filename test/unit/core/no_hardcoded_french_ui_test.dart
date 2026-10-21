import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('UI widgets do not contain hardcoded French labels', () {
    final roots = [Directory('lib/features'), Directory('lib/core')];
    final uiMarker = RegExp(
      r'\b(Text|label|title|subtitle|hint|message|tooltip|eyebrow|barrierLabel|showMaquetteToast)\b',
    );
    final frenchText = RegExp(
      r'''[À-ÿ]|\b(Aucun|Aucune|Ajouter|Annuler|Bénéficiaire|Chargement|Choisir|Cours|Équipe|Enregistrer|Envoyer|Examen|Fermer|Formation|Mentore|Modifier|Ouvrir|Profil|Progression|Rapport|Rechercher|Retour|Risque|Séance|Semaine|Supprimer|Télécharger|Téléphone|Toutes|Valider|Voir)\b''',
      caseSensitive: false,
    );
    final violations = <String>[];

    for (final root in roots) {
      for (final entity in root.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final lines = entity.readAsLinesSync();
        for (var index = 0; index < lines.length; index++) {
          final line = lines[index].trim();
          if (line.startsWith('//') || line.startsWith('///')) continue;
          if (!uiMarker.hasMatch(line) || !frenchText.hasMatch(line)) continue;
          if (line.contains('context.tr(') || line.contains('tr(\'')) continue;
          violations.add('${entity.path}:${index + 1}: ${lines[index].trim()}');
        }
      }
    }

    expect(
      violations,
      isEmpty,
      reason:
          'Move visible labels to assets/translations/en.json and fr.json:\n${violations.join('\n')}',
    );
  });
}
