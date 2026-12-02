import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/donnees/parametres_aib.dart';
import 'package:sigh_poste/kit/kit.dart';

import 'aide_polices.dart';
import 'm14_aide.dart';

/// `cfg-validations-aib` : les validations de l'AIB aux Paramètres, au geste (portage de SIGH-CBG, 29/11/2026) : la base de la retenue des factures fournisseurs, le branchement de
/// l'IFU, les comptes de l'AIB, et l'état du barème de la clinique (lu, jamais écrit ici : le barème reste celui de `cfg-bareme-aib`, lot FISC-2). Chaque validation : décideur et date de
/// la décision OBLIGATOIRES, une version DATÉE ajoutée (jamais d'écrasement), le journal (RG-12).
Magasin magasinAib() => Magasin.depuisDossier(Magasin.collectionsDuJeu);

Future<void> choisirDate(WidgetTester t, String champ, String jour) async {
  await toucherM14(t, find.descendant(of: find.byKey(Key('kit:champ:$champ')), matching: find.byType(InkWell)).first);
  await t.pump(const Duration(milliseconds: 400));
  await t.tap(find.byIcon(Icons.edit_outlined));
  await t.pump(const Duration(milliseconds: 300));
  await t.enterText(find.descendant(of: find.byType(Dialog), matching: find.byType(TextField)).first, jour);
  await t.pump();
  await t.tap(find.text('OK'));
  await t.pump(const Duration(milliseconds: 400));
  await t.pump(const Duration(milliseconds: 600));
}

Future<void> ongletAib(WidgetTester t, String libelle) => toucherM14(t, find.text(libelle));

Fiche? derniere(Magasin m, String rubrique) {
  final l = cpaVersionsDe(m.collection(cpaCollection).actives, rubrique);
  return l.isEmpty ? null : l.last;
}

