// BORNES VITALES RÉGLÉES, MORBIDITÉ VENTILÉE ET IMPORT DU RÉFÉRENTIEL DES PATHOLOGIES (Direction, 06/12/2026). Aucune borne, aucune nomenclature n'est semée.
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

void main() {
  group('bornes vitales', () {
    test('réglage vide : aucune alerte complémentaire, et c’est dit', () {
      expect(patBornesVitalesNonReglees(''), isTrue);
      expect(patAnomaliesComplementaires({'tension': '160/95'}, patBornesVitales('')), isEmpty);
    });
    test('tension lue du texte « 160/95 », bornes réglées, côté vide ignoré', () {
      final b = patBornesVitales('tas=90-140; tad=60-90; eva=-6; inconnue=1-2; glycemie=abc');
      expect(b.keys, unorderedEquals(['tas', 'tad', 'eva']));
      expect(patAnomaliesComplementaires({'tension': '160/95'}, b), ['tension systolique', 'tension diastolique']);
      expect(patAnomaliesComplementaires({'tas': 120, 'tad': 80, 'eva': 8}, b), ['douleur (EVA)']);
      expect(patAnomaliesReleve({'temperature': 39.2, 'tension': '120/80'}, 'tas=90-140'), ['température']);
    });
  });

  group('morbidité', () {
    test('tranches réglées, valeur d’attente si illisible', () {
      expect(csTranchesAgeMorbidite('1; 5; 15; 50'), [1, 5, 15, 50]);
      expect(csTranchesAgeMorbidite('5; 1'), [1, 5, 15, 50]);
      expect(csLibellesTranches([1, 5, 15, 50]), ['< 1 an', '1-4 ans', '5-14 ans', '15-49 ans', '≥ 50 ans']);
      expect(csTrancheDe(0, [1, 5, 15, 50]), 0);
      expect(csTrancheDe(4, [1, 5, 15, 50]), 1);
      expect(csTrancheDe(50, [1, 5, 15, 50]), 4);
      expect(csTrancheDe(null, [1, 5, 15, 50]), isNull);
    });
    test('ventilation par tranche et sexe, mois filtré, code saisi hors référentiel', () {
      final ref = [
        {'code': 'A00', 'libelle': 'Libellé A', 'notifiable': true},
      ];
      final patients = {
        'P1': {'code': 'P1', 'sexe': 'F', 'dateNaissance': '2026-05-01'},
        'P2': {'code': 'P2', 'sexe': 'M', 'dateNaissance': '1970-01-01'},
      };
      final cons = [
        {'patientCode': 'P1', 'date': '2026-11-10T09:00', 'pathologies': ['A00']},
        {'patientCode': 'P2', 'date': '2026-11-12T09:00', 'pathologies': ['A00']},
        {'patientCode': 'P2', 'date': '2026-11-13T09:00', 'diagnosticCode': 'Z99', 'diagnosticLibelle': 'Saisi'},
        {'patientCode': 'P2', 'date': '2026-10-13T09:00', 'pathologies': ['A00']},
      ];
      final l = csMorbiditeVentilee(consultations: cons, referentiel: ref, patientsParCode: patients, debuts: const [1, 5, 15, 50], mois: '2026-11');
      expect([for (final x in l) x.code], ['A00', 'Z99']);
      expect(l.first.total, 2);
      expect(l.first.femmes[0], 1);
      expect(l.first.hommes[4], 1);
      expect(l.first.notifiable, isTrue);
      expect(l.last.horsReferentiel, isTrue);
      expect(l.last.libelle, 'Saisi');
    });
  });

  test('import du référentiel : entêtes, doublons, déjà présents, lignes incomplètes nommés', () {
    final r = csLireReferentielPathologies([
      ['Code', 'Libellé', 'Chapitre', 'Déclaration obligatoire'],
      ['A00', 'Premier', '', 'oui'],
      ['B01', 'Deuxième', 'inconnu', ''],
      ['A00', 'Doublon', '', ''],
      ['C02', '', '', ''],
      ['D03', 'Existant', '', ''],
      ['', '', '', ''],
    ], existants: [
      {'code': 'D03'}
    ]);
    expect([for (final f in r.fiches) f['code']], ['A00', 'B01']);
    expect(r.fiches.first['notifiable'], isTrue);
    expect(r.fiches[1]['chapitre'], 'autres');
    expect([for (final x in r.refus) x.$1], [4, 5, 6]);
    expect(csLireReferentielPathologies([
      ['x', 'y']
    ]).refus.single.$2, contains('code'));
  });
}
