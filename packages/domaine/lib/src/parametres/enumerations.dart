/// LES ÉNUMÉRATIONS STRUCTURELLES (portage de SIGH-CBG, 29/11/2026) : des codes que la LOGIQUE lit pour décider. Un code est un INVARIANT d'algorithme : il vit ICI, dans UNE seule
/// définition nommée, et n'est jamais recopié. Ce que la clinique peut vouloir changer, c'est le LIBELLÉ affiché : il vient du réglage `libelles.*` (voir [ListesReference.correspondance]),
/// daté, jamais écrasé, défaut semé = les libellés d'avant. Changer un libellé ne change jamais une décision ; un code ajouté au réglage mais inconnu d'ici est ignoré.
library;

import 'listes_reference.dart' show EnumCodes;

/// Catégories de produit.
const enumCategoriesProduit = EnumCodes('libelles.m6.categoriesProduit');

/// Types de stock.
const enumTypesStock = EnumCodes('libelles.m6.typesStock');

/// Services demandeurs d'un examen.
const enumServicesDemandeurs = EnumCodes('libelles.m5.servicesDemandeurs');

/// Temps de l'examen physique.
const enumTempsExamen = EnumCodes('libelles.m1.tempsExamen');

/// Toutes les énumérations structurelles (le test de concordance les parcourt).
const enumerationsStructurelles = <EnumCodes>[
  enumCategoriesProduit,
  enumTypesStock,
  enumServicesDemandeurs,
  enumTempsExamen,
];
