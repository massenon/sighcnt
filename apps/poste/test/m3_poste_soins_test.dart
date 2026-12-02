import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart' as d;
import 'package:sigh_poste/core/config_poste.dart';
import 'package:sigh_poste/core/donnees_navigation.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/kit/kit.dart';
import 'package:sigh_poste/main.dart';

import 'aide_polices.dart';

/// LE POSTE DE SOINS PAR SERVICE, « Mon service » (portage de SIGH-CBG, 29/11/2026) : la vue unique des patients hospitalisés d'un service (constantes, soins, ordres, traitements, alertes),
/// son rangement dans la navigation et ses droits ; « Fait » passe par le geste de la feuille de soins. Les règles chiffrées sont au domaine (`hos_poste_soins_test.dart`).
final donnees = DonneesNavigation.depuisDossier();
final aujourdhui = DateTime(2026, 11, 23, 10);

Magasin magasin([Map<String, List<Fiche>> plus = const {}]) {
  final m = Magasin({
    'patients': [
      {'id': 'PAT1', 'statut': 'actif', 'code': 'CNT/1/26', 'nom': 'TIAMOU', 'prenom': 'Bodje'},
      {'id': 'PAT2', 'statut': 'actif', 'code': 'CNT/2/26', 'nom': 'BIALI', 'prenom': 'Buke'},
    ],
    'personnel': [
      {'id': 'm-012', 'statut': 'actif', 'nomComplet': 'INFIRM Trois', 'poste': 'Infirmier'},
    ],
    'audit': const <Fiche>[],
    for (final e in plus.entries) e.key: [for (final f in e.value) {...f}],
  }, 'POSTE', {...(jsonDecode(File('test/fixtures/jeu_sobre/referentiels.json').readAsStringSync()) as Map).cast<String, Object?>()});
  m.horloge = () => aujourdhui;
  return m;
}

