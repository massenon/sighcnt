/// M1 : TYPES DE PIÈCE CERTIFIANTE ET MODÈLES DE TRAME (portage de SIGH-CBG, 29/11/2026).
///
/// Une SEULE source des types de certificat : la collection `typesPiece` (« Types de pièces certifiantes »). Les gabarits de texte (trames) restent écrits dans `cfa_regles.dart`
/// (configuration du logiciel, pas du jeu) ; ce fichier les RELIE aux types de pièce : un type porte, dans son champ `trame` (en base), l'identifiant de la trame qui pré-remplit le corps de
/// la pièce. Aucun type n'a de trame « par défaut » écrite dans le code. NON PORTÉ ici : la saisie des mentions de la trame à la délivrance (écran des pièces) et le terme maximal d'un
/// certificat de grossesse (réglage `consultation.termeMaxCertificatSemaines` absent de CNT).
library;

import '../configuration/cfa_regles.dart';

/// L'identifiant de la trame du type [typeId] (fiche [fiche] du type), ou `null` : le corps de la pièce est alors un texte libre. La trame se lit du champ `trame` de la fiche, jamais d'une
/// table du code ; une trame inconnue des gabarits est ignorée.
String? patTrameDuType(String typeId, [Map<String, Object?>? fiche]) {
  final id = '${fiche?['trame'] ?? ''}'.trim();
  return id.isNotEmpty && cfaTypeCertificat(id) != null ? id : null;
}

/// Les trames proposées à l'écran et à l'import d'un type : les gabarits de `cfa_regles.dart` (identifiant, libellé).
List<(String, String)> patTramesProposees() => [for (final t in cfaTypesCertificat) (t.id, t.libelle)];

/// Les champs à saisir pour la trame [trameId] (clés de `cfaChampsCertificat`), dans l'ordre de la trame ; vide : trame inconnue ou sans champ.
List<String> patChampsTrame(String trameId) => cfaTypeCertificat(trameId)?.champs ?? const [];
