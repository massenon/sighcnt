// Parité SIGH-CBG, modules M1 à M3 (29/11/2026) : ce qui se porte au domaine (part d'un tiers à la sortie, états par ligne, suppression définitive désactivée par défaut, correction d'un
// certificat, services de la clinique lus en base, assureurs lus en base). Chaque règle a un refus nommé ; aucune valeur écrite en dur n'est une décision de la Direction.
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

void main() {
  group('sortie d\'hospitalisation : la part d\'un tiers', () {
    final factures = [
      {'patientId': 'P1', 'numero': 'FC-1', 'partTiers': 20000, 'piecesTiers': <String>[]},
      {'patientId': 'P1', 'numero': 'FC-2', 'partTiers': 0},
      {'patientId': 'P2', 'numero': 'FC-3', 'partTiers': 5000, 'piecesTiers': ['FT-1']},
    ];

    test('une part annoncée sans pièce de tiers est refusée en la nommant', () {
      final r = blocRefusSortiePartTiers(factures, 'P1');
      expect(r, isNotNull);
      expect(r!.code, 'SORTIE_PART_TIERS_SANS_PIECE');
      expect(r.motif, contains('FC-1'));
      expect(r.geste, isNotEmpty);
    });

    test('une part pourvue de sa pièce ÉMISE ne bloque rien ; une pièce non émise ne compte pas', () {
      expect(blocRefusSortiePartTiers(factures, 'P2'), isNull);
      expect(blocRefusSortiePartTiers(factures, 'P2', piecesEmises: {'FT-1'}), isNull);
      expect(blocRefusSortiePartTiers(factures, 'P2', piecesEmises: <String>{}), isNotNull, reason: 'la pièce FT-1 n\'est pas émise : la créance n\'existerait nulle part');
    });

    test('les refus de signature et de solde ne portent plus de numéro de règle', () {
      expect(blocRefusSortie({'sigPatient': false}, 0)!.message, 'Les trois signatures sont obligatoires.');
      expect(blocRefusSortie({'sigPatient': true, 'sigInfirmier': true, 'constatGardien': true}, 100)!.message, 'Solde non apuré : une dérogation motivée est requise.');
    });
  });

  group('impression de la sélection : une pièce par ligne', () {
    test('la limite d\'états est un paramètre de clinique, défaut semé, famille sécurité (jamais vers un téléphone)', () {
      final d = definitionDeParametre(tabCleLimiteEtats);
      expect(d, isNotNull);
      expect(d!.defaut, tabLimiteEtatsDefaut);
      expect(d.famille, 'securite');
      expect(d.mobile, isFalse);
    });

    test('au-delà de la limite : refus nommé, jamais tronqué', () {
      expect(tabRefusEtatsParLigne(100, 100), isNull);
      final r = tabRefusEtatsParLigne(101, 100);
      expect(r!.code, 'IMPRESSION_TROP_D_ETATS');
      expect(r.motif, contains('101'));
      expect(r.geste, isNotEmpty);
    });

    test('une valeur illisible retombe sur le défaut semé', () {
      expect(tabLimiteEtatsLue(null), tabLimiteEtatsDefaut);
      expect(tabLimiteEtatsLue('abc'), tabLimiteEtatsDefaut);
      expect(tabLimiteEtatsLue(0), tabLimiteEtatsDefaut);
      expect(tabLimiteEtatsLue('250'), 250);
    });
  });

  group('suppression définitive : désactivée tant que la Direction de CNT ne l\'a pas accordée', () {
    test('le réglage vaut « non » par défaut, jamais vers un téléphone', () {
      final d = definitionDeParametre(cleSuppressionDefinitive);
      expect(d, isNotNull);
      expect(d!.defaut, 'non');
      expect(d.famille, 'securite');
      expect(d.mobile, isFalse);
    });

    test('seul « oui » accorde ; une valeur absente ou illisible refuse', () {
      expect(suppressionDefinitiveAccordeeValeur('oui'), isTrue);
      expect(suppressionDefinitiveAccordeeValeur(' OUI '), isTrue);
      expect(suppressionDefinitiveAccordeeValeur('non'), isFalse);
      expect(suppressionDefinitiveAccordeeValeur(null), isFalse);
      expect(suppressionDefinitiveAccordeeValeur('peut-être'), isFalse);
    });
  });

  group('correction d\'un certificat : un NOUVEAU certificat qui référence l\'ancien', () {
    final ancienne = {
      'id': 'PCE1',
      'statut': 'actif',
      'reference': 'CMA 001/001/CNT/DG-DE/2026',
      'typeId': 'TPC04',
      'patientId': 'P1',
      'patient': 'TCHANE Bertine',
      'sigle': 'CMA',
      'libelle': 'Certificat médical d’aptitude',
      'direction': 'DG/DE',
      'montant': 7000,
      'valableJusquau': '2027-01-01',
      'exigeSignataire': true,
    };

    test('le motif est obligatoire', () {
      expect(patRefusCorrection(ancienne, motif: '  ', contenu: 'Texte')!.code, codeCorrectionMotifRequis);
    });

    test('le texte ne peut pas être vide', () {
      expect(patRefusCorrection(ancienne, motif: 'Faute de frappe', contenu: ' ')!.code, codeCorrectionVide);
    });

    test('une pièce archivée ou déjà remplacée ne se corrige pas', () {
      expect(patRefusCorrection({...ancienne, 'statut': 'archive'}, motif: 'm', contenu: 'c')!.code, codeCorrectionDejaArchive);
      expect(patRefusCorrection({...ancienne, 'remplaceePar': 'PCE2', 'remplaceeParReference': 'CMA 002'}, motif: 'm', contenu: 'c')!.code, codeCorrectionDejaFaite);
    });

    test('une correction recevable : null ; la fiche neuve reprend l\'identité, porte le renvoi et le motif', () {
      expect(patRefusCorrection(ancienne, motif: 'Faute de frappe', contenu: 'Texte corrigé'), isNull);
      final f = patFicheCorrection(ancienne,
          contenu: ' Texte corrigé ', medecin: 'Dr X', dateDelivrance: '2026-11-29', remisA: 'L’intéressée', motif: ' Faute de frappe ', numero: 2, annee: 2026, reference: 'CMA 002/002/CNT/DG-DE/2026');
      expect(f['contenu'], 'Texte corrigé');
      expect(f['corrige'], 'PCE1');
      expect(f['corrigeReference'], ancienne['reference']);
      expect(f['motifCorrection'], 'Faute de frappe');
      expect(f['reference'], 'CMA 002/002/CNT/DG-DE/2026');
      expect(f['patientId'], 'P1');
      expect(f['montant'], 7000, reason: 'la pièce de caisse reste celle de l\'ancienne : rien n\'est refacturé');
      expect(f['valableJusquau'], '2027-01-01');
      expect(f.containsKey('id'), isFalse);
      expect(f.containsKey('statut'), isFalse);
    });
  });

  group('les services de la clinique se lisent en base, jamais dans le code', () {
    tearDown(ServicesClinique.debrancher);

    test('organisation et spécialités actives, sans doublon de casse, triés', () {
      ServicesClinique.brancher(() => [{'libelle': 'DIRECTION'}, {'libelle': 'Direction'}, {'libelle': 'Maternité'}], () => [{'libelle': 'Pédiatrie'}, {'libelle': 'Cardiologie', 'statut': 'archive'}]);
      expect(ServicesClinique.libelles(), ['Direction', 'Maternité', 'Pédiatrie']);
    });

    test('une ancienne valeur déjà saisie reste lisible dans la sélection', () {
      ServicesClinique.brancher(() => [{'libelle': 'Maternité'}], () => const []);
      expect(ServicesClinique.avecValeurs(['Ancien service', 'MATERNITÉ']), ['Ancien service', 'Maternité']);
    });

    test('sans branchement (domaine seul), aucun service n\'est inventé', () {
      expect(ServicesClinique.libelles(), isEmpty);
    });
  });

  group('un assureur se lit sur la base : le nom ne vient plus d\'une copie dans le code', () {
    final assureurs = [
      {'code': 'NSIA', 'nom': 'NSIA ASSURANCE'},
      {'code': 'OLEA', 'nom': 'OLEA ASSURANCE', 'statut': 'archive'},
    ];
    final maintenant = DateTime(2026, 11, 29);

    test('le nom suit le référentiel passé', () {
      final v = patTransformerPatient({'assureur': 'NSIA', 'naissanceConnue': 'date', 'dateNaissance': '1990-01-01'}, null, maintenant, assureurs: assureurs);
      expect(v['assureurNom'], 'NSIA ASSURANCE');
    });

    test('un assureur archivé ou absent du référentiel n\'a pas de nom (jamais inventé)', () {
      expect(patTransformerPatient({'assureur': 'OLEA', 'naissanceConnue': 'date'}, null, maintenant, assureurs: assureurs)['assureurNom'], isNull);
      expect(patTransformerPatient({'assureur': 'NSIA', 'naissanceConnue': 'date'}, null, maintenant)['assureurNom'], isNull);
    });
  });
}
