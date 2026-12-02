/// LA VALIDATION DEPUIS LE TÉLÉPHONE DE LA DIRECTION (parité CBG, 29/11/2026) : une DÉCISION SIGNÉE déposée par le canal chiffré, appliquée par la MÈRE.
///
/// Le téléphone ne valide rien lui-même. Il DÉPOSE une demande de validation (collection `demandesValidation`, la MÊME que celle d'un fileul rattaché, lot CONT ; genre
/// [valGenreReferentielSigne]) qui porte l'auteur, son rôle, la date et l'heure, le motif (obligatoire) et l'empreinte SHA-256 ; la mère
///  1. la contrôle À L'ARRIVÉE (rôle fixé à l'appairage, empreinte, droit réservé `valider_a_distance` dans SA matrice, publication ouverte) : refus nommé et RIEN d'écrit sinon ;
///  2. l'applique ensuite sous le rôle de l'auteur en refaisant tous les contrôles de la famille (`valAppliquerDemande`, dont le compte signataire), avec ses propres données ;
///  3. écrit le verdict sur la MÊME fiche : il revient au téléphone, qui l'affiche comme acquittement (« appliquée par la mère », ou le refus nommé).
///
/// L'empreinte est un sceau d'intégrité, pas une signature à clé ; l'identité du rôle vient du CODE D'APPAIRAGE (fixé par la mère), celle de l'agent est le nom saisi à l'appairage
/// (ou l'utilisateur attribué).
library;

import 'decision_signee.dart';
import 'demande_validation.dart';
import 'validation.dart' show RefusValidation, valFamille, valInstant;
import 'validation_depot_mobile.dart';

/// Le genre d'un dépôt de validation signé par un téléphone.
const String valGenreReferentielSigne = 'referentiel_signe';

/// Refus nommés propres au téléphone.
const String codePublicationSuspendue = 'PUBLICATION_SUSPENDUE';

/// L'objet signé : `referentiel:<famille>|<identifiant de l'élément>`.
String decisionSigneeObjetReferentiel(String famille, String id) => 'referentiel:$famille|$id';

/// Le refus d'une publication coupée : la validation depuis un téléphone suit l'interrupteur de publication.
const RefusDecisionSignee decisionRefusPublicationSuspendue = RefusDecisionSignee(
    codePublicationSuspendue,
    'la publication vers les téléphones est suspendue par la clinique : aucune validation ne part d’un téléphone tant qu’elle l’est',
    'Attendre la reprise de la publication, ou valider depuis le poste.');

/// COMPOSE le dépôt signé (téléphone). Refus nommé, ou la fiche à écrire dans `demandesValidation`. [peutADistance] : le droit réservé du rôle, lu dans la matrice en force sur le téléphone ;
/// sans lui, refus `VALIDATION_A_DISTANCE_RESERVEE` et rien n'est composé (la mère le refait chez elle).
VerdictDepotValidation decisionSigneeDeposerMobile({
  required String famille,
  required String id,
  required String libelle,
  required String auteur,
  required String role,
  required DateTime maintenant,
  required String motif,
  required bool peutADistance,
  required String nouvelId,
}) {
  if (!peutADistance) {
    return VerdictDepotValidation.refus(RefusValidation(CodeDecisionSignee.reservee, 'le rôle « $role » n’a pas le droit de valider à distance',
        'Valider depuis le poste, ou demander ce droit à l’administrateur (« Rôles et permissions »).'));
  }
  final le = valInstant(maintenant);
  final objet = decisionSigneeObjetReferentiel(famille, id);
  final sig = decisionSigneeComposer(objet: objet, decision: 'oui', auteur: auteur, role: role, le: le, motif: motif);
  if (sig.refus != null) return VerdictDepotValidation.refus(RefusValidation(sig.refus!.code, sig.refus!.motif, sig.refus!.geste));
  return VerdictDepotValidation.ok({
    'id': nouvelId,
    'statut': 'actif',
    'genre': valGenreReferentielSigne,
    'famille': famille,
    'cible': id,
    'libelle': libelle,
    'etat': valDepotDeposee,
    'demandeRole': role,
    'demandePar': auteur.trim(),
    'demandePoste': 'mobile',
    'demandeLe': le,
    'motif': motif.trim(),
    ...sig.champs!,
  });
}

