/// LE VISA DU CHEF DE SERVICE (Direction, 07/12/2026, « Certificats, droits du comptable, visa des chefs de service »).
///
/// Un visa hiérarchique INTERMÉDIAIRE, avant la validation finale de la Direction ou des RH, sur : les expressions de besoins (achats) ; les propositions de planning, les heures
/// supplémentaires et les congés (RH). Il est ACTIVABLE par un paramètre daté ([visaCleActif], désactivé par défaut : rien ne change tant que la clinique ne l'active pas).
/// Le visa est un geste réservé (`viser_service`) LIÉ AU SERVICE DE L'AGENT : celui qui vise doit détenir le geste ET être le chef du service du document. « Chef du service » se lit
/// dans les données de la clinique, jamais dans le code : un poste ACTIF de l'organigramme marqué `chef`, dont le titulaire est l'agent, l'agent étant rattaché à ce service
/// (`service` de sa fiche du personnel). Refus nommé sinon.
/// Le PV de réception des réactifs garde son visa TECHNIQUE (biologiste ou chef de laboratoire, `achViserPvReactifs`) : ce n'est pas ce visa-ci.
library;

import '../format/recherche.dart' show normaliser;

/// Le paramètre daté qui active le visa (booléen, faux par défaut).
const String visaCleActif = 'validations.visaChefService';

/// Les collections dont les pièces passent par le visa quand il est actif.
const List<String> visaCollectionsConcernees = ['besoins', 'propositionsPlanning', 'heuresSup', 'conges'];

const String visaCodeGesteRequis = 'VISA_SERVICE_GESTE_REQUIS';
const String visaCodePasChef = 'VISA_SERVICE_PAS_CHEF';
const String visaCodeSansService = 'VISA_SERVICE_SANS_SERVICE';
const String visaCodeDejaVise = 'VISA_SERVICE_DEJA_VISE';
const String visaCodeRequis = 'VISA_SERVICE_REQUIS';

/// Un refus nommé du visa.
class RefusVisaService {
  const RefusVisaService(this.code, this.motif, this.geste);
  final String code, motif, geste;
  @override
  String toString() => '$code : $motif — $geste';
}

String _t(Object? v) => v == null ? '' : '$v'.trim();
String _n(Object? v) => normaliser(_t(v)).trim();

/// L'agent [agent] (son nom) est-il le CHEF du service [service] ? Un poste actif de l'organigramme ([postes]) marqué `chef`, dont il est le titulaire, et sa fiche du personnel
/// ([personnel]) rattachée à ce service.
bool visaEstChefDuService(String agent, String service, {required Iterable<Map<String, Object?>> personnel, required Iterable<Map<String, Object?>> postes}) {
  final a = _n(agent), s = _n(service);
  if (a.isEmpty || s.isEmpty) return false;
  final titulaire = postes.any((p) => p['statut'] != 'archive' && p['chef'] == true && _n(p['titulaire']) == a);
  if (!titulaire) return false;
  return personnel.any((p) {
    if (p['statut'] == 'archive') return false;
    final nom = _n(p['nomComplet']).isNotEmpty ? _n(p['nomComplet']) : _n('${_t(p['nom'])} ${_t(p['prenom'])}');
    return nom == a && _n(p['service']) == s;
  });
}

/// Le refus de VISER une pièce du service [service], ou `null` : le geste est détenu ([detientGeste]), la pièce porte un service, l'agent en est le chef, la pièce n'est pas déjà visée.
RefusVisaService? visaRefusViser({
  required bool detientGeste,
  required String agent,
  required String service,
  required Map<String, Object?> piece,
  required Iterable<Map<String, Object?>> personnel,
  required Iterable<Map<String, Object?>> postes,
}) {
  if (!detientGeste) return const RefusVisaService(visaCodeGesteRequis, 'Le visa du chef de service est un geste réservé que votre rôle ne détient pas.', 'Demander à la Direction d’accorder « Viser au titre du service » à la fiche de rôle.');
  if (_t(service).isEmpty) return const RefusVisaService(visaCodeSansService, 'La pièce ne dit pas de quel service elle relève : aucun chef ne peut la viser.', 'Renseigner le service de la pièce.');
  if (_t(piece['visaServicePar']).isNotEmpty) return RefusVisaService(visaCodeDejaVise, 'La pièce est déjà visée par ${piece['visaServicePar']}.', 'Aucun geste : elle attend la validation finale.');
  if (!visaEstChefDuService(agent, service, personnel: personnel, postes: postes)) {
    return RefusVisaService(visaCodePasChef, '$agent n’est pas le chef du service « $service » (organigramme : poste de chef dont il est titulaire, et fiche du personnel rattachée à ce service).',
        'Faire viser par le chef de ce service, ou corriger l’organigramme.');
  }
  return null;
}

/// Les champs du visa posés sur la pièce (qui, quand, quel service). Rien d'autre n'est touché.
Map<String, Object?> visaChamps({required String agent, required String service, required String instant}) =>
    {'visaServicePar': agent, 'visaServiceLe': instant, 'visaServiceService': service};

/// Le refus de la VALIDATION FINALE (Direction ou RH) tant que le visa manque, ou `null` : visa inactif, collection hors du périmètre, ou pièce visée.
RefusVisaService? visaRefusValidationFinale({required bool actif, required String collection, required Map<String, Object?> piece}) {
  if (!actif || !visaCollectionsConcernees.contains(collection) || _t(piece['visaServicePar']).isNotEmpty) return null;
  return const RefusVisaService(visaCodeRequis, 'Le visa du chef de service est requis avant la validation finale (paramètre « visa du chef de service » activé).',
      'Faire viser la pièce par le chef de son service, puis valider.');
}
