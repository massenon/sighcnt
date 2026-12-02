import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/core/donnees_navigation.dart';
import 'package:sigh_poste/core/navigation_specialites.dart';

/// LE RUBAN « HOSPITALISATION » (portage de SIGH-CBG, 29/11/2026) : Spécialités, Médecine du travail, Hospitalisation (M3) et Maternité, Naissances & Décès (M4) quittent « Soins » ; le Laboratoire
/// (M5) y reste. Seul le rattachement visuel change : identifiants, droits et manifeste engendré restent ceux d'avant. Le ruban suit les DROITS des rôles.
void main() {
  const nom = NavigationSpecialites.nomRubanServicesCliniquesParDefaut;
  final brut = (jsonDecode(File('assets/donnees/manifeste.json').readAsStringSync()) as Map).cast<String, Object?>();
  final rbac = (jsonDecode(File('assets/donnees/rbac.json').readAsStringSync()) as Map).cast<String, Object?>();
  final apres = Manifeste.depuisJson(NavigationSpecialites.adapterManifesteJson(brut));
  // AVANT : le même manifeste dont les rangées sont restées dans « Soins » (état antérieur), pour comparer écran par écran.
  final avantM = Manifeste.depuisJson(_sansDeplacement(brut));
  final matrice = NavigationSpecialites.adapterMatrice(MatriceDroits.depuisJson(rbac));
  final roles = [for (final r in matrice.rolesBruts) '${r['id']}'];
  final cles = [
    for (final l in NavigationSpecialites.rangeesServicesCliniques) '${NavigationSpecialites.moduleRangeesServicesCliniques}|$l',
    'M3|Hospitalisation',
    'M4|Maternité, Naissances & Décès',
  ];
  String cle(RangeeRuban r) => '${r.code}|${r.label}';

  test('le nom du ruban est UN SEUL réglage : « Hospitalisation », lu dans NavigationSpecialites ; renommer suit partout', () {
    expect(nom, 'Hospitalisation');
    final autre = Manifeste.depuisJson(NavigationSpecialites.adapterManifesteJson(brut, nomRuban: 'Pôle clinique'));
    expect(autre.domaines.map((d) => d.nom), contains('Pôle clinique'));
    expect(autre.domaines.map((d) => d.nom), isNot(contains(nom)));
    expect(autre.rangees.where((r) => r.domaine == 'Pôle clinique' && !r.alias).map((r) => '${r.code}|${r.label}').toList(), cles);
    // Le réglage n'est défini qu'à un endroit du poste.
    final lib = Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'));
    final definitions = [for (final f in lib) if (f.readAsStringSync().contains('nomRubanServicesCliniquesParDefaut =')) f.path.replaceAll(r'\', '/')];
    expect(definitions, ['lib/core/navigation_specialites.dart']);
  });

  test('les sections déplacées quittent « Soins » : domaine inséré après Soins, rangées dans l\'ordre du méga-menu, identifiants inchangés', () {
    final noms = apres.domaines.map((d) => d.nom).toList();
    expect(noms.indexOf(nom), noms.indexOf('Soins') + 1);
    final rangees = apres.rangees.where((r) => r.domaine == nom).toList();
    expect([for (final r in rangees) '${r.code}|${r.label}'], cles);
    expect(apres.rangees.where((r) => r.domaine == 'Soins' && cles.contains('${r.code}|${r.label}')), isEmpty);
    // Le Laboratoire reste dans « Soins » avec tous ses écrans.
    final labo = apres.rangees.firstWhere((r) => r.domaine == 'Soins' && r.code == 'M5');
    expect(labo.ecrans, avantM.rangees.firstWhere((r) => r.code == 'M5').ecrans);
    expect(apres.tousLesEcrans.where((e) => e.module == 'M5').every((e) => e.domaine == 'Soins'), isTrue);
    // Les écrans des rangées d'avant (M3, M4) sont les mêmes, dans le même ordre ; seuls le domaine et le fil d'Ariane changent.
    for (final r in rangees.where((r) => r.code == 'M3' || r.code == 'M4')) {
      expect(r.ecrans, avantM.rangees.firstWhere((x) => x.code == r.code && x.label == r.label).ecrans, reason: r.label);
    }
    for (final e in apres.tousLesEcrans.where((e) => cles.contains('${e.module}|${e.moduleLabel}'))) {
      expect(e.domaine, nom, reason: e.id);
    }
    // Aucun écran de CNT n'est perdu ni inventé hors des quatre écrans ajoutés.
    final ajoutes = {'m2-specialites', 'm2-mdt-visites', 'm2-mdt-entreprises', 'm2-mdt-conventions'};
    expect(apres.tousLesEcrans.map((e) => e.id).toSet().difference(ajoutes), brut_ids(brut));
    // Le manifeste engendré n'est pas modifié ; l'adaptation est idempotente.
    expect(((brut['modules'] as List).cast<Map>()).where((m) => m['code'] == 'M3').single['domaine'], 'Soins');
    expect(NavigationSpecialites.adapterManifesteJson(NavigationSpecialites.adapterManifesteJson(brut)), NavigationSpecialites.adapterManifesteJson(brut));
  });

  test('les rangées « Spécialités » et « Médecine du travail » portent les écrans demandés', () {
    final mdt = apres.rangees.firstWhere((r) => r.domaine == nom && r.label == 'Médecine du travail');
    expect([for (final id in mdt.ecrans) apres.ecran(id)!.label], ['Visites de médecine du travail', 'Entreprises clientes et salariés', 'Conventions de visites']);
    expect(apres.rangees.firstWhere((r) => r.domaine == nom && r.label == 'Spécialités').ecrans, ['m2-specialites']);
    final m3 = apres.rangees.firstWhere((r) => r.domaine == nom && r.code == 'M3');
    expect(m3.ecrans, isNotEmpty);
  });

  test('RBAC : pour CHAQUE rôle, les écrans déplacés visibles sont exactement ceux de la matrice ; le ruban n\'apparaît que s\'il en voit un', () {
    var avecRuban = 0, sansRuban = 0;
    for (final role in roles) {
      for (final mere in [false, true]) {
        final rApres = apres.ruban(matrice, role, estMere: mere);
        final rAvant = avantM.ruban(matrice, role, estMere: mere);
        for (final c in cles) {
          final b = {for (final d in rApres.where((d) => d.nom == nom)) for (final r in d.rangees.where((r) => cle(r) == c)) ...r.ecrans.map((e) => e.id)};
          final attendus = {for (final r in apres.rangees.where((r) => r.domaine == nom && '${r.code}|${r.label}' == c)) for (final id in r.ecrans) if (matrice.peutVoir(role, id)) id};
          expect(b, attendus, reason: '$role / $c');
          // Les rangées d'avant (M3, M4) se voient comme avant le déplacement.
          if (c.startsWith('M3|') || c.startsWith('M4|')) {
            final a = {for (final d in rAvant.where((d) => d.nom == 'Soins')) for (final r in d.rangees.where((r) => cle(r) == c)) ...r.ecrans.map((e) => e.id)};
            expect(b, a, reason: '$role / $c (avant le déplacement)');
          }
        }
        final domaine = rApres.where((d) => d.nom == nom).firstOrNull;
        if (domaine != null) {
          expect(domaine.rangees, isNotEmpty);
          for (final r in domaine.rangees) {
            expect(r.ecrans, isNotEmpty, reason: '$role / ${r.code}');
          }
        }
        final aUnEcran = [for (final r in apres.rangees.where((r) => r.domaine == nom)) for (final id in r.ecrans) matrice.peutVoir(role, id)].any((v) => v);
        expect(domaine != null, aUnEcran, reason: '$role : le ruban paraît si et seulement si un écran déplacé est visible');
        if (!mere) domaine != null ? avecRuban++ : sansRuban++;
      }
    }
    expect(avecRuban, greaterThan(0));
    expect(sansRuban, greaterThan(0), reason: 'au moins un rôle sans aucun écran clinique ne voit pas le ruban');
  });

  test('les spécialités engendrées par des fiches entrent dans la rangée « Spécialités » du ruban Hospitalisation, jamais dans « Soins »', () {
    final nav = DonneesNavigation.depuisDossier().avecSpecialites([
      {'code': 'cardiologie', 'libelle': 'Cardiologie', 'statut': 'actif'}
    ]);
    final ruban = nav.manifeste.ruban(nav.matrice, 'admin', estMere: false);
    final dans = {for (final d in ruban) d.nom: [for (final r in d.rangees.where((r) => r.label == 'Spécialités')) ...r.ecrans.map((e) => e.id)]};
    expect(dans[nom], containsAll(['m2-specialites', 'spec-cardiologie']));
    expect(dans['Soins'] ?? const [], isEmpty);
    expect(nav.manifeste.ecran('spec-cardiologie')!.domaine, nom);
    expect(nav.manifeste.rangees.where((r) => r.label == 'Spécialités' && r.domaine == 'Soins'), isEmpty, reason: 'aucune rangée orpheline dans Soins');
  });

  test('les droits des quatre écrans ajoutés sont dérivés de leur modèle, rôle par rôle, et suivent une décision à chaud (jamais un droit resté)', () {
    for (final e in NavigationSpecialites.modelesDroits.entries) {
      for (final role in roles) {
        final modele = matrice.droit(role, e.value);
        final d = matrice.droit(role, e.key);
        if (!modele.voir) {
          expect(d.voir, isFalse, reason: '${e.key} / $role : aucun écran à un rôle qui n\'a pas son modèle');
        } else if (e.key == 'm2-specialites' && NavigationSpecialites.rolesRepertoireEnLectureSeule.contains(role)) {
          expect([d.voir, d.editer, d.annuler], [true, false, false], reason: role);
        } else {
          expect(d, modele, reason: '${e.key} / $role');
        }
      }
    }
  });
}

Set<String> brut_ids(Map<String, Object?> brut) => {for (final e in (brut['ecrans'] as List)) '${(e as Map)['id']}'};

/// Le manifeste tel qu'il était servi AVANT le déplacement : on remet les rangées et leurs écrans dans « Soins » (état antérieur), domaine inséré retiré, sans les quatre écrans ajoutés.
Map<String, Object?> _sansDeplacement(Map<String, Object?> brut) {
  final a = NavigationSpecialites.adapterManifesteJson(brut);
  const nom = NavigationSpecialites.nomRubanServicesCliniquesParDefaut;
  const ajoutes = {'m2-specialites', 'm2-mdt-visites', 'm2-mdt-entreprises', 'm2-mdt-conventions'};
  Map<String, Object?> c(Object? m) => {...(m as Map).cast<String, Object?>()};
  return {
    ...a,
    'domaines': [for (final d in (a['domaines'] as List)) if ((d as Map)['nom'] != nom) d],
    'modules': [
      for (final m in (a['modules'] as List))
        if (!((m as Map)['code'] == 'M2' && NavigationSpecialites.rangeesServicesCliniques.contains(m['label']))) c(m)..['domaine'] = m['domaine'] == nom ? 'Soins' : m['domaine']
    ],
    'ecrans': [for (final e in (a['ecrans'] as List)) if (!ajoutes.contains((e as Map)['id'])) c(e)..['domaine'] = e['domaine'] == nom ? 'Soins' : e['domaine']],
  };
}
