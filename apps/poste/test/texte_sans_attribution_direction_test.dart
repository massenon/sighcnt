import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Reprise sighcbg (R85, BL point 14) : un texte affiché ne dit pas « confirmé par la Direction le JJ/MM » ni « arbitrage de la Direction du JJ/MM ».
/// La décision et sa date se retrouvent dans `docs/decisions/`, pas à l'écran. Les COMMENTAIRES du code gardent leurs sources. La garde lit le source des
/// écrans réglés par ce lot (calendrier fiscal, ORTB, précisions comptables, identité imprimée, rapprochement des centres).
void main() {
  const interdits = <String>[
    'confirmé par la Direction le 25/08/2026',
    'précision de la Direction du 20/08/2026',
    'arbitrages de la Direction des 20 et 25 août 2026',
    'Depuis l’arbitrage de la Direction du 31/08/2026',
    'ARRÊTÉ par la Direction le 01/09/2026',
    // Lot « textes Direction + date, suite » : écran de satisfaction, notes du calendrier fiscal, défauts des paramètres.
    'validé par la Direction le 01/09/2026',
    'Questionnaire validé par la Direction',
    'confirmée par la Direction le 25/08/2026',
    'non arrêtée (décision de la Direction du 09/11/2026)',
    'Défauts : décisions de la Direction du 09/11/2026',
  ];

  test('aucun libellé du poste ne porte une attribution « Direction + date » retirée par BL 14 (hors commentaires)', () {
    final fautes = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      for (final ligne in f.readAsLinesSync()) {
        final l = ligne.trimLeft();
        if (l.startsWith('//') || l.startsWith('*') || l.startsWith('/*')) continue;
        for (final m in interdits) {
          if (ligne.contains(m)) fautes.add('${f.path.replaceAll('\\', '/')} : $m');
        }
      }
    }
    expect(fautes, isEmpty);
  });

  test('ni les données semées du poste ni les textes du domaine ne portent ces attributions (hors commentaires)', () {
    final fautes = <String>[];
    final sources = <File>[
      ...Directory('assets/donnees/jeu').listSync().whereType<File>().where((f) => f.path.endsWith('.json')),
      ...Directory('../../packages/domaine/lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')),
    ];
    for (final f in sources) {
      final dart = f.path.endsWith('.dart');
      for (final ligne in f.readAsLinesSync()) {
        final l = ligne.trimLeft();
        if (dart && (l.startsWith('//') || l.startsWith('*') || l.startsWith('/*'))) continue;
        for (final m in interdits) {
          if (ligne.contains(m)) fautes.add('${f.path.replaceAll('\\', '/')} : $m');
        }
      }
    }
    expect(fautes.toSet().toList(), isEmpty);
  });
}
