// LE JEU CNT EN MÉMOIRE : lecture de la BASE (copie figée du jeu livré de CNT au 10/12/2026, `tool/jeu_cnt/base/`), collections modifiables, écriture.
//
// Une collection qu'aucune étape ne change ressort OCTET POUR OCTET comme dans la base. Une collection changée ressort au format du jeu (une fiche par ligne,
// aucun champ nul, `[]` pour une collection vide). Aucune horloge, aucun hasard : deux exécutions produisent les mêmes octets.
import 'dart:convert';
import 'dart:io';

typedef Fiche = Map<String, Object?>;

class JeuCnt {
  JeuCnt._(this._brut);

  /// Le dossier de la base (relatif à `apps/poste`).
  static const String dossierBase = 'tool/jeu_cnt/base';

  /// Lit la base : nom de fichier → contenu brut. Refuse une base qui n'est pas celle de CNT (fiche d'identité au sigle « CNT »).
  factory JeuCnt.lire([String dossier = dossierBase]) {
    final brut = <String, String>{};
    final fichiers = Directory(dossier).listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    for (final f in fichiers) {
      brut[f.uri.pathSegments.last] = f.readAsStringSync();
    }
    final jeu = JeuCnt._(brut);
    final sigle = '${jeu.collection('identiteLegale').first['sigle'] ?? ''}';
    if (sigle != 'CNT') {
      throw StateError('GENERATEUR_AUTRE_INSTALLATION — la base du générateur porte le sigle « $sigle », pas « CNT ». Geste : ne lancer ce générateur que dans le dépôt de CNT.');
    }
    return jeu;
  }

  final Map<String, String> _brut;
  final Map<String, List<Fiche>> _collections = {};
  final Map<String, String> _avant = {};

  /// Les notes du compte rendu (une ligne par étape).
  final List<String> notes = [];

  /// Les noms de fichier de la base, triés.
  Iterable<String> get fichiers => _brut.keys;

  /// La collection [nom], décodée et MODIFIABLE (la même liste à chaque appel).
  List<Fiche> collection(String nom) => _collections.putIfAbsent(nom, () {
        final texte = _brut['$nom.json'];
        if (texte == null) throw StateError('COLLECTION_INCONNUE — « $nom » n’est pas une collection du jeu de CNT.');
        final liste = [for (final x in jsonDecode(texte) as List) (x as Map).cast<String, Object?>()];
        _avant[nom] = jsonEncode(liste);
        return liste;
      });

  /// Une collection de la base est-elle vide ?
  bool estVide(String nom) => collection(nom).isEmpty;

  static Fiche _sansNuls(Fiche f) => {for (final e in f.entries) if (e.value != null) e.key: e.value};

  /// Le jeu à écrire : nom de fichier → contenu. Une collection inchangée garde ses octets d'origine.
  Map<String, String> sortie() {
    final out = <String, String>{};
    for (final e in _brut.entries) {
      final nom = e.key.substring(0, e.key.length - 5);
      final liste = _collections[nom];
      if (liste == null || jsonEncode(liste) == _avant[nom]) {
        out[e.key] = e.value;
        continue;
      }
      out[e.key] = liste.isEmpty ? '[]\n' : '[\n${[for (final f in liste) jsonEncode(_sansNuls(f))].join(',\n')}\n]\n';
    }
    return out;
  }
}

/// Écrit [fichiers] dans [dossier] ; ne réécrit pas un fichier inchangé. Refuse d'écrire par-dessus un jeu d'une autre installation. Rend le nombre de fichiers écrits.
int ecrireJeuCnt(Map<String, String> fichiers, String dossier) {
  final ident = File('$dossier/identiteLegale.json');
  if (ident.existsSync()) {
    final sigle = '${((jsonDecode(ident.readAsStringSync()) as List).first as Map)['sigle'] ?? ''}';
    if (sigle != 'CNT') {
      throw StateError('GENERATEUR_AUTRE_INSTALLATION — le dossier $dossier porte le jeu d’une autre installation (« $sigle »). Geste : écrire ailleurs (JEU_SORTIE).');
    }
  }
  Directory(dossier).createSync(recursive: true);
  var ecrits = 0;
  for (final e in fichiers.entries) {
    final f = File('$dossier/${e.key}');
    if (f.existsSync() && f.readAsStringSync() == e.value) continue;
    f.writeAsStringSync(e.value);
    ecrits++;
  }
  return ecrits;
}
