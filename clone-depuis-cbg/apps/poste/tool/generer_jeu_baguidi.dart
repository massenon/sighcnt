// LE GÉNÉRATEUR DU JEU DE DÉMONSTRATION NASSIERA TOO (J12, Direction, 08/11/2026).
//
// Point d'entrée. Il tourne SOUS FLUTTER, pas sous `dart run` : le magasin du poste importe `package:flutter`, donc `dart:ui`, que la machine virtuelle
// Dart seule n'a pas. Depuis `apps/poste` :
//
//   flutter test tool/generer_jeu_baguidi.dart
//
// écrit un fichier JSON par collection dans `assets/donnees/jeu/` (variable d'environnement JEU_SORTIE pour un autre dossier). Voir `tool/README.md`.
// ATTENTION (08/12/2026) : dans ce dépôt, le jeu livré est MAINTENU et ne sort pas de ce générateur ; sans JEU_SORTIE, l'écriture est refusée
// (`GENERATEUR_AUTRE_INSTALLATION`, voir `refusAutreInstallation`).
//
// L'ORDRE DES ÉTAPES est celui des dépendances : le socle (référentiels), les personnes, la clinique (qui produit les patients), les RH et la paie, puis le
// stock, la caisse et la comptabilité (qui lisent tout ce qui précède). Chaque sous-lot ne touche QUE son fichier `module_*.dart`, déjà branché ici.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'jeu_baguidi/contexte.dart';
import 'jeu_baguidi/module_clinique.dart' as clinique;
import 'jeu_baguidi/module_rh_paie.dart' as rh_paie;
import 'jeu_baguidi/module_stock_finance.dart' as stock_finance;
import 'jeu_baguidi/personnes.dart' as personnes;
import 'jeu_baguidi/sans_prix.dart' as sans_prix;
import 'jeu_baguidi/socle.dart' as socle;
import 'jeu_baguidi/specialites.dart' as specialites;

/// Les étapes, dans l'ordre. Une étape est une fonction `generer(Contexte)` ; elle lit ce que les précédentes ont écrit.
final List<(String, void Function(Contexte))> etapes = [
  ('socle', socle.generer),
  ('personnes', personnes.generer),
  ('clinique', clinique.generer),
  ('specialites', specialites.generer),
  ('rh_paie', rh_paie.generer),
  ('stock_finance', stock_finance.generer),
  // DERNIÈRE étape : aucun prix de référentiel ne sort (décision de la Direction, 21/11/2026).
  ('sans_prix', sans_prix.generer),
];

/// Construit le jeu en mémoire : nom de fichier → contenu. Pure : ne touche pas au disque (hors lecture de la référence et du plan comptable).
Map<String, String> construireJeu({Contexte? contexte}) {
  final ctx = contexte ?? Contexte.demarrer();
  for (final (nom, etape) in etapes) {
    etape(ctx);
  }
  return ctx.sortie();
}

/// Écrit le jeu dans [dossier] (créé au besoin). Ne réécrit pas un fichier dont le contenu n'a pas changé. Rend le nombre de fichiers écrits.
int ecrireJeu(Map<String, String> fichiers, String dossier) {
  Directory(dossier).createSync(recursive: true);
  var ecrits = 0;
  for (final e in fichiers.entries) {
    final f = File('$dossier/${e.key}');
    if (f.existsSync() && f.readAsStringSync() == e.value) continue;
    f.writeAsStringSync(e.value);
    ecrits++;
  }
  return ecrits;
}

/// Le dossier du jeu livré avec le poste.
const dossierJeuLivre = 'assets/donnees/jeu';

/// Refus nommé (incident du 08/12/2026) : ce générateur n'écrit JAMAIS dans le jeu livré d'une installation dont l'identité n'est pas celle qu'il engendre.
/// Le jeu livré de ce dépôt est MAINTENU (sa propre grille, son plan comptable, ses banques, ses produits, ses rôles) : il ne sort pas de ce générateur, et le
/// relancer sans `JEU_SORTIE` l'écraserait. Règle : si [sortie] est le jeu livré et que la fiche d'identité qui s'y trouve diffère de celle que le générateur
/// écrirait, l'écriture est refusée ; `JEU_SORTIE` vers un dossier hors du dépôt reste permis (comparaison, essais).
String? refusAutreInstallation(Map<String, String> fichiers, String sortie) {
  final livre = Directory(dossierJeuLivre);
  final cible = Directory(sortie);
  if (!livre.existsSync() || !cible.existsSync()) return null;
  if (!FileSystemEntity.identicalSync(livre.path, cible.path)) return null;
  final identite = File('$dossierJeuLivre/identiteLegale.json');
  if (!identite.existsSync()) return null;
  if (identite.readAsStringSync() == fichiers['identiteLegale.json']) return null;
  return 'GENERATEUR_AUTRE_INSTALLATION — motif : le jeu livré de ce dépôt ($dossierJeuLivre) porte une autre identité que celle que ce générateur engendre ; '
      'il est maintenu à part et ce générateur l’écraserait. Geste : écrire ailleurs (JEU_SORTIE=<dossier hors du dépôt>) pour comparer, '
      'et modifier le jeu livré par des retouches ciblées.';
}

void main() {
  test('génère le jeu de démonstration Nassiera Too', () {
    final sortie = Platform.environment['JEU_SORTIE'] ?? dossierJeuLivre;
    final ctx = Contexte.demarrer();
    final fichiers = construireJeu(contexte: ctx);
    final refus = refusAutreInstallation(fichiers, sortie);
    if (refus != null) fail(refus);
    final ecrits = ecrireJeu(fichiers, sortie);
    final vides = fichiers.entries.where((e) => e.value == '[]\n').length;
    // ignore: avoid_print
    print([...ctx.notes, '${fichiers.length} fichiers dans $sortie ($ecrits réécrits, $vides collections vides)'].join('\n'));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