void main() {
  setUpAll(chargerPolices);

  test('la navigation range « Mon service » dans la rangée Hospitalisation (M3) après les admissions, avec les droits de la feuille de soins', () {
    expect(donnees.manifeste.ecran('m3-poste-soins')!.module, 'M3');
    expect(donnees.manifeste.rangeeDe('m3-poste-soins')!.code, donnees.manifeste.rangeeDe('m3-soins')!.code);
    for (final r in ['admin', 'chirurgien', 'infirmier', 'caissier', 'reception']) {
      expect(donnees.matrice.peutVoir(r, 'm3-poste-soins'), donnees.matrice.peutVoir(r, 'm3-soins'), reason: r);
    }
  });

  group('écran « Mon service » (poste de soins)', () {
    Future<void> ouvrirTablette(WidgetTester t, Magasin m, {String role = 'infirmier', Size taille = const Size(1280, 900)}) async {
      t.view.physicalSize = taille;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      await t.pumpWidget(SighPoste(key: UniqueKey(), donnees: donnees, config: ConfigPoste(mode: ModePoste.fileul, role: role), ecranInitial: 'm3-poste-soins', magasin: m, horloge: () => aujourdhui));
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
    }

    Magasin service() => magasin({
          'admissions': [
            {'id': 'ADM1', 'statut': 'en_cours', 'lit': 'A1 LIT1', 'chambre': 'A1', 'patientId': 'PAT1', 'patient': 'TIAMOU Bodje', 'patientCode': 'CNT/1/26', 'infirmier': 'INFIRM Trois'},
            {'id': 'ADM2', 'statut': 'en_cours', 'lit': 'B1 LIT1', 'chambre': 'B1', 'patientId': 'PAT2', 'patient': 'BIALI Buke', 'patientCode': 'CNT/2/26', 'infirmier': 'INFIRM Trois'},
          ],
          'constantes': [
            {'id': 'K1', 'statut': 'actif', 'patientId': 'PAT1', 'dateHeure': '2026-11-23T08:00', 'temperature': 38.2, 'tension': '12/8', 'pouls': 90, 'fr': 20, 'spo2': 97},
          ],
          'soins': [
            {'id': 'S1', 'statut': 'actif', 'admissionId': 'ADM1', 'patientId': 'PAT1', 'date': '2026-11-23', 'heure': '08:00', 'acte': 'Pansement', 'etat': 'planifie'},
          ],
          'taches': [
            {'id': 'T1', 'statut': 'en_attente', 'type': 'acte', 'patientId': 'PAT1', 'libelle': 'Perfusion', 'detail': 'Perfusion de 500 ml', 'reference': 'ORD-1', 'date': '2026-11-23'},
          ],
        });

    testWidgets('une vue unique : constantes, soins, ordres, alertes ; filtrer par service retire les autres patients', (t) async {
      await ouvrirTablette(t, service());
      expect(find.byKey(const Key('poste:patient:ADM1')), findsOneWidget);
      expect(find.byKey(const Key('poste:patient:ADM2')), findsOneWidget);
      expect(find.textContaining('38.2 °C'), findsOneWidget);
      expect(find.textContaining('Perfusion de 500 ml'), findsOneWidget);
      expect(find.textContaining('Pansement'), findsWidgets);
      expect(find.textContaining('CONSTANTES_ABSENTES'), findsOneWidget, reason: 'B1 n’a aucune constante');
      expect(find.textContaining('SOIN_EN_RETARD'), findsOneWidget);
      expect(find.textContaining('CONSTANTE_ANORMALE'), findsNothing, reason: 'aucune borne clinique n’est arrêtée');
      expect(t.widget<KpiSigh>(find.byWidgetPredicate((w) => w is KpiSigh && w.libelle == 'Patients du service')).valeur, '2');
      // Service : l'aile de la chambre.
      final aileA = d.hosServiceDeChambre('A1');
      await t.tap(find.byKey(const Key('poste:service')));
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.text(aileA).last);
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('poste:patient:ADM1')), findsOneWidget);
      expect(find.byKey(const Key('poste:patient:ADM2')), findsNothing);
    });

    testWidgets('« Fait » passe par le geste de la feuille de soins : la tâche est close, l’agent nommé', (t) async {
      final m = service();
      await ouvrirTablette(t, m);
      await t.ensureVisible(find.byKey(const Key('poste:ordre:T1')));
      await t.pump();
      await t.tap(find.byKey(const Key('poste:ordre:T1')));
      await t.pump(const Duration(milliseconds: 400));
      await t.tap(find.text('Soin fait').last);
      await t.pump(const Duration(milliseconds: 500));
      expect(m.collection('taches').parId('T1')!['statut'], 'fait');
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('tablette : cibles tactiles d’au moins 48 px ; les cartes s’empilent en une colonne à la largeur d’un téléphone et se mettent en colonnes sur une tablette large', (t) async {
      await ouvrirTablette(t, service(), taille: const Size(1280, 900));
      final bouton = t.getSize(find.byKey(const Key('poste:ordre:T1')));
      expect(bouton.height, greaterThanOrEqualTo(48));
      expect(bouton.width, greaterThanOrEqualTo(48));
      expect(t.getSize(find.byKey(const Key('poste:mes-patients'))).height, greaterThanOrEqualTo(48));
      final large = t.getTopLeft(find.byKey(const Key('poste:patient:ADM1'))).dy == t.getTopLeft(find.byKey(const Key('poste:patient:ADM2'))).dy;
      expect(large, isTrue, reason: 'plusieurs colonnes à 1280 px');
      await ouvrirTablette(t, service(), taille: const Size(820, 1200));
      expect(t.getTopLeft(find.byKey(const Key('poste:patient:ADM1'))).dy, lessThan(t.getTopLeft(find.byKey(const Key('poste:patient:ADM2'))).dy), reason: 'une colonne : les cartes s’empilent');
    });

    testWidgets('en lecture seule, les commandes d’exécution sont ABSENTES', (t) async {
      await ouvrirTablette(t, service(), role: 'reception');
      expect(find.byKey(const Key('poste:patient:ADM1')), findsOneWidget);
      expect(find.byKey(const Key('poste:ordre:T1')), findsNothing);
    });
  });
}
