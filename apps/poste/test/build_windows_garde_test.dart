import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Reprise sighcbg (journal du 20/11/2026) : `pubspec.yaml` remplace SQLite par SQLite3 Multiple Ciphers (`source: sqlite3mc`, E2147), dont la bibliothèque
/// du build Windows s'appelle `sqlite3mc.dll`. La vérification de l'étape 8 de `build_windows.bat` doit nommer CE fichier : avec `sqlite3.dll` elle
/// refuserait un build correct (ou laisserait passer un build sans la bibliothèque chiffrée).
void main() {
  final bat = File('build_windows.bat').readAsStringSync();
  final pubspec = File('pubspec.yaml').readAsStringSync();

  test('le pubspec choisit SQLite3 Multiple Ciphers', () {
    expect(pubspec, contains('source: sqlite3mc'));
  });

  test('l’étape 8 de build_windows.bat vérifie sqlite3mc.dll, pas sqlite3.dll', () {
    final etape8 = bat.split('[8/9]').last.split('[9/9]').first;
    expect(etape8, contains(r'\sqlite3mc.dll'));
    expect(etape8, isNot(contains(r'\sqlite3.dll')));
  });
}
