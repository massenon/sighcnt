import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

/// LE MONTANT LAISSÉ AU TIROIR, LE VERSEMENT AU COMPTABLE ET LE TICKET ROULEAU DE CLÔTURE (PRD EX-11, EX-14, EX-16, EX-17, Direction, 23/11/2026).
void main() {
  final gestes = DroitsGestes(fiches: const []);
  final coupures = coupuresEnService(const []);
  Map<String, Object?> billets(int dix) => {for (final c in coupures) if (c.valeur == 10000) c.id: dix};
  final ouverte = ouvrirSession(sessions: const [], id: 'S1', utilisateur: 'u1', nomUtilisateur: 'Awa Caisse', role: 'caissier', gestes: gestes, poste: 'P1', billetage: billets(1), coupures: coupures, maintenant: '2026-11-23T08:00:00.000').fiche!;
  final vs = [
    {'sessionId': 'S1', 'montant': 5000, 'modalite': 'especes', 'modaliteLibelle': 'Espèces', 'compte': '571000', 'factureId': 'F1', 'lignes': ['L1']},
    {'sessionId': 'S1', 'montant': 2000, 'modalite': 'mobile_money', 'modaliteLibelle': 'Mobile money', 'compte': '521000', 'factureId': 'F1', 'lignes': ['L1']},
  ];
  final factures = [
    {
      'id': 'F1',
      'lignes': [
        {'id': 'L1', 'nature': 'consommable', 'partPatient': 7000}
      ]
    }
  ];

  ResultatSession cloturer({int? laisse, int dix = 1, List<Map<String, Object?>> mouvements = const []}) => cloturerSession(
      session: ouverte, utilisateur: 'u1', role: 'caissier', gestes: gestes, billetage: billets(dix), coupures: coupures, maintenant: '2026-11-23T18:00:00.000', versements: vs, mouvements: mouvements, motifEcart: 'ok', montantLaisse: laisse);

  group('le montant laissé au tiroir (EX-16)', () {
    test('laissé 4 000 sur 10 000 comptés : 6 000 versés au comptable ; le fond reporté de la session suivante est le laissé', () {
      final r = cloturer(laisse: 4000);
      expect(r.refus, isNull);
      final f = r.fiche!;
      expect(f['montantLaisse'], 4000);
      expect(f['versementComptable'], (f['montantReel'] as num) - 4000);
      expect(f['versementComptableAgent'], 'u1');
      final suivante = montantAttenduOuverture([f], poste: 'P1');
      expect(suivante.montant, 4000, reason: 'le fond attendu est ce que le caissier a laissé, pas ce qu’il a compté');
    });

    test('sans montant laissé dit : rien n’est déduit, le fond attendu reste le montant compté (clôture d’avant le lot)', () {
      final f = cloturer().fiche!;
      expect(f.containsKey('montantLaisse'), isFalse);
      expect(f.containsKey('versementComptable'), isFalse);
      expect(montantAttenduOuverture([f], poste: 'P1').montant, f['montantReel']);
    });

    test('un montant laissé négatif ou supérieur au compté est refusé, nommé', () {
      expect(cloturer(laisse: -1).refus?.code, 'CLOTURE_LAISSE_INVALIDE');
      expect(cloturer(laisse: 10001).refus?.code, 'CLOTURE_LAISSE_INVALIDE');
      expect(cloturer(laisse: 10000).refus, isNull);
      expect(cloturer(laisse: 0).refus, isNull);
    });
  });

  group('versement au comptable pendant la session (EX-11)', () {
    ResultatMouvement verser({num montant = 3000, num especes = 15000, String role = 'caissier', Map<String, Object?>? session}) => verserAuComptable(
        session: session ?? ouverte, utilisateur: 'u1', role: role, gestes: gestes, mouvements: const [], id: 'M1', montant: montant, especesTheoriques: especes, maintenant: '2026-11-23T12:00:00.000', recuPar: 'Le comptable');

    test('le versement diminue le théorique des espèces ; il est signé et tracé, sans écriture inventée', () {
      final r = verser();
      expect(r.refus, isNull);
      expect(r.mouvement!['sens'], sensVersementComptable);
      expect(r.mouvement!['recuPar'], 'Le comptable');
      expect(r.ecritures, isEmpty, reason: 'le compte de destination n’a pas de source : aucune écriture inventée');
      final sans = totauxSession(ouverte, versements: vs);
      final avec = totauxSession(ouverte, versements: vs, mouvements: [{...r.mouvement!, 'sessionId': 'S1'}]);
      expect(avec.theorique, sans.theorique - 3000);
      expect(sans.theorique, 15000, reason: 'mobile money hors du tiroir : fond 10 000 + espèces 5 000');
    });

    test('refus nommés : plus que les espèces, montant invalide, pas la session de l’agent, rôle sans geste', () {
      expect(verser(montant: 15001).refus?.code, 'VERSEMENT_COMPTABLE_ESPECES_INSUFFISANTES');
      expect(verser(montant: 0).refus?.code, 'VERSEMENT_COMPTABLE_MONTANT_INVALIDE');
      expect(verser(session: {...ouverte, 'utilisateur': 'autre'}).refus?.code, 'SESSION_CAISSE_ABSENTE');
      expect(verser(role: 'laborantin').refus?.code, 'SESSION_GESTE_RESERVE');
    });
  });

  group('ticket rouleau 80 mm de clôture (EX-14, EX-17)', () {
    final cloture = cloturer(laisse: 4000).fiche!;
    final b = brouillardDeSession({...cloture, 'id': 'S1'}, versements: vs, factures: factures);
    final lignes = lignesTicketCloture(EntreeTicketCloture(session: cloture, brouillard: b, edite: DateTime(2026, 11, 23, 18, 5), utilisateur: 'Awa Caisse'));
    String texte(String contient) => lignes.firstWhere((x) => x.brut.contains(contient)).brut;

    test('en-tête officiel, numéro, agent, théorique, laissé, signatures, édition tracée', () {
      expect(lignes.first.gauche, IdentiteImprimee.semence.nomCourt);
      expect(texte('Clôture de caisse N°'), contains(cloture['numero'] as String));
      expect(texte('Agent:'), contains('Awa Caisse'));
      expect(texte('THÉORIQUE'), contains('15'));
      expect(lignes.any((x) => x.gauche == 'Laissé au tiroir' && x.droite!.contains('4')), isTrue);
      expect(texte('Caissier:'), isNotEmpty);
      expect(texte('Comptable:'), isNotEmpty);
      expect(texte('Édité le'), contains('par Awa Caisse'));
    });

    test('le total par mode et le total par catégorie sont CALCULÉS et égaux ; la catégorie « consommables » est dite', () {
      final totaux = lignes.where((x) => x.gauche == 'TOTAL').map((x) => x.droite).toList();
      expect(totaux, hasLength(2));
      expect(totaux.first, totaux.last);
      expect(totaux.first, money(7000, avecDevise: false));
      expect(lignes.any((x) => x.gauche == 'Consommables'), isTrue);
      expect(lignes.any((x) => x.gauche == 'Espèces'), isTrue);
      expect(lignes.any((x) => x.gauche == 'Mobile money'), isTrue);
    });

    test('une session non close : compté et écart « Non renseigné », jamais zéro ; sans laissé : « Non renseigné »', () {
      final l = lignesTicketCloture(EntreeTicketCloture(session: ouverte, brouillard: b, edite: DateTime(2026, 11, 23, 12)));
      expect(l.firstWhere((x) => x.gauche == 'COMPTÉ').droite, 'Non renseigné');
      expect(l.firstWhere((x) => x.gauche == 'ÉCART').droite, 'Non renseigné');
      expect(l.firstWhere((x) => x.gauche == 'Laissé au tiroir').droite, 'Non renseigné');
      expect(l.firstWhere((x) => x.gauche.startsWith('Fermée le')).gauche, contains('session en cours'));
    });
  });
}
