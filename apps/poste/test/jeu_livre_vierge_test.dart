import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/core/config_poste.dart';
import 'package:sigh_poste/core/donnees_navigation.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/main.dart';
import 'package:sigh_poste/modules/mere/mrc_sources.dart';

import 'aide_polices.dart';

/// LE JEU LIVRÉ PAR L'INSTALLATEUR NE PORTE AUCUNE DONNÉE DE DÉMONSTRATION (Direction de CNT, 30/11/2026 : « Données de démonstration dans l'installateur : le jeu embarqué
/// contient par exemple « Université de Parakou », un souscripteur du Bénin. FAUT RETIRER »). `assets/donnees/jeu` ne garde que les référentiels et les données réelles de la
/// clinique ; le jeu complet de la maquette vit sous `test/fixtures/jeu_demo` et sert aux tests seulement. Le poste mère s'amorce sans ces données.
const _livre = 'assets/donnees/jeu';

List<Map<String, Object?>> _lire(String nom) => [for (final x in jsonDecode(File('$_livre/$nom.json').readAsStringSync()) as List) (x as Map).cast<String, Object?>()];

void main() {
  setUpAll(chargerPolices);

  // Les collections d'ACTIVITÉ et de démonstration : patients, souscripteurs, entreprises, assurés, factures, agents, comptes, stocks, mouvements.
  const vides = [
    'patients', 'souscripteurs', 'factures', 'facturesMere', 'facturesFournisseurs', 'ordonnances', 'prescriptions', 'consultations', 'admissions', 'demandesAnalyses', 'demandesImagerie',
    'ecritures', 'depenses', 'personnel', 'utilisateurs', 'soignants', 'contrats', 'conges', 'presences', 'planning', 'badges', 'lots', 'mouvements', 'commandes', 'livraisons',
    'fournisseurs', 'prestataires', 'budgets', 'immobilisations', 'materiel', 'audit', 'notifications', 'taches', 'documents', 'documentsPatient', 'documentsFiscaux', 'rapprochements',
    'accouchements', 'naissances', 'grossesses', 'courriers', 'missions', 'participations', 'evenements', 'reponsesEnquetes', 'planAnnuel', 'fichiersSauvegarde', 'tachesPlanifiees',
    'executionsTaches', 'rendezvous', 'appels', 'fileAttente', 'ambulance',
  ];
  // Des noms de la maquette (patients et agents tirés au hasard), de villes et d'entreprises de démonstration, de comptes de démonstration, de CBG.
  const interdits = [
    'Université de Parakou', 'PIB Bénin', 'GIZ Bénin', 'SBEE', 'TCHANE Fatouma', 'HOUNKPATIN Salifou', 'SOUMANOU Awaou', 'admin.systeme', 's.bassongui', 'Baguidi', 'AS DU C', 'Parakou',
    'PARAISO Moussa', 'GBEDJI Zoukanéri',
  ];

  test('les collections de démonstration sont livrées VIDES (le fichier existe : le magasin charge la liste complète)', () {
    for (final n in vides) {
      expect(File('$_livre/$n.json').existsSync(), isTrue, reason: '$n : le fichier doit exister');
      expect(_lire(n), isEmpty, reason: '$n ne se livre pas avec des données de démonstration');
    }
  });

  test('aucun fichier du jeu livré ne nomme une personne, une ville, une entreprise ou un compte de démonstration', () {
    for (final f in Directory(_livre).listSync().whereType<File>().where((f) => f.path.endsWith('.json'))) {
      final texte = f.readAsStringSync();
      for (final mot in interdits) {
        expect(texte.contains(mot), isFalse, reason: '${f.path} contient « $mot »');
      }
    }
  });

  test('les référentiels et les données réelles de la clinique restent livrés', () {
    for (final n in ['identiteLegale', 'versionsTarif', 'tarifs', 'rolesBase', 'rbac', 'comptes', 'fichesPoste', 'assureurs', 'baremeNS131', 'grillePrimes', 'postes', 'secteurs', 'naturesFacture', 'actes', 'analyses']) {
      expect(_lire(n), isNotEmpty, reason: n);
    }
    expect(_lire('assureurs'), hasLength(13), reason: 'les treize assurances partenaires de la liste de la clinique');
    expect(_lire('baremeNS131'), hasLength(4));
    final identite = _lire('identiteLegale').last;
    expect(identite['ifu'], '3201642748214');
    expect(identite['nom'], 'CLINIQUE NASSIERA TOO SARL');
  });

  test('assurances partenaires : le second numéro de GAB est celui de l\'image source (9 chiffres), aucune longueur n\'est imposée aux numéros', () {
    final gab = _lire('assureurs').firstWhere((a) => a['code'] == 'GAB');
    expect(gab['tel'], ['0196100720', '0 69550000']);
    expect(_lire('assureurs').map((a) => (a['tel'] as List).length).reduce((x, y) => x + y), 26);
  });

  test('le magasin se charge sur le jeu livré ; l\'assistant de mise en service CONTRÔLE identité et jeu de départ (vrais, sans démonstration)', () async {
    final m = Magasin.depuisDossier(Magasin.collectionsDuJeu, _livre);
    expect(m.collection('patients').toutes, isEmpty);
    expect(m.collection('utilisateurs').toutes, isEmpty);
    final s = MrcSourcesReelles(magasin: m, horloge: () => DateTime(2026, 11, 30, 9));
    final c = await s.constats(const ConfigPoste(mode: ModePoste.mere), null);
    expect(c['identite'], isTrue, reason: 'identité en force : nom, IFU de 13 chiffres, RCCM, devise');
    expect(c['jeu_depart'], isTrue, reason: 'référentiels livrés en place');
    expect(c['administrateur'], isFalse, reason: 'aucun compte livré : le premier administrateur se crée à l\'installation');
    expect(jeuDeDepartEnPlace({for (final n in miseEnServiceReferentiels) n: m.collection(n).actives.length}), isTrue);
  });

  // Chaque écran du manifeste s'ouvre sur le jeu livré, sans exception (aucun module n'a besoin d'une ligne de démonstration). Dix lots d'écrans, chacun sa propre épreuve ;
  // l'arbre est vidé en fin de lot pour libérer la mémoire.
  final donnees = DonneesNavigation.depuisDossier();
  final ids = <String>[...donnees.manifeste.tousLesEcrans.map((e) => e.id)]..sort();
  const lots = 10;
  test('le manifeste compte plus de 250 écrans', () => expect(ids.length, greaterThan(250)));
  for (var k = 0; k < lots; k++) {
    final groupe = [for (var j = k; j < ids.length; j += lots) ids[j]];
    testWidgets('écrans du lot ${k + 1} sur $lots (${groupe.length}) : ouverts sur le jeu livré sans exception', (t) async {
      t.view.physicalSize = const Size(1600, 1400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      final echecs = <String>[];
      for (final id in groupe) {
        final m = Magasin.depuisDossier(Magasin.collectionsDuJeu, _livre);
        await t.pumpWidget(SighPoste(
            key: UniqueKey(),
            donnees: donnees,
            config: const ConfigPoste(mode: ModePoste.mere, role: 'admin'),
            ecranInitial: id,
            magasin: m,
            horloge: () => DateTime(2026, 11, 30, 9)));
        for (var i = 0; i < 3; i++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        final e = t.takeException();
        if (e != null) echecs.add('$id : ${'$e'.split('\n').first}');
      }
      await t.pumpWidget(const SizedBox());
      expect(echecs, isEmpty, reason: echecs.join('\n'));
    }, timeout: const Timeout(Duration(minutes: 15)));
  }
}
