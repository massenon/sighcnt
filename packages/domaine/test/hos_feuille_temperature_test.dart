// La feuille de température selon le modèle papier de la clinique (document « Feuille de température patient NASSIERA TOO ») : l'en-tête, la grille de sept
// dates (M, Mi, S), l'IMC calculé, les renseignements cliniques de la demande d'analyses, et le jeu d'import d'une fiche de température (tout ou rien, refus
// nommés, journal RG-12, annulation par archivage RG-14). Les cas d'ANALYSE du jeu sont rejoués dans `import_test.dart` sur les vecteurs de la maquette.
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

import 'aide_vecteurs.dart';
import 'import_test.dart' show MagasinMemoire;

Map<String, Object?> rel(String date, String heure, {String? moment, Object? t, Object? sys, Object? dia, Object? fc, Object? fr, Object? diurese, String? infirmier, Object? poids, Object? taille}) => {
      'statut': 'actif',
      'admissionId': 'ADM1',
      'date': date,
      'heure': heure,
      if (moment != null) 'moment': moment,
      'temperature': t,
      'tensionSys': sys,
      'tensionDia': dia,
      'fc': fc,
      'fr': fr,
      'diurese': diurese,
      if (infirmier != null) 'infirmier': infirmier,
      if (poids != null) 'poids': poids,
      if (taille != null) 'taille': taille,
    };

