/// LES GESTES RÉSERVÉS DU LABORATOIRE (portage de SIGH-CBG, 29/11/2026).
///
/// Valider un seuil de variation brutale est un DROIT de la fiche RBAC, déclaré au manifeste de la maquette (`N.GESTES`) et exporté dans la section `gestes` de `rbac.json` : ce fichier ne porte
/// aucun nom de rôle de décision. La liste ci-dessous n'est que le DÉFAUT d'origine du manifeste (aucune fiche branchée) ; un test la compare à `rbac.json`. Réponse de la Direction du 13/11/2026 :
/// le Biologiste médical valide ; l'administrateur système et le technicien ne le font pas d'origine, une fiche de rôle l'accorde ou le retire.
library;

/// Valider un seuil de variation brutale du laboratoire (le faire passer de « Enregistré » à « Validé », en vigueur).
const String gesteValiderSeuil = 'valider_seuil_labo';

/// Valider un seuil de variation PAR INTÉRIM, avec la fonction de technicien de laboratoire : la fonction est portée par le rôle du Biologiste médical, et non par un rôle propre.
/// Personne ne le détient d'origine (le technicien est exclu par défaut) ; l'accorder au rôle sous lequel le technicien se connecte l'ouvre à ses techniciens. Il s'ajoute à
/// [gesteValiderSeuil] : il ne le remplace pas.
const String gesteValiderSeuilInterim = 'valider_seuil_labo_interim';

/// Le défaut d'origine de chaque geste (celui du manifeste).
const Map<String, List<String>> gestesLaboDefaut = {
  gesteValiderSeuil: ['laborantin'],
  gesteValiderSeuilInterim: [],
};
