import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

/// LA CAISSE PAR SESSIONS (lot SESS-CAISSE, PRD EX-01 à EX-30, section BK de la Direction du 23/11/2026) : billetage, ouverture, verrou, clôture, brouillard, bons de retour avec versement
/// d'origine, remboursement, alimentation, liquidité, écart de caisse, trop-perçu, rejeu. Port adapté des essais de SIGH-CBG : les gestes, le code du verrou et le versement d'origine sont ceux
/// du PRD de CNT.
void main() {
  final gestes = DroitsGestes(fiches: const []);
  final coupures = coupuresEnService(const []);
  String id(String nom) => coupures.firstWhere((c) => c.nom() == nom).id;
  Map<String, Object?> billets(Map<String, int> m) => {for (final e in m.entries) id(e.key): e.value};

  ResultatSession ouvrir({
    List<Map<String, Object?>> sessions = const [],
    String utilisateur = 'u1',
    String poste = 'P1',
    int fixe = 0,
    Map<String, int>? b,
    String role = 'caissier',
    String tiroir = '',
    bool plusieurs = false,
    bool rapide = false,
    String motifRapide = '',
    int seuil = 0,
  }) =>
      ouvrirSession(
        sessions: sessions,
        id: 'S-${sessions.length + 1}',
        utilisateur: utilisateur,
        role: role,
        gestes: gestes,
        poste: poste,
        billetage: billets(b ?? {'b10000': 2, 'b5000': 1, 'p100': 5}),
        coupures: coupures,
        maintenant: '2026-11-23T08:00:00.000',
        fondFixe: fixe,
        tiroir: tiroir,
        plusieursParGuichet: plusieurs,
        rapide: rapide,
        motifRapide: motifRapide,
        seuilEcart: seuil,
      );

  group('coupures et billetage (EX-05, EX-06)', () {
    test('défaut semé : billets 10 000 à 500, pièces 500 à 5 ; une fiche archivée est absente ; la plus grande d’abord', () {
      final s = coupuresCaisseSemence();
      expect([for (final c in s) if (c['nature'] == 'billet') c['valeur']], [10000, 5000, 2000, 1000, 500]);
      expect([for (final c in s) if (c['nature'] == 'piece') c['valeur']], [500, 250, 100, 50, 25, 10, 5]);
      expect(coupures.first.valeur, 10000);
      final fiches = [
        {'id': 'X1', 'valeur': 1000, 'nature': 'billet', 'actif': true},
        {'id': 'X2', 'valeur': 500, 'nature': 'piece', 'statut': 'archive'},
      ];
      expect(coupuresEnService(fiches).map((c) => c.id), ['X1']);
    });

    test('total, valeur gelée sur la ligne, refus d’une coupure inconnue et d’une quantité invalide', () {
      final r = totalBilletage(billets({'b10000': 2, 'p100': 5}), coupures);
      expect(r.total, 20500);
      expect(r.lignes.first['valeur'], 10000);
      expect(totalBilletage({'ZZ': 1}, coupures).refus!.code, codeBilletageCoupureInconnue);
      expect(totalBilletage({id('b10000'): -1}, coupures).refus!.code, codeBilletageQuantiteInvalide);
      expect(totalBilletage({id('b10000'): 1.5}, coupures).refus!.code, codeBilletageQuantiteInvalide);
    });

    test('régler les coupures est un geste réservé : refus nommé sans lui, doublon, valeur invalide, dernière coupure', () {
      expect(refusCoupure(gestes: gestes, role: 'caissier', valeur: 200, nature: 'billet', existantes: const [])!.code, codeParametresCaisseGeste);
      expect(refusCoupure(gestes: gestes, role: 'admin', valeur: 200, nature: 'billet', existantes: const []), isNull);
      expect(refusCoupure(gestes: gestes, role: 'da', valeur: 10000, nature: 'billet', existantes: const [])!.code, codeCoupureDoublon);
      expect(refusCoupure(gestes: gestes, role: 'admin', valeur: 0, nature: 'billet', existantes: const [])!.code, codeCoupureValeur);
      expect(refusCoupure(gestes: gestes, role: 'admin', valeur: 5, nature: 'jeton', existantes: const [])!.code, codeCoupureNature);
      expect(refusArchivageCoupure(gestes: gestes, role: 'admin', existantes: [{'id': 'U', 'valeur': 5, 'nature': 'piece'}], id: 'U')!.code, codeCoupureDerniere);
      expect(refusCompteCoffre('571000')!.code, codeCoffreCompteCaisse);
      expect(refusCompteCoffre('411000')!.code, codeCoffreCompteInconnu);
      expect(refusCompteCoffre('571100'), isNull);
      expect(refusCompteCoffre(''), isNull);
    });
  });

  group('ouverture (EX-02, EX-03, EX-07, EX-08)', () {
    test('sans le geste réservé : refus nommé (le caissier l’a d’origine, le comptable non)', () {
      expect(ouvrir().ok, isTrue);
      final r = ouvrir(role: 'comptable');
      expect(r.refus!.code, codeSessionGesteReserve);
      expect(r.refus!.geste, gesteOuvrirSessionCaisse);
    });

    test('la fiche porte fond, billetage, source de comparaison, statut OUVERTE et un numéro SC-AAAA-nnnn de la fabrique unique', () {
      final f = ouvrir().fiche!;
      expect(f['montantOuverture'], 25500);
      expect(f['statut'], statutSessionOuverte);
      expect(f['numero'], 'SC-2026-0001');
      expect(f['ecartOuverture'], isNull, reason: 'sans clôture précédente : fond d’origine inconnu, jamais zéro');
      expect(f['sourceAttenduOuverture'], 'aucun');
      final suivante = ouvrir(sessions: [{...f, 'statut': statutSessionCloturee}], utilisateur: 'u2').fiche!;
      expect(suivante['numero'], 'SC-2026-0002');
    });

    test('une seule session ouverte par caissier et par poste ; plusieurs par guichet seulement avec un tiroir propre (réglage)', () {
      final s1 = ouvrir().fiche!;
      expect(ouvrir(sessions: [s1]).refus!.code, codeSessionDejaOuverte);
      final guichet = ouvrir(sessions: [s1], utilisateur: 'u2');
      expect(guichet.refus!.code, codePosteDejaOuvert);
      expect(guichet.refus!.geste, contains('plusieursSessionsParGuichet'));
      expect(ouvrir(sessions: [s1], utilisateur: 'u2', poste: 'P2').ok, isTrue);
      final t1 = ouvrir(tiroir: 'T1', plusieurs: true).fiche!;
      expect(ouvrir(sessions: [t1], utilisateur: 'u2', plusieurs: true).refus!.code, codeSessionTiroirRequis);
      expect(ouvrir(sessions: [t1], utilisateur: 'u2', plusieurs: true, tiroir: 'T1').refus!.code, codeSessionTiroirDejaUtilise);
      expect(ouvrir(sessions: [t1], utilisateur: 'u2', plusieurs: true, tiroir: 'T2').ok, isTrue);
    });

    test('l’écart avec le fond reporté de la clôture précédente est dit dès l’ouverture, écrit, et ne bloque jamais', () {
      final prec = {'id': 'S0', 'utilisateur': 'u0', 'poste': 'P1', 'statut': statutSessionCloturee, 'montantReel': 30000, 'fermeLe': '2026-11-22T18:00:00'};
      final r = ouvrir(sessions: [prec]);
      expect(r.ok, isTrue);
      expect(r.fiche!['ecartOuverture'], -4500);
      expect(r.fiche!['sourceAttenduOuverture'], 'cloture_precedente');
      expect(r.alertes.single.code, codeOuvertureEcart);
      expect(ouvrir(sessions: [prec], b: {'b10000': 3}).alertes, isEmpty);
      final fixe = ouvrir(sessions: [prec], fixe: 25500);
      expect(fixe.fiche!['sourceAttenduOuverture'], 'fond_fixe');
      expect(fixe.alertes, isEmpty);
    });

    test('le seuil d’écart d’ouverture est un paramètre : 0 non évalué (aucune alerte de seuil), au-delà du seuil la DAF est alertée', () {
      final prec = {'id': 'S0', 'utilisateur': 'u0', 'poste': 'P1', 'statut': statutSessionCloturee, 'montantReel': 30000, 'fermeLe': '2026-11-22T18:00:00'};
      expect(ouvrir(sessions: [prec]).alertes.map((a) => a.code), isNot(contains(codeOuvertureEcartSeuil)));
      expect(ouvrir(sessions: [prec], seuil: 4000).alertes.map((a) => a.code), containsAll([codeOuvertureEcartSeuil, codeOuvertureEcart]));
      expect(ouvrir(sessions: [prec], seuil: 4500).alertes.map((a) => a.code), isNot(contains(codeOuvertureEcartSeuil)));
    });

    test('un tiroir se compare à sa propre clôture précédente', () {
      final cloT1 = {'id': 'S0', 'utilisateur': 'u0', 'poste': 'P1', 'tiroir': 'T1', 'statut': statutSessionCloturee, 'montantReel': 50000, 'fermeLe': '2026-11-22T18:00:00'};
      final cloT2 = {'id': 'S00', 'utilisateur': 'u0', 'poste': 'P1', 'tiroir': 'T2', 'statut': statutSessionCloturee, 'montantReel': 7000, 'fermeLe': '2026-11-22T19:00:00'};
      expect(ouvrir(sessions: [cloT1, cloT2], tiroir: 'T1', plusieurs: true).fiche!['montantAttenduOuverture'], 50000);
    });

    test('ouverture rapide : fond 0, motif obligatoire, jamais bloquante ; la clôture non validée rend le fond attendu « à confirmer »', () {
      expect(ouvrir(rapide: true).refus!.code, codeOuvertureRapideMotif);
      final r = ouvrir(rapide: true, motifRapide: 'Urgence : accouchement en cours');
      expect(r.ok, isTrue);
      expect(r.fiche!['montantOuverture'], 0);
      expect(r.fiche!['ouvertureRapide'], true);
      expect(r.alertes.map((a) => a.code), contains(codeOuvertureRapide));
      final attente = {...ouvrir().fiche!, 'statut': statutSessionEnAttente, 'montantReel': 20000, 'fermeLe': '2026-11-22T18:00:00'};
      final suite = ouvrir(sessions: [attente], utilisateur: 'u2', poste: 'P1');
      expect(suite.ok, isTrue, reason: 'une session en attente de validation n’empêche pas d’ouvrir la suivante (Q4)');
      expect(suite.fiche!['attenduAConfirmer'], true);
      expect(suite.alertes.map((a) => a.code), contains(codeFondAConfirmer));
      final validee = ouvrir(sessions: [{...attente, 'statut': statutSessionCloturee}], utilisateur: 'u2');
      expect(validee.fiche!.containsKey('attenduAConfirmer'), isFalse);
    });

    test('verrou : sans session OUVERTE le refus est nommé SESSION_CAISSE_ABSENTE ; avec, il disparaît ; la session d’un autre ne compte pas', () {
      final s1 = ouvrir().fiche!;
      expect(codeSessionRequise, 'SESSION_CAISSE_ABSENTE');
      expect(refusSessionRequise(const [], utilisateur: 'u1', poste: 'P1')!.code, codeSessionRequise);
      expect(refusSessionRequise([s1], utilisateur: 'u1', poste: 'P1'), isNull);
      expect(refusSessionRequise([s1], utilisateur: 'u2', poste: 'P1')!.code, codeSessionRequise);
      expect(refusSessionRequise([{...s1, 'statut': statutSessionEnAttente}], utilisateur: 'u1', poste: 'P1')!.code, codeSessionRequise);
    });
  });

  group('totaux, clôture, validation (EX-11, EX-14, EX-15)', () {
    final session = ouvrir().fiche!;
    final versements = [
      {'id': 'V1', 'sessionId': 'S-1', 'montant': 10000, 'modalite': 'especes', 'compte': '571000', 'modaliteLibelle': 'Espèces', 'factureId': 'F1', 'lignes': ['L1']},
      {'id': 'V2', 'sessionId': 'S-1', 'montant': 4000, 'modalite': 'mobile_money', 'compte': '521000', 'modaliteLibelle': 'Mobile money', 'operateurLibelle': 'MTN', 'factureId': 'F1', 'lignes': ['L2']},
      {'id': 'V3', 'sessionId': 'S-1', 'sens': 'contrepassation', 'montant': 1000, 'modalite': 'especes', 'compte': '571000', 'modaliteLibelle': 'Espèces', 'factureId': 'F1', 'lignes': ['L1']},
      {'id': 'V9', 'sessionId': 'S-AUTRE', 'montant': 99999, 'modalite': 'especes', 'compte': '571000'},
    ];
    final mouvements = [
      {'id': 'M1', 'sessionId': 'S-1', 'sens': sensRemboursement, 'montant': 2000},
      {'id': 'M2', 'sessionId': 'S-1', 'sens': sensAlimentation, 'montant': 5000},
    ];

    test('théorique = fond + espèces − contre-passations − remboursements + alimentations ; mobile money et TPE hors du tiroir, au brouillard par mode', () {
      final t = totauxSession(session, versements: versements, mouvements: mouvements);
      expect(t.theorique, 25500 + 10000 - 1000 - 2000 + 5000);
      expect(t.parMode['Espèces'], 9000);
      expect(t.parMode['Mobile money : MTN'], 4000);
    });

    test('« espèces » se lit au compte de trésorerie de la modalité, pas à un code ; un remboursement sur la modalité d’origine ne sort pas du tiroir', () {
      final v = [
        {'sessionId': 'S-1', 'montant': 700, 'modalite': 'liquide', 'compte': '571000'},
        {'sessionId': 'S-1', 'montant': 300, 'modalite': 'banque', 'compte': '521000'},
      ];
      expect(totauxSession(session, versements: v).encaissementsEspeces, 700);
      final hors = [{'sessionId': 'S-1', 'sens': sensRemboursement, 'montant': 500, 'especes': false}];
      expect(totauxSession(session, mouvements: hors).theorique, 25500);
    });

    test('clôture : écart non nul sans motif refusé ; avec motif, EN_ATTENTE_VALIDATION, théorique, réel et écart écrits ; le seuil de clôture alerte', () {
      Map<String, Object?> clore({String motif = '', int seuil = 0}) => {
            'r': cloturerSession(
                session: session,
                utilisateur: 'u1',
                role: 'caissier',
                gestes: gestes,
                billetage: billets({'b10000': 3, 'b5000': 1, 'p100': 5}),
                coupures: coupures,
                maintenant: '2026-11-23T18:00:00',
                versements: versements,
                mouvements: mouvements,
                motifEcart: motif,
                seuilEcart: seuil)
          };
      expect((clore()['r']! as ResultatSession).refus!.code, codeClotureMotifEcart);
      final r = clore(motif: 'Monnaie rendue en trop')['r']! as ResultatSession;
      expect(r.ok, isTrue);
      expect(r.fiche!['statut'], statutSessionEnAttente);
      expect(r.fiche!['montantTheorique'], 37500);
      expect(r.fiche!['montantReel'], 35500);
      expect(r.fiche!['ecart'], -2000);
      expect(r.alertes.single.code, codeOuvertureEcart);
      final seuil = clore(motif: 'x', seuil: 1000)['r']! as ResultatSession;
      expect(seuil.alertes.map((a) => a.code), contains(codeClotureEcartSeuil));
    });

    test('clôture sans écart : aucun motif ; seul le caissier de la session la clôture, avec le geste réservé de clôture ; une session déjà clôturée est refusée', () {
      final exact = billets({'b10000': 3, 'b5000': 1, 'p100': 5, 'b2000': 1});
      final r = cloturerSession(session: session, utilisateur: 'u1', role: 'caissier', gestes: gestes, billetage: exact, coupures: coupures, maintenant: 'x', versements: versements, mouvements: mouvements);
      expect(r.ok, isTrue);
      expect(r.fiche!['ecart'], 0);
      expect(r.ecritures, isEmpty);
      expect(r.fiche!.containsKey('ecartStatut'), isFalse);
      expect(cloturerSession(session: session, utilisateur: 'u2', role: 'caissier', gestes: gestes, billetage: exact, coupures: coupures, maintenant: 'x').refus!.code, codeSessionAutreCaissier);
      expect(cloturerSession(session: r.fiche!, utilisateur: 'u1', role: 'caissier', gestes: gestes, billetage: exact, coupures: coupures, maintenant: 'x').refus!.code, codeSessionNonOuverte);
      expect(cloturerSession(session: session, utilisateur: 'u1', role: 'comptable', gestes: gestes, billetage: exact, coupures: coupures, maintenant: 'x').refus!.geste, gesteCloturerSessionCaisse);
    });

    test('validation : DAF et comptable d’origine, pas le caissier ; la fiche de rôle règle ; jamais par l’agent de la session ; une session non en attente est refusée', () {
      final attente = {...session, 'statut': statutSessionEnAttente};
      expect(validerCloture(session: attente, utilisateur: 'c1', role: 'caissier', gestes: gestes, maintenant: 'x').refus!.code, codeSessionGesteReserve);
      for (final role in ['comptable', 'da']) {
        final r = validerCloture(session: attente, utilisateur: 'c1', role: role, gestes: gestes, maintenant: '2026-11-23T19:00:00');
        expect(r.fiche!['statut'], statutSessionCloturee, reason: role);
        expect(r.fiche!['valideePar'], 'c1');
      }
      expect(validerCloture(session: session, utilisateur: 'c1', role: 'comptable', gestes: gestes, maintenant: 'x').refus!.code, codeSessionNonEnAttente);
      final accorde = DroitsGestes(fiches: [
        {'id': 'R1', 'role': 'caissier', 'droitsGestes': {gesteValiderClotureCaisse: true}}
      ]);
      expect(validerCloture(session: attente, utilisateur: 'c1', role: 'caissier', gestes: accorde, maintenant: 'x').ok, isTrue);
      expect(validerCloture(session: attente, utilisateur: 'u1', role: 'caissier', gestes: accorde, maintenant: 'x').refus!.code, codeClotureValideeParSonAgent);
      expect(validerCloture(session: attente, utilisateur: 'u1', role: 'comptable', gestes: gestes, maintenant: 'x').refus!.code, codeClotureValideeParSonAgent, reason: 'personne, comptable compris, ne valide sa propre session (Q1)');
    });

    test('brouillard : mode x catégorie, contre-passations déduites, total exact, versement sans ligne retrouvée « non ventilé »', () {
      final factures = [
        {
          'id': 'F1',
          'lignes': [
            {'id': 'L1', 'nature': 'medicament', 'partPatient': 6000},
            {'id': 'L2', 'nature': 'acte', 'partPatient': 4000},
          ]
        }
      ];
      final vs = [
        {'sessionId': 'S-1', 'montant': 10000, 'modalite': 'especes', 'modaliteLibelle': 'Espèces', 'factureId': 'F1', 'lignes': ['L1', 'L2']},
        {'sessionId': 'S-1', 'sens': 'contrepassation', 'montant': 1000, 'modalite': 'especes', 'modaliteLibelle': 'Espèces', 'factureId': 'F1', 'lignes': ['L1', 'L2']},
        {'sessionId': 'S-1', 'montant': 777, 'modalite': 'tpe', 'modaliteLibelle': 'Carte', 'factureId': 'F?', 'lignes': ['L?']},
      ];
      final b = brouillardDeSession(session, versements: vs, factures: factures);
      expect(b.cellules['Espèces']!['medicaments'], 5400);
      expect(b.cellules['Espèces']!['actes'], 3600);
      expect(b.cellules['Carte']!['non_ventile'], 777);
      expect(b.total, 9000 + 777);
      expect(b.totalCategorie('medicaments'), 5400);
    });
  });

  group('écart de caisse : compte d’attente puis qualification par le comptable (EX-18)', () {
    final session = ouvrir(b: {'b10000': 2}).fiche!;
    ResultatSession clore(Map<String, int> compte, {ComptesCaisse comptes = const ComptesCaisse()}) => cloturerSession(
        session: session, utilisateur: 'u1', role: 'caissier', gestes: gestes, billetage: billets(compte), coupures: coupures, maintenant: '2026-11-23T18:00:00', motifEcart: 'comptage', comptes: comptes);
    double somme(List<Map<String, Object?>> e, String compte, String sens) => e.where((x) => x['compte'] == compte).fold(0.0, (a, x) => a + (x[sens]! as num));

    test('un manquant : débit attente (471) / crédit caisse ; un excédent : débit caisse / crédit attente ; équilibré ; compte lu du paramètre', () {
      final r = clore({'b10000': 1, 'b5000': 1});
      expect(r.fiche!['ecart'], -5000);
      expect(r.fiche!['ecartStatut'], ecartEnAttenteQualification);
      expect(somme(r.ecritures, compteAttenteEcartGraine, 'debit'), 5000);
      expect(somme(r.ecritures, compteCaisse, 'credit'), 5000);
      expect(r.ecritures.fold<double>(0, (a, e) => a + (e['debit']! as num)), r.ecritures.fold<double>(0, (a, e) => a + (e['credit']! as num)));
      final ex = clore({'b10000': 2, 'b500': 3});
      expect(somme(ex.ecritures, compteCaisse, 'debit'), 1500);
      expect(somme(clore({'b10000': 1}, comptes: const ComptesCaisse(attenteEcart: '471900')).ecritures, '471900', 'debit'), 10000);
      final c = ComptesCaisse.depuis((k) => {cleCaisseCompteEcartManquant: '658100', cleCaisseCompteEcartExcedent: ' '}[k]);
      expect(c.ecartManquant, '658100');
      expect(c.ecartExcedent, compteEcartExcedentGraine);
    });

    final manquant = {...clore({'b10000': 1, 'b5000': 1}).fiche!};
    final excedent = {...clore({'b10000': 2, 'b500': 3}).fiche!, 'id': 'S-2'};
    ResultatMouvement qualifier(Map<String, Object?> s, String q, {String role = 'comptable', String utilisateur = 'c1', String motif = 'erreur de rendu de monnaie', List<Map<String, Object?>> mouvements = const [], DroitsGestes? g}) =>
        qualifierEcart(session: s, qualification: q, motif: motif, utilisateur: utilisateur, role: role, gestes: g ?? gestes, mouvements: mouvements, id: 'MV1', maintenant: '2026-11-24T09:00:00');

    test('le comptable qualifie : écriture de régularisation datée et motivée qui solde l’attente ; la session close n’est pas réécrite', () {
      final r = qualifier(manquant, qualificationManquant);
      expect(r.ok, isTrue);
      expect(r.mouvement!['sens'], sensRegularisationEcart);
      expect(r.mouvement!['date'], '2026-11-24');
      expect(somme(r.ecritures, compteEcartManquantGraine, 'debit'), 5000);
      expect(somme(r.ecritures, compteAttenteEcartGraine, 'credit'), 5000);
      expect(statutEcart(manquant, const []), ecartEnAttenteQualification);
      expect(statutEcart(manquant, [r.mouvement!]), ecartQualifie);
      expect(manquant['statut'], statutSessionEnAttente);
      final e = qualifier(excedent, qualificationExcedent);
      expect(somme(e.ecritures, compteEcartExcedentGraine, 'credit'), 1500);
      expect(totauxSession(session, mouvements: [r.mouvement!]).theorique, 20000, reason: 'aucune espèce ne bouge');
    });

    test('refus nommés : geste, agent de la session, qualification incohérente, motif absent, déjà qualifié, sans écart, session ouverte', () {
      expect(qualifier(manquant, qualificationManquant, role: 'caissier').refus!.code, codeEcartGesteReserve);
      expect(qualifier(manquant, qualificationManquant, utilisateur: 'u1').refus!.code, codeEcartParSonAgent);
      expect(qualifier(manquant, qualificationExcedent).refus!.code, codeEcartQualificationIncoherente);
      expect(qualifier(manquant, qualificationManquant, motif: ' ').refus!.code, codeEcartMotifRequis);
      final deja = qualifier(manquant, qualificationManquant).mouvement!;
      expect(qualifier(manquant, qualificationManquant, mouvements: [deja]).refus!.code, codeEcartDejaQualifie);
      expect(qualifier({...manquant, 'ecart': 0}, qualificationManquant).refus!.code, codeEcartNul);
      expect(qualifier({...manquant, 'statut': statutSessionOuverte}, qualificationManquant).refus!.code, codeEcartSessionOuverte);
      final fiches = DroitsGestes(fiches: [
        {'id': 'R1', 'role': 'da', 'droitsGestes': {gesteQualifierEcartCaisse: true}},
        {'id': 'R2', 'role': 'comptable', 'droitsGestes': {gesteQualifierEcartCaisse: false}},
      ]);
      expect(qualifier(manquant, qualificationManquant, role: 'da', g: fiches).ok, isTrue);
      expect(qualifier(manquant, qualificationManquant, g: fiches).refus!.code, codeEcartGesteReserve);
      expect(ecartsAQualifier([manquant, excedent], const []).length, 2);
      expect(ecartsAQualifier([manquant, excedent], [deja]).single['id'], excedent['id']);
    });
  });

  group('bons de retour avec versement d’origine, remboursement, alimentation, liquidité (EX-09, EX-12, EX-13, EX-19 à EX-21)', () {
    final avoir = {'id': 'AV1', 'reference': 'AV-2026-0001', 'factureId': 'F1', 'factureNumero': 'FN-1', 'patientId': 'P1', 'patient': 'Patient Test', 'montant': 6000, 'remboursement': 'creance', 'statut': 'actif'};
    final vEsp = {'id': 'V1', 'factureId': 'F1', 'factureNumero': 'FN-1', 'montant': 6000, 'modalite': 'especes', 'compte': '571000'};
    final vMm = {'id': 'V2', 'factureId': 'F1', 'factureNumero': 'FN-1', 'montant': 6000, 'modalite': 'mobile_money', 'compte': '521000', 'modaliteLibelle': 'Mobile money'};

    ResultatBon proposer({Map<String, Object?>? av, Map<String, Object?>? versement, List<Map<String, Object?>> bons = const [], num montant = 4000, String motif = 'retour_medicament'}) => proposerBon(
        avoir: av ?? avoir, bons: bons, mouvements: const [], id: 'B${bons.length + 1}', montant: montant, motifCode: motif, utilisateur: 'u1', maintenant: '2026-11-23T10:00:00', versement: versement ?? vEsp);

    test('un bon se rattache à un avoir ET à un versement d’origine ; pas de versement ou versement d’une autre pièce : REMBOURSEMENT_ORIGINE_ABSENTE', () {
      final b = proposer().fiche!;
      expect(b['versementId'], 'V1');
      expect(b['especes'], true);
      expect(b['numero'], 'BR-2026-0001');
      expect(proposerBon(avoir: avoir, bons: const [], mouvements: const [], id: 'B', montant: 1, motifCode: 'retour_medicament', utilisateur: 'u', maintenant: 'x').refus!.code, codeRemboursementOrigineAbsente);
      expect(proposer(versement: {...vEsp, 'factureNumero': 'FN-AUTRE'}).refus!.code, codeRemboursementOrigineAbsente);
      expect(proposer(versement: {...vEsp, 'statut': 'archive'}).refus!.code, codeRemboursementOrigineAbsente);
      expect(proposerBon(avoir: null, bons: const [], mouvements: const [], id: 'B', montant: 1, motifCode: 'retour_medicament', utilisateur: 'u', maintenant: 'x', versement: vEsp).refus!.code, codeBonAvoirRequis);
      expect(proposer(motif: 'caprice').refus!.code, codeBonMotifInconnu);
      expect(proposer(montant: 0).refus!.code, codeBonMontantInvalide);
      expect(proposer(av: {...avoir, 'remboursement': 'especes'}).refus!.code, codeBonAvoirDejaRembourse);
    });

    test('jamais de double remboursement : le cumul des bons d’un versement ne dépasse pas ce versement (REMBOURSEMENT_SUPERIEUR_AU_VERSE) ; un bon refusé libère le montant', () {
      final petit = {...vEsp, 'montant': 5000};
      final b1 = proposer(versement: petit, montant: 4000).fiche!;
      final r = proposer(versement: petit, bons: [b1], montant: 1500);
      expect(r.refus!.code, codeRemboursementSuperieurAuVerse);
      expect(r.refus!.motif, contains('1 000'));
      expect(proposer(versement: petit, bons: [b1], montant: 1000).ok, isTrue);
      expect(proposer(versement: petit, bons: [{...b1, 'statut': statutBonRefuse}], montant: 5000).ok, isTrue);
      expect(proposer(versement: {...vEsp, 'id': 'V3', 'montant': 9000}, bons: [b1], montant: 3000).refus!.code, codeBonDepasseAvoir, reason: 'le plafond de l’avoir tient aussi');
    });

    test('valider un remboursement : un seul geste ; retour de médicament par le gestionnaire de stock, la DAF, le comptable, le pharmacien ; les autres motifs exigent la validation financière', () {
      final med = proposer().fiche!;
      final autre = proposer(motif: 'erreur_facturation').fiche!;
      for (final r in ['stock', 'pharmacien', 'comptable', 'da']) {
        expect(validerBon(bon: med, utilisateur: 'x', role: r, gestes: gestes, maintenant: 'x').ok, isTrue, reason: r);
      }
      expect(validerBon(bon: autre, utilisateur: 'x', role: 'pharmacien', gestes: gestes, maintenant: 'x').refus!.code, codeBonValidationFinanciere);
      expect(validerBon(bon: autre, utilisateur: 'x', role: 'stock', gestes: gestes, maintenant: 'x').refus!.code, codeBonValidationFinanciere);
      expect(validerBon(bon: autre, utilisateur: 'x', role: 'comptable', gestes: gestes, maintenant: 'x').ok, isTrue);
      expect(validerBon(bon: med, utilisateur: 'x', role: 'caissier', gestes: gestes, maintenant: 'x').refus!.code, codeBonGesteReserve);
      expect(validerBon(bon: med, utilisateur: 'x', role: 'pharmacien', gestes: gestes, maintenant: 'x', refuser: true).refus, isNotNull);
      expect(validerBon(bon: med, utilisateur: 'x', role: 'pharmacien', gestes: gestes, maintenant: 'x', refuser: true, motifRefus: 'hors délai').fiche!['statut'], statutBonRefuse);
      final valide = validerBon(bon: med, utilisateur: 'p', role: 'pharmacien', gestes: gestes, maintenant: 'x').fiche!;
      expect(validerBon(bon: valide, utilisateur: 'p', role: 'pharmacien', gestes: gestes, maintenant: 'x').refus!.code, codeBonNonPropose);
      final fiches = DroitsGestes(fiches: [
        {'id': 'R1', 'role': 'pharmacien', 'droitsGestes': {gesteValiderRemboursement: false}}
      ]);
      expect(validerBon(bon: med, utilisateur: 'x', role: 'pharmacien', gestes: fiches, maintenant: 'x').refus!.code, codeBonGesteReserve);
    });

    final session = {...ouvrir().fiche!};
    final valide = validerBon(bon: proposer().fiche!, utilisateur: 'p', role: 'pharmacien', gestes: gestes, maintenant: 'x').fiche!;

    ResultatMouvement rembourser({Map<String, Object?>? bon, Map<String, Object?>? s, List<Map<String, Object?>> mouvements = const [], String role = 'caissier', num? montant}) => rembourserBon(
        bon: bon ?? valide, session: s ?? session, utilisateur: 'u1', role: role, gestes: gestes, mouvements: mouvements, id: 'MV${mouvements.length + 1}', maintenant: '2026-11-23T11:00:00', montant: montant);

    test('le remboursement exige session ouverte, geste, bon validé ; il décaisse des espèces, l’écriture est équilibrée, le bon soldé ne se rembourse plus', () {
      expect(rembourserBon(bon: valide, session: null, utilisateur: 'u1', role: 'caissier', gestes: gestes, mouvements: const [], id: 'M', maintenant: 'x').refus!.code, codeSessionRequise);
      expect(rembourser(role: 'pharmacien').refus!.code, codeSessionGesteReserve);
      expect(rembourser(bon: {...valide, 'statut': statutBonPropose}).refus!.code, codeBonNonValide);
      final r = rembourser();
      expect(r.ok, isTrue);
      expect(r.mouvement!['montant'], 4000);
      expect(r.mouvement!['versementId'], 'V1');
      expect(r.mouvement!['especes'], true);
      expect(r.ecritures, hasLength(2));
      expect(r.ecritures.fold<num>(0, (a, e) => a + (e['debit'] as num)), r.ecritures.fold<num>(0, (a, e) => a + (e['credit'] as num)));
      expect(r.ecritures.first['compte'], compteClientsPatients, reason: 'l’avoir de CNT crédite le 411 : le remboursement le solde');
      expect(r.ecritures.last['compte'], compteCaisse);
      expect(rembourser(mouvements: [r.mouvement!]).refus!.code, codeBonDejaRembourse);
      final partiel = rembourser(montant: 1500);
      expect(rembourser(mouvements: [partiel.mouvement!], montant: 3000).refus!.code, codeBonMontantInvalide);
      expect(remboursementsAEffectuer([valide], [partiel.mouvement!]).single.reste, 2500);
      expect(remboursementsAEffectuer([valide], [r.mouvement!]), isEmpty);
      expect(remboursementsAEffectuer([{...valide, 'statut': statutBonPropose}], const []), isEmpty);
    });

    test('espèces insuffisantes : refus nommé qui dit d’alimenter la caisse ; sur mobile money le remboursement sort de la modalité d’origine, pas du tiroir', () {
      final petite = {...session, 'montantOuverture': 1000};
      final r = rembourserBon(bon: valide, session: petite, utilisateur: 'u1', role: 'caissier', gestes: gestes, mouvements: const [], id: 'M', maintenant: 'x');
      expect(r.refus!.code, codeRemboursementEspecesInsuffisantes);
      expect(r.refus!.geste, contains('Alimenter'));
      final bonMm = validerBon(bon: proposer(versement: vMm).fiche!, utilisateur: 'p', role: 'pharmacien', gestes: gestes, maintenant: 'x').fiche!;
      expect(bonMm['especes'], false);
      final h = rembourserBon(bon: bonMm, session: petite, utilisateur: 'u1', role: 'caissier', gestes: gestes, mouvements: const [], id: 'M', maintenant: '2026-11-23T11:00:00');
      expect(h.ok, isTrue, reason: '${h.refus}');
      expect(h.ecritures.last['compte'], '521000');
      expect(totauxSession(petite, mouvements: [h.mouvement!]).theorique, 1000, reason: 'le tiroir n’est pas touché');
    });

    test('alimentation : mouvement interne, débit caisse crédit coffre ; geste réservé ; compte du coffre non réglé refusé', () {
      final r = alimenterCaisse(session: session, utilisateur: 'c1', role: 'comptable', gestes: gestes, mouvements: const [], id: 'A1', montant: 50000, compteCoffre: '571100', maintenant: '2026-11-23T09:00:00');
      expect(r.ok, isTrue);
      expect(r.mouvement!['approuvePar'], 'c1');
      expect(r.mouvement!['caissier'], 'u1');
      expect(alimenterCaisse(session: session, utilisateur: 'u1', role: 'caissier', gestes: gestes, mouvements: const [], id: 'A1', montant: 50000, compteCoffre: '571100', maintenant: 'x').refus!.code, codeSessionGesteReserve);
      for (final role in ['da', 'comptable']) {
        expect(alimenterCaisse(session: session, utilisateur: 'x', role: role, gestes: gestes, mouvements: const [], id: 'A', montant: 1, compteCoffre: '571100', maintenant: 'x').ok, isTrue, reason: role);
      }
      expect(r.ecritures.first['compte'], '571000');
      expect(r.ecritures.first['debit'], 50000);
      expect(r.ecritures.last['compte'], '571100');
      expect(alimenterCaisse(session: session, utilisateur: 'c1', role: 'comptable', gestes: gestes, mouvements: const [], id: 'A', montant: 100, compteCoffre: '', maintenant: 'x').refus!.code, codeAlimentationCompteCoffre);
      expect(alimenterCaisse(session: session, utilisateur: 'c1', role: 'comptable', gestes: gestes, mouvements: const [], id: 'A', montant: -5, compteCoffre: '571100', maintenant: 'x').refus!.code, codeAlimentationMontant);
      expect(alimenterCaisse(session: null, utilisateur: 'c1', role: 'comptable', gestes: gestes, mouvements: const [], id: 'A', montant: 5, compteCoffre: '571100', maintenant: 'x').refus!.code, codeSessionRequise);
    });

    test('liquidité : alerte quand les espèces ne couvrent pas les remboursements en attente (et la réserve)', () {
      expect(alerteLiquidite(especes: 3000, remboursementsEnAttente: 4000)!.code, codeAlertLiquidite);
      expect(alerteLiquidite(especes: 4000, remboursementsEnAttente: 4000), isNull);
      expect(alerteLiquidite(especes: 4000, remboursementsEnAttente: 4000, reserve: 500)!.code, codeAlertLiquidite);
      expect(alerteLiquidite(especes: 0, remboursementsEnAttente: 0), isNull);
    });
  });

  group('crédit patient : trop-perçu rendu ou conservé (EX-22, EX-23)', () {
    final session = ouvrir(b: {'b10000': 2}).fiche!;
    ResultatMouvement conserver({num montant = 3000, String patientId = 'P1', Map<String, Object?>? s, String role = 'caissier'}) => conserverTropPercu(
        session: s ?? session, utilisateur: 'u1', role: role, gestes: gestes, mouvements: const [], id: 'TP1', montant: montant, patientId: patientId, patient: 'Patient Test', factureId: 'F1', factureNumero: 'FN-1', maintenant: '2026-11-23T10:00:00');

    test('conservé : débit 571 / crédit 4191, jamais un produit ; rattaché au dossier, jamais au caissier ; il entre dans les espèces de la session', () {
      final r = conserver();
      expect(r.ok, isTrue);
      expect(r.ecritures.first['compte'], compteCaisse);
      expect(r.ecritures.last['compte'], compteCreditPatientGraine);
      expect(r.ecritures.map((e) => e['compte']), isNot(contains('706000')));
      expect(totauxSession(session, mouvements: [r.mouvement!]).theorique, 23000);
      expect(creditPatientDisponible('P1', const [], [r.mouvement!]), 3000);
      expect(creditPatientDisponible('P2', const [], [r.mouvement!]), 0);
      expect(conserver(patientId: '').refus!.code, codeTropPercuDossier);
      expect(conserver(montant: 10.5).refus!.code, codeTropPercuMontant);
      expect(conserver(s: {...session, 'statut': statutSessionEnAttente}).refus!.code, codeSessionRequise);
      expect(conserver(role: 'comptable').refus!.code, codeSessionGesteReserve);
    });

    test('rendu : le caissier choisit de façon tracée, aucun crédit, aucune écriture, aucun effet sur les espèces', () {
      final rendu = rendreTropPercu(session: session, utilisateur: 'u1', role: 'caissier', gestes: gestes, mouvements: const [], id: 'R1', montant: 500, maintenant: '2026-11-23T10:00:00', factureNumero: 'FN-1');
      expect(rendu.mouvement!['choix'], choixRendre);
      expect(rendu.ecritures, isEmpty);
      expect(totauxSession(session, mouvements: [rendu.mouvement!]).theorique, 20000);
      expect(creditPatientDisponible('P1', const [], [rendu.mouvement!]), 0);
    });

    test('restitution du crédit : bon rattaché au trop-perçu, cumul plafonné ; débit 4191 / crédit 571 au paiement ; vieillissement par patient', () {
      final tp = conserver().mouvement!;
      ResultatBon proposer({num montant = 2000, List<Map<String, Object?>> bons = const [], num credit = 3000}) =>
          proposerBonCredit(tropPercu: tp, bons: bons, id: 'B${bons.length + 1}', montant: montant, motifCode: 'restitution_credit', utilisateur: 'u1', maintenant: '2026-11-23T11:00:00', creditDisponible: credit);
      final b1 = proposer().fiche!;
      expect(b1['factureNumero'], 'FN-1');
      expect(proposer(bons: [b1], montant: 1500).refus!.code, codeBonDepasseAvoir);
      expect(proposer(montant: 2000, credit: 1000).refus!.code, codeBonDepasseCredit);
      expect(validerBon(bon: b1, utilisateur: 'p', role: 'pharmacien', gestes: gestes, maintenant: 'x').refus!.code, codeBonValidationFinanciere);
      final valide = validerBon(bon: b1, utilisateur: 'c', role: 'comptable', gestes: gestes, maintenant: 'x').fiche!;
      final r = rembourserBon(bon: valide, session: session, utilisateur: 'u1', role: 'caissier', gestes: gestes, mouvements: [tp], id: 'MV2', maintenant: '2026-11-23T12:00:00');
      expect(r.ok, isTrue, reason: '${r.refus}');
      expect(r.ecritures.first['compte'], compteCreditPatientGraine);
      expect(r.ecritures.last['compte'], compteCaisse);
      expect(creditPatientDisponible('P1', const [], [tp, r.mouvement!], bons: [valide]), 1000);
      final l = vieillissementCredits(avoirs: const [], mouvements: [{...tp, 'date': '2026-10-01'}], jour: '2026-11-23');
      expect(l.single.plusAncienJours, 53);
    });
  });

  group('rejeu et journal (EX-24, EX-27)', () {
    test('la mère refuse au rejeu un encaissement daté après la clôture de sa session ; avant, session ouverte ou régularisation : accepté', () {
      final close = {'id': 'S1', 'numero': 'SC-2026-0001', 'statut': statutSessionCloturee, 'fermeLe': '2026-11-23T18:00:00'};
      expect(refusRejeuSessionCloturee('versementsCaisse', {'sessionId': 'S1', 'dateHeure': '2026-11-23T18:30:00'}, close)!.code, codeSessionCloturee);
      expect(refusRejeuSessionCloturee('mouvementsCaisse', {'sessionId': 'S1', 'dateHeure': '2026-11-24T08:00:00', 'sens': sensRemboursement}, close)!.code, codeSessionCloturee);
      expect(refusRejeuSessionCloturee('versementsCaisse', {'sessionId': 'S1', 'dateHeure': '2026-11-23T17:59:00'}, close), isNull);
      expect(refusRejeuSessionCloturee('versementsCaisse', {'sessionId': 'S1', 'dateHeure': '2026-11-23T18:30:00'}, {...close, 'statut': statutSessionOuverte}), isNull);
      expect(refusRejeuSessionCloturee('versementsCaisse', {'sessionId': 'S1', 'dateHeure': '2026-11-23T18:30:00'}, null), isNull);
      expect(refusRejeuSessionCloturee('mouvementsCaisse', {'sessionId': 'S1', 'dateHeure': '2026-11-24T09:00:00', 'sens': sensRegularisationEcart}, close), isNull);
      expect(refusRejeuSessionCloturee('factures', {'sessionId': 'S1', 'dateHeure': '2026-11-24T09:00:00'}, close), isNull);
    });

    test('le journal des mouvements est en ajout seul ; les gestes de la caisse sont déclarés avec leur défaut d’origine', () {
      expect(gardeMouvementCaisse('inserer', const {}), isNull);
      expect(gardeMouvementCaisse('mettreAJour', const {}), contains(codeMouvementNonModifiable));
      expect(gardeMouvementCaisse('archiver', const {}), isNotNull);
      expect(gestesCaisseDefaut.keys.toSet(), {gesteOuvrirSessionCaisse, gesteCloturerSessionCaisse, gesteValiderClotureCaisse, gesteValiderRemboursement, gesteApprovisionnerCaisse, gesteQualifierEcartCaisse, gesteReglerCoupuresCaisse});
    });
  });
}

extension on Coupure {
  /// `b10000` : billet de 10 000 ; `p100` : pièce de 100.
  String nom() => '${nature == 'billet' ? 'b' : 'p'}$valeur';
}
