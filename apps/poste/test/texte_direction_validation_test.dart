import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Reprise sighcbg (R96) : dans un texte AFFICHÉ de validation ou d'arbitrage, la Direction est dite « Direction », ni « DAF » ni « DA ».
/// Ce qui NOMME le rôle (identifiant technique `daf`, libellé de rôle de la matrice, poste d'une étape de parcours, description de poste) reste.
/// La garde lit le source de la maquette, du poste et du domaine, hors commentaires.
void main() {
  const interdits = <String>[
    'DAF attendue',
    'validation DAF',
    'arbitrage DAF',
    'DAF arbitre',
    'la DAF ou l’administrateur',
    'la DAF ou l\\u2019',
    'Direction, la DAF',
    'Direction, à la DAF',
    'ou la DAF ne tranche',
    '(DAF ou Direction)',
    '(DAF / Direction)',
    'geste de la DAF',
    'accordés par la DAF',
    'que la DAF souhaite',
    'que la DAF lit',
    'la DA sur le bon',
    'le DAF alerté',
    'à la DAF de retirer',
    'magasinier, DAF,',
    'pharmacien et DAF',
  ];
  final interditsRegexp = <RegExp>[
    RegExp(r'[Vv]alidation DA(?![A-Za-z_])'),
  ];

  bool commentaire(String ligne) {
    final l = ligne.trimLeft();
    return l.startsWith('//') || l.startsWith('*') || l.startsWith('/*');
  }

  test('aucun texte affiché de validation ou d\'arbitrage ne dit « DAF » ou « DA » à la place de « Direction » (hors commentaires)', () {
    final racines = <String>['lib', '../../packages/domaine/lib', '../../prototype_html/assets/js'];
    final fautes = <String>[];
    var lus = 0;
    for (final r in racines) {
      for (final f in Directory(r).listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart') || f.path.endsWith('.js'))) {
        lus++;
        for (final ligne in f.readAsLinesSync()) {
          if (commentaire(ligne)) continue;
          for (final m in interdits) {
            if (ligne.contains(m)) fautes.add('${f.path.replaceAll('\\', '/')} : $m');
          }
          for (final re in interditsRegexp) {
            if (re.hasMatch(ligne)) fautes.add('${f.path.replaceAll('\\', '/')} : ${re.pattern}');
          }
        }
      }
    }
    expect(lus, greaterThan(300), reason: 'la garde doit lire la maquette, le poste et le domaine');
    expect(fautes.toSet().toList(), isEmpty);
  });
}
