// LA CAISSE PAR SESSIONS (lot SESS-CAISSE, Direction, 23/11/2026, section BK ; PRD EX-01 à EX-30) au poste : verrou de l'encaissement sans session, ouverture par billetage, rattachement des
// versements à la session, clôture et validation, bon de retour avec versement d'origine, remboursement et alimentation (écritures équilibrées), écrans et droits. Port adapté des essais de SIGH-CBG.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/core/config_poste.dart';
import 'package:sigh_poste/core/donnees_navigation.dart';
import 'package:sigh_poste/core/parametres_poste.dart';
import 'package:sigh_poste/core/service_installation.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/donnees/parcours_caisse.dart';
import 'package:sigh_poste/donnees/session_caisse_poste.dart';
import 'package:sigh_poste/kit/kit.dart';
import 'package:sigh_poste/main.dart';

import 'aide_polices.dart';

final donnees = DonneesNavigation.depuisDossier();
final auj = DateTime(2026, 11, 23, 10);

Map<String, Object?> facture() => {
      'id': 'F1',
      'numero': 'FN-2026-00001',
      'patient': 'PATIENT-TEST A.',
      'patientCode': 'CNT/1/26',
      'patientId': 'P1',
      'date': '2026-11-23',
      'type': 'Consultation',
      'montantTTC': 2000,
      'partAssurance': 0,
      'partPatient': 2000,
      'montantPaye': 0,
      'reliquat': 2000,
      'statutPaiement': 'impayee',
      'lignes': [
        {'id': 'L1', 'categorie': 'acte', 'nature': 'acte', 'designation': 'Pansement', 'quantite': 1, 'prixUnitaire': 2000, 'partPatient': 2000, 'statutPaiement': 'du'},
      ],
    };

Map<String, Object?> versementOrigine() => {
      'id': 'V0',
      'factureId': 'F1',
      'factureNumero': 'FN-2026-00001',
      'montant': 1500,
      'modalite': 'especes',
      'compte': '571000',
      'modaliteLibelle': 'Espèces',
      'date': '2026-11-23',
      'statut': 'actif',
    };

Magasin jeu({Map<String, Iterable<Map<String, Object?>>> plus = const {}}) => Magasin({
      'factures': [facture()],
      'modalitesVersement': semenceModalitesVersement(),
      'ecritures': const [],
      'avoirs': [
        {'id': 'AV1', 'reference': 'AV-2026-0001', 'factureId': 'F1', 'factureNumero': 'FN-2026-00001', 'patientId': 'P1', 'patient': 'PATIENT-TEST A.', 'montant': 1500, 'remboursement': 'creance', 'statut': 'actif'},
      ],
      'versementsCaisse': [versementOrigine()],
      ...plus,
    })..horloge = () => auj;

