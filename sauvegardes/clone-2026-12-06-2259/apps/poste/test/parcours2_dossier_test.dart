import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_poste/core/config_poste.dart';
import 'package:sigh_poste/core/donnees_navigation.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/impression/apercu.dart';
import 'package:sigh_poste/impression/feuilles.dart';
import 'package:sigh_poste/import/selecteurs_import.dart';
import 'package:sigh_poste/kit/kit.dart';
import 'package:sigh_poste/main.dart';

import 'aide_polices.dart';

/// PARCOURS PATIENT, VAGUE 2 (Direction, 06/12/2026) : fiche patient (bandeau rouge permanent, historique filtrable, référence ↔ contre-référence, carte),
/// constantes (bornes non réglées dites, glycémie et EVA), pathologies (import d'un référentiel, morbidité ventilée), fiche de consultation (bandeau, code CIM-10 saisi).
final donnees = DonneesNavigation.depuisDossier();
final aujourdhui = DateTime(2026, 11, 20, 10);

Future<void> ouvrir(WidgetTester t, Magasin m, String ecran, {String role = 'admin'}) async {
  t.view.physicalSize = const Size(1700, 1300);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  await t.pumpWidget(SighPoste(
      key: UniqueKey(), donnees: donnees, config: ConfigPoste(mode: ModePoste.fileul, role: role), ecranInitial: ecran, magasin: m, horloge: () => aujourdhui));
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> toucher(WidgetTester t, Finder f) async {
  await t.ensureVisible(f.first);
  await t.pump();
  await t.tap(f.first);
  await t.pump(const Duration(milliseconds: 300));
  await t.pump(const Duration(milliseconds: 300));
}

Fiche patient([Fiche extra = const {}]) => {
      'id': 'P1',
      'statut': 'actif',
      'code': 'X/1/26',
      'nom': 'ESSAI',
      'prenom': 'Patiente',
      'sexe': 'F',
      'dateNaissance': '1990-01-01',
      'telephone': '9',
      'dateCreation': '2026-05-01',
      ...extra,
    };

Magasin petit(Map<String, List<Fiche>> jeux) => Magasin(jeux, 'POSTE', {
      ...(jsonDecode(File('test/fixtures/jeu_reference/referentiels.json').readAsStringSync()) as Map).cast<String, Object?>()
    });

void main() {
  setUpAll(chargerPolices);
  setUp(() => ImpressionPoste.enregistrer = (pdf, nom) async => '/faux/$nom.pdf');
  tearDown(() {
    ToastsSigh.viderPourTests();
    SelecteursImport.reinitialiser();
  });

  testWidgets('fiche patient : bandeau rouge permanent (allergies, groupe, chroniques) et historique filtrable avec la liaison référence ↔ contre-référence', (t) async {
    final m = petit({
      'patients': [patient({'allergies': ['Iode'], 'groupeSanguin': 'O-', 'maladiesChroniques': 'Diabète'})],
      'consultations': [
        {'id': 'C1', 'statut': 'actif', 'patientId': 'P1', 'patientCode': 'X/1/26', 'type': 'Consultation', 'date': '2026-11-02', 'motif': 'Fièvre', 'diagnostic': 'Libellé'}
      ],
      'pieces': [
        {'id': 'PC1', 'statut': 'actif', 'patientId': 'P1', 'patientCode': 'X/1/26', 'dateDelivrance': '2026-11-04', 'libelle': 'Certificat médical', 'reference': 'CM-1'}
      ],
      'fichesReference': [
        {'id': 'R1', 'statut': 'actif', 'patientCode': 'X/1/26', 'numero': 'REF-1', 'sens': 'sortante', 'dateReference': '2026-11-10', 'centreDestination': 'Centre A'}
      ],
      'contreReferences': [
        {'id': 'CR1', 'statut': 'actif', 'numeroReference': 'REF-1', 'reference': 'CR-9', 'dateArrivee': '2026-11-15', 'centreAccueil': 'Centre A'}
      ],
    });
    await ouvrir(t, m, 'm1-patient-profil');
    expect(find.byKey(const Key('m1:bandeau-alerte')), findsOneWidget);
    expect(find.textContaining('ALLERGIES : Iode'), findsOneWidget);
    expect(find.textContaining('Groupe sanguin : O-'), findsOneWidget);
    expect(find.textContaining('Maladies chroniques : Diabète'), findsOneWidget);
    expect(find.byKey(const Key('m1:imprimer-carte')), findsOneWidget);
    await toucher(t, find.byKey(const Key('m1:rubrique:historique')));
    expect(find.textContaining('contre-référence reçue le 2026-11-15'), findsOneWidget);
    expect(find.textContaining('en retour de la référence N° REF-1'), findsOneWidget);
    expect(find.text('Certificat médical'), findsWidgets);
    await toucher(t, find.byKey(const Key('m1:historique:certificat')));
    expect(find.textContaining('contre-référence reçue'), findsNothing, reason: 'le filtre ne garde que les certificats');
    expect(find.text('Certificat médical'), findsWidgets);
    await toucher(t, find.byKey(const Key('m1:imprimer-carte')));
    await t.pumpAndSettle();
    final papier = t.widgetList<Text>(find.descendant(of: find.byType(FeuilleA4), matching: find.byType(Text))).map((w) => w.data ?? w.textSpan?.toPlainText() ?? '').join(' ').toUpperCase();
    expect(papier, contains('CARTE DU PATIENT'));
    expect(papier, contains('IODE'));
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('un dossier sans rien à signaler le DIT dans le bandeau', (t) async {
    final m = petit({'patients': [patient()]});
    await ouvrir(t, m, 'm1-patient-profil');
    expect(find.textContaining('Aucune allergie connue'), findsWidgets);
    expect(find.textContaining('Groupe sanguin : non renseigné'), findsOneWidget);
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('constantes : les bornes complémentaires non réglées sont DITES ; glycémie et EVA au registre', (t) async {
    final m = petit({
      'patients': [patient()],
      'constantes': [
        {'id': 'K1', 'statut': 'actif', 'patientId': 'P1', 'patientCode': 'X/1/26', 'patient': 'ESSAI Patiente', 'dateHeure': '2026-11-20T08:00', 'tension': '160/95', 'glycemie': 1.4, 'eva': 7, 'temperature': 37}
      ],
    });
    await ouvrir(t, m, 'm1-constantes');
    expect(find.byKey(const Key('m1:bornes-non-reglees')), findsOneWidget);
    expect(find.text('1.4 g/L'), findsOneWidget);
    expect(find.text('7/10'), findsOneWidget);
    expect(find.text('normales'), findsOneWidget, reason: 'sans borne réglée, la tension 160/95 ne lève aucune alerte (aucune valeur inventée)');
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('pathologies : import d’un référentiel CSV (lignes refusées nommées) puis morbidité ventilée par âge et sexe', (t) async {
    final m = petit({
      'patients': [patient()],
      'pathologies': [],
      'consultations': [
        {'id': 'C1', 'statut': 'actif', 'patientId': 'P1', 'patientCode': 'X/1/26', 'type': 'Consultation', 'date': '2026-11-02T09:00', 'pathologies': ['Z01'], 'diagnosticCode': 'Z01', 'diagnosticLibelle': 'Saisi'}
      ],
    });
    SelecteursImport.choisir = () async => FichierChoisi('ref.csv', Uint8List.fromList(utf8.encode('code;libellé;déclaration obligatoire\nA00;Premier;oui\nA00;Doublon;\n')));
    await ouvrir(t, m, 'm2-pathologies');
    expect(find.byKey(const Key('cs:referentiel-vide')), findsOneWidget);
    await toucher(t, find.byKey(const Key('cs:importer-pathologies')));
    await t.pump(const Duration(milliseconds: 500));
    final codes = [for (final x in m.collection('pathologies').actives) x['code']];
    expect(codes, ['A00']);
    expect(m.collection('pathologies').actives.single['notifiable'], isTrue);
    expect(find.textContaining('1 ligne(s) refusée(s)'), findsOneWidget);
    await toucher(t, find.textContaining('Par âge et sexe'));
    expect(find.textContaining('Saisi (hors référentiel)'), findsOneWidget);
    expect(find.textContaining('15-49 ans'), findsWidgets);
    await t.pump(const Duration(seconds: 20));
  });
}
