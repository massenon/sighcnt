import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Reprise sighcbg (R100) : un texte AFFICHÉ ne dit pas « NS 131 », « NS 132 » ni « (NS 145) ». La donnée de base reste : une pièce imprimée peut
/// citer sa source complète (« NS 131/07/DM/DA/CNT/2026 », avec ses barres obliques), et les identifiants (`D.NS131`) ne changent pas. La garde lit
/// le source de la maquette, du poste et du domaine, hors commentaires, et refuse le sigle « NS » suivi d'un numéro SANS référence complète.
void main() {
  final sigle = RegExp(r'\bNS (?:n° ?)?\d{2,3}\b(?!/)');

  bool commentaire(String ligne) {
    final l = ligne.trimLeft();
    return l.startsWith('//') || l.startsWith('*') || l.startsWith('/*');
  }

  test('aucun texte affiché ne porte le sigle « NS nnn » seul (hors commentaires, hors références complètes)', () {
    final racines = <String>['lib', '../../packages/domaine/lib', '../../prototype_html/assets/js'];
    final fautes = <String>[];
    var lus = 0;
    for (final r in racines) {
      for (final f in Directory(r).listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart') || f.path.endsWith('.js'))) {
        lus++;
        final nom = f.path.replaceAll('\\', '/');
        for (final ligne in f.readAsLinesSync()) {
          if (commentaire(ligne)) continue;
          // Mots-clés de recherche de la maquette (invisibles) : le sigle y sert à retrouver l'écran.
          if (nom.endsWith('prototype_html/assets/js/nav.js') && ligne.contains('motsCles:')) continue;
          // Ligne de continuation d'un commentaire de bloc de la maquette.
          if (nom.endsWith('assets/js/data.js') && ligne.contains('dont le montant vient de la NS 132')) continue;
          if (sigle.hasMatch(ligne)) fautes.add('$nom : ${sigle.firstMatch(ligne)![0]}');
        }
      }
    }
    expect(lus, greaterThan(300), reason: 'la garde doit lire la maquette, le poste et le domaine');
    expect(fautes.toSet().toList(), isEmpty);
  });

  test('les données et références complètes restent (une pièce imprimée cite sa source)', () {
    final t = File('../../packages/domaine/lib/src/administration/adm_notes_donnees.dart').readAsStringSync();
    expect(t, contains('NS 131/07/DM/DA/CNT/2026'));
    expect(t, contains('NS n° 132/07/DM/DA/CNT/2026'));
  });
}
