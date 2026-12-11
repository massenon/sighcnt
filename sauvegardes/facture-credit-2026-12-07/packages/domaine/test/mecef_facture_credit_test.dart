// LA FACTURE À CRÉDIT PATIENT EST NORMALISÉE DÈS SON ÉMISSION (Direction, 06/12/2026, « Normalisation : crédit patient et annulation avant émission » ; raccord du 07/12/2026) :
// sur le total, la part ENCAISSÉE sous le mode du patient, la part NON encaissée (patient ou assureur) en paiement CREDIT de l'e-MCF. Une pièce JAMAIS normalisée puis annulée
// est « Sans objet » ; « Rejeté » reste réservé à un refus de la DGI. Le code CREDIT est lu dans le référentiel e-MCF semé, qui reste « à valider » (aucun code inventé).
import 'dart:convert';
import 'dart:io';

import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

typedef F = Map<String, Object?>;

List<F> liste(Object? v) => [for (final x in (v ?? const []) as List) (x as Map).cast<String, Object?>()];

/// La graine du référentiel e-MCF livrée au poste (données, jamais une constante du code).
const _graine = '../../apps/poste/assets/donnees/jeu/referentielsEmcf.json';

void main() {
  final graine = liste(jsonDecode(File(_graine).readAsStringSync()));
  final ref = ReferentielEmcf.enVigueur(graine, '2026-12-07')!;
  final codes = ref.codesModesPaiement;

  /// Ce que le poste dit à l'e-MCF (`demandeEmecefDeFacture`) : la part réglée sous le mode du patient, le reste de la base en créance.
  List<F> paiements(int base, int regle, Object? mode) => [
        for (final p in mecefPaiementsFactureEntiere(base: base, partAssureur: base - regle, modePatient: mode, codesDuReferentiel: codes)) p.toJson().cast<String, Object?>()
      ];

  final patient = <String, Object?>{'id': 'P1', 'nom': 'ESSAI', 'prenom': 'Un', 'code': 'ESSAI/1/26'};
  List<F> lignes(num prix) => [ligneSaisie(nature: 'analyse', designation: 'NFS', quantite: 1, prixUnitaire: prix)];
  ResultatEmission emettre({num? reglement, List<F> couvertures = const [], List<F> souscripteurs = const [], List<F> garanties = const [], F? pat}) => emettreFacture(
      patient: pat ?? patient,
      lignes: lignes(10000),
      dateRepartition: '2026-08-10',
      dateFacture: '2026-08-10',
      type: 'externe',
      mode: 'especes',
      rangDebut: 0,
      reglement: reglement,
      couvertures: couvertures,
      souscripteurs: souscripteurs,
      garanties: garanties);

  group('le code CREDIT de l’e-MCF : lu dans le référentiel semé, « à valider »', () {
    test('la graine porte CREDIT, marquée à valider, de source DGI non confirmée', () {
      expect(codes, contains('CREDIT'));
      expect(ref.aValider, isTrue, reason: 'question ouverte : code à confirmer par le comptable avec la DGI');
      expect(ref.source, contains('à valider'));
      expect(mecefModePartAssureurEmcf(codes), 'CREDIT');
    });
    test('un référentiel sans CREDIT retombe sur AUTRE ; sans l’un ni l’autre : refus nommé, aucun code inventé', () {
      expect(mecefModePartAssureurEmcf(const ['ESPECES', 'AUTRE']), 'AUTRE');
      expect(() => mecefPaiementsFactureEntiere(base: 10000, partAssureur: 10000, modePatient: 'especes', codesDuReferentiel: const ['ESPECES']),
          throwsA(isA<ErreurMecef>().having((e) => e.refus.code, 'code', mecefCodeModeAssureurAbsent)));
    });
  });

  group('crédit total : rien n’est encaissé au guichet', () {
    test('la pièce est à normaliser dès l’émission, sur son total', () {
      final p = emettre(reglement: 0).pieces.single;
      expect(p['statutPaiement'], 'impayee');
      expect(p['montantPaye'], 0);
      expect(p['mecef'], isTrue);
      expect(p['baseMecef'], 10000);
      expect(p['statutMecef'], 'en_attente');
      expect(p['numeroMecef'], isNull, reason: 'le numéro fiscal vient de l’appareil, jamais de l’émission');
      final prep = preparerNormalisation(p, facturePatient: true);
      expect(prep.ok, isTrue, reason: '${prep.refus}');
      expect(prep.montants!.base, 10000);
    });
    test('tout le total part en CREDIT', () {
      expect(paiements(10000, 0, 'especes'), [
        {'name': 'CREDIT', 'amount': 10000}
      ]);
    });
  });

  group('crédit partiel : une part encaissée, le reste dû', () {
    test('la pièce partielle est à normaliser dès l’émission, sur son total', () {
      final p = emettre(reglement: 3000).pieces.single;
      expect(p['statutPaiement'], 'partielle');
      expect(p['reliquat'], 7000);
      expect(p['mecef'], isTrue);
      expect(p['baseMecef'], 10000);
      expect(preparerNormalisation(p, facturePatient: true).ok, isTrue);
    });
    test('l’encaissé sous le mode du patient, le reste en CREDIT ; la somme fait la base', () {
      final p = paiements(10000, 3000, 'especes');
      expect(p, [
        {'name': 'ESPECES', 'amount': 3000},
        {'name': 'CREDIT', 'amount': 7000}
      ]);
      expect(paiements(10000, 3000, 'mobile_money').first['name'], 'MOBILEMONEY');
    });
    test('un encaissement ultérieur ne renormalise jamais la pièce : refus nommé', () {
      final normalisee = {...emettre(reglement: 3000).pieces.single, 'statutMecef': 'valide', 'numeroMecef': 'CODE-ESSAI', 'montantPaye': 10000, 'statutPaiement': 'soldee'};
      expect(preparerNormalisation(normalisee, facturePatient: true).refus!.code, 'DEJA_NORMALISEE');
    });
  });

  group('crédit avec un assureur : la part assureur et la part non encaissée du patient en CREDIT', () {
    final doc = jsonDecode(File('test/vecteurs/double_assurance.json').readAsStringSync()) as Map;
    final assure = {...patient, 'assureur': 'AAA', 'souscripteurId': 'S1', 'carteExpiration': '2027-12-31'};
    final couverture = <String, Object?>{'id': 'COU-1', 'patientId': 'P1', 'assureur': 'AAA', 'souscripteurId': 'S1', 'carteExpiration': '2027-12-31', 'debut': null, 'fin': null};
    final souscripteurs = <F>[
      {'id': 'S1', 'nom': 'Souscripteur Un', 'assureur': 'AAA', 'police': 'POL-1'}
    ];
    ResultatEmission emettreAssure(num reglement) =>
        emettre(reglement: reglement, pat: assure, couvertures: [couverture], souscripteurs: souscripteurs, garanties: liste(doc['garanties']));
    test('rien d’encaissé : la facture ENTIÈRE est normalisée, tout le total en CREDIT', () {
      final p = emettreAssure(0).pieces.single;
      final ass = (p['partAssurance'] as num).round(), pat = (p['partPatient'] as num).round();
      expect(ass, greaterThan(0));
      expect(pat, greaterThan(0));
      expect(ass + pat, 10000);
      expect(p['mecef'], isTrue);
      expect(p['baseMecef'], 10000, reason: 'la facture entière, part de l’assureur comprise');
      expect(preparerNormalisation(p, facturePatient: true).ok, isTrue);
      expect(paiements(10000, 0, p['modePaiement']), [
        {'name': 'CREDIT', 'amount': 10000}
      ]);
    });
    test('une partie de la part patient encaissée : elle sous son mode, la part assureur et le reste du patient en CREDIT', () {
      final p0 = emettreAssure(0).pieces.single;
      final pat = (p0['partPatient'] as num).round();
      final verse = pat ~/ 2;
      final p = emettreAssure(verse).pieces.single;
      expect(p['statutPaiement'], 'partielle');
      expect(p['mecef'], isTrue);
      expect(paiements(10000, verse, 'especes'), [
        {'name': 'ESPECES', 'amount': verse},
        {'name': 'CREDIT', 'amount': 10000 - verse}
      ]);
    });
    test('la demande e-MCF qui en résulte est conforme au référentiel (CREDIT connu)', () {
      final d = DemandeFacture(
          ifuEmetteur: '0000000000000',
          type: 'FV',
          lignes: [LigneFacture(nom: 'NFS', prix: 10000, quantite: 1, groupeTaxe: ref.groupesTaxe.first.code)],
          paiements: mecefPaiementsFactureEntiere(base: 10000, partAssureur: 9000, modePatient: 'especes', codesDuReferentiel: codes),
          operateur: 'Essai');
      expect(d.refusLocalSelon(ref), isNull);
    });
  });

  group('annulation AVANT normalisation : « Sans objet », jamais « Rejeté »', () {
    final saisie = <String, Object?>{'factureId': 'F1', 'nature': 'Annulation', 'date': '2026-12-07', 'montant': 10000, 'motif': 'Doublon', 'autorisePar': 'Direction'};
    test('une facture à crédit restée en attente (e-MCF injoignable) puis annulée : sans avoir, statut « sans objet »', () {
      final fac = {...emettre(reglement: 0).pieces.single, 'id': 'F1'};
      final op = enregistrerOperation(saisie: saisie, facture: fac, remboursements: const [], idAvoir: 'AVR1', jour: '2026-12-07', utilisateur: 'Essai');
      expect(op.avoir, isNull, reason: 'rien n’a été normalisé : aucune facture d’avoir à transmettre');
      expect(op.patchFacture!['statutMecef'], 'sans_objet');
      expect(op.patchFacture!['annulee'], isTrue);
      final apres = {...fac, ...op.patchFacture!};
      expect(statutFiscalDeFacture(apres), 'sans_objet');
      expect(statutsFiscauxFacture.map((s) => s.$1), contains('sans_objet'));
      expect(etatMecefDe(apres), isNull, reason: 'hors registre fiscal : ni « Refusée » ni « En attente »');
      expect(porteBlocFiscal(apres), isFalse);
    });
    test('« Rejeté » reste réservé à un refus de la DGI : un rejet garde son état « Refusée »', () {
      expect(etatMecefDe('rejete')!.libelle, 'Refusée');
      expect(etatMecefDe('sans_objet'), isNull);
    });
  });

  group('avoir FA sur une facture à crédit NORMALISÉE', () {
    final normalisee = <String, Object?>{
      ...emettre(reglement: 3000).pieces.single,
      'id': 'F1',
      'statutMecef': 'valide',
      'numeroMecef': 'CODE-ESSAI',
      'codeMecefDgi': 'CODE-ESSAI',
      'nimMecef': 'NIM-ESSAI',
    };
    test('l’annulation passe par un avoir MECeF du total, en attente de son code ; la facture reste normalisée (immuable)', () {
      final op = enregistrerOperation(
          saisie: {'factureId': 'F1', 'nature': 'Annulation', 'date': '2026-12-07', 'montant': 10000, 'motif': 'Doublon', 'autorisePar': 'Direction'},
          facture: normalisee,
          remboursements: const [],
          idAvoir: 'AVR1',
          jour: '2026-12-07',
          utilisateur: 'Essai');
      expect(op.avoir, isNotNull);
      expect(op.avoir!.avoir['montant'], 10000, reason: 'l’avoir porte la facture entière normalisée, part non encaissée comprise');
      expect(op.avoir!.avoir['statutMecef'], 'en_attente');
      expect(op.patchFacture!.containsKey('statutMecef'), isFalse, reason: 'une pièce émise ne se réécrit jamais');
      final e = op.avoir!.ecritures;
      expect(e.fold<num>(0, (a, x) => a + (x['debit'] as num)), e.fold<num>(0, (a, x) => a + (x['credit'] as num)), reason: 'RG-10');
    });
    test('un avoir partiel : en attente, jamais « valide » avant le code rendu', () {
      final a = avoirMecef(facture: normalisee, saisie: {'factureId': 'F1', 'date': '2026-12-07', 'montant': 2000, 'motif': 'Erreur de facturation'}, avoirs: const []);
      expect(a.fiche['statutMecef'], 'en_attente');
    });
    test('la FA référence le code MECeF de la FV émise à crédit et reçoit son propre code', () async {
      final ad = AdaptateurMecefSimule(referentiel: ref);
      final g = ref.groupesTaxe.first.code;
      final fv = await ad.finaliser((await ad.ouvrirFacture(DemandeFacture(
              ifuEmetteur: '0000000000000',
              type: 'FV',
              lignes: [LigneFacture(nom: 'NFS', prix: 10000, quantite: 1, groupeTaxe: g)],
              paiements: mecefPaiementsFactureEntiere(base: 10000, partAssureur: 7000, modePatient: 'especes', codesDuReferentiel: codes),
              operateur: 'Essai')))
          .uid);
      final fa = await ad.finaliser((await ad.avoir(DemandeFacture(
              ifuEmetteur: '0000000000000',
              type: 'FA',
              lignes: [LigneFacture(nom: 'NFS', prix: 10000, quantite: 1, groupeTaxe: g)],
              paiements: const [PaiementFacture('CREDIT', 10000)],
              operateur: 'Essai',
              reference: fv.codeMecefDgi)))
          .uid);
      expect(fa.codeMecefDgi, isNot(fv.codeMecefDgi));
      expect(fa.simulation, isTrue);
    });
  });
}
