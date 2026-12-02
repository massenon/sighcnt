import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/core/donnees_navigation.dart';
import 'package:sigh_poste/core/navigation_bloc.dart';
import 'package:sigh_poste/core/navigation_specialites.dart';

/// LE BLOC, « PERSONNEL DE SOINS » ET « HOSPITALISÉS ET LITS » AU RUBAN (portage de SIGH-CBG, 29/11/2026) : seul le RATTACHEMENT change, identifiants et droits restent ceux de la matrice ;
/// les deux écrans du bloc reçoivent les droits de la consultation pré-anesthésique ; chaque adaptation est idempotente.
void main() {
  final brut = (jsonDecode(File('assets/donnees/manifeste.json').readAsStringSync()) as Map).cast<String, Object?>();
  final rbac = (jsonDecode(File('assets/donnees/rbac.json').readAsStringSync()) as Map).cast<String, Object?>();
  Map<String, Object?> adapte(Map<String, Object?> j) => NavigationBloc.adapterManifesteJson(NavigationSpecialites.adapterManifesteJson(j));
  final json = adapte(brut);
  final m = Manifeste.depuisJson(json);
  final matrice = NavigationBloc.adapterMatrice(NavigationSpecialites.adapterMatrice(MatriceDroits.depuisJson(rbac)));

  test('les deux écrans du bloc sont dans la rangée de la consultation pré-anesthésique, programmation avant, dossier après les check-listes', () {
    for (final id in [NavigationBloc.ecranProgrammation, NavigationBloc.ecranDossier]) {
      final e = m.ecran(id);
      expect(e, isNotNull, reason: id);
      expect(e!.module, 'M3');
      expect(m.rangeeDe(id)!.code, m.rangeeDe('m3-cpa')!.code);
      expect(e.domaine, m.ecran('m3-cpa')!.domaine);
    }
    final ecrans = m.rangeeDe('m3-cpa')!.ecrans;
    expect(ecrans.indexOf(NavigationBloc.ecranProgrammation), ecrans.indexOf('m3-cpa') - 1);
    expect(ecrans.indexOf(NavigationBloc.ecranDossier), ecrans.indexOf('m3-bloc-checklist') + 1);
  });

  test('les droits des deux écrans sont ceux de la consultation pré-anesthésique, rôle par rôle', () {
    for (final r in [for (final x in matrice.rolesBruts) '${x['id']}']) {
      for (final id in [NavigationBloc.ecranProgrammation, NavigationBloc.ecranDossier]) {
        expect(matrice.peutVoir(r, id), matrice.peutVoir(r, 'm3-cpa'), reason: '$r $id');
      }
    }
    expect(matrice.peutVoir('responsable_bloc', NavigationBloc.ecranProgrammation), isTrue);
    expect(matrice.peutVoir('caissier', NavigationBloc.ecranProgrammation), isFalse);
  });

  test('les gestes réservés du bloc sont dans la matrice : origine du manifeste, un rôle absent n’en a aucun', () {
    for (final e in gestesBlocDefaut.entries) {
      for (final r in [for (final x in matrice.rolesBruts) '${x['id']}']) {
        expect(matrice.droitGeste(r, e.key), e.value.contains(r), reason: '$r ${e.key}');
      }
    }
  });

  test('« Personnel de soins » : les prescripteurs et leur fiche quittent le ruban Système pour le ruban RH, droits et identifiants inchangés', () {
    final e = m.ecran(NavigationBloc.ecranSoignants)!;
    expect(e.domaine, NavigationBloc.domaineRubanRh);
    expect(m.rangeeDe(NavigationBloc.ecranSoignants)!.label, NavigationBloc.libelleRangeePersonnelSoins);
    final avant = Manifeste.depuisJson(brut);
    expect(avant.ecran(NavigationBloc.ecranSoignants)!.domaine, isNot(NavigationBloc.domaineRubanRh));
    // Le reste de « Sécurité & Utilisateurs » ne bouge pas.
    final m14 = m.rangees.where((r) => r.code == 'M14' && r.domaine != NavigationBloc.domaineRubanRh && !r.secondaire).first;
    expect(m14.ecrans, isNot(contains(NavigationBloc.ecranSoignants)));
    expect(m14.ecrans, isNotEmpty);
    final brutMatrice = MatriceDroits.depuisJson(rbac);
    for (final r in [for (final x in matrice.rolesBruts) '${x['id']}']) {
      expect(matrice.peutVoir(r, NavigationBloc.ecranSoignants), brutMatrice.peutVoir(r, NavigationBloc.ecranSoignants), reason: r);
    }
  });

  test('« Hospitalisés et lits » : cinq écrans passent au ruban Accueil, hub M3 et droits inchangés', () {
    for (final id in NavigationBloc.ecransHospitalises) {
      expect(m.ecran(id)!.domaine, NavigationBloc.domaineRubanAccueil, reason: id);
      expect(m.rangeeDe(id)!.label, NavigationBloc.libelleRangeeHospitalises, reason: id);
    }
    expect(m.ecran('m3-admissions')!.domaine, isNot(NavigationBloc.domaineRubanAccueil));
    final brutMatrice = MatriceDroits.depuisJson(rbac);
    for (final r in [for (final x in matrice.rolesBruts) '${x['id']}']) {
      for (final id in NavigationBloc.ecransHospitalises) {
        expect(matrice.peutVoir(r, id), brutMatrice.peutVoir(r, id), reason: '$r $id');
      }
    }
  });

  test('« Importation de données » : plus de méga-menu au ruban Système, UN lien du ruban Administration ouvre imp-accueil ; la rangée reste au manifeste pour le hub', () {
    final admin = m.ruban(matrice, 'admin', estMere: true);
    final systeme = admin.firstWhere((d) => d.nom == 'Système');
    final rangeeSysteme = systeme.rangees.firstWhere((r) => r.code == 'IMP');
    expect(rangeeSysteme.auRuban, isFalse, reason: 'la rangée à vingt-six écrans n’est plus dessinée au ruban');
    expect(rangeeSysteme.ecrans.length, greaterThan(20), reason: 'mais le hub et le plan du site la composent encore');
    final administration = admin.firstWhere((d) => d.nom == 'Administration');
    final lien = administration.rangees.where((r) => r.code == 'IMP' && r.auRuban).toList();
    expect(lien.length, 1);
    expect(lien.single.ecrans.map((e) => e.id), ['imp-accueil']);
    expect(lien.single.libellesRuban['imp-accueil'], 'Importation de données');
    // Aucune rangée de Système n'est dessinée pour un profil qui n'avait que l'importation : pas d'onglet vide (le ruban filtre par auRuban).
    for (final r in [for (final x in matrice.rolesBruts) '${x['id']}']) {
      for (final d in m.ruban(matrice, r, estMere: true)) {
        if (d.nom == 'Système') continue;
        expect(d.rangees.where((x) => x.code == 'IMP' && x.auRuban).length, lessThanOrEqualTo(1), reason: '$r ${d.nom}');
      }
    }
    expect(Manifeste.depuisJson(brut).ruban(MatriceDroits.depuisJson(rbac), 'admin', estMere: true).firstWhere((d) => d.nom == 'Système').rangees.firstWhere((r) => r.code == 'IMP').auRuban,
        isTrue, reason: 'avant l’adaptation, la rangée était au ruban');
  });

  test('l’adaptation est idempotente', () {
    expect(jsonEncode(adapte(json)), jsonEncode(json));
  });
}
