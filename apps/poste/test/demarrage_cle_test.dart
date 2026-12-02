import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_poste/core/demarrage_cle.dart';
import 'package:sigh_poste/donnees/persistance.dart';

/// Direction, 30/11/2026 : plus d'écran de clé au démarrage. Un poste sans clé la crée en silence ; une clé existante n'est jamais remplacée ; la restauration reste un geste de l'administration
/// (`CleLocale.importer`) et ses refus restent nommés.
void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('cle-'));
  tearDown(() => tmp.deleteSync(recursive: true));

  test('premier démarrage sans clé : la clé est créée sans question, le démarrage continue', () async {
    final c = CleLocale('${tmp.path}/a/cle-poste.bin');
    expect(cleAbsente(c.chemin), isTrue);
    expect(await assurerClePoste(c), isTrue, reason: 'créée au premier démarrage');
    expect(cleAbsente(c.chemin), isFalse);
    expect((await c.obtenir()).length, greaterThanOrEqualTo(32));
  });

  test('deuxième démarrage : la clé existante est gardée telle quelle (jamais remplacée)', () async {
    final c = CleLocale('${tmp.path}/a/cle-poste.bin');
    await assurerClePoste(c);
    final avant = await c.obtenir();
    expect(await assurerClePoste(c), isFalse);
    expect(await c.obtenir(), avant);
  });

  test('restauration depuis l’administration : même clé, refus nommés, rien d’écrit sur un refus', () async {
    const phrase = 'phrase-de-passe-longue';
    final a = CleLocale('${tmp.path}/a/cle-poste.bin');
    await assurerClePoste(a);
    final cleA = await a.obtenir();
    final sauvegarde = await a.exporter('${tmp.path}/sigh-cle.cle', phrase);

    final b = CleLocale('${tmp.path}/b/cle-poste.bin');
    await expectLater(b.importer(sauvegarde, 'une-autre-phrase-12'), throwsA(isA<StateError>()));
    expect(cleAbsente(b.chemin), isTrue);
    try {
      await b.importer(sauvegarde, 'une-autre-phrase-12');
    } catch (e) {
      expect(refusCle(e).code, 'CLE_PHRASE_INCORRECTE');
    }
    File('${tmp.path}/autre.txt').writeAsStringSync('ceci n’est pas une clé SIGH, assez long pour passer la longueur minimale du contrôle');
    try {
      await b.importer('${tmp.path}/autre.txt', phrase);
      fail('un fichier qui n’est pas une clé doit être refusé');
    } catch (e) {
      expect(refusCle(e).code, 'CLE_FICHIER_INVALIDE');
    }
    expect(cleAbsente(b.chemin), isTrue);
    await b.importer(sauvegarde, phrase);
    expect(await b.obtenir(), cleA);
  });
}
