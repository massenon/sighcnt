import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/generer_jeu_cnt.dart';

/// LE GÉNÉRATEUR DU JEU DE CNT (décision de l'utilisateur du 10/12/2026, GEN-JEU-1012) : déterministe, et le jeu livré EST sa sortie (aucune retouche à la main
/// qui ne passe par lui). Aucune identité d'une autre installation dans le jeu engendré.
void main() {
  test('deux exécutions : mêmes octets ; la sortie est le jeu livré, fichier par fichier', () {
    final a = construireJeuCnt();
    final b = construireJeuCnt();
    expect(a.keys, b.keys);
    for (final k in a.keys) {
      expect(a[k], b[k], reason: '$k : deux exécutions, mêmes octets');
    }
    expect(a.length, 175);
    for (final e in a.entries) {
      expect(File('assets/donnees/jeu/${e.key}').readAsStringSync(), e.value, reason: '${e.key} : le jeu livré sort du générateur (relancer tool/generer_jeu_cnt.dart)');
    }
  });

  test('décisions du 10/12/2026 et numérotation du domaine ; aucune donnée d’une autre installation', () {
    final a = construireJeuCnt();
    List<Map<String, Object?>> col(String n) => [for (final x in jsonDecode(a['$n.json']!) as List) (x as Map).cast<String, Object?>()];
    expect(col('postes').where((p) => p['id'] == 'PST017'), isEmpty);
    expect(col('postes').singleWhere((p) => p['id'] == 'PST011')['effectif'], 3);
    expect(col('comptes').map((c) => c['num']), containsAll(['401100', '706110', '706120', '706130']));
    expect(col('patients').map((p) => p['code']), contains('CNT/001/26'));
    expect(col('naissances').map((n) => n['numeroOrdre']), contains('N/1/2026'));
    expect(col('naissances').map((n) => n['reference']), contains('N/0001/26'));
    expect(col('factures').single['numero'], startsWith('FN-2026-'));
    for (final p in col('patients')) {
      expect(p['fictif'], isTrue);
      expect('${p['telephone']}', startsWith('00 00 00 00'), reason: 'numéro non composable');
      expect(p.containsKey('assureur'), isFalse, reason: 'aucun assureur attaché à une personne fictive');
    }
    for (final e in a.entries) {
      expect(RegExp(r'baguidi|\bCBG\b|parakou|borgou', caseSensitive: false).hasMatch(e.value), isFalse, reason: '${e.key} : aucune identité de l’autre installation');
    }
  });
}
