import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/core/demande_acces_poste.dart';
import 'package:sigh_poste/core/donnees_navigation.dart';
import 'package:sigh_poste/donnees/magasin.dart';

/// LES QUATRE RÔLES DE RESPONSABLE (parité avec SIGH-CBG, 29/11/2026) : `responsable_radiologie`, `sage_femme` (Responsable Maternité), `responsable_assurance`,
/// `responsable_bloc`. Identifiants techniques identiques à ceux de CBG ; chacun a sa fiche RBAC créée du jeu, son accueil, ses écrans (et seulement eux), ses gestes d'origine,
/// reste proposable à la demande d'accès, et AUCUNE personne ni aucun compte n'est créé d'office.
final donnees = DonneesNavigation.depuisDossier();
const roles = ['responsable_radiologie', 'sage_femme', 'responsable_assurance', 'responsable_bloc'];
const accueils = {
  'responsable_radiologie': 'dash-responsable-radiologie',
  'sage_femme': 'dash-sage-femme',
  'responsable_assurance': 'dash-responsable-assurance',
  'responsable_bloc': 'dash-responsable-bloc',
};
const libelles = {
  'responsable_radiologie': 'Responsable Radiologie',
  'sage_femme': 'Responsable Maternité (sage-femme)',
  'responsable_assurance': 'Responsable Assurance',
  'responsable_bloc': 'Responsable Bloc Opératoire',
};

Magasin poste() => Magasin.depuisDossier(['rbac', 'modulesActifs', 'rolesBase']);