/// Le contrôle de la MÈRE à l'arrivée d'un dépôt de téléphone : refus nommé, ou `null`. [fonctionAppairee] : le rôle FIXÉ par le code d'appairage (jamais celui que le téléphone
/// déclare) ; [peutADistance] : le droit réservé de ce rôle dans la matrice de la mère.
RefusDecisionSignee? decisionSigneeDeposeeControler(Map<String, Object?> d, {required String fonctionAppairee, required bool peutADistance}) {
  if (d['genre'] != valGenreReferentielSigne) {
    return const RefusDecisionSignee('GENRE_INCONNU', 'dépôt d’un genre inconnu de la mère', 'Refaire le geste depuis l’écran des validations.');
  }
  final famille = '${d['famille'] ?? ''}', cible = '${d['cible'] ?? ''}';
  if (famille.isEmpty || cible.isEmpty || valFamille(famille) == null) {
    return const RefusDecisionSignee(CodeDecisionSignee.incomplete, 'la décision signée ne désigne ni famille ni élément connus', 'La signer de nouveau depuis le téléphone.');
  }
  if ('${d['signeeObjet'] ?? ''}' != decisionSigneeObjetReferentiel(famille, cible)) {
    return const RefusDecisionSignee(CodeDecisionSignee.empreinteInvalide, 'l’objet signé n’est pas l’élément déposé : la décision a été altérée', 'La signer de nouveau depuis le téléphone.');
  }
  if ('${d['signeeDecision'] ?? ''}' != 'oui') {
    return const RefusDecisionSignee(CodeDecisionSignee.decisionInconnue, 'un téléphone ne dépose que la validation (« oui »)', 'Choisir « Valider ».');
  }
  final roleOk = '${d['signeeRole'] ?? ''}' == fonctionAppairee && '${d['demandeRole'] ?? ''}' == fonctionAppairee;
  return decisionSigneeControler(d, peutADistance: peutADistance && roleOk);
}

/// Ce que la mère retient d'un dépôt de téléphone : les champs du dépôt, sans AUCUN champ de verdict (seule la mère les écrit), avec le rôle FIXÉ à l'appairage et l'état « déposée ».
Map<String, Object?> decisionSigneeNormaliserDepot(Map<String, Object?> champs, {required String fonctionAppairee}) => {
      for (final e in champs.entries)
        if (!valChampsVerdictDepot.contains(e.key) && e.key != 'notifieLe') e.key: e.value,
      'statut': 'actif',
      'etat': valDepotDeposee,
      'demandeRole': fonctionAppairee,
      'demandePoste': 'mobile',
    };

/// L'état d'une décision, tel que le téléphone l'affiche (acquittement de la mère).
enum EtatDecisionMobile { transmise, appliquee, dejaFaite, refusee }

class DecisionMobile {
  const DecisionMobile({required this.etat, required this.texte, this.code, this.geste});
  final EtatDecisionMobile etat;
  final String texte;
  final String? code, geste;
}

/// Lit le verdict d'une fiche déposée : tant que la mère n'a rien écrit, « transmise à la mère, en attente » : jamais « validé » avant l'acquittement.
DecisionMobile decisionMobileLire(Map<String, Object?>? fiche) {
  final etat = '${fiche?['etat'] ?? valDepotDeposee}';
  switch (etat) {
    case valDepotAppliquee:
      return const DecisionMobile(etat: EtatDecisionMobile.appliquee, texte: 'Validée : la mère a appliqué votre décision signée.');
    case valDepotSansEffet:
      return DecisionMobile(etat: EtatDecisionMobile.dejaFaite, texte: 'Déjà validé : ${fiche?['resultatMotif'] ?? 'cet élément était déjà validé'}');
    case valDepotRefusee:
      return DecisionMobile(
          etat: EtatDecisionMobile.refusee,
          code: '${fiche?['resultatCode'] ?? ''}',
          geste: '${fiche?['resultatGeste'] ?? ''}',
          texte: 'Refusée par la mère (${fiche?['resultatCode'] ?? 'refus'}) : ${fiche?['resultatMotif'] ?? ''}');
    default:
      return const DecisionMobile(etat: EtatDecisionMobile.transmise, texte: 'Transmise à la mère, en attente de son acquittement : rien n’est encore validé.');
  }
}
