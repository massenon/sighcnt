import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Reprise sighcbg (R43, Direction du 23/11/2026, DECISIONS-A-VALIDER BL point 14) : l'écran « Configuration fiscale » (`mecef-config`) n'affiche plus le
/// bandeau orange du régime exonéré ni l'aide courte du champ « Régime de TVA ». La règle reste (E2272) : seul le texte affiché part. La garde lit le SOURCE du
/// poste ET celui de la maquette (maquette d'abord, règle 2).
void main() {
  const interdits = [
    'relevé sur la facture de référence',
    'confirmé par le service comptable',
    'confirmer avec le service comptable',
  ];

  test('le poste n’affiche plus le bandeau du régime exonéré de la configuration fiscale', () {
    final t = File('lib/modules/mecef/ecrans.dart').readAsStringSync();
    for (final m in interdits) {
      expect(t.contains(m), isFalse, reason: 'texte retiré par la Direction : « $m »');
    }
  });

  test('la maquette n’affiche plus le bandeau du régime exonéré de la configuration fiscale', () {
    final f = File('../../prototype_html/assets/js/modules/mecef.js');
    if (!f.existsSync()) {
      return;
    }
    final t = f.readAsStringSync();
    for (final m in interdits) {
      expect(t.contains(m), isFalse, reason: 'texte retiré par la Direction : « $m »');
    }
    // Les commentaires du code gardent la trace de la règle, pas le bandeau : le mot « bandeau » seul n'est pas interdit.
  });
}
