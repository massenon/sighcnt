/// LA LECTURE D'UN SEUIL ENTIER DATÉ (lot ACCES, portage du 29/11/2026) : la version qui s'applique à une date, sinon le défaut SEMÉ de la définition ; une valeur illisible ou hors des
/// bornes déclarées (`min`, `max` de la définition) retombe sur ce défaut, jamais sur zéro. Les délais et plafonds de l'appairage et des demandes d'accès se lisent par ici.
library;

import 'definitions.dart' show definitionDeParametre;
import 'parametres.dart';

Object? _valeurA(Iterable<Map<String, Object?>> fiches, String cle, String date) {
  final versions = [
    for (final f in fiches)
      if (f['statut'] != 'archive' && f['cle'] == cle) Parametre.fromJson(f)
  ];
  final r = Parametres.resoudre(cle, versions, date, definition: definitionDeParametre(cle));
  return r.ok ? r.valeur!.valeur : definitionDeParametre(cle)?.defaut;
}

int? _entier(Object? v) => v is num && v.isFinite && v == v.truncateToDouble() ? v.toInt() : null;

/// Un SEUIL ENTIER en vigueur à [date] (AAAA-MM-JJ) : [fichesParametres] est la collection `parametres`.
int seuilEntierA(Iterable<Map<String, Object?>> fichesParametres, String cle, String date) => seuilEntierDe(cle, _valeurA(fichesParametres, cle, date));

/// Un réglage TEXTE (ou choix) en vigueur à [date] : la version datée qui s'applique, sinon le défaut de la définition (`null` si la clé est inconnue).
Object? reglageTexteA(Iterable<Map<String, Object?>> fichesParametres, String cle, String date) => _valeurA(fichesParametres, cle, date);

/// Le seuil tiré d'une valeur brute (réglage lu autrement) : borné par la définition de [cle].
int seuilEntierDe(String cle, Object? valeur) {
  final n = _entier(valeur);
  final d = definitionDeParametre(cle);
  if (n != null && d != null && (d.min == null || n >= d.min!) && (d.max == null || n <= d.max!)) return n;
  return seuilSeme(cle);
}

/// Le défaut SEMÉ d'un seuil : la seule valeur d'attente, celle de la définition. Une clé inconnue est une faute de programmation (jamais un zéro silencieux).
int seuilSeme(String cle) {
  final d = definitionDeParametre(cle);
  final v = d?.defaut;
  if (v is! num) throw ArgumentError('seuil inconnu : $cle');
  return v.toInt();
}

/// Un SEUIL NUMÉRIQUE (décimal permis : un poids de 0,5 kg) en vigueur à [date] : la version datée qui s'applique, sinon le défaut SEMÉ ; hors des bornes déclarées par la
/// définition (`min`, `max`) ou illisible, le défaut semé, jamais zéro (parité CBG, bornes de saisie du téléphone).
num seuilNombreA(Iterable<Map<String, Object?>> fichesParametres, String cle, String date) => seuilNombreDe(cle, _valeurA(fichesParametres, cle, date));

/// Le seuil numérique tiré d'une valeur brute : borné par la définition de [cle].
num seuilNombreDe(String cle, Object? valeur) {
  final d = definitionDeParametre(cle);
  if (valeur is num && valeur.isFinite && d != null && (d.min == null || valeur >= d.min!) && (d.max == null || valeur <= d.max!)) return valeur;
  return seuilNombreSeme(cle);
}

/// Le défaut SEMÉ d'un seuil numérique (décimal conservé). Une clé inconnue est une faute de programmation.
num seuilNombreSeme(String cle) {
  final v = definitionDeParametre(cle)?.defaut;
  if (v is! num) throw ArgumentError('seuil inconnu : $cle');
  return v;
}
