import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Le COMPTE RENDU RÉEL du laboratoire de CNT (document « resultas d'analyse labo cnt », dossier du 21/08/2026, 4 pages) est la source du catalogue livré : chaque analyse, chaque
/// unité et chaque borne de référence que le document donne est dans le jeu livré, telle que le document l'écrit. Aucune borne n'est inventée : une borne que le document ne donne
/// pas reste vide ; le biologiste médical valide les bornes (règle 9).
List<Map<String, Object?>> jeu(String nom) =>
    [for (final f in (jsonDecode(File('test/fixtures/jeu_demo/$nom.json').readAsStringSync()) as List)) (f as Map).cast<String, Object?>()];

void main() {
  final variables = {for (final v in jeu('variablesLabo')) '${v['examen']}.${v['code']}': v};
  final examens = {for (final e in jeu('examensLabo')) '${e['code']}': e};
  final unites = {for (final u in jeu('unitesLabo')) '${u['symbole']}'};

  test('les 40 examens du compte rendu réel sont au catalogue, marqués « documentés » par la fiche de résultats', () {
    const dans = [
      'NFS', 'VS', 'EHB', 'GSRH', 'TP', 'AGHBS', 'ACHCV', 'TPHA', 'VDRL', 'VIH', 'SDW', 'CRP', 'ASLO', 'TBG', 'GEDP', 'AKOP', 'ECBU', 'PV', 'GLYAJ', 'CREA', 'AZOT', 'MG', 'IONO',
      'TGO', 'GGT', 'CHOLT', 'CHOLH', 'TG', 'BILI', 'PROT', 'URIC', 'PSAT', 'PSAL', 'PRL', 'PHOS', 'GLYPP', 'CA', 'GLUCO', 'DDIM', 'HBA1C'
    ];
    for (final c in dans) {
      expect(examens[c], isNotNull, reason: 'examen $c absent du catalogue');
      expect(examens[c]!['documente'], true, reason: 'examen $c non marqué « documenté »');
    }
    expect(dans, hasLength(40));
  });

  test('les bornes de référence du document, une à une (min, max : « < 6 » est un maximum seul, « > 0.35 » un minimum seul)', () {
    // examen.variable : (min, max), tels que la colonne « Références » du document les écrit.
    const doc = <String, (num?, num?)>{
      'NFS.GB': (4, 8), 'NFS.LY': (1, 4.5), 'NFS.MO': (0.2, 1), 'NFS.PNE': (0.1, 0.4), 'NFS.PNB': (0, 0.1), 'NFS.PNN': (1.5, 6), 'NFS.GR': (3.5, 5.3), 'NFS.HB': (11, 14),
      'NFS.HTE': (35, 49), 'NFS.VGM': (80, 100), 'NFS.CCMH': (32, 36), 'NFS.TCMH': (28, 32), 'NFS.PLQ': (150, 400), 'VS.H1': (null, 6), 'VS.H2': (null, 10), 'TP.INR': (0.8, 1.2),
      'TP.TP': (80, 100), 'CRP.CRPT': (null, 6), 'GLYAJ.GLY': (0.7, 1.1), 'CREA.CREA': (6, 14), 'AZOT.AZO': (0.15, 0.45), 'MG.MAG': (16, 30), 'IONO.NA': (135, 148),
      'IONO.K': (3.4, 5.4), 'IONO.CL': (98, 108), 'TGO.TGO': (null, 45), 'TGO.TGP': (null, 49), 'GGT.GGTH': (null, 45), 'CHOLT.CT': (null, 2), 'CHOLH.CH': (0.35, null),
      'TG.TGL': (null, 1.5), 'BILI.BT': (null, 10), 'BILI.BC': (null, 2), 'PROT.PRO': (60, 80), 'URIC.ACU': (30, 70), 'PSAT.TPSA': (0, 4), 'PRL.PROL': (3.34, 26.72),
      'PHOS.PHO': (25, 45), 'GLYPP.GLYP': (null, 1.6), 'CA.CAL': (84, 104), 'DDIM.DD': (0, 0.5), 'HBA1C.A1C': (4, 6.5),
    };
    for (final e in doc.entries) {
      final v = variables[e.key];
      expect(v, isNotNull, reason: 'variable ${e.key} absente');
      expect([v!['min'], v['max']], [e.value.$1, e.value.$2], reason: 'bornes de ${e.key}');
    }
  });

  test('les unités du document sont au catalogue, avec leur casse (« G/l » n’est pas « g/l »)', () {
    for (final u in ['G/l', 'T/l', 'g/dl', '%', 'fl', 'pg', 'mm', 'mg/l', 'parasites/µl', 'g/l', 'mmol/l', 'UI/l', 'ng/ml']) {
      expect(unites, contains(u));
    }
  });

  test('ce que le document ne donne pas reste VIDE : PSA libre sans borne, glucorachie sans borne chiffrée (règle relative à la glycémie)', () {
    expect([variables['PSAL.PSAL']!['min'], variables['PSAL.PSAL']!['max']], [null, null]);
    expect([variables['GLUCO.GLC']!['min'], variables['GLUCO.GLC']!['max']], [null, null]);
  });

  test('le VIH porte ses trois tests, chacun avec son réactif, son lot et son expiration, puis la conclusion (document, page 2)', () {
    for (final t in ['T1', 'T2', 'T3']) {
      for (final s in ['', 'R', 'L', 'E']) {
        expect(variables['VIH.$t$s'], isNotNull, reason: 'VIH.$t$s');
      }
    }
    expect(variables['VIH.CONC'], isNotNull);
  });
}
