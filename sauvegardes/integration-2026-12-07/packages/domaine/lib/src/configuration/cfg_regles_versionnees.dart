/// LES RÈGLES VERSIONNÉES (Configuration v2, 07/12/2026, écrans « Règles de gestion » et « Paramètres ») : chaque paramètre du registre porte un STATUT « Validé » ou
/// « À valider », avec sa date d'effet, son auteur et son historique.
///
/// La VALIDATION d'un paramètre est une fiche AJOUTÉE (jamais une réécriture) de la collection [colValidationsParametres] : elle vise une VERSION précise (identifiant
/// `cle@date@version`, ou `cle@defaut@0` pour le défaut semé). Une nouvelle version du paramètre n'est donc pas validée tant qu'on ne l'a pas validée à son tour. Le défaut semé
/// d'une définition dont la source est documentée (sans « à valider », « à confirmer », « proposition », « attente ») est réputé validé par sa source ; tout autre est « À valider ».
///
/// S'y ajoutent deux paramètres : le plafond des avances sur salaire en mois (décision du 06/12/2026, `plafond_avance_mois_salaire`, 3 par défaut) et la cotisation des
/// événements du personnel (SANS montant : à valider par la Direction). Fonctions PURES.
library;

import '../parametres/parametres.dart';
import '../parametres/parametres_clinique.dart' show seuilEntierDe;

/// La collection des validations de paramètres (famille R : la mère écrit). NOUVELLE collection : à déclarer dans la synchronisation.
const String colValidationsParametres = 'validationsParametres';

/// Les statuts.
const String statutParametreValide = 'Validé';
const String statutParametreAValider = 'À valider';

/// L'identifiant de la version EN VIGUEUR d'un paramètre à [date] (le défaut semé : `cle@defaut@0`).
String idVersionEnVigueur(String cle, List<Parametre> versions, String date, {DefinitionParametre? definition}) {
  final r = Parametres.resoudre(cle, versions, date, definition: definition);
  if (!r.ok || r.valeur!.origine == 'defaut') return Parametres.idVersion(cle, null, 0);
  return Parametres.idVersion(cle, r.valeur!.dateEffet, r.valeur!.version);
}

/// La source d'un défaut est-elle DOCUMENTÉE (rien « à valider ») ?
bool sourceDocumentee(DefinitionParametre? d) {
  final s = (d?.source ?? '').toLowerCase();
  if (s.isEmpty) return false;
  return !RegExp(r'valider|confirmer|proposition|attente|provisoire').hasMatch(s);
}

/// Le statut d'un paramètre à une date.
class StatutParametre {
  const StatutParametre({required this.statut, required this.versionId, required this.dateEffet, required this.auteur, this.validePar, this.valideLe, required this.motif});
  final String statut;
  final String versionId;
  final String? dateEffet;
  final String auteur;
  final String? validePar;
  final String? valideLe;

  /// Ce que l'écran dit du statut, en une phrase.
  final String motif;
  bool get valide => statut == statutParametreValide;
}

/// LE STATUT d'un paramètre à [date] : « Validé » si la version en vigueur porte une validation (ou si c'est un défaut à source documentée), « À valider » sinon.
StatutParametre statutParametre(String cle, List<Parametre> versions, Iterable<Map<String, Object?>> validations, String date, {DefinitionParametre? definition}) {
  final id = idVersionEnVigueur(cle, versions, date, definition: definition);
  final v = versions.where((x) => x.id == id).firstOrNull;
  final auteur = v?.auteur ?? 'Défaut semé';
  final val = [for (final f in validations) if (f['versionId'] == id && f['statut'] != 'archive') f]..sort((a, b) => '${b['valideLe']}'.compareTo('${a['valideLe']}'));
  if (val.isNotEmpty) {
    return StatutParametre(
        statut: statutParametreValide,
        versionId: id,
        dateEffet: v?.dateEffet,
        auteur: auteur,
        validePar: '${val.first['validePar'] ?? ''}',
        valideLe: '${val.first['valideLe'] ?? ''}',
        motif: 'Validé par ${val.first['validePar'] ?? '—'}${val.first['valideRole'] == null ? '' : ' (${val.first['valideRole']})'}.');
  }
  if (v == null && sourceDocumentee(definition)) {
    return StatutParametre(statut: statutParametreValide, versionId: id, dateEffet: null, auteur: auteur, motif: 'Défaut documenté par sa source.');
  }
  return StatutParametre(
      statut: statutParametreAValider,
      versionId: id,
      dateEffet: v?.dateEffet,
      auteur: auteur,
      motif: v == null ? 'Défaut semé sans source arrêtée : à valider.' : 'Version ${v.version} non encore validée.');
}

