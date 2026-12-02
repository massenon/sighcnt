// LE RÉFÉRENTIEL DE NUMÉROTATION UNIQUE (parité SIGH-CBG, 29/11/2026). Quatre preuves :
//  1. pour CHAQUE série semée, le numéro produit est, au caractère près, celui que le code de CNT écrivait avant le lot (table [ancien], écrite d'après le code retiré :
//     un oracle indépendant de la fabrique) : aucune pièce existante ne change de numéro (RG-01) ;
//  2. les fabriques d'avant (`referenceSuivante`, `matReferenceSuivante`, `admReferenceSuivante`, `referenceAnnuelle`...) rendent EXACTEMENT ce que rendait leur algorithme d'avant
//     (copié ici, [legacy]) sur les mêmes entrées, y compris archivées, rangs sautés et références étrangères ;
//  3. l'année vient de la DATE DE LA PIÈCE : au 1er janvier 2027, une série annuelle repart à 1 sous « 2027 » ;
//  4. une modification est une VERSION DATÉE sous geste réservé, qui ne s'applique qu'aux pièces à venir ; un fileul ne l'écrit pas.
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

/// L'ANCIEN format de chaque série, rang 12, pièce du 04/03/2026 : la chaîne que le code construisait EN DUR avant le lot.
const Map<String, String> ancien = {
  'patients.constantes': 'CST-00012',
  'patients.fiches-reference': 'REF-00012',
  'patients.contre-references': 'CRF-00012',
  'consultation.dossiers': 'DOS-00012',
  'consultation.consultations': 'C00012',
  'agenda.rendezvous': 'C00012',
  'agenda.appels': 'A00012',
  'consultation.factures': 'FP-2026-00012',
  'soins.prescriptions': 'PRS-00012',
  'soins.administrations': 'ADM-00012',
  'imagerie.demandes': 'IME-00012',
  'imagerie.comptes-rendus': 'IMG-0012',
  'hospitalisation.observations': 'OBS-2026-0012',
  'hospitalisation.admissions': 'H00012',
  'hospitalisation.sorties-contre-avis': 'SAM0012',
  'hospitalisation.glasgow': 'GCS-0012',
  'hospitalisation.rapports': 'RAP-0012',
  'hospitalisation.transfusions': 'TRF-0012',
  'bloc.cpa': 'CPA-2026-0012',
  'bloc.cra': 'CRA-2026-0012',
  'bloc.cro': 'CRO-0012',
  'bloc.checklists': 'CKL-0012',
  'bloc.interventions': 'INT-2026-0012',
  'bloc.consentements': 'CSE-2026-0012',
  'maternite.partogrammes': 'PARTO-0012',
  'maternite.accouchements': 'ACC-0012',
  'maternite.naissances': 'NAI-0012',
  'maternite.deces': 'DEC-0012',
  'maternite.cpn': 'CPN-0012',
  'maternite.cpon': 'CPO-0012',
  'maternite.planification': 'PF-0012',
  'maternite.sonu': 'SONU-0012',
  'maternite.ptme': 'PTME-0012',
  'maternite.soins-curatifs': 'SCM-0012',
  'maternite.comptes-rendus': 'CRM-0012',
  'labo.demandes': 'LAB-00012',
  'labo.reactifs': 'LAB-0012',
  'labo.donneurs': 'DON-0012',
  'stock.dispensations': 'DISP-00012',
  'stock.transferts': 'TR-00012',
  'stock.mouvements': 'M000012',
  'stock.pertes': 'MVT-00012',
  'stock.inventaires': 'INV-0012',
  'achats.besoins': 'BEB-2026-0012',
  'achats.commandes': 'BC-2026-0012',
  'achats.livraisons': 'BL-00012',
  'caisse.factures': 'FN-2026-00012',
  'caisse.proformas': 'PRO-2026-00012',
  'caisse.avoirs': 'AV-2026-0012',
  'caisse.pieces': 'CAI-2026-00012',
  'paie.pieces': 'SAL-2026-00012',
  'assurances.reglements': 'BQ-2026-00012',
  'acces.support': 'SUP-2026-0012',
  'import.lots': 'IMP-2026-012',
  'caisse.factures-tiers': 'FT-2026-0012',
  'caisse.avoirs-tiers': 'AVT-2026-0012',
  'caisse.reglements-tiers': 'RGT-2026-0012',
  'caisse.tiers-payeurs': 'TP-012',
  'caisse.sessions': 'SC-2026-0012',
  'caisse.bons-retour': 'BR-2026-0012',
  'caisse.mouvements': 'MC-2026-0012',
  'rh.conges': 'CG-0012',
  'rh.contrats': 'CT-0012',
  'rh.prestataires': 'PE-0012',
  'rh.evaluations': 'EV-2026-0012',
  'rh.evenements': 'EVT-0012',
  'rh.recus-participation': 'REC-PART-0012',
  'rh.securite-entretien': 'SE-012',
  'paie.bulletins': 'BP-00012',
  'paie.prets': 'PRT-0012',
  'paie.heures-sup': 'HS-0012',
  'paie.avances': 'AVS-0012',
  'compta.depenses': 'DEP-2026-0012',
  'compta.budgets': 'BG-2026-012',
  'compta.immobilisations': 'IM-012',
  'adm.courriers-arrivee': 'ARR-2026-0012',
  'adm.courriers-depart': 'DEP-2026-0012',
  'adm.reunions': 'RU-2026-012',
  'adm.ambulance': 'AM-2026-0012',
  'adm.materiel': 'EQ-012',
  'qualite.enquetes': 'ENQ-012',
  'plan.actions': 'PA-2026-012',
  'cfg.rappels': 'RPL-00012',
  'cfg.certificats': 'CERT-2026-0012',
};

