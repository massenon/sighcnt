/// LES RÉGLAGES DES SPÉCIALITÉS ET DE LA MÉDECINE DU TRAVAIL (portage de SIGH-CBG, 29/11/2026) : une valeur DATÉE en base, un défaut SEMÉ, jamais une constante du code. Valeurs d'attente
/// reprises de SIGH-CBG, PROPOSITIONS à valider (le médecin du travail pour l'aptitude et le préavis, la Direction de CNT pour le reste). Rien ne part vers un téléphone.
library;

import 'parametres.dart';

const String _attenteSpec = 'Proposition à valider (valeur d\'attente reprise du code, à valider par le médecin du travail et la Direction de CNT)';

/// Les définitions du module Spécialités : le préavis de la visite de médecine du travail et la liste des avis d'aptitude.
final List<DefinitionParametre> specDefinitions = [
  DefinitionParametre(
    cle: 'specialites.preavisVisiteMedecineTravailJours',
    famille: 'specialites',
    type: TypeParametre.entier,
    defaut: 30,
    min: 1,
    max: 365,
    libelle: 'Médecine du travail : préavis avant l\'échéance de la visite (jours)',
    aide: 'Un salarié dont la visite est due dans ce nombre de jours est « à planifier ». Valeur d\'attente, à valider par le médecin du travail. Entier de 1 à 365 ; hors bornes, la valeur d\'attente de 30 s\'applique. Se règle par une nouvelle version datée.',
    source: _attenteSpec,
    branche: true,
    appliquePar: 'Médecine du travail',
  ),
  DefinitionParametre(
    cle: 'listes.m2.aptitudesMedecineTravail',
    famille: 'listes_m2',
    type: TypeParametre.texte,
    defaut: 'Apte; Apte avec aménagement de poste; Inapte temporaire; Inapte définitif',
    libelle: 'Avis d\'aptitude de la médecine du travail',
    aide: 'La liste proposée aux formulaires et aux filtres, valeurs séparées par un point-virgule (« ; ») ; l\'ordre est celui de l\'affichage. Se règle par une nouvelle version datée (jamais écrasée) : les fiches déjà saisies gardent leur libellé. Une liste vide ou illisible retombe sur la liste d\'attente. Liste d\'attente reprise du code (mdtAptitudes), à valider par le médecin du travail.',
    source: _attenteSpec,
    branche: true,
    appliquePar: 'spec_travail.dart',
  ),
];
