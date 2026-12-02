// CLIQUET « AUCUN NOM DE PERSONNE ÉCRIT EN DUR DANS LE CODE » (parité avec la Direction de Baguidi : « le nom du signataire se lit au dossier du personnel selon sa
// qualité, jamais dans le code ; sans titulaire, la ligne reste à signer à la main »).
//
// Les noms d'agents de la clinique sont des informations personnelles : ils vivent dans les DONNÉES (collection `personnel`, titulaires de `postes` du jeu), jamais dans un
// fichier `lib`. Le contrôle LIT ces noms au jeu (aucun nom n'est recopié ici : un agent embauché demain est cherché aussi) et cherche, dans tous les fichiers `lib` du
// domaine, du poste, du mobile et du client de synchronisation, le nom complet ET le nom de famille (en majuscules, mot entier) hors des lignes de commentaire.
//
// La table [_tolerances] est une LISTE FERMÉE, fichier par fichier, avec son MOTIF : elle ne peut que DÉCROÎTRE. Le cliquet ÉCHOUE si un site apparaît (convertir en qualité :
// `Signature.qualite`, `paiSignataire`) ET si un site disparaît sans que la liste soit abaissée. Un fichier absent de la table a ZÉRO site toléré.
import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

/// Les racines (chemins relatifs à `packages/domaine`).
const _racines = ['lib', '../../apps/poste/lib', '../../apps/mobile/lib', '../sync_dart/lib'];

/// Le jeu de la clinique : la seule source des noms (jamais recopiés dans ce test).
const _jeu = '../../apps/poste/test/fixtures/jeu_demo';

/// Un site toléré : le nombre de lignes du fichier, et pourquoi il ne signe aucune pièce.
class _Tol {
  const _Tol(this.n, this.motif);
  final int n;
  final String motif;
}

/// Chemins relatifs à `packages/domaine`, séparateur `/`.
const Map<String, _Tol> _tolerances = {
  'lib/src/configuration/organigramme.dart': _Tol(
      30,
      'semence de la collection `postes` et semence d\'avant (reprise du 11/11/2026) : des DONNÉES de la clinique qui servent à reconnaître une fiche que la clinique n\'a pas '
      'touchée ; le jeu les porte aussi'),
  'lib/src/mobile/mob_suite_donnees.dart': _Tol(3, 'profils de démonstration du mobile (agent affiché sur l\'écran d\'accueil de chaque profil), donnée de la suite mobile'),
  'lib/src/configuration/cfa_regles.dart': _Tol(1, 'nom EXEMPLE du modèle de rappel, rejoué contre la maquette (jamais imprimé comme signataire)'),
  'lib/src/import/jeux_import.dart': _Tol(1, 'valeur d\'EXEMPLE d\'une colonne du modèle téléchargeable, rejouée contre la maquette'),
};

String _normaliser(String chemin) => chemin.replaceAll('\\', '/');

Iterable<Map<String, Object?>> _lire(String fichier) => [
      for (final x in (jsonDecode(File('$_jeu/$fichier').readAsStringSync()) as List)) (x as Map).cast<String, Object?>()
    ];

/// Les noms à ne jamais écrire : nom complet de chaque agent et titulaire de poste, et son nom de famille (premier mot, en majuscules, quatre lettres au moins).
Set<String> _noms() {
  final noms = <String>{};
  void ajouter(Object? v) {
    final n = '${v ?? ''}'.trim();
    if (n.length < 4) return;
    noms.add(n);
    final famille = n.split(RegExp(r'\s+')).first;
    if (famille.length >= 4 && famille == famille.toUpperCase() && RegExp(r'^[A-ZÀ-Ý\x27’-]+$').hasMatch(famille)) noms.add(famille);
  }

  for (final p in _lire('personnel.json')) {
    ajouter(p['nomComplet']);
  }
  for (final p in _lire('postes.json')) {
    ajouter(p['titulaire']);
  }
  return noms;
}

bool _commentaire(String ligne) {
  final s = ligne.trimLeft();
  return s.startsWith('//') || s.startsWith('*') || s.startsWith('/*');
}

/// Les lignes (hors commentaires) qui portent un nom : fichier normalisé, numéro, nom trouvé.
List<(String, int, String)> _trouves(Set<String> noms) {
  final tri = noms.toList()..sort((a, b) => b.length.compareTo(a.length));
  final motif = RegExp('(?<![\p{L}\p{N}])(${tri.map(RegExp.escape).join('|')})(?![\p{L}\p{N}])', unicode: true);
  final sites = <(String, int, String)>[];
  for (final racine in _racines) {
    final dossier = Directory(racine);
    if (!dossier.existsSync()) continue;
    for (final f in dossier.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      final chemin = _normaliser(f.path).replaceAll(RegExp(r'^\./'), '');
      final lignes = f.readAsLinesSync();
      for (var i = 0; i < lignes.length; i++) {
        if (_commentaire(lignes[i])) continue;
        final m = motif.firstMatch(lignes[i]);
        if (m != null) sites.add((chemin, i + 1, m.group(1)!));
      }
    }
  }
  return sites;
}

void main() {
  test('le jeu de la clinique porte des noms à chercher (le cliquet ne passe pas à vide)', () {
    expect(_noms().length, greaterThan(20));
  });

  test('aucun nom d\'agent n\'est écrit dans le code : la qualité se lit au dossier du personnel, hors la liste fermée des données de semence', () {
    final noms = _noms();
    final parFichier = <String, List<(String, int, String)>>{};
    for (final s in _trouves(noms)) {
      (parFichier[s.$1] ??= []).add(s);
    }
    final ecarts = <String>[];
    for (final e in parFichier.entries) {
      final tol = _tolerances[e.key];
      if (tol == null) {
        ecarts.add('${e.key} : ${e.value.length} ligne(s) portent un nom de personne (ex. ligne ${e.value.first.$2}) : convertir en qualité (`Signature.qualite`) ou lire au personnel');
      } else if (e.value.length > tol.n) {
        ecarts.add('${e.key} : ${e.value.length} ligne(s), ${tol.n} tolérée(s) (${tol.motif})');
      } else if (e.value.length < tol.n) {
        ecarts.add('${e.key} : ${e.value.length} ligne(s) seulement, ${tol.n} tolérée(s) : abaisser la liste');
      }
    }
    for (final t in _tolerances.entries) {
      if (!parFichier.containsKey(t.key)) ecarts.add('${t.key} : plus aucun nom, retirer la tolérance');
    }
    expect(ecarts, isEmpty, reason: ecarts.join('\n'));
  });

  test('la table de tolérance ne nomme que des fichiers qui existent, chacun avec son motif', () {
    for (final t in _tolerances.entries) {
      expect(File(t.key).existsSync(), isTrue, reason: t.key);
      expect(t.value.motif.trim(), isNotEmpty, reason: t.key);
    }
  });
}