Future<void> ouvrirEcran(WidgetTester t, Magasin m, String ecran, String role) async {
  t.view.physicalSize = const Size(1600, 1600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  await t.pumpWidget(SighPoste(key: UniqueKey(), donnees: donnees, config: ConfigPoste(mode: ModePoste.fileul, role: role), ecranInitial: ecran, magasin: m, horloge: () => auj));
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

final coupures = coupuresEnService(const []);
Map<String, Object?> fond(int dixMille, int cinqMille) => {
      coupures.firstWhere((c) => c.valeur == 10000).id: dixMille,
      coupures.firstWhere((c) => c.valeur == 5000 && c.nature == 'billet').id: cinqMille,
    };

double som(Iterable<Fiche> e, String sens) => e.fold(0.0, (a, x) => a + (x[sens]! as num));

Map<String, Object?> esp(num montant) => {'type': 'solde', 'modalite': 'especes', 'montant': montant};

void main() {
  setUpAll(chargerPolices);
  // Le logiciel verrouille l'encaissement sans session : cet essai le PROUVE (les autres essais du poste posent l'interrupteur d'essai, voir `flutter_test_config.dart`).
  setUp(() => SessionCaissePoste.desactiveEnEssai = false);
  tearDown(() {
    SessionCaissePoste.desactiveEnEssai = true;
    ToastsSigh.viderPourTests();
  });

  group('navigation, droits et paramètres', () {
    test('les écrans de la caisse par sessions sont au manifeste et ouverts aux bons rôles ; les gestes viennent de la matrice engendrée', () {
      for (final id in ['m8-sessions-caisse', 'm8-remboursements-caisse', 'm8-parametres-caisse']) {
        expect(donnees.manifeste.ecran(id), isNotNull, reason: id);
      }
      expect(donnees.matrice.peutVoir('caissier', 'm8-sessions-caisse'), isTrue);
      expect(donnees.matrice.peutVoir('comptable', 'm8-sessions-caisse'), isTrue);
      expect(donnees.matrice.peutVoir('stock', 'm8-remboursements-caisse'), isTrue, reason: 'le gestionnaire de stock valide un retour de médicament');
      // Le rôle « pharmacien » est ARCHIVÉ dans la matrice livrée (la section BL 3 le rouvre, ce lot ne le rouvre pas) : un rôle archivé ne détient aucun geste et ne voit aucun écran.
      expect(donnees.matrice.peutVoir('pharmacien', 'm8-remboursements-caisse'), isFalse);
      expect(donnees.matrice.droitGeste('pharmacien', gesteValiderRemboursement), isFalse);
      for (final (geste, role, attendu) in [
        (gesteOuvrirSessionCaisse, 'caissier', true),
        (gesteOuvrirSessionCaisse, 'comptable', false),
        (gesteCloturerSessionCaisse, 'caissier', true),
        (gesteValiderClotureCaisse, 'comptable', true),
        (gesteValiderClotureCaisse, 'caissier', false),
        (gesteValiderRemboursement, 'stock', true),
        (gesteApprovisionnerCaisse, 'da', true),
        (gesteApprovisionnerCaisse, 'caissier', false),
        (gesteQualifierEcartCaisse, 'comptable', true),
        (gesteReglerCoupuresCaisse, 'admin', true),
        (gesteReglerCoupuresCaisse, 'caissier', false),
      ]) {
        expect(donnees.matrice.droitGeste(role, geste), attendu, reason: '$geste / $role');
      }
    });

    test('le défaut semé des paramètres : session obligatoire OUI, seuils non évalués (0), compte du coffre vide, coupures du franc au référentiel', () {
      final m = jeu();
      expect(SessionCaissePoste.obligatoire(m, auj), isTrue);
      expect(SessionCaissePoste.seuilEcartOuverture(m, auj), 0);
      expect(SessionCaissePoste.seuilEcartCloture(m, auj), 0);
      expect(SessionCaissePoste.reserveLiquidite(m, auj), 0);
      expect(SessionCaissePoste.compteCoffre(m, auj), '');
      expect(SessionCaissePoste.plusieursParGuichet(m, auj), isFalse);
      // La première ouverture ENREGISTRE les coupures semées en base : la clinique les règle ensuite.
      expect(m.collection(colCoupuresCaisse).toutes, isEmpty);
      SessionCaissePoste.ouvrir(m, role: 'caissier', billetage: fond(1, 0), maintenant: auj);
      expect(m.collection(colCoupuresCaisse).toutes.length, 12);
    });
  });

  group('le verrou : aucune session OUVERTE, aucune commande', () {
    test('l’encaissement est refusé en nommant SESSION_CAISSE_ABSENTE, rien n’est écrit ; avec une session, le versement porte son identifiant', () {
      final m = jeu(plus: {'versementsCaisse': const []});
      expect(
          () => encaisserFacture(m, 'F1', lignes: ['L1'], versements: [esp(2000)], maintenant: auj),
          throwsA(isA<RefusCaisse>().having((e) => e.code, 'code', codeSessionRequise)));
      expect(m.collection('versementsCaisse').toutes, isEmpty);
      expect(m.collection('factures').parId('F1')!['montantPaye'], 0);

      final o = SessionCaissePoste.ouvrir(m, role: 'caissier', billetage: fond(2, 1), maintenant: auj);
      expect(o.ok, isTrue, reason: '${o.refus}');
      final r = encaisserFacture(m, 'F1', lignes: ['L1'], versements: [esp(2000)], maintenant: auj);
      expect(r.versements.single['sessionId'], o.fiche!['id']);
      expect(o.fiche!['montantOuverture'], 25000);
    });

    test('le réglage de clinique « session obligatoire » levé : l’encaissement passe, le versement reste NON rattaché à une session (jamais zéro, jamais réattribué)', () {
      final m = jeu(plus: {
        'versementsCaisse': const [],
        'parametres': [
          {'id': 'PAR9', 'cle': 'caisse.sessionObligatoire', 'valeur': false, 'dateEffet': '2026-01-01', 'version': 1, 'statut': 'actif'}
        ]
      });
      expect(SessionCaissePoste.obligatoire(m, auj), isFalse);
      final r = encaisserFacture(m, 'F1', lignes: ['L1'], versements: [esp(2000)], maintenant: auj);
      expect(r.versements.single.containsKey('sessionId'), isFalse);
    });

    test('la session d’un autre caissier ne déverrouille pas', () {
      final m = jeu(plus: {
        'sessionsCaisse': [
          {'id': 'S9', 'utilisateur': 'autre', 'poste': 'POSTE', 'statut': 'OUVERTE', 'montantOuverture': 1000}
        ]
      });
      expect(SessionCaissePoste.verrou(m)!.code, codeSessionRequise);
    });

    testWidgets('l’écran de la caisse sans session : message nommé, aucune commande d’encaissement ; « Ouvrir ma caisse » seulement avec le geste réservé', (t) async {
      await ouvrirEcran(t, jeu(), 'm8-caisse', 'caissier');
      expect(find.byKey(const Key('caisse:verrouillee')), findsOneWidget);
      expect(find.textContaining('SESSION_CAISSE_ABSENTE'), findsOneWidget);
      expect(find.byKey(const Key('caisse:ouvrir')), findsOneWidget);
      expect(find.byKey(const Key('caisse:ouvrir-rapide')), findsOneWidget);
      expect(find.text('Encaisser'), findsNothing);
    });

    testWidgets('sans le geste d’ouverture (comptable) : verrouillée et AUCUNE commande d’ouverture', (t) async {
      await ouvrirEcran(t, jeu(), 'm8-caisse', 'comptable');
      expect(find.byKey(const Key('caisse:verrouillee')), findsOneWidget);
      expect(find.byKey(const Key('caisse:ouvrir')), findsNothing);
    });

    testWidgets('ouvrir sa caisse par billetage déverrouille l’écran ; le fond est la somme des coupures du référentiel', (t) async {
      final m = jeu();
      await ouvrirEcran(t, m, 'm8-caisse', 'caissier');
      await t.tap(find.byKey(const Key('caisse:ouvrir')));
      await t.pump(const Duration(milliseconds: 300));
      final id10000 = coupures.firstWhere((c) => c.valeur == 10000).id;
      await t.enterText(find.descendant(of: find.byKey(Key('kit:champ:$id10000')), matching: find.byType(TextField)), '3');
      await t.pump();
      expect(t.widget<Text>(find.byKey(const Key('ouverture:total'))).data, contains(money(30000)));
      await t.tap(find.byKey(const Key('ouverture:valider')));
      await t.pump(const Duration(milliseconds: 300));
      final s = m.collection(colSessionsCaisse).toutes.single;
      expect(s['montantOuverture'], 30000);
      expect(s['statut'], statutSessionOuverte);
      expect(find.byKey(const Key('caisse:verrouillee')), findsNothing);
      await t.pump(const Duration(seconds: 10));
    });
  });

  group('cycle d’une session : ouverture, encaissement, clôture, validation, report', () {
    test('théorique, écart motivé, EN_ATTENTE_VALIDATION puis CLOTUREE ; la session suivante compare son fond au compté', () {
      final m = jeu(plus: {'versementsCaisse': const []});
      final o = SessionCaissePoste.ouvrir(m, role: 'caissier', billetage: fond(2, 0), maintenant: auj).fiche!;
      encaisserFacture(m, 'F1', lignes: ['L1'], versements: [esp(2000)], maintenant: auj);
      // Théorique 20 000 + 2 000 ; le caissier compte 21 000 : écart -1 000, motif obligatoire.
      final sans = SessionCaissePoste.cloturer(m, o, role: 'caissier', billetage: fond(2, 0), maintenant: auj);
      expect(sans.refus!.code, codeClotureMotifEcart);
      final id1000 = coupures.firstWhere((c) => c.valeur == 1000 && c.nature == 'billet').id;
      final r = SessionCaissePoste.cloturer(m, o, role: 'caissier', billetage: {...fond(2, 0), id1000: 1}, maintenant: auj, motifEcart: 'Monnaie rendue en trop');
      expect(r.ok, isTrue, reason: '${r.refus}');
      final s = m.collection(colSessionsCaisse).parId(o['id'])!;
      expect(s['statut'], statutSessionEnAttente);
      expect(s['montantTheorique'], 22000);
      expect(s['montantReel'], 21000);
      expect(s['ecart'], -1000);
      // L'écart repose au compte d'attente, équilibré.
      final ecr = m.collection('ecritures').toutes.where((e) => e['pieceId'] == o['id']);
      expect(ecr, hasLength(2));
      expect(som(ecr, 'debit'), som(ecr, 'credit'));
      // La session close ne se réécrit jamais au moteur ; l'agent de la session ne valide jamais sa propre clôture (comptable compris) ; un autre agent sans le geste est refusé.
      expect(SessionCaissePoste.validerCloture(m, s, role: 'comptable', maintenant: auj).refus!.code, codeClotureValideeParSonAgent);
      final agentDeLaSession = m.utilisateur;
      m.utilisateur = 'Autre agent';
      expect(SessionCaissePoste.validerCloture(m, s, role: 'caissier', maintenant: auj).refus!.code, codeSessionGesteReserve);
      expect(SessionCaissePoste.validerCloture(m, s, role: 'comptable', maintenant: auj).ok, isTrue);
      m.utilisateur = agentDeLaSession;
      expect(m.collection(colSessionsCaisse).parId(o['id'])!['statut'], statutSessionCloturee);
      expect(() => m.collection(colSessionsCaisse).mettreAJour(o['id'], {'montantReel': 1}), throwsA(isA<EcritureRefusee>()));
      expect(() => m.collection(colSessionsCaisse).archiver(o['id']), throwsA(isA<EcritureRefusee>()));
      // Le verrou revient : la session est fermée.
      expect(SessionCaissePoste.verrou(m)!.code, codeSessionRequise);
      // Report : la session suivante déclare 25 000 contre 21 000 comptés : écart +4 000 signalé et écrit, sans bloquer.
      final n = SessionCaissePoste.ouvrir(m, role: 'caissier', billetage: fond(2, 1), maintenant: auj.add(const Duration(days: 1)));
      expect(n.ok, isTrue);
      expect(n.fiche!['ecartOuverture'], 4000);
      expect(n.alertes.single.code, codeOuvertureEcart);
      expect(n.fiche!['numero'], 'SC-2026-0002');
    });
  });

  group('bon de retour avec versement d’origine, remboursement, alimentation', () {
    test('sans bon validé : refus ; bon rattaché au versement d’origine, validé, payé en espèces ; écriture équilibrée ; pas de double remboursement ; le journal ne se modifie pas', () {
      final m = jeu();
      SessionCaissePoste.ouvrir(m, role: 'caissier', billetage: fond(2, 0), maintenant: auj);
      // Sans versement d’origine : refusé, nommé.
      expect(SessionCaissePoste.proposerBon(m, 'AV1', versementId: '', montant: 1500, motifCode: 'retour_medicament', maintenant: auj).refus!.code, codeRemboursementOrigineAbsente);
      final b = SessionCaissePoste.proposerBon(m, 'AV1', versementId: 'V0', montant: 1500, motifCode: 'retour_medicament', maintenant: auj);
      expect(b.ok, isTrue, reason: '${b.refus}');
      expect(b.fiche!['versementId'], 'V0');
      // Pas encore validé : le remboursement est refusé.
      expect(SessionCaissePoste.rembourser(m, b.fiche!, role: 'caissier', maintenant: auj).refus!.code, codeBonNonValide);
      // Le caissier ne valide pas son bon ; le gestionnaire de stock oui (retour de médicament).
      expect(SessionCaissePoste.validerBon(m, b.fiche!, role: 'caissier', maintenant: auj).refus!.code, codeBonGesteReserve);
      expect(SessionCaissePoste.validerBon(m, b.fiche!, role: 'stock', maintenant: auj).ok, isTrue);
      final valide = m.collection(colBonsRetour).parId(b.fiche!['id'])!;
      expect(() => m.collection(colBonsRetour).mettreAJour(valide['id'], {'montant': 1}), throwsA(isA<EcritureRefusee>()), reason: 'un bon décidé est figé');
      expect(remboursementsAEffectuer(m.collection(colBonsRetour).toutes, m.collection(colMouvementsCaisse).toutes), hasLength(1));
      final r = SessionCaissePoste.rembourser(m, valide, role: 'caissier', maintenant: auj);
      expect(r.ok, isTrue, reason: '${r.refus}');
      expect(r.mouvement!['factureNumero'], 'FN-2026-00001');
      expect(r.mouvement!['versementId'], 'V0');
      final ecr = m.collection('ecritures').toutes;
      expect(ecr, hasLength(2));
      expect(som(ecr, 'debit'), som(ecr, 'credit'));
      expect(som(ecr, 'debit'), 1500);
      // Soldé : plus à rembourser, pas de second paiement, plus de nouveau bon sur le même versement ni le même avoir.
      expect(remboursementsAEffectuer(m.collection(colBonsRetour).toutes, m.collection(colMouvementsCaisse).toutes), isEmpty);
      expect(SessionCaissePoste.rembourser(m, valide, role: 'caissier', maintenant: auj).refus!.code, codeBonDejaRembourse);
      expect(SessionCaissePoste.proposerBon(m, 'AV1', versementId: 'V0', montant: 100, motifCode: 'erreur_facturation', maintenant: auj).refus!.code, codeRemboursementSuperieurAuVerse);
      expect(creditPatientDisponible('P1', m.collection('avoirs').toutes, m.collection(colMouvementsCaisse).toutes), 0);
      // Journal en ajout seul.
      expect(() => m.collection(colMouvementsCaisse).mettreAJour(r.mouvement!['id'], {'montant': 1}), throwsA(isA<EcritureRefusee>()));
      // La session porte le décaissement : théorique 20 000 - 1 500.
      final s = SessionCaissePoste.ouverte(m)!;
      expect(totauxSession(s, mouvements: m.collection(colMouvementsCaisse).toutes).theorique, 18500);
    });

    test('espèces insuffisantes : refus nommé ; alimentation refusée tant que le compte du coffre n’est pas réglé, et sans le geste', () {
      final m = jeu();
      SessionCaissePoste.ouvrir(m, role: 'caissier', billetage: {coupures.firstWhere((c) => c.valeur == 500 && c.nature == 'billet').id: 1}, maintenant: auj);
      final b = SessionCaissePoste.proposerBon(m, 'AV1', versementId: 'V0', montant: 1500, motifCode: 'prise_en_charge_tardive', maintenant: auj);
      SessionCaissePoste.validerBon(m, b.fiche!, role: 'comptable', maintenant: auj);
      final valide = m.collection(colBonsRetour).parId(b.fiche!['id'])!;
      expect(SessionCaissePoste.rembourser(m, valide, role: 'caissier', maintenant: auj).refus!.code, codeRemboursementEspecesInsuffisantes);
      // Liquidité : 500 en caisse pour 1 500 attendus.
      expect(SessionCaissePoste.liquidite(m, auj).alerte!.code, codeAlertLiquidite);
      expect(SessionCaissePoste.alimenter(m, role: 'comptable', montant: 5000, maintenant: auj).refus!.code, codeAlimentationCompteCoffre);
      expect(SessionCaissePoste.alimenter(m, role: 'caissier', montant: 5000, maintenant: auj).refus!.code, codeSessionGesteReserve, reason: 'le caissier n’approvisionne pas sans le geste approvisionner_caisse');
    });

    test('un trop-perçu se rend ou se conserve au crédit du patient, au choix tracé du caissier ; le crédit ne fausse pas l’écart (rattaché au dossier)', () {
      final m = jeu();
      SessionCaissePoste.ouvrir(m, role: 'caissier', billetage: fond(2, 0), maintenant: auj);
      final rendu = SessionCaissePoste.rendreTropPercu(m, role: 'caissier', montant: 500, maintenant: auj, factureId: 'F1');
      expect(rendu.ok, isTrue, reason: '${rendu.refus}');
      expect(rendu.mouvement!['choix'], choixRendre);
      final garde = SessionCaissePoste.conserverTropPercu(m, 'P1', role: 'caissier', montant: 700, maintenant: auj, factureId: 'F1');
      expect(garde.ok, isTrue, reason: '${garde.refus}');
      expect(SessionCaissePoste.creditDuPatient(m, 'P1'), 1500 + 700, reason: 'l’avoir non remboursé et le trop-perçu conservé');
    });
  });

  group('écrans', () {
    testWidgets('« Sessions de caisse » : « Valider la clôture » seulement pour qui détient le geste réservé ; la validation passe la session à CLOTUREE', (t) async {
      Magasin avecAttente() => jeu(plus: {
            'sessionsCaisse': [
              {'id': 'S1', 'numero': 'SC-2026-0001', 'utilisateur': 'autre', 'utilisateurNom': 'Autre', 'poste': 'POSTE', 'ouvreLe': '2026-11-22T08:00:00', 'montantOuverture': 20000, 'montantTheorique': 22000, 'montantReel': 21000, 'ecart': -1000, 'statut': 'EN_ATTENTE_VALIDATION'}
            ]
          });
      await ouvrirEcran(t, avecAttente(), 'm8-sessions-caisse', 'caissier');
      expect(find.byKey(const Key('sessions:valider:S1')), findsNothing);
      final m = avecAttente();
      await ouvrirEcran(t, m, 'm8-sessions-caisse', 'comptable');
      expect(find.byKey(const Key('sessions:valider:S1')), findsOneWidget);
      await t.tap(find.byKey(const Key('sessions:valider:S1')));
      await t.pump(const Duration(milliseconds: 300));
      expect(m.collection(colSessionsCaisse).parId('S1')!['statut'], statutSessionCloturee);
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('« Bons de retour » : le gestionnaire de stock valide, le caissier ne voit pas « Valider » ; « Rembourser » exige une session ouverte', (t) async {
      Magasin avecBon() => jeu(plus: {
            'bonsRetour': [
              {'id': 'B1', 'numero': 'BR-2026-0001', 'avoirId': 'AV1', 'avoirReference': 'AV-2026-0001', 'factureId': 'F1', 'factureNumero': 'FN-2026-00001', 'patientId': 'P1', 'patient': 'PATIENT-TEST A.', 'montant': 1500, 'motif': 'Retour de médicament', 'motifCode': 'retour_medicament', 'statut': 'PROPOSE', 'propositionLe': '2026-11-23T09:00:00'}
            ]
          });
      await ouvrirEcran(t, avecBon(), 'm8-remboursements-caisse', 'caissier');
      expect(find.byKey(const Key('bons:valider:B1')), findsNothing);
      expect(find.byKey(const Key('remboursements:sans-session')), findsOneWidget);
      final m = avecBon();
      await ouvrirEcran(t, m, 'm8-remboursements-caisse', 'stock');
      expect(find.byKey(const Key('bons:valider:B1')), findsOneWidget);
      await t.tap(find.byKey(const Key('bons:valider:B1')));
      await t.pump(const Duration(milliseconds: 300));
      expect(m.collection(colBonsRetour).parId('B1')!['statut'], statutBonValide);
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('« Paramètres de caisse » : réservé au geste ; les coupures du franc se lisent en base', (t) async {
      await ouvrirEcran(t, jeu(), 'm8-parametres-caisse', 'admin');
      expect(find.byKey(const Key('coupures:nouvelle')), findsOneWidget);
      expect(find.byKey(const Key('parametres-caisse:carte:caisse.sessionObligatoire')), findsOneWidget);
    });
  });

  group('suite du lot : numéro provisoire, montant laissé, crédit utilisé, consommable, suivi, ticket (EX-16, EX-24, EX-28, EX-29, EX-30)', () {
    test('EX-24 : sur un fileul rattaché, la session porte un numéro PROVISOIRE par poste ; sur la mère il est définitif d’emblée', () async {
      final fileul = jeu();
      await ServiceInstallation.de(fileul).attacher(StockageMemoire(), const ParametresPoste(uuidPoste: 'u', rejoint: true));
      expect(ServiceInstallation.de(fileul).rattache, isTrue);
      final o = SessionCaissePoste.ouvrir(fileul, role: 'caissier', billetage: fond(1, 0), maintenant: auj);
      expect(o.ok, isTrue, reason: '${o.refus}');
      expect(estNumeroSessionProvisoire(o.fiche!['numero']), isTrue, reason: '${o.fiche!['numero']}');
      expect(o.fiche!['numero'], matches(RegExp(r'^SC-2026-P[A-Z0-9]+-0001$')));
      final mere = jeu();
      expect(SessionCaissePoste.ouvrir(mere, role: 'caissier', billetage: fond(1, 0), maintenant: auj).fiche!['numero'], 'SC-2026-0001');
    });

    test('EX-16 : le montant laissé au tiroir devient le fond attendu de la session suivante ; le reste est versé au comptable ; un versement en cours de session diminue le théorique', () {
      final m = jeu(plus: {'versementsCaisse': const []});
      final o = SessionCaissePoste.ouvrir(m, role: 'caissier', billetage: fond(2, 0), maintenant: auj).fiche!;
      expect(SessionCaissePoste.verserAuComptable(m, role: 'caissier', montant: 5000, maintenant: auj, recuPar: 'Le comptable').ok, isTrue);
      expect(SessionCaissePoste.verserAuComptable(m, role: 'caissier', montant: 99999, maintenant: auj).refus!.code, codeVersementComptableEspeces);
      expect(totauxSession(o, mouvements: m.collection(colMouvementsCaisse).toutes).theorique, 15000);
      // Le caissier compte 15 000, en laisse 4 000 : 11 000 sont versés au comptable.
      final r = SessionCaissePoste.cloturer(m, o, role: 'caissier', billetage: fond(1, 1), maintenant: auj, montantLaisse: 4000);
      expect(r.ok, isTrue, reason: '${r.refus}');
      final s = m.collection(colSessionsCaisse).parId(o['id'])!;
      expect(s['ecart'], 0);
      expect(s['montantLaisse'], 4000);
      expect(s['versementComptable'], 11000);
      final n = SessionCaissePoste.ouvrir(m, role: 'caissier', billetage: fond(0, 0), maintenant: auj.add(const Duration(days: 1)));
      expect(n.fiche!['montantAttenduOuverture'], 4000, reason: 'le fond attendu est le laissé, pas le compté');
    });

    test('EX-28 : le crédit patient solde une pièce par un geste explicite, sans espèces ; refus nommés (autre patient, insuffisant, sans session) ; jamais sans le geste', () {
      Magasin avecCredit() => jeu(plus: {
            'versementsCaisse': const [],
            'factures': [
              facture(),
              {...facture(), 'id': 'F2', 'numero': 'FN-2026-00002', 'patientId': 'P2', 'patient': 'AUTRE'},
            ],
          });
      final m = avecCredit();
      // Sans session ouverte : le verrou de l'encaissement vaut aussi pour l'utilisation d'un crédit.
      expect(() => utiliserCreditPatient(m, 'F1', role: 'caissier', montant: 1000, maintenant: auj), throwsA(isA<RefusCaisse>().having((e) => e.code, 'code', codeSessionRequise)));
      final o = SessionCaissePoste.ouvrir(m, role: 'caissier', billetage: fond(2, 0), maintenant: auj).fiche!;
      expect(SessionCaissePoste.creditDuPatient(m, 'P1'), 1500, reason: 'avoir AV1 non remboursé en espèces');
      expect(m.collection('factures').parId('F1')!['statutPaiement'], 'impayee', reason: 'un crédit ne solde jamais une pièce sans le geste');
      expect(() => utiliserCreditPatient(m, 'F2', role: 'caissier', montant: 500, maintenant: auj, patientId: 'P1'), throwsA(isA<RefusCaisse>().having((e) => e.code, 'code', 'CREDIT_PATIENT_AUTRE_PATIENT')));
      expect(() => utiliserCreditPatient(m, 'F1', role: 'caissier', montant: 1501, maintenant: auj), throwsA(isA<RefusCaisse>().having((e) => e.code, 'code', 'CREDIT_PATIENT_INSUFFISANT')));
      expect(() => utiliserCreditPatient(m, 'F1', role: 'laborantin', montant: 500, maintenant: auj), throwsA(isA<RefusCaisse>().having((e) => e.code, 'code', codeSessionGesteReserve)));
      expect(m.collection('versementsCaisse').toutes, isEmpty, reason: 'un refus n’écrit rien');
      // Le crédit couvre 1 500 sur les 2 000 de la pièce : la prestation (2 000) n'est pas réglée en entier, l'argent reste un acompte non affecté.
      final r = utiliserCreditPatient(m, 'F1', role: 'caissier', montant: 1500, maintenant: auj);
      final v = m.collection('versementsCaisse').toutes.single;
      expect(v['modalite'], codeModaliteCreditPatient);
      expect(v['compte'], '419100');
      expect(v['sessionId'], o['id']);
      expect(SessionCaissePoste.creditDuPatient(m, 'P1'), 0, reason: 'le crédit est consommé');
      expect(m.collection('factures').parId('F1')!['montantPaye'], 1500);
      expect(r.ecritures, isNotEmpty);
      final ecr = m.collection('ecritures').toutes;
      expect(som(ecr, 'debit'), som(ecr, 'credit'), reason: 'RG-10');
      expect(ecr.any((e) => e['compte'] == '419100' && (e['debit'] as num) > 0), isTrue);
      // Aucun mouvement d'espèces : le théorique de la session ne bouge pas, et le crédit n'entre pas dans l'écart.
      expect(totauxSession(o, versements: m.collection('versementsCaisse').toutes).theorique, 20000);
      // Le brouillard le dit comme un mode, jamais comme des espèces.
      final b = brouillardDeSession(o, versements: m.collection('versementsCaisse').toutes, factures: m.collection('factures').toutes);
      expect(b.modes, ['Crédit patient (utilisé)']);
    });

    test('EX-29 : la ligne de nature « consommable » porte sa catégorie ; une ligne sans catégorie est « catégorie non renseignée » au brouillard, jamais répartie au hasard', () {
      final m = jeu(plus: {
        'versementsCaisse': const [],
        'factures': [
          {
            ...facture(),
            'lignes': [
              {'id': 'L1', 'nature': 'consommable', 'categorie': 'consommable', 'designation': 'Gants', 'quantite': 1, 'prixUnitaire': 1000, 'partPatient': 1000, 'statutPaiement': 'du'},
              {'id': 'L2', 'designation': 'Ligne d’avant le lot', 'quantite': 1, 'prixUnitaire': 1000, 'partPatient': 1000, 'statutPaiement': 'du'},
            ],
            'partPatient': 2000,
          }
        ],
      });
      final o = SessionCaissePoste.ouvrir(m, role: 'caissier', billetage: fond(1, 0), maintenant: auj).fiche!;
      encaisserFacture(m, 'F1', lignes: ['L1', 'L2'], versements: [esp(2000)], maintenant: auj);
      final b = brouillardDeSession(o, versements: m.collection('versementsCaisse').toutes, factures: m.collection('factures').toutes);
      expect(b.cellules['Espèces']!['consommables'], 1000);
      expect(b.cellules['Espèces']!['non_renseignee'], 1000);
      expect(b.cellules['Espèces']!.containsKey('actes'), isFalse);
    });

    testWidgets('EX-30 : « Remboursements & annulations » est étendu : session, versement d’origine, statut, valideur, date de paiement ; l’historique reste', (t) async {
      final m = jeu(plus: {
        'sessionsCaisse': [
          {'id': 'S1', 'numero': 'SC-2026-0001', 'utilisateur': 'autre', 'poste': 'POSTE', 'statut': 'CLOTUREE', 'montantOuverture': 1000}
        ],
        'bonsRetour': [
          {'id': 'B1', 'numero': 'BR-2026-0001', 'avoirId': 'AV1', 'avoirReference': 'AV-2026-0001', 'factureId': 'F1', 'factureNumero': 'FN-2026-00001', 'patientId': 'P1', 'patient': 'PATIENT-TEST A.', 'montant': 1500, 'versementId': 'V0', 'versementModaliteLibelle': 'Espèces', 'versementMontant': 1500, 'motifCode': 'retour_medicament', 'motif': 'Retour', 'propositionPar': 'x', 'propositionLe': '2026-11-23T09:00:00', 'decisionPar': 'Karim Stock', 'statut': 'VALIDE'},
        ],
        'mouvementsCaisse': [
          {'id': 'M1', 'numero': 'MC-2026-0001', 'sens': 'remboursement', 'bonId': 'B1', 'montant': 1500, 'sessionId': 'S1', 'dateHeure': '2026-11-23T09:30:00', 'statut': 'actif'},
        ],
        'remboursements': [
          {'id': 'RBT1', 'reference': 'RB-00001', 'date': '2026-11-01', 'factureNumero': 'FN-X', 'patient': 'Ancien', 'nature': 'Remboursement', 'montant': 300, 'motif': 'avant le lot', 'autorisePar': 'DAF', 'statut': 'actif'},
        ],
      });
      await ouvrirEcran(t, m, 'm8-remboursements', 'comptable');
      expect(find.text('Suivi des remboursements (bons de retour et d’avoir)'), findsOneWidget);
      expect(find.text('BR-2026-0001'), findsOneWidget);
      expect(find.text('SC-2026-0001'), findsOneWidget, reason: 'la session qui a payé');
      expect(find.text('Karim Stock'), findsOneWidget, reason: 'le valideur');
      expect(find.text('Payé'), findsOneWidget);
      // L'historique d'avant le lot reste, sa session se dit « non rattachée », jamais zéro.
      expect(find.text('RB-00001'), findsOneWidget);
      expect(find.text('Non rattachée à une session'), findsWidgets);
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('ticket rouleau 80 mm de clôture : le bouton ouvre l’aperçu du ticket avec l’en-tête officiel, l’agent et le statut', (t) async {
      final m = jeu(plus: {
        'versementsCaisse': const [],
        'sessionsCaisse': [
          {'id': 'S1', 'numero': 'SC-2026-0001', 'utilisateur': 'autre', 'utilisateurNom': 'Autre', 'poste': 'POSTE', 'ouvreLe': '2026-11-22T08:00:00', 'fermeLe': '2026-11-22T18:00:00', 'montantOuverture': 20000, 'montantTheorique': 20000, 'montantReel': 20000, 'ecart': 0, 'montantLaisse': 5000, 'versementComptable': 15000, 'statut': 'EN_ATTENTE_VALIDATION'}
        ]
      });
      await ouvrirEcran(t, m, 'm8-sessions-caisse', 'comptable');
      await t.tap(find.byTooltip('Ticket de clôture (80 mm)').first);
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('Ticket de clôture de caisse'), findsOneWidget);
      expect(find.byKey(const Key('impression:ticket')), findsOneWidget);
      expect(find.textContaining('Clôture de caisse N° SC-2026-0001'), findsOneWidget);
      expect(find.text('THÉORIQUE'), findsWidgets);
      expect(find.text('Laissé au tiroir'), findsWidgets);
      await t.pump(const Duration(seconds: 10));
    });
  });
}
