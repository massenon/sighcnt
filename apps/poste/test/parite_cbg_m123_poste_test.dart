// Parité SIGH-CBG, modules M1 à M3 (29/11/2026), côté poste : la suppression définitive (désactivée par défaut), « Imprimer la sélection » une pièce par page, les services et les assureurs
// lus en base, l'accord français des libellés, les textes sans numéro de règle.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/core/jetons_shell.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/impression/piece.dart';
import 'package:sigh_poste/kit/kit.dart';
import 'package:sigh_poste/kit/sortie_tableau.dart';
import 'package:sigh_poste/kit/suppression_definitive.dart';

import 'aide_polices.dart';

Magasin _magasin() => Magasin({
      'secteurs': [
        {'id': 'S1', 'statut': 'actif', 'libelle': 'Maternité'},
        {'id': 'S2', 'statut': 'actif', 'libelle': 'MATERNITÉ'},
        {'id': 'S3', 'statut': 'actif', 'libelle': 'Laboratoire'},
      ],
      'specialites': [
        {'id': 'SP1', 'statut': 'actif', 'libelle': 'Cardiologie'},
        {'id': 'SP2', 'statut': 'archive', 'libelle': 'Dermatologie'},
      ],
      'assureurs': [
        {'id': 'ASS1', 'statut': 'actif', 'code': 'NSIA', 'nom': 'NSIA ASSURANCE'},
        {'id': 'ASS2', 'statut': 'archive', 'code': 'OLEA', 'nom': 'OLEA ASSURANCE'},
      ],
      'patients': [
        {'id': 'PA', 'idSync': 'SYNC-A', 'statut': 'archive', 'nom': 'TCHANE', 'code': 'CNT/1/26'},
        {'id': 'PB', 'statut': 'actif', 'nom': 'GARBA', 'code': 'CNT/2/26'},
        {'id': 'PC', 'statut': 'archive', 'nom': 'ALI', 'code': 'CNT/3/26'},
      ],
      'factures': [
        {'id': 'F1', 'statut': 'actif', 'patientId': 'PC', 'numero': 'FC-1'},
      ],
      'audit': const [],
    }, 'POSTE');

final _lignes = [
  for (var i = 1; i <= 3; i++) <String, Object?>{'id': 'L$i', 'numero': 'PCE-$i', 'montant': i * 1000}
];

PieceA4 _piece(BuildContext c, Map<String, Object?> l) => PieceA4(
    titre: 'Certificat ${l['numero']}', reference: 'REF-${l['numero']}', utilisateur: 'Agent', edite: DateTime(2026, 11, 29), blocs: [BlocTexte('Corps ${l['numero']}')]);

late List<Map<String, Object?>> _journal;

ContexteSortieTableau _ctx({bool? droit = true, int limiteEtats = 100}) => ContexteSortieTableau(
      droit: droit,
      libelleRole: 'Médecin',
      limite: 2000,
      limiteEtats: limiteEtats,
      journaliser: _journal.add,
      ecran: 'm1-pieces',
      module: 'M1',
      utilisateur: 'Agent essai',
      jour: DateTime(2026, 11, 29),
    );

Future<void> _monter(WidgetTester t, {PieceA4 Function(BuildContext, Map<String, Object?>)? documentLigne}) async {
  t.view.physicalSize = const Size(1400, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(fontFamily: 'Inter', useMaterial3: true),
    home: Scaffold(
        backgroundColor: JetonsShell.navy50,
        body: SingleChildScrollView(
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: TableauSigh(
                    titre: 'Pièces',
                    nomExport: 'pieces',
                    colonnes: const [ColonneTableau(cle: 'numero', libelle: 'N°'), ColonneTableau(cle: 'montant', libelle: 'Montant', droite: true)],
                    lignes: _lignes,
                    documentLigne: documentLigne)))),
  ));
  await t.pump(const Duration(milliseconds: 300));
}

Future<void> _cocher(WidgetTester t, int rang) async {
  await t.tap(find.bySemanticsLabel('Sélectionner la ligne').at(rang));
  await t.pump();
}