/// L'algorithme d'AVANT des fabriques de préfixe (`referenceSuivante`, `matReferenceSuivante`... : toutes identiques) : le plus grand rang des fiches dont la référence commence
/// par [prefixe], plus un.
String legacy(String prefixe, int largeur, Iterable<Map<String, Object?>> fiches, {String champ = 'reference'}) {
  var max = 0;
  for (final f in fiches) {
    final r = '${f[champ] ?? ''}';
    if (r.startsWith(prefixe)) {
      final k = int.tryParse(RegExp(r'^\s*[+-]?\d+').firstMatch(r.substring(prefixe.length))?.group(0)?.trim() ?? '') ?? 0;
      if (k > max) max = k;
    }
  }
  return '$prefixe${(max + 1).toString().padLeft(largeur, '0')}';
}

/// L'algorithme d'AVANT de `referenceAnnuelle`.
String legacyAnnuel(String prefixe, int an, int largeur, Iterable<Map<String, Object?>> fiches, {String champ = 'reference'}) => legacy('$prefixe$an-', largeur, fiches, champ: champ);

List<Map<String, Object?>> registre(String champ, List<String> refs) => [for (final r in refs) {champ: r}];

void main() {
  setUp(() {
    Numerotation.reinitialiser();
    gesInstaller();
  });
  tearDown(() {
    Numerotation.reinitialiser();
    gesInstaller();
  });

  group('1. les semences reprennent EXACTEMENT les formats de CNT', () {
    test('chaque série produit le numéro d’avant (rang 12, pièce du 04/03/2026)', () {
      final manquantes = <String>[];
      for (final s in Numerotation.semences) {
        final a = ancien[s.code];
        if (a == null) {
          manquantes.add(s.code);
          continue;
        }
        expect(numeroFormate(s.code, date: '2026-03-04', rang: 12), a, reason: s.code);
      }
      expect(manquantes, isEmpty, reason: 'une série ajoutée au référentiel ajoute sa ligne à la table `ancien`');
      expect(ancien.keys.toSet().difference({for (final s in Numerotation.semences) s.code}), isEmpty);
    });

    test('chaque semence est valide, à valider, sans doublon de code', () {
      final codes = <String>{};
      for (final s in Numerotation.semences) {
        expect(serieInvalide(s), isNull, reason: s.code);
        expect(s.aValider, isTrue, reason: s.code);
        expect(codes.add(s.code), isTrue, reason: 'code en double ${s.code}');
      }
    });

    test('le numéro suivant est le plus grand rang + 1, archivées comprises, jamais réutilisé', () {
      final existants = registre('reference', ['CRM-0003', 'CRM-0009', 'CRM-0001']);
      expect(numeroSuivant('maternite.comptes-rendus', existants: existants), 'CRM-0010');
      expect(numeroSuivant('maternite.comptes-rendus', existants: const []), 'CRM-0001');
    });
  });

  group('2. les fabriques d’avant rendent ce qu’elles rendaient', () {
    // Le prefixe et la largeur de chaque site d'appel d'avant le lot (relevés dans le code).
    const sites = <(String, int)>[
      ('CST-', 5), ('REF-', 5), ('CRF-', 5), ('DOS-', 5), ('A', 5), ('PRS-', 5), ('ADM-', 5), ('IME-', 5), ('IMG-', 4), ('H', 5), ('SAM', 4),
      ('GCS-', 4), ('RAP-', 4), ('TRF-', 4), ('CRO-', 4), ('CKL-', 4), ('PARTO-', 4), ('ACC-', 4), ('NAI-', 4), ('DEC-', 4), ('CPN-', 4), ('CPO-', 4),
      ('PF-', 4), ('SONU-', 4), ('PTME-', 4), ('SCM-', 4), ('CRM-', 4), ('DON-', 4), ('DISP-', 5), ('TR-', 5), ('M', 6), ('MVT-', 5), ('INV-', 4),
      ('BL-', 5), ('TP-', 3), ('CG-', 4), ('CT-', 4), ('PE-', 4), ('EVT-', 4), ('REC-PART-', 4), ('SE-', 3), ('BP-', 5), ('PRT-', 4), ('HS-', 4),
      ('AVS-', 4), ('IM-', 3), ('EQ-', 3), ('ENQ-', 3), ('RPL-', 5),
    ];

    test('chaque préfixe sans partage : même numéro que l’algorithme d’avant, sur un registre sale', () {
      for (final (p, l) in sites) {
        final sale = registre('reference', [
          '$p${'1'.padLeft(l, '0')}',
          '$p${'7'.padLeft(l, '0')}',
          '$p${'3'.padLeft(l, '0')}',
          '${p}X',
          'ZZZ-0099',
          '',
          '$p${'12'.padLeft(l, '0')}',
        ]);
        final attendu = legacy(p, l, sale);
        // Tous les ponts d'avant passent par le même registre : on appelle la fabrique du domaine qui en garde le plus (stock) et celle de la maternité.
        expect(referenceSuivante(p, l, sale), attendu, reason: 'referenceSuivante $p');
        expect(matReferenceSuivante(p, sale, largeur: l), attendu, reason: 'mat $p');
        expect(admReferenceSuivante(p, l, sale), attendu, reason: 'adm $p');
        expect(cpbReferenceSuivante(p, l, sale), attendu, reason: 'cpb $p');
        expect(paiReferenceSuivante(p, l, sale), attendu, reason: 'pai $p');
        expect(patReferenceSuivante(p, l, [for (final f in sale) '${f['reference']}']), attendu, reason: 'pat $p');
      }
    });

    test('un préfixe sans série (ou ambigu) garde le comportement d’avant', () {
      final sale = registre('reference', ['LAB-00004', 'LAB-GSRH', 'XYZ-0002']);
      expect(referenceSuivante('XYZ-', 4, sale), 'XYZ-0003');
      // « LAB- » est porté par deux séries (demandes et réactifs) : la fabrique d'avant décide, le site nomme sa série.
      expect(referenceSuivante('LAB-', 5, sale), legacy('LAB-', 5, sale));
      expect(numeroSuivant('labo.demandes', existants: sale), 'LAB-00005');
      expect(numeroSuivant('labo.reactifs', existants: registre('code', ['LAB-0007', 'LAB-0002'])), 'LAB-0008');
    });

    test('referenceAnnuelle : l’année de la PIÈCE, rang de CETTE année, comme avant', () {
      final maintenant = DateTime(2026, 11, 29);
      final fiches = registre('numero', ['FT-2026-0003', 'FT-2026-0011', 'FT-2025-0090', 'FT-2027-0002']);
      for (final (date, an) in [('2026-05-01', 2026), ('2025-12-31', 2025), ('2027-01-01', 2027), (null, 2026)]) {
        expect(referenceAnnuelle('FT-', date, 4, fiches, maintenant: maintenant, champ: 'numero'), legacyAnnuel('FT-', an, 4, fiches, champ: 'numero'), reason: '$date');
      }
      for (final p in ['INT-', 'CSE-', 'AVT-', 'RGT-', 'RU-', 'AM-', 'OBS-', 'CERT-', 'BR-', 'MC-', 'SC-']) {
        final l = (p == 'RU-') ? 3 : 4;
        final f = registre('numero', ['${p}2026-0005', '${p}2026-0002', '${p}2025-0040']);
        expect(referenceAnnuelle(p, '2026-02-02', l, f, maintenant: maintenant, champ: 'numero'), legacyAnnuel(p, 2026, l, f, champ: 'numero'), reason: p);
        expect(referenceAnnuelle(p, '2027-02-02', l, f, maintenant: maintenant, champ: 'numero'), '${p}2027-${'1'.padLeft(l, '0')}', reason: p);
      }
    });


    test('les numéros de caisse, d’avoir, de paie, de banque et de support suivent la série, comme avant', () {
      final ecr = registre('numero', ['CAI-2026-00003', 'CAI-2026-00009', 'CAI-2025-00100', 'SAL-2026-00004', 'BQ-2026-00002']);
      expect(numeroPieceCaisse({'id': 'F1'}, '2026-04-02', ecr), legacy('CAI-2026-', 5, ecr, champ: 'numero'));
      expect(numeroPieceCaisse({'id': 'F1'}, '2027-01-02', ecr), 'CAI-2027-00001');
      expect(paiNumeroPiecePaie('2026-04-30', ecr), legacy('SAL-2026-', 5, ecr, champ: 'numero'));
      final av = registre('reference', ['AV-2026-0007', 'AV-2025-0030']);
      expect(referenceAvoir('2026-06-01', av), legacy('AV-2026-', 4, av));
      expect(referenceAvoir('2027-01-01', av), 'AV-2027-0001');
      expect(accReferenceSupport(2026, ['SUP-2026-0002', 'SUP-2025-0009', 'autre']), 'SUP-2026-0003');
      expect(prefixeSerieFacture(proforma: false, dateFacture: '2026-03-04'), 'FN-2026-');
      expect(prefixeSerieFacture(proforma: true, dateFacture: '2027-03-04'), 'PRO-2027-');
    });

    test('une longueur de rang différente de celle de la semence laisse la fabrique d’avant décider (fabrique générique)', () {
      final f = registre('reference', ['PA-2024-0001']);
      expect(referenceAnnuelle('PA-', '2024-06-01', 4, f, maintenant: DateTime(2026, 1, 1)), 'PA-2024-0002');
      expect(referenceAnnuelle('PA-', '2024-06-01', 3, registre('reference', ['PA-2024-004']), maintenant: DateTime(2026, 1, 1)), 'PA-2024-005');
    });

    test('les préfixes millésimés d’avant (BG-2026-, EV-2026-, BC-2026-) suivent la série', () {
      final f = registre('reference', ['BG-2026-004', 'BG-2025-009']);
      expect(cpbReferenceSuivante('BG-2026-', 3, f), legacy('BG-2026-', 3, f));
      expect(cpbReferenceSuivante('BG-2027-', 3, f), 'BG-2027-001');
      expect(referenceAchatSuivante('BC-2026-', 4, registre('reference', ['BC-2026-0009'])), 'BC-2026-0010');
    });
  });

  group('3. l’année est celle de la pièce, plus aucune année écrite', () {
    test('un bon d’expression de besoins du 02/01/2027 repart à 1 sous 2027', () {
      final bons = registre('reference', ['BEB-2026-0040']);
      expect(numeroSuivant('achats.besoins', date: '2026-12-31', existants: bons), 'BEB-2026-0041');
      expect(numeroSuivant('achats.besoins', date: '2027-01-02', existants: bons), 'BEB-2027-0001');
    });

    test('la dépense et le courrier ne se mélangent pas malgré le préfixe commun', () {
      final deps = registre('reference', ['DEP-2026-0004']);
      final cour = registre('reference', ['DEP-2026-0010', 'ARR-2026-0003']);
      expect(cpaReferenceDepense('2026-03-01', deps), 'DEP-2026-0005');
      expect(admReferenceCourrier('depart', '2026-03-01', cour), 'DEP-2026-0011');
      expect(admReferenceCourrier('arrivee', '2026-03-01', cour), 'ARR-2026-0004');
      expect(admReferenceCourrier('arrivee', '2027-03-01', cour), 'ARR-2027-0001');
    });
  });

  group('4. une modification est une version datée sous geste réservé', () {
    final maintenant = DateTime(2026, 11, 29, 10);
    Map<String, Object?> ctl({
      String code = 'maternite.comptes-rendus',
      Map<String, Object?> valeurs = const {'prefixe': 'CRX'},
      String dateEffet = '2026-11-29',
      String role = 'admin',
      bool fileul = false,
      List<Map<String, Object?>> fiches = const [],
      String? motif = 'Nouveau registre',
    }) {
      final c = serieControler(code: code, valeurs: valeurs, dateEffet: dateEffet, role: role, acteur: 'A. Test', fileul: fileul, fiches: fiches, maintenant: maintenant, motif: motif);
      return {'refus': c.refus?.code, 'sansEffet': c.sansEffet, 'version': c.version};
    }

    test('refus nommés', () {
      expect(ctl(code: 'inconnue.serie')['refus'], 'SERIE_INCONNUE');
      expect(ctl(fileul: true)['refus'], 'NUMEROTATION_DE_LA_MERE');
      expect(ctl(role: 'caissier')['refus'], 'NUMEROTATION_RESERVEE');
      expect(ctl(dateEffet: '2026-11-28')['refus'], 'NUMEROTATION_RETROACTIVE');
      expect(ctl(dateEffet: 'demain')['refus'], 'DATE_INVALIDE');
      expect(ctl(motif: ' ')['refus'], 'MOTIF_REQUIS');
      expect(ctl(valeurs: {'prefixe': 'cr x'})['refus'], 'FORMAT_INVALIDE');
      expect(ctl(valeurs: {'largeur': 0})['refus'], 'FORMAT_INVALIDE');
      expect(ctl(valeurs: {'prefixe': 'CRM', 'remiseAnnuelle': true})['refus'], 'FORMAT_INVALIDE');
    });

    test('le geste se lit de la fiche RBAC branchée, jamais d’un nom de rôle', () {
      gesInstaller(lecteur: (role, geste) => role == 'comptable' && geste == gesteNumerotationModifier, roles: () => ['admin', 'comptable']);
      expect(ctl(role: 'comptable')['refus'], isNull);
      expect(ctl(role: 'admin')['refus'], 'NUMEROTATION_RESERVEE');
    });

    test('la version change les pièces à venir, jamais le numéro émis', () {
      final v = ctl()['version'] as Map<String, Object?>;
      expect(v['dateEffet'], '2026-11-29');
      expect(v['aValider'], false);
      expect(v['motif'], 'Nouveau registre');
      Numerotation.appliquer([v]);
      final emis = registre('reference', ['CRM-0001', 'CRM-0002']);
      // Avant la date d'effet : l'ancien format ; à partir de la date : le nouveau, qui repart au rang 1 sous son préfixe.
      expect(numeroSuivant('maternite.comptes-rendus', date: '2026-11-28', existants: emis), 'CRM-0003');
      expect(numeroSuivant('maternite.comptes-rendus', date: '2026-11-29', existants: emis), 'CRX-0001');
      // Les fabriques d'avant, qui nomment encore « CRM- » dans le code, suivent la série.
      expect(matReferenceSuivante('CRM-', emis), 'CRX-0001');
      expect(emis.map((e) => e['reference']), ['CRM-0001', 'CRM-0002']);
      // Les pièces émises restent reconnues de la série, sous leur ancien préfixe.
      expect(numeroDeLaSerie('maternite.comptes-rendus', 'CRM-0002'), isTrue);
      expect(numeroDeLaSerie('maternite.comptes-rendus', 'CRX-0001'), isTrue);
    });

    test('une version identique est sans effet ; une version à la même date est refusée', () {
      expect(ctl(valeurs: const {})['sansEffet'], isFalse, reason: 'la semence est « à valider » : la version identique l’ARRÊTE');
      final v = ctl()['version'] as Map<String, Object?>;
      expect(ctl(fiches: [v], valeurs: {'prefixe': 'CRY'})['refus'], 'VERSION_EXISTANTE');
      expect(ctl(fiches: [v])['sansEffet'], isTrue);
      Numerotation.appliquer([v]);
      expect(ctl(dateEffet: '2026-12-01', valeurs: {'prefixe': 'CRX'}, fiches: [v])['sansEffet'], isTrue);
    });

    test('une fiche archivée ou illisible ne s’applique pas (la semence fait foi)', () {
      final v = Map<String, Object?>.from(ctl()['version'] as Map);
      Numerotation.appliquer([{...v, 'statut': 'archive'}]);
      expect(numeroSuivant('maternite.comptes-rendus', date: '2026-12-01', existants: const []), 'CRM-0001');
      Numerotation.appliquer([{...v, 'prefixe': 'pas valide'}]);
      expect(numeroSuivant('maternite.comptes-rendus', date: '2026-12-01', existants: const []), 'CRM-0001');
    });

    test('année courte, remise annuelle, longueur : le format lisible suit', () {
      final c = serieControler(
          code: 'achats.commandes', valeurs: const {'annee': 'AA', 'largeur': 5}, dateEffet: '2027-01-01', role: 'da', acteur: 'D', fiches: const [], maintenant: maintenant, motif: 'Format court');
      expect(c.refus, isNull);
      Numerotation.appliquer([c.version!]);
      expect(numeroSuivant('achats.commandes', date: '2027-02-01', existants: const []), 'BC-27-00001');
      expect(Numerotation.serie('achats.commandes', date: '2027-02-01').formatLisible, 'BC-AA-NNNNN');
      expect(numeroSuivant('achats.commandes', date: '2026-12-31', existants: const []), 'BC-2026-0001');
    });
  });

  group('5. rang provisoire par poste, rang définitif de la mère, sans doublon', () {
    test('deux fileuls coupés prennent des numéros : références distinctes ; la mère attribue des rangs définitifs consécutifs', () {
      final f1 = <Map<String, Object?>>[], f2 = <Map<String, Object?>>[];
      for (var i = 0; i < 3; i++) {
        f1.add({'reference': numeroProvisoirePoste('achats.commandes', date: '2026-11-02', poste: 'F-1', existants: f1)});
        f2.add({'reference': numeroProvisoirePoste('achats.commandes', date: '2026-11-02', poste: 'F-2', existants: f2)});
      }
      expect([for (final f in f1) f['reference']], ['BC-2026-PF1-0001', 'BC-2026-PF1-0002', 'BC-2026-PF1-0003']);
      expect([for (final f in f2) f['reference']], ['BC-2026-PF2-0001', 'BC-2026-PF2-0002', 'BC-2026-PF2-0003']);
      // La mère détient BC-2026-0007 ; elle rejoue les six provisoires un à un, chacune voit les définitives déjà attribuées.
      final mere = <String>['BC-2026-0007'];
      for (final p in [...f1, ...f2]) {
        final def = numeroDefinitifDuProvisoire('achats.commandes', '${p['reference']}', mere)!;
        expect(mere.contains(def), isFalse, reason: 'doublon $def');
        mere.add(def);
      }
      expect(mere, ['BC-2026-0007', for (var i = 8; i <= 13; i++) 'BC-2026-${'$i'.padLeft(4, '0')}']);
      expect(numeroDefinitifDuProvisoire('achats.commandes', 'BC-2026-0007', mere), isNull, reason: 'un numéro définitif ne se réécrit jamais');
    });

    test('un autre exercice reste indépendant, une série qui change de préfixe garde la lecture de ses provisoires', () {
      expect(numeroProvisoirePoste('caisse.sessions', date: '2027-01-03', poste: 'F1', existants: [{'numero': 'SC-2026-PF1-0009'}], champ: 'numero'), 'SC-2027-PF1-0001');
      final c = serieControler(
          code: 'achats.commandes', valeurs: const {'prefixe': 'CMD'}, dateEffet: '2026-11-29', role: 'da', acteur: 'D', fiches: const [], maintenant: DateTime(2026, 11, 29, 9), motif: 'Lettres');
      Numerotation.appliquer([c.version!]);
      // Avant le changement, une provisoire BC-… ; après, CMD-…, les deux restent reconnues et le registre ne redonne jamais un rang pris.
      expect(estNumeroProvisoire('achats.commandes', 'BC-2026-PF1-0002'), isTrue);
      final nouvelle = numeroProvisoirePoste('achats.commandes', date: '2026-12-01', poste: 'F1', existants: [{'reference': 'BC-2026-PF1-0002'}]);
      expect(nouvelle, 'CMD-2026-PF1-0003', reason: 'le rang du poste continue : la provisoire BC-2026-PF1-0002 reste lue, un rang pris ne se redonne pas');
      expect(estNumeroProvisoire('achats.commandes', nouvelle), isTrue);
      expect(estNumeroDefinitif('achats.commandes', 'CMD-2026-0004'), isTrue);
      expect(estNumeroDefinitif('achats.commandes', nouvelle), isFalse);
      expect(numeroDefinitifDuProvisoire('achats.commandes', nouvelle, ['CMD-2026-0004', 'BC-2026-0009']), 'CMD-2026-0005');
      expect(numeroDefinitifDuProvisoire('achats.commandes', 'BC-2026-PF1-0002', ['BC-2026-0009']), 'BC-2026-0010', reason: 'la provisoire d’avant garde son format');
    });
  });
}
