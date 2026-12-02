import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/core/config_poste.dart';
import 'package:sigh_poste/core/donnees_navigation.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/donnees/parcours_caisse.dart';
import 'package:sigh_poste/donnees/versements_poste.dart';
import 'package:sigh_poste/kit/kit.dart';
import 'package:sigh_poste/main.dart';

import 'aide_polices.dart';

/// LOT PAIE-V2 (Direction, 23/11/2026, points 11 et 12 et écran des modalités) : au poste, le rapprochement mobile money par la référence (relevé saisi à la main, pointage versionné et signé, écart
/// nommé et motivé, geste réservé `rapprocher_mobile_money`, commande ABSENTE sans lui, la collection refuse aussi, rien ne se supprime) et l'ÉCRAN PROPRE des modalités de versement (geste
/// `regler_modalites_versement`, commandes absentes sans le droit, versions datées, archivage jamais suppression).
final donnees = DonneesNavigation.depuisDossier();
final auj = DateTime(2026, 10, 30, 10);

Fiche piece(String id, num m) => {
      'id': id, 'numero': 'FN-$id', 'patient': 'AWA K.', 'patientCode': 'CNT/1/26', 'patientId': 'P1', 'date': '2026-10-30', 'type': 'Consultation', 'montantTTC': m, 'partAssurance': 0, 'partPatient': m,
      'montantPaye': 0, 'reliquat': m, 'statutPaiement': 'impayee',
      'lignes': [{'id': 'L1', 'categorie': 'acte', 'designation': 'Acte', 'quantite': 1, 'prixUnitaire': m, 'partPatient': m, 'statutPaiement': 'du'}],
    };

Magasin jeu() {
  final m = Magasin({
    'factures': [piece('A', 15000), piece('B', 6000), piece('C', 4000)],
    'taches': const [],
    'ecritures': const [],
    'modalitesVersement': semenceModalitesVersement(),
  })..horloge = () => auj;
  for (final (id, op, ref, montant) in [('A', 'mtn', 'RMM-A1', 15000), ('B', 'moov', 'RMM-B1', 6000), ('C', 'mtn', 'RMM-C1', 4000)]) {
    encaisserFacture(m, id, versements: [{'type': 'solde', 'modalite': 'mobile_money', 'operateur': op, 'referenceTransaction': ref, 'montant': montant}], maintenant: auj);
  }
  return m;
}

Fiche vers(Magasin m, String ref) => m.collection('versementsCaisse').actives.firstWhere((v) => v['referenceTransaction'] == ref);
Map<String, Object?> releve(String ref, num montant, {String? motif}) => {'releveReference': ref, 'releveMontant': montant, 'releveDate': '2026-10-30', if (motif != null) 'motif': motif};

