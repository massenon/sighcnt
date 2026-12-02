import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Direction, 30/11/2026 : « tout enlever, tous les mots clés genre RG-NN ». Aucun texte d'écran du poste, du mobile, du domaine ni du relais ne porte un code interne (RG-12, ADR-0010, E1234,
/// lot MECEF-M, R49, PRD). Le contrôle est celui de `tools/manuel/controle-codes-internes-ecran.mjs` : il parcourt les littéraux de chaîne (jamais les commentaires) et échoue en les nommant.
void main() {
  test('aucun code interne (RG-NN, ADR-NNNN, ENNNN, lot XYZ, RNN) dans les textes d’écran', () async {
    var dir = Directory.current;
    while (!File('${dir.path}/tools/manuel/controle-codes-internes-ecran.mjs').existsSync()) {
      final parent = dir.parent;
      if (parent.path == dir.path) fail('script de contrôle introuvable');
      dir = parent;
    }
    ProcessResult r;
    try {
      r = await Process.run('node', ['tools/manuel/controle-codes-internes-ecran.mjs'], workingDirectory: dir.path);
    } on ProcessException {
      markTestSkipped('node absent de cette machine : contrôle non exécuté');
      return;
    }
    expect(r.exitCode, 0, reason: '${r.stdout}');
  });
}
