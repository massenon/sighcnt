// Le vidage du jeu de démonstration ne touche JAMAIS la configuration de l'organisation de la clinique (portage de SIGH-CBG, 29/11/2026) : les spécialités (et le méga-menu « Spécialités »
// qu'elles engendrent), les chambres et les lits survivent au vidage de l'activité, comme les collections essentielles.
// Cause du défaut d'origine : `specialites` (avec `chambres` et `lits`) était classée « activité » (absente de `cfbEssentielles`) : le vidage l'effaçait avec le jeu.
import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart' show cfbConfigurationOrganisation, cfbEssentielles, specModule, specRangeeLibelle;
import 'package:sigh_poste/core/donnees_navigation.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/modules/cfg/cfb_systeme.dart';

/// Le jeu de DÉMONSTRATION complet : l'action « VIDER l'activité » se joue sur un jeu qui porte de l'activité (le jeu livré n'en porte plus, Direction, 30/11/2026).
Magasin livre() => Magasin.depuisDossier(Magasin.collectionsDuJeu, 'test/fixtures/jeu_demo');

/// Le méga-menu « Spécialités » tel que le ruban le dessine pour un administrateur : libellés des écrans de la rangée.
List<String> menuSpecialites(Magasin m) {
  final nav = DonneesNavigation.depuisDossier().aChaud(m);
  final ruban = nav.manifeste.ruban(nav.matrice, 'admin', estMere: false);
  return [
    for (final d in ruban)
      for (final r in d.rangees.where((r) => r.code == specModule && r.label == specRangeeLibelle)) ...r.ecrans.map((e) => e.label)
  ];
}

void main() {
  test('les spécialités, les chambres et les lits sont de la configuration : conservés ; l\'activité ne l\'est pas', () {
    expect(cfbConfigurationOrganisation, containsAll(['specialites', 'chambres', 'lits']));
    for (final n in ['specialites', 'chambres', 'lits', 'secteurs', 'modulesActifs', 'rbac']) {
      expect(cfbCollectionsConservees(), contains(n), reason: n);
    }
    for (final n in cfbEssentielles) {
      expect(cfbCollectionsConservees(), contains(n), reason: 'essentielle : $n');
    }
    final activite = cfbNomsCollections().where((x) => !cfbCollectionsConservees().contains(x)).toSet();
    expect(activite.intersection({'specialites', 'chambres', 'lits', 'secteurs', 'modulesActifs', 'rbac'}), isEmpty);
    expect(activite, containsAll(['patients', 'consultations', 'factures']));
  });

  test('VIDER l\'activité : les spécialités (livrées ou créées après la livraison), les chambres, les lits et le méga-menu « Spécialités » restent ; l\'activité est vidée', () {
    final m = livre();
    final creee = m.collection('specialites').inserer({'code': 'dermatologie', 'libelle': 'Dermatologie', 'statut': 'actif', 'ordre': 99, 'modele': {'version': 1, 'sections': []}}, prefixe: 'SPE');
    final id = '${creee.fiche['id']}';
    final avant = m.collection('specialites').actives.map((f) => f['id']).toList();
    expect(avant, contains(id));
    final chambres = m.collection('chambres').toutes.length;
    final lits = m.collection('lits').toutes.length;
    final menuAvant = menuSpecialites(m);
    expect(avant.length, greaterThan(5));
    expect(menuAvant, isNotEmpty);
    expect(m.collection('consultations').toutes, isNotEmpty, reason: 'le jeu de démonstration porte de l\'activité');

    cfbViderActivite(m, 'Mise en production');

    expect(m.collection('specialites').actives.map((f) => f['id']), containsAll(avant));
    expect(m.collection('specialites').toutes.where((f) => f['statut'] == 'archive'), isEmpty);
    expect(m.collection('chambres').toutes.length, chambres);
    expect(m.collection('lits').toutes.length, lits);
    expect(menuSpecialites(m), containsAll(menuAvant));
    expect(menuSpecialites(m).any((l) => l.contains('Dermatologie')), isTrue);
    expect(m.collection('consultations').actives, isEmpty);
    expect(m.collection('patients').actives, isEmpty);
  });
}