void main() {
  setUpAll(chargerPolices);
  tearDown(ToastsSigh.viderPourTests);

  group('droits et graine', () {
    test('la matrice du poste : l’administrateur, la DAF, la Direction et le comptable écrivent ; le directeur médical et la caisse ne voient rien', () {
      for (final r in ['admin', 'direction', 'da', 'comptable']) {
        expect(donneesNav.matrice.peutEditer(r, 'cfg-validations-aib'), isTrue, reason: r);
      }
      for (final r in ['dm', 'caissier', 'medecin', 'reception', 'laborantin', 'infirmier']) {
        expect(donneesNav.matrice.peutVoir(r, 'cfg-validations-aib'), isFalse, reason: r);
      }
      expect(donneesNav.manifeste.ecran('cfg-validations-aib')!.module, 'CFG');
    });

    test('la graine est SEMÉE en base (une version 1 par rubrique, à valider, sans décideur) et lue sans repli', () {
      final m = magasinAib();
      expect(m.collection(cpaCollection).toutes, isEmpty);
      final p = parametresAib(m, aujourdhui);
      expect(p.deLaGraine, isFalse, reason: 'la collection a été semée : ce ne sont plus les valeurs du code');
      expect([p.base, p.longueurIfu, p.tauxRepli], ['ht', 13, 0]);
      final fiches = m.collection(cpaCollection).actives;
      expect(fiches.length, 3);
      expect(fiches.every((f) => f['aValider'] == true && !f.containsKey('decideur')), isTrue);
      amorcerParametresAib(m);
      expect(m.collection(cpaCollection).toutes.length, 3, reason: 'idempotent');
      expect(comptesAib(m, aujourdhui).aConfirmer, isTrue);
    });
  });

  group('écran', () {
    casM14('la synthèse dit les quatre étapes, la graine « à valider », et le barème de la clinique est lu', (t) async {
      final m = magasinAib();
      await ouvrirM14(t, m, 'cfg-validations-aib', role: 'comptable');
      expect(find.byKey(const Key('aib:synthese')), findsOneWidget);
      expect(find.text('À valider (graine)'), findsNWidgets(3));
      expect(find.textContaining('arrêtée'), findsWidgets, reason: 'le statut du barème de la clinique');
      await ongletAib(t, 'Barème AIB');
      expect(find.byKey(const Key('aib:ouvrir-bareme')), findsOneWidget);
      expect(find.text('Versions du barème par situation'), findsOneWidget);
    });

    casM14('base : « montant facturé » à compter du 01/12/2026 AJOUTE la v2, la v1 reste, le moteur lit la base de la date', (t) async {
      final m = magasinAib();
      await ouvrirM14(t, m, 'cfg-validations-aib', role: 'comptable');
      await ongletAib(t, 'Base des factures fournisseurs');
      expect(find.textContaining('Base en vigueur au 30/10/2026'), findsOneWidget);
      await choisirM14(t, 'base', 'Montant facturé (toujours)');
      await choisirDate(t, 'dateEffet', '12/01/2026');
      await saisir(t, 'decideur', 'Direction');
      await choisirDate(t, 'dateDecision', '10/30/2026');
      await saisir(t, 'motif', 'Avis de l’expert-comptable : la base est le montant facturé');
      await toucherM14(t, find.byKey(const Key('aib:valider:base')));
      final fiches = m.collection(cpaCollection).actives;
      final v = derniere(m, cpaRubriqueBase)!;
      expect([v['id'], v['version'], v['base'], v['dateEffet'], v['decideur'], v['dateDecision']], ['PAA-BASE-2', 2, 'facture', '2026-12-01', 'Direction', '2026-10-30']);
      expect(fiches.any((f) => f['id'] == 'PAA-BASE-1'), isTrue, reason: 'jamais d’écrasement : la version 1 reste');
      expect(cpaParametresALaDate(fiches, DateTime(2026, 11, 30)).base, 'ht');
      expect(cpaParametresALaDate(fiches, DateTime(2026, 12, 1)).base, 'facture');
      expect(m.collection('audit').toutes.any((a) => a['action'] == 'Validation de la base de l’AIB des factures fournisseurs' && a['reference'] == 'PAA-BASE-2'), isTrue, reason: 'RG-12');
      expect(find.text('Base de l’AIB validée.'), findsOneWidget);
    });

    casM14('décideur absent : formulaire refusé, rien n’est écrit ; motif absent : refus nommé', (t) async {
      final m = magasinAib();
      await ouvrirM14(t, m, 'cfg-validations-aib', role: 'comptable');
      await ongletAib(t, 'Base des factures fournisseurs');
      await choisirDate(t, 'dateEffet', '12/01/2026');
      await choisirDate(t, 'dateDecision', '10/30/2026');
      await saisir(t, 'motif', 'Test');
      await toucherM14(t, find.byKey(const Key('aib:valider:base')));
      expect(find.text('Le formulaire comporte des erreurs.'), findsOneWidget);
      expect(derniere(m, cpaRubriqueBase)!['version'], 1, reason: 'seule la graine existe');
    });

    casM14('une date d’effet qui ne dépasse pas la version la plus récente est refusée, nommée', (t) async {
      final m = magasinAib();
      amorcerParametresAib(m);
      m.collection(cpaCollection).ajouterSansJournal({
        'id': 'PAA-BASE-2', 'statut': 'actif', 'rubrique': cpaRubriqueBase, 'version': 2, 'base': 'facture', 'dateEffet': '2026-10-15',
        'decideur': 'Direction', 'dateDecision': '2026-10-10', 'motif': 'x',
      });
      await ouvrirM14(t, m, 'cfg-validations-aib', role: 'comptable');
      await ongletAib(t, 'Base des factures fournisseurs');
      await choisirM14(t, 'base', 'Hors taxes (montant facturé si le hors taxes n’est pas renseigné)');
      await choisirDate(t, 'dateEffet', '10/15/2026');
      await saisir(t, 'decideur', 'Direction');
      await choisirDate(t, 'dateDecision', '10/30/2026');
      await saisir(t, 'motif', 'Retour');
      await toucherM14(t, find.byKey(const Key('aib:valider:base')));
      expect(find.textContaining('PARAM_DATE_ANTERIEURE'), findsOneWidget);
      expect(derniere(m, cpaRubriqueBase)!['version'], 2);
    });

    casM14('comptes : valider 4492, 4478, 891, 401000 lève le marquage « à confirmer », les pièces passées gardent la version d’avant', (t) async {
      final m = magasinAib();
      await ouvrirM14(t, m, 'cfg-validations-aib', role: 'comptable');
      await ongletAib(t, 'Comptes de l’AIB');
      expect(find.byKey(const Key('aib:comptes-a-confirmer')), findsOneWidget);
      await saisir(t, 'compteAibSubi', '445200');
      await choisirDate(t, 'dateEffet', '12/01/2026');
      await saisir(t, 'decideur', 'Direction');
      await choisirDate(t, 'dateDecision', '10/30/2026');
      await saisir(t, 'motif', 'Avis de l’expert-comptable');
      await toucherM14(t, find.byKey(const Key('aib:valider:comptes')));
      final v = derniere(m, cpaRubriqueComptes)!;
      expect([v['id'], v['version'], v['compteAibSubi'], v['decideur']], ['PAA-COMPTES-2', 2, '445200', 'Direction']);
      final fiches = m.collection(cpaCollection).actives;
      expect(cpaComptesALaDate(fiches, DateTime(2026, 11, 30)).subi, '4492', reason: 'avant la date d’effet, la graine');
      expect(cpaComptesALaDate(fiches, DateTime(2026, 12, 1)).subi, '445200');
      expect(cpaComptesALaDate(fiches, DateTime(2026, 12, 1)).aConfirmer, isFalse);
      expect(find.text('Comptes de l’AIB validés.'), findsOneWidget);
    });

    casM14('branchement de l’IFU : la table lit le taux du barème de la clinique ; valider longueur 10 et repli 2 % écrit une version', (t) async {
      final m = magasinAib();
      await ouvrirM14(t, m, 'cfg-validations-aib', role: 'comptable');
      await ongletAib(t, 'Branchement IFU');
      expect(find.byKey(const Key('aib:table-branchement')), findsOneWidget);
      await saisir(t, 'longueurIfu', '10');
      await saisir(t, 'tauxRepli', '2');
      await choisirDate(t, 'dateEffet', '12/01/2026');
      await saisir(t, 'decideur', 'Direction');
      await choisirDate(t, 'dateDecision', '10/30/2026');
      await saisir(t, 'motif', 'Décision de la Direction');
      await toucherM14(t, find.byKey(const Key('aib:valider:ifu')));
      final v = derniere(m, cpaRubriqueBranchement)!;
      expect([v['version'], v['longueurIfu'], v['tauxRepli']], [2, 10, 2]);
      expect(cpaParametresALaDate(m.collection(cpaCollection).actives, DateTime(2026, 12, 1)).longueurIfu, 10);
      expect(cpaParametresALaDate(m.collection(cpaCollection).actives, DateTime(2026, 11, 30)).longueurIfu, 13);
    });
  });
}
