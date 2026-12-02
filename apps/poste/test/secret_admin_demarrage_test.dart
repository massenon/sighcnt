// Le secret d'administration obligatoire (parité CBG, 29/11/2026) : la mère du poste refuse de DÉMARRER en production sur un secret faible, par la garde que `main.dart` pose sur
// `ServiceMereLocal` ; et aucun repli littéral n'est écrit dans `main.dart` (le repli de développement vit dans `core/secret_admin.dart` seul).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_poste/core/secret_admin.dart';

void main() {
  test('main.dart ne porte aucun repli littéral du secret d\'administration', () {
    final main = File('lib/main.dart').readAsStringSync();
    expect(main.contains("'admin-local'"), isFalse, reason: 'le repli de développement ne vit que dans core/secret_admin.dart');
    expect(main.contains('verifierSecretAdmin(secretAdmin)'), isTrue, reason: 'la mère démarre sous la garde de production');
  });

  test('build_windows.bat exige SIGH_ADMIN (défini, pas la valeur de développement, au moins 16 caractères) et le transmet à la compilation', () {
    final bat = File('build_windows.bat').readAsStringSync();
    expect(bat.contains('SIGH_ADMIN'), isTrue);
    expect(bat.contains('--dart-define=SIGH_ADMIN=%SIGH_ADMIN%'), isTrue);
    expect(bat.contains('trop court'), isTrue);
    expect(bat.contains("\"%SIGH_ADMIN%\"==\"admin-local\""), isTrue);
    expect(bat.contains('Length -lt $secretAdminLongueurMin'), isTrue, reason: 'même seuil que la garde de l\'exécution');
  });

  test('la garde de production refuse un secret faible avant tout démarrage', () {
    expect(() => verifierSecretAdmin('admin-local', release: true), throwsA(isA<SecretAdminRefuse>()));
    verifierSecretAdmin('un-secret-de-production-solide-0123', release: true);
  });
}
