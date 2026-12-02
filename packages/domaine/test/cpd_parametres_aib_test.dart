// Les PARAMÈTRES DE L'AIB en base, versionnés (Direction, 09/11/2026) : base de la retenue, branchement IFU, taux de repli, longueur de l'IFU.
// Portage de SIGH-CBG (29/11/2026) : les situations du barème se lisent par le moteur de l'AIB de la clinique (`aib.dart`) ; la retenue sur facture fournisseur n'est pas portée ici.
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

CpdFiche s(String code, String libelle, String declencheur, int ordre) =>
    {'id': 'S-$code', 'code': code, 'libelle': libelle, 'declencheur': declencheur, 'ordre': ordre, 'statut': 'actif'};

CpdFiche p(String rubrique, int version, Map<String, Object?> champs, {String? effet, String statut = 'actif'}) => {
      'id': 'P-$rubrique-$version',
      'statut': statut,
      'rubrique': rubrique,
      'version': version,
      if (effet != null) 'dateEffet': effet,
      ...champs,
    };

void main() {
  final situations = [
    s('ifu_actif', 'Acheteur avec IFU actif', 'ifu_renseigne', 1),
    s('ifu_inactif_ou_absent', 'Acheteur sans IFU actif', 'ifu_absent', 2),
    s('prestation_service', 'Prestation de service', 'choix', 3),
  ];
  final avant = DateTime(2026, 8, 1);
  final apres = DateTime(2026, 11, 9);
  const ifu = '3201001996110';

  group('la graine et les versions datées', () {
    test('la graine : hors taxes, IFU de 13 chiffres présumé actif, repli à 0 %', () {
      const g = CpdParametresAib.graine;
      expect([g.base, g.longueurIfu, g.situationIfuRenseigne, g.situationIfuAbsent, g.tauxRepli, g.deLaGraine], ['ht', 13, 'ifu_actif', 'ifu_inactif_ou_absent', 0, true]);
      final fiches = cpaFichesGraine();
      expect(fiches.map((f) => f['rubrique']), [cpaRubriqueBase, cpaRubriqueBranchement, cpaRubriqueComptes]);
      expect(fiches.every((f) => f['aValider'] == true && f['graine'] == true && !f.containsKey('decideur')), isTrue, reason: 'une graine n\'est pas une décision');
      expect(fiches.any((f) => f.containsKey('dateEffet')), isFalse, reason: 'sans date d\'effet : depuis l\'ouverture, et aucun champ nul');
    });

    test('collection vide : la graine, et elle le dit ; la graine semée donne les mêmes valeurs', () {
      expect(cpaParametresALaDate(const [], apres).deLaGraine, isTrue);
      final semee = cpaParametresALaDate(cpaFichesGraine(), apres);
      expect(semee.deLaGraine, isFalse);
      expect([semee.base, semee.longueurIfu, semee.tauxRepli], ['ht', 13, 0]);
      expect(semee.provenance, contains('base v1'));
    });

    test('la version en vigueur est celle de la date : une validation future ne change pas le passé', () {
      final fiches = [
        ...cpaFichesGraine(),
        p(cpaRubriqueBase, 2, {'base': 'facture'}, effet: '2026-10-01'),
        p(cpaRubriqueBase, 3, {'base': 'ht'}, effet: '2027-01-01'),
      ];
      expect(cpaParametresALaDate(fiches, DateTime(2026, 9, 30)).base, 'ht');
      expect(cpaParametresALaDate(fiches, DateTime(2026, 10, 1)).base, 'facture');
      expect(cpaParametresALaDate(fiches, DateTime(2026, 12, 31)).base, 'facture');
      expect(cpaParametresALaDate(fiches, DateTime(2027, 1, 1)).base, 'ht');
      expect(cpaParametresALaDate(fiches, DateTime(2026, 10, 1)).versionBase, 2);
      expect(cpaVersionSuivante(fiches, cpaRubriqueBase), 4);
      expect(cpaVersionSuivante(fiches, cpaRubriqueBareme), 1);
    });

    test('une version archivée ne s\'applique plus, mais son numéro ne se reprend pas', () {
      final fiches = [
        ...cpaFichesGraine(),
        p(cpaRubriqueBase, 2, {'base': 'facture'}, effet: '2026-10-01', statut: 'archive'),
      ];
      expect(cpaParametresALaDate(fiches, apres).base, 'ht');
      expect(cpaVersionSuivante(fiches, cpaRubriqueBase), 3);
    });
  });

  group('le contrôle d\'une validation, avant écriture', () {
    final base = [...cpaFichesGraine(), p(cpaRubriqueBase, 2, {'base': 'facture'}, effet: '2026-10-01')];
    Map<String, Object?> saisie([Map<String, Object?> o = const {}]) =>
        {'decideur': 'Direction', 'dateDecision': '2026-11-09', 'dateEffet': '2026-11-10', 'motif': 'Avis de l\'expert-comptable', 'base': 'ht', ...o};

    test('décideur, date de la décision, motif et date d\'effet sont OBLIGATOIRES', () {
      expect(cpaControlerVersion(cpaRubriqueBase, saisie(), base, apres), isNull);
      expect(cpaControlerVersion(cpaRubriqueBase, saisie({'decideur': ' '}), base, apres), startsWith('PARAM_DECIDEUR_ABSENT'));
      expect(cpaControlerVersion(cpaRubriqueBase, saisie({'dateDecision': ''}), base, apres), startsWith('PARAM_DATE_ABSENTE'));
      expect(cpaControlerVersion(cpaRubriqueBase, saisie({'motif': ''}), base, apres), startsWith('PARAM_MOTIF_ABSENT'));
      expect(cpaControlerVersion(cpaRubriqueBase, saisie({'dateEffet': ''}), base, apres), startsWith('PARAM_DATE_EFFET_ABSENTE'));
      expect(cpaControlerVersion(cpaRubriqueBase, saisie({'dateDecision': '2026-11-10'}), base, apres), startsWith('PARAM_DATE_FUTURE'));
    });

    test('la date d\'effet est POSTÉRIEURE à celle de la version la plus récente : une version ne se réécrit pas', () {
      expect(cpaControlerVersion(cpaRubriqueBase, saisie({'dateEffet': '2026-10-01'}), base, apres), startsWith('PARAM_DATE_ANTERIEURE'));
      expect(cpaControlerVersion(cpaRubriqueBase, saisie({'dateEffet': '2026-09-01'}), base, apres), startsWith('PARAM_DATE_ANTERIEURE'));
    });

    test('la base se choisit entre « ht » et « facture »', () {
      expect(cpaControlerVersion(cpaRubriqueBase, saisie({'base': 'ttc'}), base, apres), startsWith('PARAM_BASE_INVALIDE'));
    });

    test('branchement : longueur 1 à 20, taux de repli 0 à 100, situations ACTIVES du barème', () {
      Map<String, Object?> b([Map<String, Object?> o = const {}]) =>
          saisie({'longueurIfu': 13, 'situationIfuRenseigne': 'ifu_actif', 'situationIfuAbsent': 'ifu_inactif_ou_absent', 'tauxRepli': 0, ...o});
      final vide = <CpdFiche>[];
      String? c(Map<String, Object?> m) => cpaControlerVersion(cpaRubriqueBranchement, m, vide, apres, situations: situations);
      expect(c(b()), isNull);
      expect(c(b({'longueurIfu': 0})), startsWith('PARAM_IFU_LONGUEUR'));
      expect(c(b({'longueurIfu': 21})), startsWith('PARAM_IFU_LONGUEUR'));
      expect(c(b({'tauxRepli': 101})), startsWith('PARAM_TAUX_REPLI'));
      expect(c(b({'tauxRepli': -1})), startsWith('PARAM_TAUX_REPLI'));
      expect(c(b({'situationIfuRenseigne': 'inconnue'})), startsWith('PARAM_SITUATION_INCONNUE'));
    });

    test('la revue du barème n\'exige que la décision (décideur, date, motif)', () {
      expect(cpaControlerVersion(cpaRubriqueBareme, saisie({'dateEffet': null}), const [], apres), isNull);
      expect(cpaControlerVersion(cpaRubriqueBareme, saisie({'decideur': ''}), const [], apres), startsWith('PARAM_DECIDEUR_ABSENT'));
    });
  });

  group('la base de la retenue d\'AIB (D7)', () {
    final facture = {'montantFacture': 118000, 'montantHT': 100000, 'montantTVA': 18000};
    CpdParametresAib avec(String base) => CpdParametresAib(
        base: base, longueurIfu: 13, situationIfuRenseigne: 'ifu_actif', situationIfuAbsent: 'ifu_inactif_ou_absent', tauxRepli: 0, versionBase: 2);

    test('« hors taxes » : le HT quand il est renseigné', () {
      final r = cpaBaseRetenue(facture, avec(cpaBaseHt));
      expect([r.base, r.source, r.repli], [100000, 'ht', false]);
      expect(r.motif, contains('hors taxes'));
    });

    test('« hors taxes » sans HT : repli SUR LE MONTANT FACTURÉ, annoncé', () {
      final r = cpaBaseRetenue({'montantFacture': 118000}, avec(cpaBaseHt));
      expect([r.base, r.source, r.repli], [118000, 'facture', true]);
      expect(r.motif, contains('MONTANT FACTURÉ'));
      expect(r.motif, contains('non renseigné'));
    });

    test('« montant facturé » : toujours le facturé, même quand le HT est renseigné', () {
      final r = cpaBaseRetenue(facture, avec(cpaBaseFacture));
      expect([r.base, r.source, r.repli], [118000, 'facture', false]);
    });

    test('les montants d\'une facture : HT ≤ facturé, HT + TVA = facturé, la TVA ne va pas sans HT', () {
      expect(cpaControlerMontantsFacture(ht: 100000, tva: 18000, facture: 118000), isNull);
      expect(cpaControlerMontantsFacture(ht: 100000, facture: 118000), isNull);
      expect(cpaControlerMontantsFacture(facture: 118000), isNull);
      expect(cpaControlerMontantsFacture(ht: 120000, facture: 118000), startsWith('FACTURE_HT_SUPERIEUR'));
      expect(cpaControlerMontantsFacture(ht: 100000, tva: 20000, facture: 118000), startsWith('FACTURE_TVA_INCOHERENTE'));
      expect(cpaControlerMontantsFacture(tva: 18000, facture: 118000), startsWith('FACTURE_TVA_SANS_HT'));
      expect(cpaControlerMontantsFacture(ht: -1, facture: 118000), startsWith('FACTURE_HT_NEGATIF'));
    });
  });

  group('les COMPTES de l\'AIB, en base et versionnés (rubrique `comptes`)', () {
    Map<String, Object?> comptes({String subi = '4492', String retenu = '4478', String imputation = '891', String fournisseur = '401000'}) =>
        {'compteAibSubi': subi, 'compteAibRetenu': retenu, 'compteImputation': imputation, 'compteFournisseur': fournisseur};

    test('la graine : 4492, 4478, 891, 401000 ; marquée à confirmer par l\'expert-comptable, sans décideur', () {
      const g = CpdComptesAib.graine;
      expect([g.subi, g.retenu, g.imputation, g.fournisseur, g.deLaGraine, g.aConfirmer], ['4492', '4478', '891', '401000', true, true]);
      final fiche = cpaFichesGraine().firstWhere((f) => f['rubrique'] == cpaRubriqueComptes);
      expect([fiche['compteAibSubi'], fiche['compteAibRetenu'], fiche['compteImputation'], fiche['compteFournisseur']], ['4492', '4478', '891', '401000']);
      expect(fiche['aConfirmerExpertComptable'], isTrue);
      expect(fiche.containsKey('decideur'), isFalse, reason: 'une graine n\'est pas une décision');
      expect(fiche.containsKey('dateEffet'), isFalse);
    });

    test('collection vide : la graine, et elle le dit ; semée : mêmes comptes, version 1, toujours à confirmer', () {
      final vide = cpaComptesALaDate(const [], apres);
      expect([vide.deLaGraine, vide.provenance], [true, contains('graine')]);
      final semee = cpaComptesALaDate(cpaFichesGraine(), apres);
      expect([semee.deLaGraine, semee.version, semee.aConfirmer, semee.subi], [false, 1, true, '4492']);
      expect(semee.marquage, contains('expert-comptable'));
      expect(semee.provenance, contains('à confirmer'));
    });

    test('une version validée (décideur + date) lève le marquage, prend effet à sa date, et la précédente reste lue avant', () {
      final fiches = [
        ...cpaFichesGraine(),
        p(cpaRubriqueComptes, 2, {...comptes(subi: '4491'), 'decideur': 'Expert-comptable', 'dateDecision': '2026-11-10'}, effet: '2026-12-01'),
      ];
      final apresV2 = cpaComptesALaDate(fiches, DateTime(2026, 12, 15));
      expect([apresV2.subi, apresV2.version, apresV2.aConfirmer, apresV2.marquage], ['4491', 2, false, '']);
      final avantV2 = cpaComptesALaDate(fiches, DateTime(2026, 11, 30));
      expect([avantV2.subi, avantV2.version], ['4492', 1], reason: 'les anciennes pièces gardent leurs comptes d\'origine');
    });

    test('une version archivée est ignorée ; un compte absent de la fiche retombe, lui seul, sur la graine', () {
      final fiches = [
        ...cpaFichesGraine(),
        p(cpaRubriqueComptes, 2, comptes(subi: '4491'), effet: '2026-10-01', statut: 'archive'),
        p(cpaRubriqueComptes, 3, {'compteAibSubi': '4493'}, effet: '2026-11-01'),
      ];
      final c = cpaComptesALaDate(fiches, apres);
      expect([c.subi, c.retenu, c.imputation, c.fournisseur, c.version], ['4493', '4478', '891', '401000', 3]);
    });

    test('le contrôle : décideur, date, motif, date d\'effet postérieure, comptes de 3 à 8 chiffres et DISTINCTS', () {
      final base = {'decideur': 'D', 'dateDecision': '2026-11-09', 'motif': 'm', 'dateEffet': '2026-11-10', ...comptes()};
      final existantes = cpaFichesGraine();
      expect(cpaControlerVersion(cpaRubriqueComptes, base, existantes, apres), isNull);
      expect(cpaControlerVersion(cpaRubriqueComptes, {...base, 'decideur': ''}, existantes, apres), contains('PARAM_DECIDEUR_ABSENT'));
      expect(cpaControlerVersion(cpaRubriqueComptes, {...base, 'dateEffet': null}, existantes, apres), contains('PARAM_DATE_EFFET_ABSENTE'));
      expect(cpaControlerVersion(cpaRubriqueComptes, {...base, 'compteAibSubi': '44X2'}, existantes, apres), contains('PARAM_COMPTE_INVALIDE'));
      expect(cpaControlerVersion(cpaRubriqueComptes, {...base, 'compteAibSubi': '12'}, existantes, apres), contains('3 à 8 chiffres'));
      expect(cpaControlerVersion(cpaRubriqueComptes, {...base, 'compteAibSubi': '4478'}, existantes, apres), contains('PARAM_COMPTES_CONFONDUS'));
      final v2 = [...existantes, p(cpaRubriqueComptes, 2, comptes(), effet: '2026-11-20')];
      expect(cpaControlerVersion(cpaRubriqueComptes, base, v2, apres), contains('PARAM_DATE_ANTERIEURE'),
          reason: 'le passé ne se réécrit pas : une version de plus prend une date d\'effet postérieure');
    });
  });

  group('la longueur de l’IFU, lue aux Paramètres, gouverne le contrôle des tiers payeurs', () {
    test('13 chiffres par défaut ; 10 acceptés quand les Paramètres le disent, avec le bon nombre dans le refus', () {
      expect(tiersValiderAcheteur(ifu: '3201642748214', nom: 'Entreprise')['ok'], true);
      final refus = tiersValiderAcheteur(ifu: '3201642748', nom: 'Entreprise');
      expect([refus['code'], '${refus['motif']}'.contains('13 chiffres')], ['IFU_INVALIDE', true]);
      expect(tiersValiderAcheteur(ifu: '3201642748', nom: 'Entreprise', longueurIfu: 10)['ok'], true);
      expect(tiersValiderAcheteur(ifu: '3201642748214', nom: 'Entreprise', longueurIfu: 10)['code'], 'IFU_INVALIDE');
      expect(tiersLireChamps({'nom': 'A', 'ifu': '12345', 'type': 'entreprise'}, longueurIfu: 5)['ok'], true);
      expect(tiersLireChamps({'nom': 'A', 'ifu': '12345', 'type': 'entreprise'})['code'], 'IFU_INVALIDE');
      final lu = cpaParametresALaDate([
        {'id': 'P', 'statut': 'actif', 'rubrique': cpaRubriqueBranchement, 'version': 2, 'dateEffet': '2026-12-01', 'longueurIfu': 10, 'situationIfuRenseigne': 'ifu_actif', 'situationIfuAbsent': 'ifu_inactif_ou_absent', 'tauxRepli': 0}
      ], DateTime(2026, 12, 2));
      expect(tiersValiderAcheteur(ifu: '3201642748', nom: 'E', longueurIfu: lu.longueurIfu)['ok'], true);
    });
  });
}
