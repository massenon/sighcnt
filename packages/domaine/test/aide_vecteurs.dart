// Aides communes des tests qui rejouent des vecteurs engendrés par la maquette.
import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

List<Map<String, Object?>> liste(Object? v) =>
    ((v ?? const []) as List).map((x) => (x as Map).cast<String, Object?>()).toList();

Map<String, Object?> lireVecteurs(String nom) {
  final f = File('test/vecteurs/$nom.json');
  if (!f.existsSync()) fail('vecteurs absents : lancer le script de prototype_html/build qui engendre $nom.json');
  return (jsonDecode(f.readAsStringSync()) as Map).cast<String, Object?>();
}

/// Compare [obtenu] à [attendu] champ par champ (les champs `_…` et ceux de [ignorer] sont laissés de côté) ; les nombres se comparent en valeur.
void memes(Object? obtenu, Object? attendu, String chemin,
    {Set<String> ignorer = const {}, bool sousEnsemble = false}) {
  if (attendu is Map) {
    final o = (obtenu as Map?) ?? const {};
    for (final k in sousEnsemble ? attendu.keys : {...attendu.keys, ...o.keys}) {
      if (ignorer.contains(k) || '$k'.startsWith('_')) continue;
      memes(o[k], attendu[k], '$chemin.$k', ignorer: ignorer, sousEnsemble: sousEnsemble);
    }
  } else if (attendu is List) {
    final o = obtenu as List;
    expect(o.length, attendu.length, reason: '$chemin : longueur');
    for (var i = 0; i < attendu.length; i++) {
      memes(o[i], attendu[i], '$chemin[$i]', ignorer: ignorer, sousEnsemble: sousEnsemble);
    }
  } else if (attendu is num) {
    expect(obtenu is num ? obtenu.toDouble() : obtenu, attendu.toDouble(), reason: chemin);
  } else {
    expect(obtenu, attendu, reason: chemin);
  }
}
/// Les vecteurs de la maquette ont été tirés d'un Chrome dont le fuseau était UTC : un instant s'y lit « 09h00 » et une date locale construite à 09 h
/// y vaut `...T09:00:00.000Z`. Le domaine, lui, lit et écrit l'heure LOCALE de la machine (comme le navigateur). Sur une machine dont le fuseau n'est pas
/// UTC, [rebaserInstants] réinterprète donc chaque instant `...Z` du vecteur comme la même HEURE MURALE dans le fuseau de la machine : l'heure lue, les
/// durées et les instants engendrés redeviennent ceux que la maquette a vus, sans toucher au fichier de vecteurs ni à aucune attente.
final _instantZ = RegExp(r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})(\.\d{1,3})?Z$');

Object? rebaserInstants(Object? v) {
  if (v is Map) return {for (final e in v.entries) e.key: rebaserInstants(e.value)};
  if (v is List) return [for (final x in v) rebaserInstants(x)];
  if (v is String) {
    final m = _instantZ.firstMatch(v);
    if (m == null) return v;
    final ms = m[7] == null ? 0 : int.parse(m[7]!.substring(1).padRight(3, '0'));
    return DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!), int.parse(m[4]!), int.parse(m[5]!), int.parse(m[6]!), ms)
        .toUtc()
        .toIso8601String();
  }
  return v;
}

/// Un objet JSON lu d'un fichier, ses instants rebasés sur le fuseau de la machine (voir [rebaserInstants]).
Map<String, Object?> lireJsonRebase(String chemin) =>
    (rebaserInstants(jsonDecode(File(chemin).readAsStringSync())) as Map).cast<String, Object?>();

