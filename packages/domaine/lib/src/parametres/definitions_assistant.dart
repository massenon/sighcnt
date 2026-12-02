/// LES RÉGLAGES DE L'ASSISTANT (portage de SIGH-CBG, 29/11/2026) : une valeur DATÉE en base, un défaut SEMÉ, jamais une constante du code. Valeurs d'attente reprises de SIGH-CBG,
/// PROPOSITIONS à valider par la Direction de CNT. Rien ne part vers un téléphone.
library;

import 'parametres.dart';

const String _attenteAst = 'Proposition à valider (portage de SIGH-CBG : valeur d\'attente reprise du code, à valider par la Direction de CNT)';

/// Les définitions de l'assistant : la conservation des conversations et la plage de dates par défaut d'une question.
final List<DefinitionParametre> astDefinitions = [
  DefinitionParametre(
    cle: 'assistant.retentionJours',
    famille: 'assistant',
    type: TypeParametre.entier,
    defaut: 30,
    libelle: 'Conservation des conversations de l\'assistant (jours)',
    aide: 'Les conversations avec l\'assistant sont propres au poste et à l\'agent, chiffrées, jamais synchronisées ; elles sont purgées après ce nombre de jours. Entier de 1 à 90 : une valeur hors bornes retombe sur 30.',
    source: _attenteAst,
    branche: true,
    appliquePar: 'Assistant',
  ),
  DefinitionParametre(
    cle: 'assistant.horizonQuestionJours',
    famille: 'assistant',
    type: TypeParametre.entier,
    defaut: 30,
    min: 1,
    max: 365,
    libelle: 'Assistant : plage de dates par défaut (jours)',
    aide: 'La plage prise quand la question ne dit pas la période. Valeur d\'attente, à valider par la Direction. Entier de 1 à 365 ; hors bornes, la valeur d\'attente de 30 s\'applique. Se règle par une nouvelle version datée.',
    source: _attenteAst,
    branche: true,
    appliquePar: 'Assistant',
  ),
];
