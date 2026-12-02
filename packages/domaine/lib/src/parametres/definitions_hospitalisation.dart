/// LES RÉGLAGES DE L'HOSPITALISATION (portage de SIGH-CBG, 29/11/2026) : une valeur DATÉE en base, un défaut SEMÉ, jamais une constante du code. Rien ne part vers un téléphone.
library;

import 'parametres.dart';

const String _attenteHos = 'Proposition à valider (valeur d\'attente reprise de SIGH-CBG : aucun document de CNT ne fixe ce délai, à valider par la Direction et le surveillant)';

/// Les définitions du poste de soins (« Mon service »).
final List<DefinitionParametre> definitionsHospitalisation = [
  DefinitionParametre(
    cle: 'soins.constantePerimeeHeures',
    famille: 'hospitalisation',
    type: TypeParametre.entier,
    defaut: 4,
    min: 1,
    max: 24,
    libelle: 'Poste de soins : une constante est périmée après (heures)',
    aide: 'Au-delà de ce nombre d\'heures depuis le relevé, la dernière constante d\'un patient hospitalisé est dite « périmée » sur « Mon service » (alerte nommée, jamais un jugement clinique). 4 heures, valeur à valider par la clinique. Entier de 1 à 24 ; hors bornes, la valeur d\'attente de 4 s\'applique. Se règle par une nouvelle version datée.',
    source: _attenteHos,
    branche: true,
    appliquePar: 'Mon service (poste de soins)',
  ),
  DefinitionParametre(
    cle: 'hospitalisation.joursSortiePrevue',
    famille: 'hospitalisation',
    type: TypeParametre.entier,
    defaut: 5,
    min: 1,
    max: 90,
    libelle: 'Plan des lits : durée de séjour signalée « sortie prévue » (jours)',
    aide: 'Au-delà de ce nombre de jours, un lit occupé est signalé « sortie prévue » sur le plan des lits. Valeur d\'attente reprise de l\'écran d\'avant, à valider par la Direction. Entier de 1 à 90 ; hors bornes, la valeur d\'attente de 5 s\'applique. Se règle par une nouvelle version datée.',
    source: _attenteHos,
    branche: true,
    appliquePar: 'Plan des lits (m3)',
  ),
];
