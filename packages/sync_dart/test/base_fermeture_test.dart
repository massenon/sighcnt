import 'dart:io';

import 'package:sigh_sync/src/commun.dart' show Base;
import 'package:test/test.dart';

/// Reprise sighcbg (journal du 20/11/2026) : quand l'ouverture d'une `Base` est refusée (fichier qui n'est pas une base, `PRAGMA` en échec), la connexion
/// déjà ouverte est FERMÉE. Sous Windows, une connexion restée ouverte verrouille le fichier : on ne peut ni le supprimer ni le remplacer.
void main() {
  test('une ouverture refusée libère le fichier (il peut être supprimé aussitôt)', () {
    final d = Directory.systemTemp.createTempSync('bfer');
    addTearDown(() {
      try {
        d.deleteSync(recursive: true);
      } catch (_) {}
    });
    final chemin = '${d.path}/pas-une-base.db';
    File(chemin).writeAsBytesSync(List<int>.generate(4096, (i) => (i * 7 + 13) % 251));
    expect(() => Base(chemin), throwsA(anything));
    File(chemin).deleteSync();
    expect(File(chemin).existsSync(), isFalse);
  });
}
