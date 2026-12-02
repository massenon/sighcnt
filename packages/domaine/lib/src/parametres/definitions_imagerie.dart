/// LES RÉGLAGES DE L'IMAGERIE MÉDICALE lus par le tableau de bord du Responsable Radiologie (portage de SIGH-CBG, 29/11/2026), famille « imagerie » : une valeur DATÉE en base, un
/// défaut SEMÉ, jamais une constante du code. Valeurs d'attente reprises de SIGH-CBG, PROPOSITIONS à valider par la Direction de CNT (aucun document ne les fixe). Rien ne part vers un téléphone.
library;

import '../tableaux_de_bord/tbb_responsables.dart' show tbbCleAlerteSansCompteRenduJours, tbbCleDelaiAberrationImagerie;
import 'parametres.dart';

const String _proposition = 'Proposition à valider par la Direction (portage de SIGH-CBG, 29/11/2026) : aucun document ne fixe ce délai';

final List<DefinitionParametre> definitionsImagerie = [
  DefinitionParametre(
    cle: tbbCleDelaiAberrationImagerie,
    famille: 'imagerie',
    type: TypeParametre.entier,
    defaut: 30,
    min: 1,
    max: 365,
    libelle: 'Imagerie : délai demande → rendu écarté comme aberrant (jours)',
    aide: 'Un délai entre la demande d\'imagerie et le compte rendu rendu qui atteint ce nombre de jours est écarté de la moyenne (donnée mal liée, non un vrai délai). Entier de 1 à 365 ; hors bornes, la valeur d\'attente de 30 s\'applique.',
    source: _proposition,
    branche: true,
    appliquePar: 'Tableau de bord du Responsable Radiologie (délai moyen de rendu)',
  ),
  DefinitionParametre(
    cle: tbbCleAlerteSansCompteRenduJours,
    famille: 'imagerie',
    type: TypeParametre.entier,
    defaut: 7,
    min: 1,
    max: 90,
    libelle: 'Tableau de bord de la radiologie : demande sans compte rendu rendu, alerte après (jours)',
    aide: 'Une demande d\'imagerie payée ou exécutée dont le compte rendu n\'est pas rendu au prescripteur depuis ce nombre de jours (ou plus) est signalée en alerte au tableau de bord du Responsable Radiologie. Entier de 1 à 90 ; hors bornes, la valeur d\'attente de 7 s\'applique.',
    source: _proposition,
    branche: true,
    appliquePar: 'Tableau de bord du Responsable Radiologie (alertes)',
  ),
];
