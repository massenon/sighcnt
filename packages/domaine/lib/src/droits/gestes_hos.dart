/// LES GESTES RÉSERVÉS DU POSTE DE SOINS ET DE LA FUSION DE L'HOSPITALISATION (portage de SIGH-CBG, 29/11/2026).
///
/// Trois droits de la fiche RBAC, déclarés au manifeste de la maquette (`N.GESTES`) et exportés dans la section `gestes` de `rbac.json` : la mère RELIT le geste pour le rôle de l'auteur d'une
/// écriture venue d'un poste rattaché (`DROIT_HOSPITALISATION_REQUIS`). Les listes ci-dessous ne sont que le DÉFAUT d'origine du manifeste ; un test les compare à `rbac.json`. Origines PROPOSÉES,
/// à valider par la Direction de la clinique. Le droit n'ouvre aucun écran.
library;

/// Déposer des soins faits et des administrations de traitements depuis un poste rattaché.
const String gesteHosDeposerSoins = 'hos_deposer_soins';

/// Déposer des ordres médicaux et des prescriptions d'hospitalisation (création, modification, annulation).
const String gesteHosDeposerOrdres = 'hos_deposer_ordres';

/// Déposer le règlement d'un ordre ou d'une prescription (passage de « bloqué » à « en attente », statut de paiement).
const String gesteHosDeposerReglement = 'hos_deposer_reglement';

/// Le défaut d'origine de chaque geste (celui du manifeste).
const Map<String, List<String>> gestesHosDefaut = {
  gesteHosDeposerSoins: ['infirmier', 'sage_femme', 'surveillant'],
  gesteHosDeposerOrdres: ['medecin', 'chirurgien', 'anesthesiste', 'dm'],
  gesteHosDeposerReglement: ['caissier', 'pharmacien'],
};
