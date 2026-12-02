/// LES TYPES DE DOCUMENT DU PATIENT ET LEURS CATÉGORIES SENSIBLES (portage de SIGH-CBG, 29/11/2026, règle de la maison : « gestes réservés / fiche RBAC, jamais un nom de rôle »).
///
/// Avant ce lot, lire un document du dossier patient dépendait d'une LISTE DE RÔLES (`docRolesZone2`, copie de la maquette) : un rôle nouveau (sage-femme, responsable du bloc...) n'y
/// était jamais, et une décision de la Direction sur la fiche d'un rôle ne changeait rien. Désormais un type de document déclare les catégories sensibles (`categoriesSensibles`,
/// matrice des droits) qu'il faut pouvoir lire ; un profil lit le document s'il les lit TOUTES. Le droit d'un rôle sur une catégorie est celui de sa fiche (`donneesSensibles.<code>`),
/// à défaut celui de l'écran de référence de la catégorie : aucun nom de rôle ici. La liste de rôles du jeu de la maquette (`docRolesZone2`, `docPeutVoir`) reste ce que la maquette
/// et son serveur appliquent ; le poste ne s'en sert plus.
library;

/// Les catégories sensibles (clés de `categoriesSensibles`) qu'il faut pouvoir lire pour lire UN TYPE de document. TOUTES sont exigées. Un type inconnu se range au plus strict.
/// Les résultats d'analyses et l'imagerie exigent aussi `notes_consultation` : la catégorie `resultats_analyses` seule reste ouverte par défaut (ses habilitations métier
/// s'ajoutent), ce qui laisserait lire un scan de compte rendu à tout profil qui voit l'écran. La facture, qui liste des actes, est rangée au clinique par prudence (comme dans
/// la maquette). Rangement des dix types d'origine : PROPOSITION À VALIDER par la Direction.
const Map<String, List<String>> docCategoriesDesTypes = {
  'Ordonnance': ['notes_consultation'],
  'Résultat de laboratoire': ['resultats_analyses', 'notes_consultation'],
  'Compte rendu médical': ['diagnostic_pathologie', 'notes_consultation'],
  'Consentement éclairé': ['notes_consultation'],
  'Imagerie / Échographie': ['resultats_analyses', 'notes_consultation'],
  'Bulletin d’hospitalisation': ['hospitalisation_soins'],
  'Facture': ['notes_consultation'],
  'Pièce d’identité': ['identite_detaillee'],
  'Carte d’assurance': ['couverture_assurance'],
  'Certificat médical': ['notes_consultation'],
  // « Autres » (Direction de CBG, 23/11/2026) : document sans type propre, rangé au niveau de l'ordonnance. PROVISOIRE, à valider par la Direction de CNT.
  'Autres': ['notes_consultation'],
};

/// Le rangement d'un type que le référentiel ne connaît pas : le plus strict.
const List<String> docCategoriesParDefaut = ['notes_consultation', 'diagnostic_pathologie'];

List<String> docCategoriesDuType(Object? type) => docCategoriesDesTypes['$type'] ?? docCategoriesParDefaut;

/// Zone du type : 1 = accueil (pièce d'identité, carte d'assurance), 2 = clinique (tout le reste, et tout type inconnu). Dérivée des catégories, jamais déclarée en double.
int docZoneDuType(Object? type) => docCategoriesDuType(type).every((c) => c == 'identite_detaillee' || c == 'couverture_assurance') ? 1 : 2;

/// Le profil peut-il lire (ou déposer) un document de ce [type] ? [peutCategorie] est `DroitsSensibles.peut(rôle, ...)` (la matrice) : AUCUN nom de rôle ici.
bool docPeutLire(bool Function(String categorie) peutCategorie, Object? type) => docCategoriesDuType(type).every(peutCategorie);

/// Les catégories qui MANQUENT à un profil pour lire ce type (pour la mention « Information réservée, droit requis »).
List<String> docCategoriesManquantes(bool Function(String categorie) peutCategorie, Object? type) => [
      for (final c in docCategoriesDuType(type))
        if (!peutCategorie(c)) c
    ];