void main() {
  test('chaque rôle existe à froid : fiche RBAC créée du jeu, fiche de base, libellé, accueil que le rôle voit', () {
    final livre = Magasin.depuisDossier(['rbac', 'rolesBase'], 'assets/donnees/jeu');
    for (final r in roles) {
      final fiche = livre.collection('rbac').toutes.where((f) => f['role'] == r).toList();
      expect(fiche, hasLength(1), reason: '$r : une fiche RBAC explicite (un rôle sans fiche aurait tous les droits)');
      expect(fiche.single['nouveau'], true, reason: r);
      expect(livre.collection('rolesBase').toutes.where((f) => f['id'] == r), hasLength(1), reason: r);
      expect(donnees.matrice.roleConnu(r), isTrue, reason: r);
      expect(donnees.matrice.libelle(r), libelles[r], reason: r);
      expect(donnees.matrice.accueil(r), accueils[r], reason: r);
      expect(donnees.matrice.peutVoir(r, accueils[r]!), isTrue, reason: '$r : l’accueil est un écran que le rôle voit');
    }
  });

  test('aucun des 22 rôles d’origine n’est retiré ni renommé ; 26 rôles au total', () {
    const origine = [
      'admin', 'direction', 'dm', 'da', 'medecin', 'infirmier', 'pharmacien', 'laborantin', 'stock', 'caissier', 'comptable', 'rh', 'reception', 'agentadmin', 'ambulancier',
      'aide_soignant', 'echographiste', 'surveillant', 'assistant_comptable', 'chirurgien', 'anesthesiste', 'aide_comptable'
    ];
    for (final r in origine) {
      expect(donnees.matrice.roleConnu(r), isTrue, reason: r);
    }
    expect(donnees.matrice.rolesBruts, hasLength(26));
  });

  test('la superposition à chaud ne change rien à froid, sauf la réouverture voulue des activités fermées à la maquette (matrice engendrée = fiche du jeu), pour les quatre rôles', () {
    final vive = donnees.aChaud(poste()).matrice;
    // Parité SIGH-CBG : le jeu livré ne ferme PAS la banque de sang ni les donneurs (le laboratoire les ouvre à ses rôles) ; la matrice engendrée l'a été avec ces deux activités FERMÉES
    // (`modulesActifs.reference.json`). La superposition à chaud les rouvre donc : seuls leurs écrans, et seulement eux, s'ajoutent.
    final fermeesALaReference = {
      for (final f in (jsonDecode(File('assets/donnees/modulesActifs.reference.json').readAsStringSync()) as List))
        if ((f as Map)['actif'] == false) ...((f['ecrans'] as List).map((e) => '$e'))
    };
    expect(fermeesALaReference, isNotEmpty);
    for (final r in roles) {
      final chaud = vive.ecransVisibles(r);
      final froid = donnees.matrice.ecransVisibles(r);
      expect(froid.difference(chaud), isEmpty, reason: '$r : rien ne se ferme à chaud');
      expect(chaud.difference(froid).difference(fermeesALaReference), isEmpty, reason: '$r : seuls les écrans des activités rouvertes sont ajoutés');
      for (final e in froid) {
        expect(vive.droit(r, e), donnees.matrice.droit(r, e), reason: '$r $e');
      }
    }
  });

  test('Responsable Bloc : le bloc en écriture sans archivage, dossiers et comptes rendus en lecture, rien de financier ni d’administration', () {
    final mat = donnees.aChaud(poste()).matrice;
    const r = 'responsable_bloc';
    final v = mat.ecransVisibles(r);
    for (final e in ['m3-bloc-checklist', 'm3-cpa', 'dash-responsable-bloc']) {
      expect(mat.peutVoir(r, e) && mat.peutEditer(r, e), isTrue, reason: 'écriture : $e');
      expect(mat.peutAnnuler(r, e), isFalse, reason: 'jamais d’archivage : $e');
    }
    for (final e in ['m3-bloc-cro', 'm3-cr-anesthesie', 'm3-stats-bloc', 'm1-patients', 'm1-patient-profil', 'm1-antecedents', 'm1-dossier-medical', 'm10-planning', 'adm-validations']) {
      expect(mat.peutVoir(r, e) && !mat.peutEditer(r, e), isTrue, reason: 'lecture seule : $e');
    }
    for (final e in ['m3-admissions', 'm3-soins', 'm3-sorties', 'm1-constantes', 'm2-prescriptions', 'm2-ordonnances', 'm5-resultats']) {
      expect(v.contains(e), isFalse, reason: 'fermé : $e');
    }
    const universels = {'m10-mes', 'm10-propositions-planning', 'm7-besoins', 'm10-planning'};
    for (final e in v.difference(universels)) {
      final mod = donnees.manifeste.ecran(e)?.module ?? '';
      expect(['M4', 'M6', 'M7', 'M8', 'M9', 'MECEF', 'M10', 'M11', 'M12', 'M14', 'CFG', 'IMP', 'MERE', 'RLS', 'GED', 'RAP'].contains(mod), isFalse, reason: 'hors périmètre : $e ($mod)');
    }
  });

  test('Responsable Radiologie : exécute l’imagerie sans prescrire ; Responsable Assurance : M9 sans archivage, M8 en lecture ; aucun accès croisé', () {
    final mat = donnees.aChaud(poste()).matrice;
    expect(mat.peutEditer('responsable_radiologie', 'm2-imagerie-demandes'), isTrue);
    expect(mat.peutVoir('responsable_radiologie', 'm2-ordonnances'), isFalse);
    expect(mat.peutVoir('responsable_radiologie', 'm8-caisse'), isFalse);
    for (final e in ['m9-assures', 'm9-compagnies', 'm9-relances', 'm9-creances']) {
      expect(mat.peutEditer('responsable_assurance', e), isTrue, reason: e);
      expect(mat.peutAnnuler('responsable_assurance', e), isFalse, reason: 'archiver en M9 est refusé : $e');
    }
    for (final e in ['m8-factures', 'm8-paiements']) {
      expect(mat.peutVoir('responsable_assurance', e) && !mat.peutEditer('responsable_assurance', e), isTrue, reason: 'M8 en lecture seule : $e');
    }
    for (final e in ['m1-dossier-medical', 'm5-resultats', 'm12-ecritures', 'm8-caisse']) {
      expect(mat.peutVoir('responsable_assurance', e), isFalse, reason: e);
    }
    // Responsable Maternité : M4 en écriture ; ni finance ni imagerie.
    expect(mat.peutEditer('sage_femme', 'm4-accouchements'), isTrue);
    expect(mat.peutVoir('sage_femme', 'm2-imagerie'), isFalse);
    expect(mat.peutVoir('sage_femme', 'm8-caisse'), isFalse);
  });

  test('gestes : chaque rôle entre dans l’origine des gestes de son métier ; aucun n’a l’appairage ni l’administration du système ; tous proposables à la demande d’accès', () {
    final mat = donnees.matrice;
    expect(mat.droitGeste('responsable_assurance', 'emettre_facture_tiers'), isTrue);
    expect(mat.droitGeste('responsable_radiologie', 'valider_famille_imagerie'), isTrue);
    expect(mat.droitGeste('responsable_bloc', 'valider_famille_checklists_bloc'), isTrue);
    for (final r in roles) {
      expect(mat.droitGeste(r, gesteGererAppairage), isFalse, reason: r);
      expect(mat.droitGeste(r, gesteSystemeAdministrer), isFalse, reason: r);
    }
    final proposes = ServiceDemandeAcces.rolesProposes(mat);
    for (final r in roles) {
      expect(proposes.map((x) => x.id), contains(r), reason: '$r : proposable à la demande d’accès et à l’appairage');
      expect(proposes.firstWhere((x) => x.id == r).libelle, libelles[r]);
    }
  });

  test('aucune personne, aucun compte, aucune affectation créés d’office pour ces rôles', () {
    for (final f in Directory('assets/donnees/jeu').listSync().whereType<File>()) {
      final nom = f.uri.pathSegments.last;
      if (['rbac.json', 'rolesBase.json'].contains(nom)) continue;
      final texte = f.readAsStringSync();
      for (final r in roles) {
        // « sage_femme » est aussi le code d'une FONCTION de la grille des primes et du personnel : ce n'est pas un compte.
        if (r == 'sage_femme') continue;
        expect(texte.contains('"$r"'), isFalse, reason: '$nom : aucun compte ni affectation du rôle $r');
      }
    }
  });
}
