/// LES GESTES RÉSERVÉS DU BLOC OPÉRATOIRE (portage de SIGH-CBG, 29/11/2026).
///
/// Quatre droits de la fiche RBAC, déclarés au manifeste de la maquette (`N.GESTES`) et exportés dans la section `gestes` de `rbac.json` : ce fichier ne porte AUCUN nom de rôle de décision,
/// `DroitsGestes` LIT la fiche RBAC. Les listes ci-dessous ne sont que le DÉFAUT d'origine du manifeste (aucune fiche branchée) ; un test les compare à `rbac.json`. Origines PROPOSÉES, à valider
/// par la Direction de la clinique.
library;

/// Programmer une intervention au bloc.
const String gesteBlocProgrammer = 'bloc_programmer';

/// Annuler une intervention programmée (motif obligatoire).
const String gesteBlocAnnuler = 'bloc_annuler';

/// Faire signer le consentement éclairé d'une intervention.
const String gesteBlocSignerConsentement = 'bloc_signer_consentement';

/// Valider un texte de consentement éclairé (sans lui, la commande « Valider » est ABSENTE). Distinct de [gesteBlocSignerConsentement].
const String gesteBlocValiderTexteConsentement = 'bloc_valider_texte_consentement';

/// ÉCRIRE LES RUBRIQUES CHIRURGICALES du dossier de consultation (elles se lisent par tous). Origine : le chirurgien. La fonction de chirurgien portée par l'agent ouvre aussi ces
/// rubriques (axe Fonction, `csPeutEcrireRubrique`). Remplace le test du nom du rôle (parité CBG, 29/11/2026).
const String gesteRubriquesChirurgicales = 'rubriques_chirurgicales';

/// Le défaut d'origine de chaque geste (celui du manifeste).
const Map<String, List<String>> gestesBlocDefaut = {
  gesteBlocProgrammer: ['chirurgien', 'surveillant', 'admin', 'responsable_bloc'],
  gesteBlocAnnuler: ['chirurgien', 'surveillant', 'direction', 'admin', 'responsable_bloc'],
  gesteBlocSignerConsentement: ['chirurgien', 'anesthesiste', 'medecin', 'infirmier', 'responsable_bloc'],
  gesteBlocValiderTexteConsentement: ['dm', 'chirurgien', 'responsable_bloc'],
  gesteRubriquesChirurgicales: ['chirurgien'],
};