void main() {
  setUpAll(chargerPolices);
  setUp(() {
    _journal = [];
    SortieTableauxPoste.contexteDeTest = _ctx();
  });
  tearDown(SortieTableauxPoste.reinitialiser);

  group('suppression définitive : pierre tombale, jamais une fiche active', () {
    test('seule une fiche ARCHIVÉE est supprimée ; les données sont effacées, l\'identité et le motif restent', () {
      final m = _magasin();
      final col = m.collection('patients');
      final n = col.supprimerDefinitivement(['PA', 'PB'], motif: ' doublon saisi par erreur ', par: 'Admin', quand: DateTime.utc(2026, 11, 29, 8));
      expect(n, 1, reason: 'PB est active : ignorée, jamais supprimée');
      expect(col.parId('PB'), isNotNull);
      expect(col.parId('PA'), isNull, reason: 'aucune lecture ne voit la pierre tombale');
      expect(col.toutes.map((f) => f['id']), isNot(contains('PA')));
      expect(col.archivees.map((f) => f['id']), isNot(contains('PA')));
      final tombale = col.toutesAvecSupprimees.singleWhere((f) => f['id'] == 'PA');
      expect(tombale['statut'], CollectionMagasin.statutSupprime);
      expect(tombale['nom'], isNull, reason: 'la donnée est EFFACÉE (null, pour que la synchronisation l\'efface aussi chez les autres postes)');
      expect(tombale['code'], isNull);
      expect(tombale['idSync'], 'SYNC-A', reason: 'l\'identité voyage');
      expect(tombale['_motifSuppression'], 'doublon saisi par erreur');
      expect(tombale['_supprimePar'], 'Admin');
      expect(m.collection('audit').toutes.any((e) => e['action'] == 'Suppression définitive'), isTrue, reason: 'Le motif et l\'auteur au journal');
    });

    test('une fiche encore utilisée par une autre est nommée avec ses usagers', () {
      final m = _magasin();
      final usages = usagesDeLaFiche(m, 'patients', m.collection('patients').parId('PC')!);
      expect(usages, {'factures': 1});
      expect(usagesDeLaFiche(m, 'patients', m.collection('patients').parId('PA')!), isEmpty);
    });

    test('la commande est refusée par défaut : le réglage de clinique vaut « non »', () {
      final m = _magasin();
      final defaut = definitionDeParametre(cleSuppressionDefinitive)!.defaut;
      expect(suppressionDefinitiveAccordeeValeur(defaut), isFalse, reason: 'la Direction de CNT ne l\'a pas accordée');
      expect(m.collection('patients').parId('PA'), isNotNull);
    });
  });

  group('« Imprimer la sélection » : une pièce par ligne, chacune sur sa page', () {
    testWidgets('sans documentLigne, aucun choix : le tableau unique est imprimé tout de suite', (t) async {
      await _monter(t);
      await _cocher(t, 0);
      await t.tap(find.byKey(const Key('kit:tableau-imprimer-selection')));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('impression:etats')), findsNothing);
      expect(_journal, hasLength(1));
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('avec documentLigne : le choix est proposé ; « Une pièce par ligne » journalise puis ouvre le lot (une feuille à la fois)', (t) async {
      await _monter(t, documentLigne: _piece);
      await _cocher(t, 0);
      await _cocher(t, 2);
      await t.tap(find.byKey(const Key('kit:tableau-imprimer-selection')));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('impression:etats')), findsOneWidget);
      expect(find.byKey(const Key('impression:tableau')), findsOneWidget);
      await t.tap(find.byKey(const Key('impression:etats')));
      await t.pump(const Duration(milliseconds: 600));
      expect(find.byKey(const Key('impression:lot:position')), findsOneWidget);
      expect(find.textContaining('État 1 sur 2'), findsOneWidget);
      expect(_journal, hasLength(1), reason: 'Jamais d\'aperçu sans trace');
      expect(_journal.single['action'], 'Impression d’un tableau (un état par ligne)');
      expect(_journal.single['references'], ['L1', 'L3']);
      await t.tap(find.byKey(const Key('impression:lot:suivant')));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('État 2 sur 2'), findsOneWidget);
      expect(find.textContaining('REF-PCE-3'), findsWidgets);
    });

    testWidgets('au-delà de la limite d\'états : refus nommé IMPRESSION_TROP_D_ETATS, aucun aperçu, aucun journal', (t) async {
      SortieTableauxPoste.contexteDeTest = _ctx(limiteEtats: 1);
      await _monter(t, documentLigne: _piece);
      await _cocher(t, 0);
      await _cocher(t, 1);
      await t.tap(find.byKey(const Key('kit:tableau-imprimer-selection')));
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.byKey(const Key('impression:etats')));
      await t.pump(const Duration(milliseconds: 600));
      expect(find.textContaining('IMPRESSION_TROP_D_ETATS'), findsOneWidget);
      expect(find.byKey(const Key('impression:lot:position')), findsNothing);
      expect(_journal, isEmpty);
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('sans le geste réservé : la commande « Imprimer la sélection » est ABSENTE', (t) async {
      SortieTableauxPoste.contexteDeTest = _ctx(droit: false);
      await _monter(t, documentLigne: _piece);
      await _cocher(t, 0);
      expect(find.byKey(const Key('kit:tableau-imprimer-selection')), findsNothing);
    });
  });

  group('lu en base, jamais écrit dans le code', () {
    test('les services : organisation et spécialités actives, une seule variante de casse', () {
      final m = _magasin();
      expect(optionsServices().map((o) => o.valeur), ['Cardiologie', 'Laboratoire', 'Maternité']);
      expect(m.collection('secteurs').actives, hasLength(3));
    });

    test('un service déjà porté par une fiche reste proposé', () {
      _magasin();
      expect(optionsServices(existants: ['Ancien service']).map((o) => o.valeur), contains('Ancien service'));
    });
  });

  group('accord français des libellés', () {
    test('une entité féminine ne s\'écrit plus « Nouveau » ni « Tous les »', () {
      for (final e in const ['consultation', 'visite', 'admission', 'intervention à domicile']) {
        expect(nouvelleEntite(e), startsWith('Nouvelle '));
        expect(rechercherEntite(e), startsWith('Rechercher une '));
        expect(aucuneEntiteEnregistree(e), startsWith('Aucune '));
      }
      expect(tousLesEntites('intervention à domicile', 'interventions à domicile'), 'Toutes les interventions à domicile');
      expect(tousLesEntites('consultation', 'consultations'), 'Toutes les consultations');
    });
  });
}
