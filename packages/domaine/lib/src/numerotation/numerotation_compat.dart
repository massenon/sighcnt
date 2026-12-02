/// LES FABRIQUES D'AVANT, BRANCHÉES SUR LE RÉFÉRENTIEL (parité SIGH-CBG, 29/11/2026).
///
/// Avant ce lot, une douzaine de fabriques (`referenceSuivante`, `matReferenceSuivante`, `admReferenceSuivante`, `referenceAnnuelle`...) écrivaient chacune un préfixe dans le code. Elles gardent
/// leur signature (les écrans n'ont pas à changer) mais LISENT désormais la série du référentiel qui porte ce préfixe d'origine : une version datée de la série (nouveau préfixe, nouvelle
/// longueur de rang, année courte) s'applique donc à toutes les pièces à venir, sans qu'aucun écran ne le sache. Un préfixe que PLUSIEURS séries se partagent est AMBIGU : la fabrique
/// d'avant reprend la main, et le site d'appel nomme sa série (`numeroSuivant('code', ...)`). Un préfixe sans série (références de test, provisoires) garde le comportement d'avant.
///
/// Le rang reste LU sur les fiches existantes (archivées comprises : un numéro ne se réutilise jamais), exactement comme avant.
library;

import 'numerotation.dart';
import 'reference_annuelle.dart' show anneeDePiece;

({SerieNumerotation serie, int? annee})? _resoudre(String tete) {
  final trouvees = <({SerieNumerotation serie, int? annee})>[];
  for (final s in Numerotation.semences) {
    if (s.genre != genreSequence) continue;
    if (!s.avecAnnee) {
      if (s.tete == tete) trouvees.add((serie: s, annee: null));
    } else if (s.positionAnnee == anneeAvant && s.annee == anneeLongue) {
      final m = RegExp('^${RegExp.escape(s.tete)}(\d{4})${RegExp.escape(s.sepAnnee)}${RegExp.escape(s.prefixeRang)}\$').firstMatch(tete);
      if (m != null) trouvees.add((serie: s, annee: int.parse(m.group(1)!)));
    }
  }
  return trouvees.length == 1 ? trouvees.single : null;
}

/// Le numéro suivant que donnerait la fabrique d'avant pour le préfixe [tete] (`CRM-`, `BC-2026-`, `C`), lu au référentiel ; `null` quand aucune série n'est la seule à le porter (la fabrique d'avant
/// décide, comme pour une longueur de rang différente de celle de la semence). Le champ lu est celui des fabriques d'avant, `reference`, sauf [champ].
String? numeroParTete(String tete, int largeur, Iterable<Object?> existants, {Object? date, String champ = 'reference'}) {
  final r = _resoudre(tete);
  // Un appelant qui demande une AUTRE longueur que celle de la semence n'est pas le site d'origine de la série (essai, fabrique générique) : la fabrique d'avant décide.
  if (r == null || r.serie.largeur != largeur) return null;
  return numeroSuivant(r.serie.code, date: date, annee: r.annee, existants: existants, champ: champ);
}

/// Le numéro annuel suivant que donnerait `referenceAnnuelle(prefixe, date, ...)` : l'année est celle de la DATE DE LA PIÈCE (règle MIL) ; `null` si aucune série annuelle n'est la seule à porter [tete].
String? numeroAnnuelParTete(String tete, Object? date, int largeur, Iterable<Object?> existants, {required DateTime maintenant, String champ = 'reference'}) {
  SerieNumerotation? seule;
  var n = 0;
  for (final s in Numerotation.semences) {
    if (s.genre == genreSequence && s.avecAnnee && s.positionAnnee == anneeAvant && s.annee == anneeLongue && s.tete == tete) {
      seule = s;
      n++;
    }
  }
  if (n != 1 || seule!.largeur != largeur) return null;
  final an = anneeDePiece(date, maintenant);
  return numeroSuivant(seule.code, date: date, annee: an, existants: existants, champ: champ);
}
