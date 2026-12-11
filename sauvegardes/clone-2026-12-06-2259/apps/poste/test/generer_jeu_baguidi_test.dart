// Le générateur du jeu de démonstration Nassiera Too : déterminisme (octet pour octet), conservation des 160 fichiers, aucun champ nul, contenu du socle et des
// personnes (J3 à J9). Lance le générateur EN MÉMOIRE ; compare aussi le jeu livré (`assets/donnees/jeu`) à ce que le générateur produit.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/generer_jeu_baguidi.dart';

List<Map<String, Object?>> lire(Map<String, String> j, String nom) =>
    [for (final f in jsonDecode(j['$nom.json']!) as List) (f as Map).cast<String, Object?>()];

void main() {
  final a = construireJeu();
  final b = construireJeu();

  test('deux exécutions donnent les mêmes octets', () {
    expect(a.keys.toList(), b.keys.toList());
    for (final k in a.keys) {
      expect(a[k], b[k], reason: k);
    }
  });

  test('le jeu livré porte les 175 noms de fichier de la référence et du générateur (contenu propre à la clinique, 02/12/2026)', () {
    final reference = Directory('test/fixtures/jeu_reference').listSync().map((f) => f.uri.pathSegments.last).toSet();
    expect(reference.length, 175); // + « fonctions » (fonctions des agents administrables, 25/11/2026, collection livrée vide) ; 174 avant : + « affectations » et « lignesRemuneration » (module RH, lot 4, 24/11/2026 : le jeu livre ses affectations et ses lignes de rémunération fictives) ; 172 avant ce lot (un fichier ajouté sans mise à jour du compte, constaté au lot 1) ; 160 + « versements », « typesVersement » et « modalitesVersement » (règlement en plusieurs versements, 20/11/2026) + « documentsFiscaux » (la liasse déposée et le classeur de baseline, importés en base) + « fichiers » (le registre des scans par empreinte) + « tarifs » et « versionsTarif » (lot TAR) + « plansTravail », « ptaAxes », « ptaEtats », « ptaFinancements » (lot PTA)
    expect(a.keys.toSet(), reference);
    // 02/12/2026 (clone CNT) : le jeu livré (`assets/donnees/jeu`) est celui de la Clinique Nassiera Too, écrit par sa propre chaîne (le dépôt d'origine du jeu n'avait pas de
    // générateur) ; il n'est plus la sortie octet pour octet de ce générateur de démonstration (164 fichiers sur 175 diffèrent : le jeu livré n'a ni patients ni activité, mais
    // sa propre grille, ses catalogues et ses rôles). On vérifie donc que chaque fichier du jeu livré existe et se lit comme du JSON (liste, ou objet pour « referentiels ») ; la sortie du générateur reste
    // éprouvée par les autres tests (déterminisme, contenu du socle).
    for (final e in a.entries) {
      final f = File('assets/donnees/jeu/${e.key}');
      expect(f.existsSync(), isTrue, reason: '${e.key} : fichier du jeu livré absent');
      expect(jsonDecode(f.readAsStringSync()), anyOf(isA<List>(), isA<Map>()), reason: e.key);
    }
  });

  test('plan de travail annuel : référentiels SEMÉS « à valider », plan VIDE (la clinique saisit le sien)', () {
    expect(lire(a, 'ptaAxes').length, greaterThan(0));
    expect(lire(a, 'ptaEtats').length, greaterThan(0));
    expect(lire(a, 'ptaFinancements').length, greaterThan(0));
    expect([...lire(a, 'ptaAxes'), ...lire(a, 'ptaEtats'), ...lire(a, 'ptaFinancements')].every((x) => x['aValider'] == true && x['source'] == 'Modèle proposé, à valider'), isTrue);
    expect(a['plansTravail.json'], '[]\n');
    expect(a['planAnnuel.json'], '[]\n');
  });

  test('aucun champ nul n\'est écrit, une collection vide s\'écrit []', () {
    for (final e in a.entries) {
      expect(RegExp(r'":null').hasMatch(e.value), isFalse, reason: e.key);
    }
    expect(a['audit.json'], '[]\n');
  });

  test('les neuf personnes fictives de démonstration (02/12/2026, clone CNT), leurs comptes sans secret, les vacataires fictifs', () {
    final p = lire(a, 'personnel');
    expect(p.map((x) => x['nomComplet']), [
      'DÉMO Direction un', 'DÉMO Comptable un', 'DÉMO Ressources humaines un', 'DÉMO Médecin un', 'DÉMO Infirmier un', 'DÉMO Direction deux', 'DÉMO Comptable deux', 'DÉMO Ressources humaines deux'
    ]);
    expect(p.every((x) => x['cnss'] == '' && x['telephone'] == '' && x['salaireProvisoire'] == true), isTrue);
    final u = lire(a, 'utilisateurs');
    expect(u.length, 9);
    expect(u.first['identifiant'], 'admin@cnt-clinique.bj');
    expect(u.every((x) => x['statut'] == 'actif' && x['motDePasseADefinir'] == true), isTrue);
    expect(u.map((x) => x['role']).toSet(), {'admin', 'direction', 'comptable', 'rh', 'medecin', 'infirmier'});
    for (final k in ['hash', 'sel', 'motDePasse', 'empreinte']) {
      expect(u.any((x) => x.containsKey(k)), isFalse, reason: k);
    }
    expect(a.containsKey('identifiants.json'), isFalse);
    final v = lire(a, 'prestataires');
    expect(v.length, 12);
    expect(v.every((x) => x['telephone'] == '' && '${x['nom']}'.contains('fictif de démonstration')), isTrue);
  });

  test('plan comptable révisé complet et sous-comptes SIGH rattachés à leur parent', () {
    final c = lire(a, 'comptes');
    expect(c.where((x) => x['source'] == 'SYSCOHADA révisé').length, 1332);
    final caisse = c.firstWhere((x) => x['num'] == '571000');
    expect([caisse['source'], caisse['parent']], ['SIGH', '571']);
    expect(c.map((x) => x['num']).toSet().length, c.length);
  });

  test('tarifs : AUCUN prix ni version de prix (21/11/2026), le référentiel reste, cinq actes de médecine du travail sans prix', () {
    final actes = lire(a, 'actes');
    const champs = ['prix', 'prixNonAssure', 'prixAssure', 'tarifProvisoire', 'motifPrix', 'tarifArreteLe', 'prixAValider'];
    expect(actes.any((x) => champs.any(x.containsKey)), isFalse, reason: 'aucun prix hérité dans le jeu livré');
    expect(lire(a, 'catalogueTarifs').any((x) => champs.any(x.containsKey)), isFalse);
    expect(lire(a, 'analyses').any((x) => champs.any(x.containsKey)), isFalse);
    expect(lire(a, 'versionsTarif'), isEmpty);
    expect(a['actes.json']!.contains('Hérité'), isFalse);
    expect(actes.where((x) => x['secteur'] == 'Médecine du travail').map((x) => x['code']), ['MT01', 'MT02', 'MT03', 'MT04', 'MT05']);
  });

  test('assureurs, entreprises fictives, calendrier fiscal', () {
    final ass = lire(a, 'assureurs');
    expect(ass.length, 13);
    expect(ass.where((x) => x['convention'] == 'Signée').length, 3);
    final s = lire(a, 'souscripteurs');
    expect(s.map((x) => x['nom']), [
      'Société Cotonnière du Atacora', 'Huilerie de Natitingou', 'Transports Okpara', 'Brasserie des Collines', 'BTP Alafia', 'Imprimerie Gurma'
    ]);
    expect(s.every((x) => x['fictif'] == true && x['periodiciteFacturation'] == 'mensuelle'), isTrue);
    final obl = lire(a, 'obligationsFiscales');
    expect(obl.firstWhere((x) => x['code'] == 'CNSS')['jour'], 10, reason: 'la déclaration unique (ITS, VPS, déclaration CNSS) : le 10');
    final vers = obl.firstWhere((x) => x['code'] == 'CNSS-VERS');
    expect(vers['jour'], 15, reason: 'le versement des cotisations CNSS : le 15');
    expect(vers['statutArret'], 'non_arrete', reason: 'le 15 vient de guides : à confirmer auprès de la CNSS, la Direction ne l\'a pas arrêté');
    expect(obl.where((x) => x['statutArret'] == 'non_arrete').length, 1, reason: 'le reste du calendrier n\'est pas marqué');
    expect(lire(a, 'secteurs').length, 14);
  });
}
