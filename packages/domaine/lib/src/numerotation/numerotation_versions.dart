/// MODIFIER UNE SÉRIE DE NUMÉROTATION : une VERSION DATÉE, sous geste réservé, écrite par la mère (famille R) ; un fileul rattaché ne l'écrit pas (parité SIGH-CBG, 29/11/2026).
///
/// Une modification n'efface rien et ne renumérote rien : elle AJOUTE une fiche (une par version, immuable) à `seriesNumerotation`, dont la date d'effet
/// est au plus tôt AUJOURD'HUI : elle ne s'applique donc qu'aux pièces à venir ; les pièces déjà émises gardent leur numéro (RG-01). Refus nommés :
/// série inconnue, poste rattaché (`NUMEROTATION_DE_LA_MERE`), geste réservé absent, date passée, motif manquant, format invalide, version déjà posée à cette date ; une version identique à celle
/// en vigueur est SANS EFFET (sauf pour ARRÊTER une semence « à valider » : la version identique lève la mention).
///
/// Le droit est le geste réservé `numerotation_modifier` de la fiche RBAC (jamais un nom de rôle dans le moteur : la liste d'origine n'est que le défaut semé).
/// Fonctions PURES : le poste y branche ses collections, sa matrice et son journal. Le DÉPÔT par un fileul (CBG : `validationsDeposees`) n'est pas porté : décision à prendre.
library;

import '../droits/droit_geste.dart';
import '../validation/validation.dart' show RefusValidation, valInstant;
import 'numerotation.dart';

/// Le geste réservé de la fiche RBAC qui modifie une série de numérotation (préfixe, année, longueur du rang, remise annuelle).
const String gesteNumerotationModifier = 'numerotation_modifier';

/// Les rôles qui le détiennent d'ORIGINE (le défaut semé du manifeste, PROPOSITION à valider : l'administrateur et la Directrice Administrative) ; la fiche RBAC l'accorde ou le retire.
const List<String> numerotationRolesDefaut = ['admin', 'da'];

/// Les champs qu'une version peut changer (le code, le genre et le champ des fiches restent ceux de la semence).
const List<String> champsSerieModifiables = ['prefixe', 'annee', 'positionAnnee', 'separateur', 'separateurAnnee', 'largeur', 'prefixeRang', 'remiseAnnuelle'];

