// LE GÉNÉRATEUR DU JEU DE DÉMONSTRATION DE CNT (décision de l'utilisateur du 10/12/2026, GEN-JEU-1012).
//
// Point d'entrée. Il tourne SOUS FLUTTER (le domaine est lu comme par le poste), depuis `apps/poste` :
//
//   flutter test tool/generer_jeu_cnt.dart
//
// écrit le jeu dans `assets/donnees/jeu/` (variable d'environnement JEU_SORTIE pour un autre dossier). Il ne remplace PAS le générateur de l'autre installation
// (`tool/generer_jeu_baguidi.dart`), qui porte une autre identité et ne se lance JAMAIS dans ce dépôt.
//
// Il PART DU JEU DE CNT tel qu'il était livré le 10/12/2026 (copie figée : `tool/jeu_cnt/base/`, 175 fichiers : identité, référentiels, organigramme, plan
// comptable, rôles, tarifs de CNT), puis, dans l'ordre :
//   1. `ajouts_1012` : les décisions du 10/12/2026 (organigramme : PST011 à 3, sans le doublon PST017 ; comptes 401100, 706110, 706120, 706130 ; droits par défaut
//      `stock` → M9, `laborantin` → banque de sang et donneurs) ;
//   2. `demo_cnt` : quelques fiches FICTIVES pour les écrans récents, numérotées par les séries du domaine.
// Déterministe : aucune horloge, aucun hasard ; un fichier inchangé ressort octet pour octet ; deux exécutions produisent les mêmes octets.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'jeu_cnt/ajouts_1012.dart' as ajouts_1012;
import 'jeu_cnt/demo_cnt.dart' as demo_cnt;
import 'jeu_cnt/jeu.dart';

/// Les étapes, dans l'ordre.
final List<(String, void Function(JeuCnt))> etapesCnt = [
  ('ajouts_1012', ajouts_1012.appliquer),
  ('demo_cnt', demo_cnt.generer),
];

/// Construit le jeu en mémoire : nom de fichier → contenu. Ne lit que la base.
Map<String, String> construireJeuCnt({JeuCnt? jeu}) {
  final j = jeu ?? JeuCnt.lire();
  for (final (_, etape) in etapesCnt) {
    etape(j);
  }
  return j.sortie();
}

void main() {
  test('génère le jeu de démonstration de CNT', () {
    final sortie = Platform.environment['JEU_SORTIE'] ?? 'assets/donnees/jeu';
    final jeu = JeuCnt.lire();
    final fichiers = construireJeuCnt(jeu: jeu);
    final ecrits = ecrireJeuCnt(fichiers, sortie);
    // ignore: avoid_print
    print([...jeu.notes, '${fichiers.length} fichiers dans $sortie ($ecrits réécrits)'].join('\n'));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
