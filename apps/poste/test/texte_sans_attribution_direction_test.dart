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
  ];

  test('aucun libellé du poste ne porte une attribution « Direction + date » retirée par BL 14', () {
    final fautes = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      final t = f.readAsStringSync();
      for (final m in interdits) {
        if (t.contains(m)) fautes.add('${f.path.replaceAll('\\', '/')} : $m');
      }
    }
    expect(fautes, isEmpty);
  });
}
