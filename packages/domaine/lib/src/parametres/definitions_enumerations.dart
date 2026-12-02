/// LES ÉNUMÉRATIONS STRUCTURELLES (portage de SIGH-CBG, 29/11/2026, règle 6 du CLAUDE.md) : le CODE est un invariant d'algorithme (dans `enumerations.dart`), le LIBELLÉ est un
/// réglage `libelles.*` daté, en base, avec un défaut semé identique aux constantes d'avant. Voir `ListesReference.correspondance` et `EnumCodes`.
library;

import 'parametres.dart';

const String _attente = 'Valeur d\'attente reprise du code de CNT (littéral d\'avant le portage, 29/11/2026) : à confirmer par la Direction de CNT';

final List<DefinitionParametre> definitionsEnumerations = [
  DefinitionParametre(
    cle: 'libelles.m6.categoriesProduit',
    famille: 'listes_m6',
    type: TypeParametre.texte,
    defaut: 'medicament=Médicaments; reactif=Réactifs de laboratoire; conso_labo=Consommables de laboratoire; conso_medical=Consommables médicaux; fourniture=Fournitures administratives; entretien=Produits d’entretien; petit_materiel=Petit matériel médical; immobilisation=Immobilisations',
    libelle: 'Catégories de produit',
    aide: 'Les LIBELLÉS affichés pour des codes que la logique lit (« code=Libellé ; code=Libellé »). Seul le libellé se règle : le code est un invariant du logiciel, jamais un réglage, donc changer un libellé ne change aucune décision. Un code inconnu du logiciel est ignoré ; un code oublié garde son libellé d\'attente ; un texte vide ou illisible retombe sur les libellés d\'attente. Se règle par une nouvelle version datée (jamais écrasée). Libellés d\'attente repris du code (categoriesProduit), à valider par la Direction.',
    source: _attente,
    branche: true,
    appliquePar: 'mouvements_stock.dart, referentiels_stock.dart',
  ),
  DefinitionParametre(
    cle: 'libelles.m6.typesStock',
    famille: 'listes_m6',
    type: TypeParametre.texte,
    defaut: 'gros=Stock gros (magasin central); detail=Stock détail (pharmacie d’urgence); labo=Stock laboratoire',
    libelle: 'Types de stock',
    aide: 'Les LIBELLÉS affichés pour des codes que la logique lit (« code=Libellé ; code=Libellé »). Seul le libellé se règle : le code est un invariant du logiciel, jamais un réglage, donc changer un libellé ne change aucune décision. Un code inconnu du logiciel est ignoré ; un code oublié garde son libellé d\'attente ; un texte vide ou illisible retombe sur les libellés d\'attente. Se règle par une nouvelle version datée (jamais écrasée). Libellés d\'attente repris du code (typesStock), à valider par la Direction.',
    source: _attente,
    branche: true,
    appliquePar: 'mouvements_stock.dart, referentiels_stock.dart',
  ),
  DefinitionParametre(
    cle: 'libelles.m5.servicesDemandeurs',
    famille: 'listes_m5',
    type: TypeParametre.texte,
    defaut: 'maternite=Maternité; medecine=Médecine; specialite=Médecine et spécialité',
    libelle: 'Services demandeurs d\'un examen',
    aide: 'Les LIBELLÉS affichés pour des codes que la logique lit (« code=Libellé ; code=Libellé »). Seul le libellé se règle : le code est un invariant du logiciel, jamais un réglage, donc changer un libellé ne change aucune décision. Un code inconnu du logiciel est ignoré ; un code oublié garde son libellé d\'attente ; un texte vide ou illisible retombe sur les libellés d\'attente. Se règle par une nouvelle version datée (jamais écrasée). Libellés d\'attente repris du code (servicesDemandeursLabo, blocServicesDemandeurs), à valider par la Direction.',
    source: _attente,
    branche: true,
    appliquePar: 'res_stats.dart, bloc_regles.dart',
  ),
  DefinitionParametre(
    cle: 'libelles.m1.tempsExamen',
    famille: 'listes_m1',
    type: TypeParametre.texte,
    defaut: 'inspection=Inspection; palpation=Palpation; percussion=Percussion; auscultation=Auscultation',
    libelle: 'Temps de l\'examen physique',
    aide: 'Les LIBELLÉS affichés pour des codes que la logique lit (« code=Libellé ; code=Libellé »). Seul le libellé se règle : le code est un invariant du logiciel, jamais un réglage, donc changer un libellé ne change aucune décision. Un code inconnu du logiciel est ignoré ; un code oublié garde son libellé d\'attente ; un texte vide ou illisible retombe sur les libellés d\'attente. Se règle par une nouvelle version datée (jamais écrasée). Libellés d\'attente repris du code (patTempsExamen), à valider par la Direction.',
    source: _attente,
    branche: true,
    appliquePar: 'pat_fiche.dart',
  ),
];