String _jourIso(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Les versions (fiches actives de la collection) d'une série.
List<Map<String, Object?>> _versionsDe(String code, Iterable<Map<String, Object?>> fiches) => [
      for (final f in fiches)
        if (f['statut'] != 'archive' && f['code'] == code) f
    ];

/// La série en vigueur à [jour] d'après les fiches données (et non le registre de processus : la mère contrôle avec SES versions).
SerieNumerotation serieALaDate(String code, Iterable<Map<String, Object?>> fiches, String jour) {
  final base = Numerotation.semence(code);
  SerieNumerotation retenue = base;
  final vs = [
    for (final f in _versionsDe(code, fiches))
      if (f['dateEffet'] != null) SerieNumerotation.depuisFiche(f, base)
  ].whereType<SerieNumerotation>().toList()
    ..sort((a, b) => a.dateEffet!.compareTo(b.dateEffet!));
  for (final v in vs) {
    if (v.dateEffet!.compareTo(jour) <= 0) retenue = v;
  }
  return retenue;
}

/// Le contrôle UNIQUE (écran à blanc, mère à l'application) : `refus`, ou la fiche de version à écrire ; `sansEffet` quand la version demandée est déjà en
/// vigueur à cette date et arrêtée.
({RefusValidation? refus, bool sansEffet, Map<String, Object?>? version}) serieControler({
  required String code,
  required Map<String, Object?> valeurs,
  required String dateEffet,
  required String role,
  required String acteur,
  bool fileul = false,
  required Iterable<Map<String, Object?>> fiches,
  required DateTime maintenant,
  String? motif,
}) {
  if (!Numerotation.connue(code)) {
    return (refus: RefusValidation('SERIE_INCONNUE', 'La série « $code » n’existe pas au référentiel de numérotation.', 'Choisir une série de la liste'), sansEffet: false, version: null);
  }
  if (fileul) {
    return (
      refus: const RefusValidation('NUMEROTATION_DE_LA_MERE', 'Les séries de numérotation se règlent sur le poste MÈRE : un poste rattaché ne les écrit pas (famille R).', 'Régler la série depuis le poste mère'),
      sansEffet: false,
      version: null
    );
  }
  if (!gesDroit(role, gesteNumerotationModifier, numerotationRolesDefaut)) {
    return (
      refus: RefusValidation('NUMEROTATION_RESERVEE',
          'Modifier une série de numérotation est le geste réservé « $gesteNumerotationModifier » : le rôle « $role » ne le détient pas.',
          'Demander à un rôle qui détient le geste, ou à la Direction de l’accorder dans Rôles et permissions › Gestes réservés'),
      sansEffet: false,
      version: null
    );
  }
  final aujourdhui = _jourIso(maintenant);
  final jour = RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(dateEffet) ? dateEffet : '';
  if (jour.isEmpty) {
    return (refus: const RefusValidation('DATE_INVALIDE', 'La date d’effet doit être une date (AAAA-MM-JJ).', 'Saisir la date à partir de laquelle la série change'), sansEffet: false, version: null);
  }
  if (jour.compareTo(aujourdhui) < 0) {
    return (
      refus: RefusValidation('NUMEROTATION_RETROACTIVE',
          'Une série ne change que pour les pièces À VENIR : la date d’effet ($jour) est passée. Les pièces déjà émises gardent leur numéro.', 'Choisir une date d’effet à partir du $aujourdhui'),
      sansEffet: false,
      version: null
    );
  }
  final m = (motif ?? '').trim();
  if (m.isEmpty) {
    return (refus: const RefusValidation('MOTIF_REQUIS', 'Le motif du changement est obligatoire : il reste au journal et sur la version.', 'Dire pourquoi la série change'), sansEffet: false, version: null);
  }
  final actuelle = serieALaDate(code, fiches, jour);
  final base = Numerotation.semence(code);
  final brute = <String, Object?>{...actuelle.toJson(), for (final k in champsSerieModifiables) if (valeurs.containsKey(k)) k: valeurs[k], 'dateEffet': jour, 'aValider': false};
  if (brute['largeur'] is String) brute['largeur'] = int.tryParse('${brute['largeur']}'.trim()) ?? -1;
  if (brute['separateurAnnee'] == '' || brute['separateurAnnee'] == brute['separateur']) brute.remove('separateurAnnee');
  final nouvelle = SerieNumerotation.depuisFiche(brute, base);
  if (nouvelle == null) {
    final ess = SerieNumerotation(
        code: code, libelle: base.libelle, module: base.module, prefixe: '${brute['prefixe'] ?? ''}', annee: '${brute['annee'] ?? ''}', positionAnnee: '${brute['positionAnnee'] ?? ''}',
        separateur: '${brute['separateur'] ?? ''}', separateurAnnee: brute['separateurAnnee'] as String?, largeur: brute['largeur'] is int ? brute['largeur'] as int : -1,
        prefixeRang: '${brute['prefixeRang'] ?? ''}', remiseAnnuelle: brute['remiseAnnuelle'] == true, genre: base.genre);
    return (refus: RefusValidation('FORMAT_INVALIDE', serieInvalide(ess) ?? 'Format de série invalide.', 'Corriger la série'), sansEffet: false, version: null);
  }
  bool meme(SerieNumerotation a, SerieNumerotation b) => champsSerieModifiables.every((k) => '${a.toJson()[k]}' == '${b.toJson()[k]}');
  if (meme(actuelle, nouvelle) && !actuelle.aValider) return (refus: null, sansEffet: true, version: null);
  if (_versionsDe(code, fiches).any((f) => f['dateEffet'] == jour)) {
    return (
      refus: RefusValidation('VERSION_EXISTANTE', 'Une version de la série « ${base.libelle} » prend déjà effet le $jour : une version est immuable.', 'Choisir une autre date d’effet'),
      sansEffet: false,
      version: null
    );
  }
  return (
    refus: null,
    sansEffet: false,
    version: {
      'id': 'SN-$code-$jour',
      'statut': 'actif',
      ...nouvelle.toJson(),
      'motif': m,
      'creePar': acteur,
      'creeParRole': role,
      'creeLe': valInstant(maintenant),
      if (meme(actuelle, nouvelle)) 'arreteeSansChangement': true,
    }
  );
}

