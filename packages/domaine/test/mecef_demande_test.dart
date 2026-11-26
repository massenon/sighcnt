import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

/// LOT MECEF-CAISSE : le dépôt et l'application d'une demande de réglage MECeF (fileul signe, mère revérifie sous le rôle de l'auteur).
VerdictDepotMecef deposer({
  String type = mecefTypeMode,
  Map<String, Object?> valeur = const {'mode': 'emecef'},
  String? dateEffet,
  String? motif,
  bool droit = true,
  List<Map<String, Object?>> demandes = const [],
  DateTime? maintenant,
}) =>
    mecefDeposerDemande(
        type: type,
        valeur: valeur,
        dateEffet: dateEffet,
        motif: motif,
        demandes: demandes,
        role: 'caissier',
        libelleRole: 'Caissier',
        droit: droit,
        acteur: 'Awa',
        maintenant: maintenant ?? DateTime(2026, 11, 26, 9));

void main() {
  testsTestBoitier();
  test('le TEST du boîtier est un geste distinct des deux gestes de réglage', () {
    expect({mecefGesteMode, mecefGesteImprimante, mecefGesteTester}, hasLength(3));
    expect(mecefGesteTester, 'tester_boitier');
    expect(mecefGestePourType(mecefTypeMode), mecefGesteMode);
    expect(mecefGestePourType(mecefTypeImprimante), mecefGesteImprimante);
    expect(collectionsMecefJamaisMobile, contains(mecefCollectionDemandes));
  });

  test('DÉPÔT : sans le geste réservé, refus nommé MODE_RESERVE ou IMPRIMANTE_RESERVE, rien à écrire', () {
    final m = deposer(droit: false);
    expect(m.ok, isFalse);
    expect(m.refus!.code, 'MODE_RESERVE');
    expect(m.refus!.motif, contains('Caissier'));
    expect(m.fiche, isNull);
    final i = deposer(type: mecefTypeImprimante, valeur: {'nom': 'Caisse 1', 'liaison': 'usb'}, motif: 'branchée', droit: false);
    expect(i.refus!.code, 'IMPRIMANTE_RESERVE');
  });

  test('DÉPÔT : un fileul DÉPOSE au lieu d’être refusé (plus de FILEUL_LECTURE_SEULE), la fiche est signée', () {
    final r = deposer();
    expect(r.ok, isTrue, reason: r.refus?.code);
    final f = r.fiche!;
    expect(f['etat'], mecefEtatDeposee);
    expect(f['type'], 'mode');
    expect(f['valeur'], {'mode': 'emecef'});
    expect(f['dateEffet'], '2026-11-26');
    expect(f['demandePar'], 'Awa');
    expect(f['demandeRole'], 'caissier');
    expect('${f['demandeLe']}', isNotEmpty);
  });

  test('DÉPÔT : les contrôles de la pose directe restent (mode inconnu, motif, date passée, nom, liaison)', () {
    expect(deposer(valeur: {'mode': 'inconnu'}).refus!.code, 'MODE_INCONNU');
    final base = <String, Object?>{'nom': 'Caisse 1', 'liaison': 'usb'};
    expect(deposer(type: mecefTypeImprimante, valeur: base).refus!.code, 'IMPRIMANTE_MOTIF_OBLIGATOIRE');
    expect(deposer(type: mecefTypeImprimante, valeur: base, motif: 'ok ok', dateEffet: '2026-11-01').refus!.code, 'IMPRIMANTE_DATE_PASSEE');
    expect(deposer(type: mecefTypeImprimante, valeur: {...base, 'nom': ' '}, motif: 'ok ok').refus!.code, 'IMPRIMANTE_NOM_REQUIS');
    expect(deposer(type: mecefTypeImprimante, valeur: {...base, 'liaison': 'bluetooth'}, motif: 'ok ok').refus!.code, 'IMPRIMANTE_LIAISON_INCONNUE');
    expect(deposer(type: 'autre').refus!.code, 'DEMANDE_TYPE_INCONNU');
  });

  test('DÉPÔT : une demande identique déjà en attente est refusée en nommant, une autre date ou un autre type passe', () {
    final premiere = deposer().fiche!;
    expect(deposer(demandes: [premiere]).refus!.code, 'DEMANDE_DEJA_DEPOSEE');
    expect(deposer(demandes: [premiere], dateEffet: '2026-12-01').ok, isTrue);
    expect(deposer(type: mecefTypeImprimante, valeur: {'nom': 'C', 'liaison': 'usb'}, motif: 'branchée', demandes: [premiere]).ok, isTrue);
    expect(deposer(demandes: [{...premiere, 'etat': mecefEtatAppliquee}]).ok, isTrue, reason: 'une demande déjà traitée ne bloque plus');
  });

  test('APPLICATION : la mère revérifie le droit de l’AUTEUR (jamais celui déclaré par le fileul) et refuse en nommant', () {
    final d = deposer().fiche!;
    final ok = mecefAppliquerDemande(d, droitDeLAuteur: true, libelleRoleAuteur: 'Caissier', maintenant: DateTime(2026, 11, 26, 9, 5))!;
    expect(ok.ok, isTrue);
    expect(ok.type, 'mode');
    expect(ok.valeur, {'mode': 'emecef'});
    expect(ok.dateEffet, '2026-11-26');
    expect(ok.champsDemande['etat'], mecefEtatAppliquee);
    final non = mecefAppliquerDemande(d, droitDeLAuteur: false, libelleRoleAuteur: 'Caissier', maintenant: DateTime(2026, 11, 26, 9, 5))!;
    expect(non.ok, isFalse);
    expect(non.refus!.code, 'MODE_RESERVE');
    expect(non.champsDemande['etat'], mecefEtatRefusee);
    expect(non.champsDemande['resultatCode'], 'MODE_RESERVE');
    expect(non.type, isNull, reason: 'rien à poser quand la mère refuse');
  });

  test('APPLICATION : idempotente (seule une demande « déposée » se traite) ; l’imprimante est jugée à la date de la SIGNATURE, pas à celle du rejeu', () {
    final d = deposer(type: mecefTypeImprimante, valeur: {'nom': 'Caisse 1', 'liaison': 'ethernet'}, motif: 'câble réseau').fiche!;
    for (final etat in [mecefEtatAppliquee, mecefEtatRefusee]) {
      expect(mecefAppliquerDemande({...d, 'etat': etat}, droitDeLAuteur: true, libelleRoleAuteur: 'Caissier', maintenant: DateTime(2026, 11, 26)), isNull);
    }
    // Rejouée deux jours plus tard : la date d'effet (jour de la signature) n'est pas « passée » pour la mère, car le contrôle se fait à la date de la signature.
    final tard = mecefAppliquerDemande(d, droitDeLAuteur: true, libelleRoleAuteur: 'Caissier', maintenant: DateTime(2026, 11, 28, 8))!;
    expect(tard.ok, isTrue, reason: tard.refus?.code);
    expect(tard.type, 'imprimante');
    expect(tard.valeur, {'nom': 'Caisse 1', 'liaison': 'ethernet'});
  });

  test('demandes en attente : seules les « déposées », de la plus ancienne à la plus récente', () {
    final a = {'id': 'A', 'etat': mecefEtatDeposee, 'demandeLe': '2026-11-26T09:00:00'};
    final b = {'id': 'B', 'etat': mecefEtatDeposee, 'demandeLe': '2026-11-26T08:00:00'};
    final c = {'id': 'C', 'etat': mecefEtatAppliquee, 'demandeLe': '2026-11-26T07:00:00'};
    final d = {'id': 'D', 'etat': mecefEtatDeposee, 'statut': 'archive', 'demandeLe': '2026-11-26T06:00:00'};
    expect([for (final x in mecefDemandesEnAttente([a, b, c, d])) x['id']], ['B', 'A']);
  });
}

