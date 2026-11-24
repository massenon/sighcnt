import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Reprise sighcbg (R26) : un texte d'écran ne renvoie pas à un paragraphe d'un brouillon de cadrage (« draf1 §23 »). La source d'une règle se lit
/// dans la matrice de traçabilité, pas dans une parenthèse du libellé. La garde lit le SOURCE des écrans du poste.
void main() {
  test('aucun libellé du poste ne cite « draf1 § » ou « draft2 § »', () {
    final fautes = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      final t = f.readAsStringSync();
      if (RegExp(r'draf(?:t)?[12]\s*§').hasMatch(t)) fautes.add(f.path.replaceAll('\\', '/'));
    }
    expect(fautes, isEmpty);
  });
}
