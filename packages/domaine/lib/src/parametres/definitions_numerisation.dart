/// LES RÉGLAGES DU PLAN DE NUMÉRISATION (portage de SIGH-CBG, 29/11/2026) : le fonds de dossiers papier et la fenêtre des dossiers « actifs » étaient des chiffres écrits dans l'écran
/// (18 000 dossiers, « vus au cours des 24 derniers mois »). Ce sont des réglages DATÉS en base (une version par correction, jamais écrasée), lus par `docPlanNumerisation` ; la liste
/// ordonnée des lots est `listes.m1.lotsNumerisation` (`definitions_listes_m1.dart`). Valeurs d'attente reprises de l'écran d'avant, à confirmer par la Direction de CNT.
library;

import 'parametres.dart';

/// Le fonds de dossiers papier à reprendre (valeur DÉCLARÉE : le papier ne se compte pas dans le logiciel).
const String cleFondsPapier = 'numerisation.fondsPapierDossiers';

/// La fenêtre (en mois) dans laquelle un patient est « actif », donc prioritaire à la numérisation.
const String cleFenetreDossiersActifs = 'numerisation.fenetreDossiersActifsMois';

/// Les définitions du plan de numérisation.
final List<DefinitionParametre> definitionsNumerisation = [
  DefinitionParametre(
    cle: cleFondsPapier,
    famille: 'numerisation',
    type: TypeParametre.entier,
    defaut: 18000,
    min: 0,
    max: 1000000,
    libelle: 'Fonds de dossiers papier à reprendre',
    aide: 'Le nombre de dossiers papier recensés dans les archives de la clinique : c\'est le dénominateur du plan de numérisation. Entier de 0 à 1 000 000. Ce n\'est pas une mesure du logiciel (le papier ne s\'y compte pas) : à corriger après chaque recensement. Si le répertoire des patients compte plus de dossiers que ce fonds, c\'est le répertoire qui est retenu et l\'écran le dit.',
    source: 'Rapport de cadrage : « environ 18 000 dossiers patients », valeur d\'attente documentaire, à confirmer par un recensement',
    branche: true,
    appliquePar: 'documents.dart (plan de numérisation)',
  ),
  DefinitionParametre(
    cle: cleFenetreDossiersActifs,
    famille: 'numerisation',
    type: TypeParametre.entier,
    defaut: 24,
    min: 1,
    max: 120,
    libelle: 'Dossier « actif » : durée de la fenêtre (mois)',
    aide: 'Un dossier est actif, donc prioritaire à la numérisation, quand le patient a eu une consultation, une admission ou une analyse au cours de cette fenêtre. Entier de 1 à 120. Valeur d\'attente : 24 mois, reprise du libellé de l\'écran (« vus au cours des 24 derniers mois »), à valider par la Direction.',
    source: 'Valeur d\'attente reprise de l\'écran d\'avant, à valider par la Direction de CNT',
    branche: true,
    appliquePar: 'documents.dart (plan de numérisation)',
  ),
];