/// LOT MECEF-CAISSE : le TEST du boîtier (geste réservé distinct), résultat NOMMÉ, jamais « relié ».
class _Branche implements AdaptateurMecef {
  const _Branche();
  @override
  String get mode => 'boitier';
  @override
  bool get configure => true;
  @override
  RefusMecef? get refus => null;
  @override
  Future<ReponseCertification> emettre(DemandeCertification demande) async => throw UnimplementedError();
}

void testsTestBoitier() {
  test('TEST DU BOÎTIER : sans le geste réservé, refus nommé TEST_BOITIER_RESERVE (le moteur refuse), même avec un adaptateur', () {
    final r = mecefTesterBoitier(aDroit: false, adaptateur: const MecefBoitierVide(), libelleRole: 'Médecin', rolesQuiLeDetiennent: 'Caissier, Directrice');
    expect(r.ok, isFalse);
    expect(r.code, 'TEST_BOITIER_RESERVE');
    expect(r.motif, contains('Médecin'));
    expect(r.geste, contains('Caissier, Directrice'));
    expect(r.relie, isFalse);
  });

  test('TEST DU BOÎTIER : adaptateur non configuré, le refus nommé est le RÉSULTAT du test (boîtier et e-MECeF), jamais « relié »', () {
    final b = mecefTesterBoitier(aDroit: true, adaptateur: const MecefBoitierVide());
    expect(b.ok, isTrue);
    expect(b.relie, isFalse);
    expect(b.mode, 'boitier');
    expect(b.code, mecefCodeNonConfigure);
    expect(b.motif, const MecefBoitierVide().refus.motif);
    final e = mecefTesterBoitier(aDroit: true, adaptateur: const MecefEmecefVide());
    expect(e.mode, 'emecef');
    expect(e.code, mecefCodeNonConfigure);
    expect(e.motif, contains('dossier d’interface DGI requis'));
  });

  test('TEST DU BOÎTIER : un adaptateur branché sans test défini ne devient pas « relié » (rien ne se devine)', () {
    final r = mecefTesterBoitier(aDroit: true, adaptateur: const _Branche());
    expect(r.ok, isTrue);
    expect(r.relie, isFalse);
    expect(r.code, 'TEST_NON_DEFINI');
  });
}