/// La fiche d'une validation (à AJOUTER à [colValidationsParametres]) ; refus nommé (texte) si la version est déjà validée.
({Map<String, Object?>? fiche, String? refus}) ficheValidationParametre(
    {required String cle, required String versionId, required Iterable<Map<String, Object?>> validations, required String par, required String role, required String le}) {
  if (validations.any((f) => f['versionId'] == versionId && f['statut'] != 'archive')) {
    return (fiche: null, refus: 'PARAMETRE_DEJA_VALIDE');
  }
  return (fiche: {'cle': cle, 'versionId': versionId, 'validePar': par, 'valideRole': role, 'valideLe': le, 'statut': 'actif'}, refus: null);
}

/// L'HISTORIQUE d'un paramètre : ses versions (récentes d'abord) et, pour chacune, sa validation éventuelle.
List<({Parametre version, Map<String, Object?>? validation})> historiqueParametre(String cle, List<Parametre> versions, Iterable<Map<String, Object?>> validations) {
  final vs = [for (final v in versions) if (v.cle == cle) v]..sort((a, b) {
      final c = (b.dateEffet ?? '').compareTo(a.dateEffet ?? '');
      return c != 0 ? c : b.version.compareTo(a.version);
    });
  return [
    for (final v in vs) (version: v, validation: validations.where((f) => f['versionId'] == v.id && f['statut'] != 'archive').firstOrNull),
  ];
}

// --- Les deux paramètres ajoutés -----------------------------------------------------------------------------------------------------------

/// Le plafond des avances sur salaire, en MOIS de salaire de base (Direction, 06/12/2026 : `plafond_avance_mois_salaire`, 3 par défaut, modifiable par la Direction).
const String clePlafondAvanceMois = 'paie.plafondAvanceMoisSalaire';

/// La graine du plafond (décision du 06/12/2026) : lue seulement quand le réglage est illisible ; bornes de plausibilité de saisie.
const int plafondAvanceMoisGraine = 3;
const int plafondAvanceMoisMin = 1;
const int plafondAvanceMoisMax = 24;

/// La cotisation des événements du personnel (montant par agent) : SANS montant, à valider par la Direction.
const String cleCotisationEvenements = 'rh.cotisationEvenements';

/// Le plafond en mois lu du réglage ; illisible ou hors des bornes de la définition : son défaut semé.
int plafondAvanceMois(Object? reglage) => seuilEntierDe(clePlafondAvanceMois, reglage);

List<DefinitionParametre> reglesVersionneesDefinitionsParametres() => const [
      DefinitionParametre(
          cle: clePlafondAvanceMois,
          famille: 'paie',
          type: TypeParametre.entier,
          defaut: plafondAvanceMoisGraine,
          min: plafondAvanceMoisMin,
          max: plafondAvanceMoisMax,
          libelle: 'Avance sur salaire : plafond (mois de salaire de base)',
          aide: 'Une avance ne peut excéder ce nombre de mois de salaire de base (contrôle bloquant à la saisie, en plus du plafond du net acquis du mois). Entier de 1 à 24. Se règle par une nouvelle version datée.',
          source: 'Décision de la Direction du 06/12/2026 : 3 mois par défaut, modifiable par la Direction',
          branche: true,
          appliquePar: 'Avances sur salaire (M11)'),
      DefinitionParametre(
          cle: cleCotisationEvenements,
          famille: 'rh',
          type: TypeParametre.texte,
          defaut: '',
          libelle: 'Cotisation des événements du personnel (FCFA par agent)',
          aide: 'Montant de la cotisation demandée à chaque agent pour un événement du personnel. VIDE : aucun montant n’est supposé. À valider par la Direction.',
          source: 'À valider par la Direction : aucun montant supposé',
          branche: false,
          appliquePar: 'Événements du personnel (M10), onglet Cotisations'),
    ];