void main() {
  group('IMC : calculé, jamais zéro', () {
    test('poids sur taille au carré, une décimale', () {
      expect(hosImc(70, 175), 22.9);
      expect(hosImc(82, 183), 24.5);
    });
    test('« non calculable » quand le poids ou la taille manque ou n’est pas positif', () {
      expect(hosImc(null, 175), isNull);
      expect(hosImc(70, null), isNull);
      expect(hosImc(0, 175), isNull);
      expect(hosImc(70, 0), isNull);
    });
  });

  group('en-tête du modèle papier', () {
    final adm = {'patient': 'TCHANE Bertine', 'patientCode': 'CNT/1/25', 'chambre': 'A1', 'lit': 'A1 LIT1', 'medecinTraitant': 'Dr YENI'};
    final pat = {'nom': 'TCHANE', 'prenom': 'Bertine', 'sexe': 'F', 'dateNaissance': '1989-07-01'};
    test('quatorze rubriques dans l’ordre du document, valeurs lues, jamais devinées', () {
      final e = hosEnteteFeuille(
          admission: adm,
          patient: pat,
          releves: [rel('2026-10-25', '08:00', poids: 70, taille: 175), rel('2026-10-26', '08:00', poids: 72)],
          serviceParDefaut: 'Hospitalisation et soins',
          maintenant: DateTime(2026, 11, 1),
          premierJour: '2026-10-25');
      expect([for (final x in e) x.$1], [
        'NOM', 'SERVICE', 'ANNÉE', 'PRÉNOMS', 'N° DOSSIER', 'MOIS', 'ÂGE', 'SEXE', 'CHAMBRE', 'LIT', 'POIDS', 'TAILLE', 'IMC', 'MÉDECIN TRAITANT'
      ]);
      final m = {for (final x in e) x.$1: x.$2};
      expect(m['NOM'], 'TCHANE');
      expect(m['PRÉNOMS'], 'Bertine');
      expect(m['SERVICE'], 'Hospitalisation et soins');
      expect(m['ANNÉE'], '2026');
      expect(m['MOIS'], 'octobre');
      expect(m['SEXE'], 'Féminin');
      expect(m['ÂGE'], '37 ans');
      expect(m['POIDS'], '72 kg', reason: 'le dernier poids relevé');
      expect(m['TAILLE'], '175 cm');
      expect(m['IMC'], '23.5 kg/m²');
      expect(m['MÉDECIN TRAITANT'], 'Dr YENI');
    });
    test('sans poids ni taille : « non calculable », et sans médecin traitant : vide à remplir à la main', () {
      final e = hosEnteteFeuille(admission: {...adm}..remove('medecinTraitant'), patient: pat, serviceParDefaut: 'X', maintenant: DateTime(2026, 11, 1));
      final m = {for (final x in e) x.$1: x.$2};
      expect(m['IMC'], 'non calculable');
      expect(m['POIDS'], '');
      expect(m['MÉDECIN TRAITANT'], '');
    });
  });

  group('grille du modèle papier : sept dates, trois colonnes par date', () {
    test('une case par date et par moment, la tension en deux nombres, l’infirmier au pied de la date', () {
      final g = hosGrillesPapier([
        rel('2026-10-25', '08:00', t: 37.5, sys: 13, dia: 8, fc: 80, fr: 20, diurese: 1500, infirmier: 'TAKI Alimatou'),
        rel('2026-10-25', '13:00', t: 38.1, fc: 96),
        rel('2026-10-25', '19:00', t: 37.8, sys: 12, dia: 7),
      ]);
      expect(g, hasLength(1));
      final f = g.single;
      expect(f.entetes, ['M', 'Mi', 'S']);
      final r = {for (final x in f.rangees) x.$1: x.$2};
      expect(r['DATE'], ['25/10', '', '']);
      expect(r['TA (cmHg)'], ['13/8', '', '12/7']);
      expect(r['POULS'], ['80', '96', '']);
      expect(r['T (°C)'], ['37.5', '38.1', '37.8']);
      expect(r['FR'], ['20', '', '']);
      expect(r['DIUR (mL)'], ['1500', '', '']);
      expect(r['NOM DE L’INFIRMIER(ÈRE)'], ['TAKI Alimatou', '', '']);
    });
    test('le moment SAISI l’emporte sur celui que l’heure désigne', () {
      final f = hosGrillesPapier([rel('2026-10-25', '08:00', moment: 'soir', t: 39)]).single;
      expect({for (final x in f.rangees) x.$1: x.$2}['T (°C)'], ['', '', '39']);
    });
    test('huit dates : deux feuilles, la plus ancienne d’abord, rien reporté', () {
      final rels = [for (var j = 1; j <= 8; j++) rel('2026-10-${j.toString().padLeft(2, '0')}', '08:00', t: 36 + j / 10)];
      final g = hosGrillesPapier(rels);
      expect(g.map((f) => f.jours.length), [7, 1]);
      expect(g.first.jours.first, '2026-10-01');
      expect(g.last.jours.single, '2026-10-08');
    });
    test('deux relevés dans la même case : le plus tardif, sans effacer l’autre du détail', () {
      final f = hosGrillesPapier([rel('2026-10-25', '08:00', t: 37), rel('2026-10-25', '10:00', t: 38)]).single;
      expect({for (final x in f.rangees) x.$1: x.$2}['T (°C)'], ['38', '', '']);
    });
    test('aucun relevé : aucune feuille', () => expect(hosGrillesPapier(const []), isEmpty));
  });

  test('le moment d’un relevé d’hospitalisation lu par la série du patient est le moment saisi', () {
    final s = hosRelevesDe('P1',
        constantes: const [],
        admissions: [
          {'id': 'ADM1', 'patientId': 'P1'}
        ],
        releves: [rel('2026-10-25', '08:00', moment: 'soir', t: 37)]);
    expect(s.single['moment'], 'soir');
  });

  group('renseignements cliniques de la demande d’analyses', () {
    test('le champ propre l’emporte, puis l’indication, puis le motif ; sinon vide (jamais un tiret)', () {
      expect(demRenseignementsCliniques({'renseignementsCliniques': ' Fièvre depuis 3 jours ', 'indication': 'x', 'motif': 'y'}), 'Fièvre depuis 3 jours');
      expect(demRenseignementsCliniques({'indication': 'Toux', 'motif': 'y'}), 'Toux');
      expect(demRenseignementsCliniques({'motif': 'Bilan'}), 'Bilan');
      expect(demRenseignementsCliniques({'renseignementsCliniques': '  '}), '');
      expect(demRenseignementsCliniques({}), '');
    });
  });

  group('jeu d’import : une fiche de température (patient hospitalisé)', () {
    final V = lireVecteurs('import');
    final magasin = (V['magasin'] as Map).cast<String, Object?>();
    final entetes = [for (final c in jeuRelevesTemperature.colonnes) c.label];
    List<List<Object?>> fichier(List<Map<String, Object?>> lignes) => [
          entetes,
          for (final l in lignes) [for (final c in jeuRelevesTemperature.colonnes) l[c.cle]]
        ];
    Map<String, Object?> ligne(Map<String, Object?> o) => {'patientCode': 'CNT/1/25', 'date': '2026-10-26', 'moment': 'Matin', ...o};

    test('le modèle suit la feuille papier : colonnes, tension en deux nombres cmHg, diurèse mL', () {
      expect(entetes, containsAll(['Code dossier', 'Date', 'Moment', 'T (°C)', 'TA systolique (cmHg)', 'TA diastolique (cmHg)', 'Pouls (bpm)', 'FR (cycles par minute)', 'Diurèse (mL)', 'Nom de l’infirmier(ère)']));
      expect(jeuImportParId('releves-temperature'), same(jeuRelevesTemperature));
      expect(jeuRelevesTemperature.ecran, 'imp-releves-temperature');
    });

    test('tout ou rien : un fichier dont une ligne est refusée n’écrit AUCUN relevé', () {
      final port = MagasinMemoire(magasin);
      final avant = port.toutes('releves').length;
      final a = analyserLignes(
          jeuRelevesTemperature,
          fichier([
            ligne({'temperature': 37.5}),
            ligne({'moment': 'Midi', 'temperature': 37, 'tensionSys': 13})
          ]),
          'feuille.xlsx',
          port);
      expect(a.accepte, isFalse);
      expect(a.problemes.map((p) => p.code), contains('TENSION_INCOMPLETE'));
      final r = appliquer(jeuRelevesTemperature, a, port);
      expect(r.ok, isFalse);
      expect(port.toutes('releves').length, avant, reason: 'rien n’est écrit');
    });

    test('un fichier valide écrit un relevé par ligne, rattaché à l’admission en cours, avec sa trace et son journal ; l’annulation les archive', () {
      final port = MagasinMemoire(magasin);
      final avant = port.toutes('releves').length;
      final a = analyserLignes(
          jeuRelevesTemperature,
          fichier([
            ligne({'temperature': 37.5, 'tensionSys': 13, 'tensionDia': 8, 'fc': 80, 'diurese': 1500, 'infirmier': 'TAKI Alimatou'}),
            ligne({'moment': 'Soir', 'temperature': 38.2})
          ]),
          'feuille.xlsx',
          port);
      expect(a.accepte, isTrue, reason: a.problemes.map((p) => '${p.code} ${p.motif}').join(' | '));
      final r = appliquer(jeuRelevesTemperature, a, port);
      expect(r.ok, isTrue, reason: '${r.code} ${r.motif}');
      final ecrits = port.toutes('releves').take(2).toList();
      expect(port.toutes('releves').length, avant + 2);
      for (final f in ecrits) {
        expect(f['admissionId'], 'ADM0001');
        expect(f['saisiPar'], 'ADMIN TEST');
        expect(f['lotImport'], isNotNull);
        expect(f['dateImport'], isNotNull);
      }
      final matin = ecrits.firstWhere((f) => f['moment'] == 'matin');
      expect([matin['temperature'], matin['tensionSys'], matin['tensionDia'], matin['fc'], matin['diurese'], matin['infirmier']], [37.5, 13, 8, 80, 1500, 'TAKI Alimatou']);
      expect(matin.containsKey('fr'), isFalse, reason: 'une grandeur vide n’est jamais écrite, ni zéro');
      expect(port.journal, isNotEmpty, reason: 'journal RG-12');
      final lot = r.lot!;
      final an = annulerLot(jeuImportParId, lot['id'], 'essai', port);
      expect(an.ok, isTrue);
      expect(port.toutes('releves').where((f) => f['lotImport'] == lot['reference'] && f['statut'] != 'archive'), isEmpty);
    });

    test('refus nommés : dossier inconnu, hospitalisation absente, date avant l’entrée, date future, relevé vide, case déjà relevée', () {
      final port = MagasinMemoire(magasin);
      Set<String> codes(Map<String, Object?> o) =>
          analyserLignes(jeuRelevesTemperature, fichier([ligne({'temperature': 37, ...o})]), 'f.xlsx', port).problemes.where((p) => p.estRefus).map((p) => p.code).toSet();
      expect(codes({'patientCode': 'CNT/999/26'}), contains('DOSSIER_INCONNU'));
      expect(codes({'patientCode': 'CNT/3/26', 'date': '2026-09-02'}), contains('ADMISSION_ABSENTE'));
      expect(codes({'date': '2026-10-19'}), contains('DATE_AVANT_ENTREE'));
      expect(codes({'date': '2026-12-01'}), contains('DATE_FUTURE'));
      expect(codes({'temperature': null}), contains('RELEVE_VIDE'));
      expect(codes({'date': '2026-10-25'}), contains('DOUBLON_MAGASIN'));
      for (final p in analyserLignes(jeuRelevesTemperature, fichier([ligne({'patientCode': 'CNT/999/26', 'temperature': 37})]), 'f.xlsx', port).problemes) {
        expect(p.motif, isNotEmpty);
        expect(p.geste, isNotEmpty);
      }
    });

    test('les bornes de l’écran : température 30 à 45, tension 4 à 30 et 2 à 20 cmHg', () {
      final port = MagasinMemoire(magasin);
      Set<String> codes(Map<String, Object?> o) => analyserLignes(jeuRelevesTemperature, fichier([ligne(o)]), 'f.xlsx', port).problemes.where((p) => p.estRefus).map((p) => p.code).toSet();
      expect(codes({'temperature': 29.9}), contains('HORS_BORNES'));
      expect(codes({'temperature': 45.1}), contains('HORS_BORNES'));
      expect(codes({'tensionSys': 31, 'tensionDia': 8}), contains('HORS_BORNES'));
      expect(codes({'tensionSys': 13, 'tensionDia': 21}), contains('HORS_BORNES'));
      expect(codes({'temperature': 45}), isEmpty);
    });
  });
}
