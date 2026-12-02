import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_poste/core/donnees_navigation.dart';
import 'package:sigh_poste/donnees/magasin.dart';

/// Blocage « SIGH-CNT ne répond pas » (30/11/2026) : après la création de l'administrateur, la coque lisait les droits à chaud des centaines de fois par image (une alerte de stock par produit,
/// chaque lecture recomposant toute la matrice) et le fil de l'interface restait occupé des minutes. `aChaud` est désormais mémorisé, et se recalcule dès qu'une fiche de droits change.
final donnees = DonneesNavigation.depuisDossier();

Magasin avecFicheModule(bool actif) => Magasin({
      'modulesActifs': [
        {'id': 'M', 'module': 'M13', 'libelle': 'Administration', 'actif': actif}
      ]
    }, 'POSTE');

void main() {
  test('le même magasin, la même navigation : la superposition est calculée une seule fois', () {
    final m = avecFicheModule(false);
    final a = donnees.aChaud(m);
    expect(identical(donnees.aChaud(m), a), isTrue, reason: 'aucune recomposition de la matrice tant que rien n’a changé');
  });

  test('une fiche de droits modifiée est effective aussitôt (la mémoire se vide)', () {
    final m = avecFicheModule(false);
    expect(donnees.aChaud(m).matrice.peutVoir('admin', 'm13-courriers'), isFalse);
    m.collection('modulesActifs').mettreAJour('M', {'actif': true});
    expect(donnees.aChaud(m).matrice.peutVoir('admin', 'm13-courriers'), isTrue, reason: 'le module rouvert se voit sans redémarrage');
  });

  test('mille lectures de droits à chaud tiennent dans la seconde (avant : minutes sur le jeu complet)', () {
    final m = avecFicheModule(false);
    final t = Stopwatch()..start();
    for (var i = 0; i < 1000; i++) {
      donnees.aChaud(m).matrice.peutVoir('admin', 'm13-courriers');
    }
    expect(t.elapsedMilliseconds, lessThan(1000));
  });
}
