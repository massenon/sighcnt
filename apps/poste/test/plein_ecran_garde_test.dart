import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Lot PETITES-CORR, étape 5 : le plein écran n'est JAMAIS imposé à la connexion (Direction, 02/11/2026). `main()` n'est pas pilotable dans un test (fenêtre
/// native), donc la garde lit le SOURCE : le seul appel du plein écran au démarrage est derrière `SIGH_PLEIN_ECRAN`, dont le défaut est `non`. Le comportement
/// de F11 et du bouton est prouvé par `barre_gestes_test.dart` et `demarrage_poste_test.dart` (fenêtre en mémoire).
void main() {
  final lib = Directory('lib');
  final sources = lib.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')).toList();

  test('SIGH_PLEIN_ECRAN vaut « non » par défaut', () {
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains("String.fromEnvironment('SIGH_PLEIN_ECRAN', defaultValue: 'non')"));
  });

  test('demarrerPleinEcran() n’est appelé que dans la branche « SIGH_PLEIN_ECRAN != non » de main()', () {
    final appels = <String>[];
    for (final f in sources) {
      final t = f.readAsStringSync();
      for (final m in RegExp(r'\.demarrerPleinEcran\(\)').allMatches(t)) {
        appels.add('${f.path.replaceAll('\\', '/')}@${m.start}');
      }
    }
    expect(appels, hasLength(1), reason: 'un seul appel de démarrage : $appels');
    expect(appels.single, startsWith('lib/main.dart'));
    final main = File('lib/main.dart').readAsStringSync();
    final i = main.indexOf('.demarrerPleinEcran()');
    final avant = main.substring(main.lastIndexOf('if (', i), i);
    expect(avant, contains("pleinEcranAuDemarrage != 'non'"));
  });

  test('aucun appel direct de setFullScreen(true) hors de la bascule de la fenêtre', () {
    final fautes = <String>[];
    for (final f in sources) {
      final p = f.path.replaceAll('\\', '/');
      if (p == 'lib/shell/fenetre_poste.dart') continue;
      if (RegExp(r'setFullScreen\(\s*true').hasMatch(f.readAsStringSync())) fautes.add(p);
    }
    expect(fautes, isEmpty);
  });
}