Future<void> ouvrir(WidgetTester t, Magasin m, String ecran, {String role = 'comptable'}) async {
  t.view.physicalSize = const Size(1600, 1100);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  await t.pumpWidget(SighPoste(key: UniqueKey(), donnees: donnees, config: ConfigPoste(mode: ModePoste.fileul, role: role), ecranInitial: ecran, magasin: m, horloge: () => auj));
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> toucher(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await t.pump(const Duration(milliseconds: 300));
}

Finder champ(String nom) => find.descendant(of: find.byKey(Key('kit:champ:$nom')), matching: find.byType(TextField));

void main() {
  setUpAll(chargerPolices);
  tearDown(ToastsSigh.viderPourTests);

  group('les droits : deux gestes réservés de la fiche RBAC ouvrent deux écrans', () {
    test('rapprocher_mobile_money : admin, DA et comptable ; regler_modalites_versement : admin et DA ; ni le caissier ni le comptable pour les modalités', () {
      final mat = donnees.aChaud(jeu()).matrice;
      expect([for (final r in ['admin', 'da', 'comptable', 'caissier']) mat.droitGeste(r, gesteRapprocherMobileMoney)], [true, true, true, false]);
      expect([for (final r in ['admin', 'da', 'comptable', 'caissier']) mat.droitGeste(r, gesteReglerModalitesVersement)], [true, true, false, false]);
    });
  });

  group('le moteur du poste : pointage versionné et signé', () {
    test('relevé égal : rapproché (signé : agent, rôle, instant) ; déjà rapproché : refusé ; référence recopiée avec une autre casse acceptée', () {
      final m = jeu();
      final p = pointerMobileMoneyPoste(m, peut: true, role: 'comptable', versementId: vers(m, 'RMM-A1')['id'], saisie: releve('rmm-a1', 15000));
      expect([p['etat'], p['ecart'], p['version'], p['signeRole']], ['rapproche', 0, 1, 'comptable']);
      expect('${p['signePar']}', isNotEmpty);
      expect('${p['signeLe']}', isNotEmpty);
      expect(() => pointerMobileMoneyPoste(m, peut: true, role: 'comptable', versementId: vers(m, 'RMM-A1')['id'], saisie: releve('RMM-A1', 15000)),
          throwsA(isA<RefusRapprochement>().having((e) => e.code, 'code', 'RAPPROCHEMENT_DEJA_RAPPROCHE')));
    });
    test('écart : refusé sans motif (nommé, écart dit), puis consigné avec motif (−500), puis régularisé par une VERSION suivante', () {
      final m = jeu();
      final id = vers(m, 'RMM-B1')['id'];
      expect(() => pointerMobileMoneyPoste(m, peut: true, role: 'da', versementId: id, saisie: releve('RMM-B1', 5500)),
          throwsA(isA<RefusRapprochement>().having((e) => e.code, 'code', 'RAPPROCHEMENT_ECART_SANS_MOTIF').having((e) => e.motif, 'motif', contains('-500'))));
      expect(pointagesMobileMoneyPoste(m), isEmpty);
      final e = pointerMobileMoneyPoste(m, peut: true, role: 'da', versementId: id, saisie: releve('RMM-B1', 5500, motif: 'Frais de l’opérateur'));
      expect([e['etat'], e['ecart'], e['version']], ['ecart', -500, 1]);
      expect(etatRapprochement(pointagesMobileMoneyPoste(m), id, versement: vers(m, 'RMM-B1'))['code'], 'ecart');
      final r = pointerMobileMoneyPoste(m, peut: true, role: 'admin', versementId: id, saisie: releve('RMM-B1', 6000, motif: 'Frais remboursés'));
      expect([r['etat'], r['version']], ['rapproche', 2]);
      expect(pointagesMobileMoneyPoste(m).length, 2, reason: 'rien n’est supprimé ni réécrit : deux versions');
    });
    test('refus nommés : sans le droit, référence différente, versement en espèces, montant et date invalides', () {
      final m = jeu();
      final id = vers(m, 'RMM-C1')['id'];
      void refuse(Map<String, Object?> s, String code, {bool peut = true, Object? vid}) {
        expect(() => pointerMobileMoneyPoste(m, peut: peut, role: 'comptable', versementId: vid ?? id, saisie: s), throwsA(isA<RefusRapprochement>().having((e) => e.code, 'code', code)));
      }

      refuse(releve('RMM-C1', 4000), 'RAPPROCHEMENT_RESERVE', peut: false);
      refuse(releve('RMM-X', 4000), 'RAPPROCHEMENT_REFERENCE_DIFFERENTE');
      refuse(releve('RMM-C1', 0), 'RAPPROCHEMENT_MONTANT_INVALIDE');
      refuse({...releve('RMM-C1', 4000), 'releveDate': '2026-12-31'}, 'RAPPROCHEMENT_DATE_INVALIDE');
      refuse({...releve('RMM-C1', 4000), 'releveReference': ' '}, 'RAPPROCHEMENT_RELEVE_REFERENCE_ABSENTE');
      refuse(releve('X', 4000), 'RAPPROCHEMENT_VERSEMENT_INCONNU', vid: 'inexistant');
      expect(pointagesMobileMoneyPoste(m), isEmpty);
    });
    test('LE MOTEUR REFUSE AUSSI : la collection refuse un pointage réécrit, un écart incohérent, une version non suivante', () {
      final m = jeu();
      final v = vers(m, 'RMM-A1');
      final p = pointerMobileMoneyPoste(m, peut: true, role: 'comptable', versementId: v['id'], saisie: releve('RMM-A1', 15000));
      expect(() => m.collection('pointagesMobileMoney').mettreAJour('${p['id']}', {'releveMontant': 1}), throwsA(isA<EcritureRefusee>().having((e) => e.motif, 'motif', contains('POINTAGE_FIGE'))));
      final base = {'versementId': vers(m, 'RMM-C1')['id'], 'factureNumero': 'FN-C', 'operateur': 'mtn', 'referenceTransaction': 'RMM-C1', 'montantVersement': 4000, 'releveMontant': 4000, 'releveReference': 'RMM-C1', 'releveDate': '2026-10-30',
        'ecart': 0, 'etat': 'rapproche', 'version': 1, 'signePar': 'x', 'signeLe': '2026-10-30T10:00:00Z'};
      expect(() => m.collection('pointagesMobileMoney').inserer({...base, 'ecart': 999, 'etat': 'ecart', 'motif': 'm'}, prefixe: 'PMM'), throwsA(isA<EcritureRefusee>().having((e) => e.motif, 'motif', contains('POINTAGE_ECART_INCOHERENT'))));
      expect(() => m.collection('pointagesMobileMoney').inserer({...base, 'version': 4}, prefixe: 'PMM'), throwsA(isA<EcritureRefusee>().having((e) => e.motif, 'motif', contains('POINTAGE_VERSION_INCOHERENTE'))));
      expect(() => m.collection('pointagesMobileMoney').inserer({...base}..remove('signePar'), prefixe: 'PMM'), throwsA(isA<EcritureRefusee>().having((e) => e.motif, 'motif', contains('POINTAGE_NON_SIGNE'))));
    });
  });

  testWidgets('écran de rapprochement (comptable) : liste, total par opérateur, filtre par référence, pointage signé depuis la fenêtre, écart refusé sans motif', (t) async {
    final m = jeu();
    await ouvrir(t, m, 'm8-rapprochement-mobile-money');
    for (final r in ['RMM-A1', 'RMM-B1', 'RMM-C1']) {
      expect(find.byKey(Key('rapprochement:pointer:$r')), findsOneWidget, reason: 'commande Rapprocher présente pour le comptable');
    }
    expect(find.textContaining('MTN Mobile Money'), findsWidgets);
    await t.enterText(champ('reference'), 'b1');
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('rapprochement:pointer:RMM-A1')), findsNothing);
    expect(find.byKey(const Key('rapprochement:pointer:RMM-B1')), findsOneWidget);
    await t.enterText(champ('reference'), '');
    await t.pump(const Duration(milliseconds: 300));
    await toucher(t, find.byKey(const Key('rapprochement:pointer:RMM-A1')));
    await t.enterText(champ('releveReference'), 'rmm-a1');
    await t.enterText(champ('releveMontant'), '15000');
    await toucher(t, find.byKey(const Key('rapprochement:signer')));
    expect(find.byKey(const Key('rapprochement:etat:RMM-A1')), findsOneWidget);
    expect(find.byKey(const Key('rapprochement:pointer:RMM-A1')), findsNothing, reason: 'un rapproché ne se repointe pas : plus de commande');
    expect(pointagesMobileMoneyPoste(m).length, 1);
    // Écart sans motif : refus NOMMÉ, la fenêtre reste ouverte, rien n'est écrit.
    ToastsSigh.viderPourTests();
    await t.pump(const Duration(milliseconds: 400));
    t.widget<BoutonSigh>(find.byKey(const Key('rapprochement:pointer:RMM-B1'))).onPressed!();
    await t.pump(const Duration(milliseconds: 400));
    await t.enterText(champ('releveReference'), 'RMM-B1');
    await t.enterText(champ('releveMontant'), '5500');
    await toucher(t, find.byKey(const Key('rapprochement:signer')));
    expect(find.textContaining('RAPPROCHEMENT_ECART_SANS_MOTIF'), findsOneWidget);
    expect(pointagesMobileMoneyPoste(m).length, 1);
    await t.pump(const Duration(seconds: 15));
  });

  testWidgets('écran de rapprochement : sans le geste (rôle sans le droit) la commande Rapprocher est ABSENTE', (t) async {
    final m = jeu();
    await ouvrir(t, m, 'm8-rapprochement-mobile-money', role: 'direction');
    final mat = donnees.aChaud(m).matrice;
    expect(mat.droitGeste('direction', gesteRapprocherMobileMoney), isFalse);
    expect(find.byKey(const Key('rapprochement:pointer:RMM-A1')), findsNothing);
    await t.pump(const Duration(seconds: 15));
  });

  testWidgets('écran des modalités (administrateur) : trois familles, commandes présentes ; ajouter un opérateur depuis la fenêtre (version datée) ; refus nommé sans motif', (t) async {
    final m = jeu();
    await ouvrir(t, m, 'm8-modalites-versement', role: 'admin');
    for (final f in ['type', 'modalite', 'operateur']) {
      expect(find.byKey(Key('modalites:famille:$f')), findsOneWidget);
      expect(find.byKey(Key('modalites:ajouter:$f')), findsOneWidget);
    }
    expect(find.byKey(const Key('modalites:modifier:mtn')), findsOneWidget);
    expect(find.byKey(const Key('modalites:archiver:mtn')), findsOneWidget);
    await toucher(t, find.byKey(const Key('modalites:ajouter:operateur')));
    await t.enterText(champ('code'), 'orange');
    await t.enterText(champ('libelle'), 'Orange Money');
    await toucher(t, find.byKey(const Key('modalites:enregistrer')));
    expect(find.textContaining('requis').evaluate().isNotEmpty || find.textContaining('obligatoire').evaluate().isNotEmpty, isTrue, reason: 'le motif est obligatoire');
    expect(modalitesVersementPoste(m).where((x) => x['code'] == 'orange'), isEmpty);
    await t.enterText(champ('motif'), 'Nouvel opérateur');
    await toucher(t, find.byKey(const Key('modalites:enregistrer')));
    expect(modalitesVersementPoste(m).where((x) => x['code'] == 'orange').length, 1);
    expect(find.byKey(const Key('modalites:code:operateur:orange')), findsOneWidget);
    await t.pump(const Duration(seconds: 15));
  });

  testWidgets('écran des modalités : pour un rôle sans le droit (la Direction), aucune commande : ni Ajouter, ni Modifier, ni Archiver', (t) async {
    final m = jeu();
    await ouvrir(t, m, 'm8-modalites-versement', role: 'direction');
    expect(donnees.aChaud(m).matrice.droitGeste('direction', gesteReglerModalitesVersement), isFalse);
    expect(find.byKey(const Key('modalites:ajouter:operateur')), findsNothing);
    expect(find.byKey(const Key('modalites:modifier:mtn')), findsNothing);
    expect(find.byKey(const Key('modalites:archiver:mtn')), findsNothing);
    await t.pump(const Duration(seconds: 15));
  });

  group('import du relevé d’opérateur collé (parité CBG)', () {
    test('les lignes égales sont rapprochées, les autres refusées en les nommant sans rien écrire ; sans le geste : RAPPROCHEMENT_RESERVE', () {
      final m = jeu();
      expect(() => importerReleveMobileMoneyPoste(m, peut: false, role: 'caissier', texte: 'RMM-A1;15000'), throwsA(isA<RefusRapprochement>().having((e) => e.code, 'code', 'RAPPROCHEMENT_RESERVE')));
      expect(pointagesMobileMoneyPoste(m), isEmpty);
      final r = importerReleveMobileMoneyPoste(m, peut: true, role: 'comptable', texte: 'RMM-A1;15000\nrmm-b1 ; 5500\nRMM-Z9;100\nRMM-C1;4 000 FCFA');
      expect(r.map((x) => x.issue.refus?.code).toList(), [null, 'RAPPROCHEMENT_MONTANT_DIFFERENT', 'RAPPROCHEMENT_REFERENCE_INCONNUE', null]);
      expect(pointagesMobileMoneyPoste(m), hasLength(2), reason: 'rien n’est écrit pour un refus');
      expect(r.first.pointage!['signeRole'], 'comptable');
      // Rejouer le même relevé : les deux lignes déjà rapprochées sont refusées, rien ne double.
      final encore = importerReleveMobileMoneyPoste(m, peut: true, role: 'comptable', texte: 'RMM-A1;15000');
      expect(encore.single.issue.refus!.code, 'RAPPROCHEMENT_DEJA_FAIT');
      expect(pointagesMobileMoneyPoste(m), hasLength(2));
    });
  });
}
