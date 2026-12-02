// LES GESTES RÉSERVÉS DU TÉLÉPHONE (parité CBG, 29/11/2026) : le défaut d'origine écrit au domaine est celui de `rbac.json` (la source engendrée depuis le manifeste de la maquette) ;
// la fiche de rôle l'emporte dans les deux sens ; un rôle archivé n'a aucun geste ; un geste inconnu est fermé.
import 'dart:convert';
import 'dart:io';

import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

void main() {
  final rbac = (jsonDecode(File('../rbac/data/rbac.json').readAsStringSync()) as Map).cast<String, Object?>();
  final jeux = [for (final j in ((rbac['gestes'] as Map)['jeux'] as List)) (j as Map).cast<String, Object?>()];

  test('le défaut du domaine est celui de rbac.json, geste par geste (une seule source)', () {
    expect(gestesMobileDefaut.keys.toSet(), {gesteConsulterTableauMobile, gesteValiderADistance, gesteConsulterServiceMobile, gesteExecuterServiceMobile});
    for (final e in gestesMobileDefaut.entries) {
      final j = jeux.firstWhere((x) => x['id'] == e.key, orElse: () => throw StateError('geste absent de rbac.json : ${e.key}'));
      expect([...(j['rolesDefaut'] as List)], e.value, reason: e.key);
    }
  });

  test('la matrice engendrée donne le geste aux seuls détenteurs d\'origine', () {
    final parRole = ((rbac['gestes'] as Map)['parRole'] as Map).cast<String, Object?>();
    for (final e in gestesMobileDefaut.entries) {
      final detenteurs = [for (final r in parRole.entries) if (((r.value as Map)[e.key] ?? 0) == 1) r.key];
      expect(detenteurs..sort(), [...e.value]..sort(), reason: e.key);
    }
  });

  test('la fiche de rôle accorde autant qu\'elle retire ; rôle vide ou geste inconnu : fermé', () {
    final sans = DroitsGestes(fiches: const []);
    expect(sans.peut('direction', gesteValiderADistance), isTrue);
    expect(sans.peut('da', gesteValiderADistance), isFalse);
    expect(sans.peut('', gesteValiderADistance), isFalse);
    expect(sans.peut('direction', 'geste_inconnu'), isFalse);
    final avec = DroitsGestes(fiches: [
      {'id': 'R1', 'role': 'da', 'statut': 'actif', 'droitsGestes': {gesteValiderADistance: true}},
      {'id': 'R2', 'role': 'direction', 'statut': 'actif', 'droitsGestes': {gesteValiderADistance: false}},
    ]);
    expect(avec.peut('da', gesteValiderADistance), isTrue);
    expect(avec.peut('direction', gesteValiderADistance), isFalse);
  });

  test('un rôle archivé n\'a aucun de ces gestes', () {
    final g = DroitsGestes(fiches: const [], estArchive: (r) => r == 'direction');
    for (final geste in gestesMobileDefaut.keys) {
      expect(g.peut('direction', geste), isFalse, reason: geste);
    }
  });
}
