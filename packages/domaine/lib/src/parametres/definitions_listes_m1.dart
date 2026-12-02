/// LES LISTES DE RÉFÉRENCE DU MODULE PATIENTS (portage de SIGH-CBG, 29/11/2026) : les allergies et les antécédents proposés aux formulaires. Une valeur DATÉE en base, une liste d'attente SEMÉE (la
/// liste d'avant, reprise telle quelle), jamais une constante du code ; complétée par la collection `elementsReference` (écran « Éléments médicaux »). Rien ne part vers un téléphone.
library;

import 'parametres.dart';

const String _attenteListe = 'Valeur d\'attente reprise du code (littéral d\'avant le portage), à confirmer par la Direction de CNT';

const String _aideListe = 'La liste proposée aux formulaires et aux filtres, valeurs séparées par un point-virgule (« ; ») ; l\'ordre est celui de l\'affichage. Se règle par une nouvelle version datée (jamais écrasée) : les fiches déjà saisies gardent leur libellé. Une liste vide ou illisible retombe sur la liste d\'attente.';

/// Les définitions des listes du module Patients.
final List<DefinitionParametre> definitionsListesM1 = [
  DefinitionParametre(
    cle: 'listes.m1.allergies',
    famille: 'listes_m1',
    type: TypeParametre.texte,
    defaut: 'Pénicilline; Sulfamides; Aspirine; Arachide; Iode; Anti-inflammatoires non stéroïdiens; Aucune allergie connue',
    libelle: 'Allergies proposées',
    aide: _aideListe,
    source: _attenteListe,
    branche: true,
    appliquePar: 'pat_patients.dart',
  ),
  DefinitionParametre(
    cle: 'listes.m1.antecedents',
    famille: 'listes_m1',
    type: TypeParametre.texte,
    defaut: 'Hypertension artérielle; Diabète de type 2; Asthme; Drépanocytose; Ulcère gastrique; Épilepsie; Césarienne antérieure; Tuberculose traitée; Insuffisance rénale; Hépatite B; Aucun antécédent notable',
    libelle: 'Antécédents proposés',
    aide: _aideListe,
    source: _attenteListe,
    branche: true,
    appliquePar: 'pat_patients.dart',
  ),
  DefinitionParametre(
    cle: 'listes.m1.lotsNumerisation',
    famille: 'listes_m1',
    type: TypeParametre.texte,
    defaut:
        'hospitalises=Lot 1 : Hospitalisations en cours; chroniques=Lot 2 : Patients suivis (chroniques); maternite=Lot 3 : Maternité et suivis prénataux; assures=Lot 4 : Patients assurés; recents=Lot 5 : Consultations récentes; inactifs=Lot 6 : Fonds inactif (à la demande)',
    libelle: 'Lots de reprise du plan de numérisation',
    aide:
        'Les lots, dans leur ORDRE DE PRIORITÉ, au format « critère=Libellé ». Un patient appartient au premier lot dont il remplit le critère. Critères connus : hospitalises (admission en cours), chroniques (non calculable : aucun champ ne marque une affection chronique), maternite (suivi de grossesse), assures (dossier avec assureur), recents (activité dans la fenêtre des dossiers actifs), inactifs (tout le reste du fonds). Un critère inconnu s\'affiche « non calculable ». Se règle par une nouvelle version datée.',
    source: _attenteListe,
    branche: true,
    appliquePar: 'documents.dart (plan de numérisation)',
  ),
];
