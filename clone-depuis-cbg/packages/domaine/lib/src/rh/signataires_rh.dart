import '../administration/pta.dart' show ptaSignataires;
import '../paie/pai_moteur.dart' show PaiQualite, paiIntituleSignataire;

/// LES SIGNATAIRES DES PIÈCES DU PERSONNEL (Direction, 02/12/2026, « rien en dur ») : l'intitulé du signataire d'un planning ou d'un état de présence n'est écrit nulle part dans le code. Il se lit
/// dans l'ordre : (1) le réglage de clinique (poste de l'organigramme, par intitulé ou code), son titulaire lu à l'organigramme ; (2) à défaut, le poste de l'organigramme qui porte la qualité
/// ([paiIntituleSignataire]) ; (3) à défaut, un libellé qui dit qu'il reste à renseigner, jamais un titre inventé. Le nom du titulaire se lit au personnel à l'aperçu, par la qualité.

/// Le poste qui signe les plannings du personnel (Paramètres, famille « planning »). Vide : l'organigramme (la qualité de gestionnaire).
const String rhCleSignatairePlanning = 'planning.posteSignataire';

/// Le poste qui contrôle les états de présence et de garde (surveillance). Vide : l'organigramme (la qualité de surveillant).
const String rhCleSignataireSurveillance = 'planning.posteSurveillance';

/// Un signataire résolu : l'[intitule] à imprimer, le [titulaire] quand le réglage a désigné un poste connu de l'organigramme, et la [qualite] que l'impression utilise pour lire le nom au personnel
/// (absente quand le réglage a désigné un poste précis : la ligne porte alors le titulaire de ce poste, ou reste sans nom).
class SignatairePersonnel {
  const SignatairePersonnel(this.intitule, {this.titulaire, this.qualite, this.aRenseigner = false});
  final String intitule;
  final String? titulaire;
  final PaiQualite? qualite;

  /// Vrai quand ni le réglage ni l'organigramme ne désignent personne : [intitule] est le libellé « à renseigner ».
  final bool aRenseigner;
}

/// Le libellé d'un signataire qu'on ne sait pas nommer : il dit quoi renseigner, et où.
String signataireARenseigner(String clef) => 'Signataire à renseigner (Paramètres : $clef)';

/// Résout le signataire de la [qualite] : [reglage] est la valeur en vigueur du paramètre [clef], [postes] la collection `postes` (organigramme).
SignatairePersonnel signatairePersonnel({required Iterable<Map<String, Object?>> postes, required Object? reglage, required PaiQualite qualite, required String clef}) {
  final voulu = '${reglage ?? ''}'.split(';').map((s) => s.trim()).where((s) => s.isNotEmpty).firstOrNull;
  if (voulu != null) {
    final s = ptaSignataires(postes: postes, reglage: voulu).first;
    return SignatairePersonnel(s.intitule, titulaire: s.titulaire);
  }
  final poste = paiIntituleSignataire(postes, qualite);
  if (poste != null) return SignatairePersonnel(poste, qualite: qualite);
  return SignatairePersonnel(signataireARenseigner(clef), qualite: qualite, aRenseigner: true);
}
