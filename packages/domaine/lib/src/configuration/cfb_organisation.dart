/// LA CONFIGURATION DE L'ORGANISATION DE LA CLINIQUE (portage de SIGH-CBG, 29/11/2026) : les spécialités (une fiche = un service et une entrée du ruban), les chambres et les lits. Ce n'est pas de
/// l'activité : le vidage du jeu de démonstration (archivage comme suppression physique) ne les efface PAS, sinon le méga-menu « Spécialités » et les choix de service disparaissent.
/// Liste à part et non ajout à `cfbEssentielles` (engendrée depuis les vecteurs de la maquette) : celles-ci définissent aussi ce que la mère diffuse ; changer la propagation des spécialités
/// n'est pas l'objet. Le poste la lit par `cfbCollectionsConservees()`.
library;

const cfbConfigurationOrganisation = <String>['specialites', 'chambres', 'lits', 'modelesRapports', 'sallesBloc', 'textesConsentementBloc'];
