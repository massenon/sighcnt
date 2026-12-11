import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/kit/kit.dart';
import 'package:sigh_poste/modules/cfg/cfa_commun.dart';
import 'package:sigh_poste/modules/m14/commun_m14.dart' show libelleRole;

import 'aide_polices.dart';
import 'm14_aide.dart';

/// LE POSTE DES MÉDECINS GÉNÉRALISTES (décisions de l'utilisateur du 10/12/2026, cette installation seulement) : le poste « Médecin Généraliste » ajouté le matin (PST017) faisait
/// DOUBLON avec le poste existant « Médecins Généralistes » (PST011) ; il est retiré de la graine du jeu (graine non livrée : RG-14 ne la vise pas) et l'effectif de PST011 passe de
/// 2 à 3. Rôle `medecin` : mêmes droits que le médecin, aucun droit propre. La matrice des droits n'est pas modifiée.
void main() {
  setUpAll(() async {
    await chargerPolices();
    cfaPoserNavigation(donneesNav);
  });
  tearDown(ToastsSigh.viderPourTests);

  Magasin livre() => Magasin.depuisDossier(Magasin.collectionsDuJeu, 'assets/donnees/jeu');

  test('un seul poste de médecins généralistes (PST011), effectif 3, rôle médecin ; le doublon PST017 est retiré de la graine', () {
    final m = livre();
    expect(m.collection('postes').toutes.where((x) => x['id'] == 'PST017'), isEmpty, reason: 'doublon retiré de la graine du jeu (décision du 10/12/2026)');
    expect(m.collection('postes').actives.where((x) => x['poste'] == 'Médecin Généraliste'), isEmpty);
    final p = m.collection('postes').actives.singleWhere((x) => x['poste'] == 'Médecins Généralistes');
    expect(p['id'], 'PST011');
    expect(p['effectif'], 3, reason: 'effectif passé de 2 à 3 (décision du 10/12/2026)');
    expect(p['role'], 'medecin');
    expect(p['parentId'], 'PST001');
    // Mêmes droits que le médecin : le poste ne porte aucun droit, il nomme le rôle.
    expect(p.keys.where((k) => k.toLowerCase().contains('droit')), isEmpty);
  });

  casM14('« Poste → rôle → accès » montre les Médecins Généralistes avec le rôle Médecin et les mêmes modules que le médecin', (t) async {
    final m = livre();
    await ouvrirM14(t, m, 'cfg-organisation');
    await toucherM14(t, find.text('Poste → rôle → accès').first);
    expect(find.text('Médecins Généralistes'), findsWidgets);
    expect(find.text('Médecin Généraliste'), findsNothing, reason: 'le doublon n’existe plus');
    // Le badge du rôle : celui du médecin, une fois par poste rattaché au rôle `medecin`.
    final n = m.collection('postes').actives.where((x) => x['role'] == 'medecin').length;
    expect(n, greaterThanOrEqualTo(1));
    expect(find.widgetWithText(BadgeSigh, libelleRole(m, 'medecin')), findsNWidgets(n));
    expect(cfaModulesDuRole(m, donneesNav, 'medecin'), isNotEmpty);
  });
}
