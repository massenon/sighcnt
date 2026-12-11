import 'package:flutter_test/flutter_test.dart';

/// Raison de l'écart de CNT : le jeu LIVRÉ de CNT ne porte aucune donnée de démonstration (décision de la Direction : jeu sans patients, personnel, factures ni prestataires fictifs), et
/// certaines fiches de configuration propres à la clinique d'origine (rôles rouverts, CNSS-VERS, exercices, grille des primes…) n'y sont pas. Un test qui s'appuie sur ces données est mis
/// de côté ICI, avec cette raison écrite, jusqu'à ce qu'un jeu de démonstration propre à CNT existe : il n'est ni supprimé ni affaibli.
const raisonSansDemoCnt =
    'Jeu livré de CNT sans démonstration (décision de la Direction) : ce test s’appuie sur des données de démonstration ou de configuration de la clinique d’origine, absentes du jeu de CNT. À réécrire sur un jeu de démonstration propre à CNT.';

/// À poser en tête du corps d'un test : le marque « ignoré » avec sa raison et rend `true` (le test s'arrête là : `if (sansDemoCnt()) return;`).
bool sansDemoCnt([String? raison]) {
  markTestSkipped(raison ?? raisonSansDemoCnt);
  return true;
}
