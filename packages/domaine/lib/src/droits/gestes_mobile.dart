/// LES GESTES RÉSERVÉS DU TÉLÉPHONE (parité CBG, 29/11/2026) : la Direction sur mobile, « Mon service », la validation à distance.
///
/// Quatre droits de la fiche RBAC, déclarés au manifeste de la maquette (`N.GESTES`, exportés dans la section `gestes` de `rbac.json`) : ce fichier ne porte AUCUN nom de rôle de décision,
/// il LIT la fiche RBAC par `DroitsGestes` (`gestes_appairage.dart`). Les listes ci-dessous ne sont que le DÉFAUT d'origine du manifeste, utilisé quand aucune fiche ne nomme le geste ;
/// un test les compare à `rbac.json`. Origines PROPOSÉES, à valider par la Direction de CNT.
library;

/// CONSULTER sur un téléphone le tableau de bord, « Pilotage et analyse » et les validations en attente : c'est lui qui dit quels rôles peuvent porter le profil « Direction » d'un téléphone
/// (code d'appairage) et recevoir de la mère les agrégats non nominatifs. Il ne donne que la LECTURE : valider est [gesteValiderADistance].
const String gesteConsulterTableauMobile = 'consulter_tableau_mobile';

/// Valider depuis un téléphone par une DÉCISION SIGNÉE que la mère applique sous le rôle de l'auteur, après avoir contrôlé ce droit chez elle.
const String gesteValiderADistance = 'valider_a_distance';

/// CONSULTER « Mon service » sur le téléphone : recevoir de la mère les seules données du SERVICE (aile) du soignant. Sans lui, la mère ne diffuse rien à ce téléphone.
const String gesteConsulterServiceMobile = 'consulter_service_mobile';

/// EXÉCUTER LES SOINS DU SERVICE depuis le téléphone (« Fait », « Administrer ») : un dépôt signé que la mère applique par les gestes existants. Sans lui, les commandes sont ABSENTES.
const String gesteExecuterServiceMobile = 'executer_service_mobile';

/// Le défaut d'origine de chaque geste (celui du manifeste).
const Map<String, List<String>> gestesMobileDefaut = {
  gesteConsulterTableauMobile: ['direction', 'da', 'dm', 'comptable'],
  gesteValiderADistance: ['direction'],
  gesteConsulterServiceMobile: ['infirmier', 'sage_femme', 'aide_soignant'],
  gesteExecuterServiceMobile: ['infirmier', 'sage_femme'],
};

/// Un geste du téléphone tel que ce fichier le connaît (identifiant et rôles d'origine).
class GesteMobile {
  const GesteMobile(this.id, this.rolesDefaut);
  final String id;
  final List<String> rolesDefaut;
}

/// Le geste d'identifiant [id], ou `null`.
GesteMobile? gesteReserve(String id) => gestesMobileDefaut.containsKey(id) ? GesteMobile(id, gestesMobileDefaut[id]!) : null;
