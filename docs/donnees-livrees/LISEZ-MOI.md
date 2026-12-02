# Données livrées en classeurs xlsx (SIGH-CNT)

Export du 29/11/2026 des données du jeu de la CLINIQUE NASSIERA TOO SARL (fictives ou pseudonymisées). Un build sans jeu ne les contient pas : on les recharge ici, par l'écran d'import quand il existe, ou à l'écran de saisie.

Régénération déterministe (mêmes données, mêmes octets), depuis `apps/poste` :

```
TZ=UTC SIGH_EXPORT_SORTIE=../../docs/donnees-livrees flutter test tool/exporter_jeu_xlsx.dart
```

Chaque classeur a une feuille « Données » (en-têtes en ligne 1) et une feuille « Notice » (comment recharger). Les classeurs `import-*` ont les en-têtes exacts du modèle de l'écran « Importation de données ».
Les prix absents du jeu restent vides : prix non assuré, prix assuré et date d'effet sont obligatoires à l'import et se remplissent avant.

| Classeur | Domaine | Lignes | Format | Pour recharger |
|---|---|---:|---|---|
| `ambulances.xlsx` | Répertoire des ambulances et structures partenaires | 5 | propre | Écran « Répertoire des ambulances », fiche par fiche. Numéros fictifs. |
| `analyses-variables-resultats.xlsx` | Variables de résultat des examens (unités, bornes, décimales) | 163 | propre | Écran « Catalogue des analyses » (variables d’un examen), fiche par fiche. |
| `banques.xlsx` | Banques | 4 | propre | Écran « Banques », fiche par fiche. |
| `bareme-sanctions-ns.xlsx` | Barème des points de sanction | 4 | propre | Écran des évaluations : critères, version datée, motif. |
| `catalogue-tarifaire.xlsx` | Catalogue tarifaire (codes de grille, famille, assurabilité) | 148 | propre | Écran « Catalogue tarifaire » : pas d’import, à saisir fiche par fiche. |
| `identite-legale.xlsx` | Identité légale de la clinique (versions datées) | 2 | propre | Écran « Identité et papier à en-tête » : version datée. |
| `imageries-variables-resultats.xlsx` | Variables de compte rendu d’imagerie | 280 | propre | Écran « Catalogue d’imagerie » (rubriques et variables d’un examen), fiche par fiche. |
| `import-analyses-modele.xlsx` | Importation du modèle des analyses | 70 | import imp-analyses | Importation de données › « Importation du modèle des analyses » (écran imp-analyses) : choisir ce classeur, la feuille « Données » est lue. Jeu non supporté au poste : saisie fiche par fiche. |
| `import-assureurs.xlsx` | Importation des compagnies d’assurance | 13 | import imp-assureurs | Importation de données › « Importation des compagnies d’assurance » (écran imp-assureurs) : choisir ce classeur, la feuille « Données » est lue. |
| `import-catalogue-imagerie.xlsx` | Importation du catalogue de l’imagerie | 24 | import imp-catalogue-imagerie | Importation de données › « Importation du catalogue de l’imagerie » (écran imp-catalogue-imagerie) : choisir ce classeur, la feuille « Données » est lue. |
| `import-centres-couts.xlsx` | Importation des centres de coûts | 7 | import imp-centres-couts | Importation de données › « Importation des centres de coûts » (écran imp-centres-couts) : choisir ce classeur, la feuille « Données » est lue. |
| `import-emplacements.xlsx` | Importation des emplacements de rangement | 24 | import imp-emplacements | Importation de données › « Importation des emplacements de rangement » (écran imp-emplacements) : choisir ce classeur, la feuille « Données » est lue. |
| `import-fournisseurs.xlsx` | Importation des fournisseurs | 6 | import imp-fournisseurs | Importation de données › « Importation des fournisseurs » (écran imp-fournisseurs) : choisir ce classeur, la feuille « Données » est lue. |
| `import-natures-facture.xlsx` | Importation des natures de facture | 14 | import imp-natures-facture | Importation de données › « Importation des natures de facture » (écran imp-natures-facture) : choisir ce classeur, la feuille « Données » est lue. |
| `import-plan-comptable.xlsx` | Importation du plan comptable | 112 | import imp-plan-comptable | Importation de données › « Importation du plan comptable » (écran imp-plan-comptable) : choisir ce classeur, la feuille « Données » est lue. |
| `import-produits-referentiel.xlsx` | Importation du référentiel produits | 184 | import imp-produits-referentiel | Importation de données › « Importation du référentiel produits » (écran imp-produits-referentiel) : choisir ce classeur, la feuille « Données » est lue. |
| `import-souscripteurs.xlsx` | Importation des souscripteurs | 9 | import imp-souscripteurs | Importation de données › « Importation des souscripteurs » (écran imp-souscripteurs) : choisir ce classeur, la feuille « Données » est lue. |
| `import-tarifs.xlsx` | Importation des tarifs et prix | 202 | import imp-actes | Importation de données › « Importation des tarifs et prix » (écran imp-actes) : choisir ce classeur, la feuille « Données » est lue. |
| `import-tarifs-produits.xlsx` | Importation des prix d’achat | 202 | import imp-tarifs-produits | Importation de données › « Importation des prix d’achat » (écran imp-tarifs-produits) : choisir ce classeur, la feuille « Données » est lue. |
| `import-unites-labo.xlsx` | Importation des unités de mesure | 23 | import imp-unites-labo | Importation de données › « Importation des unités de mesure » (écran imp-unites-labo) : choisir ce classeur, la feuille « Données » est lue. |
| `materiel-parc-technique.xlsx` | Parc technique et maintenance | 18 | propre | Écran « Parc technique & maintenance », fiche par fiche. |
| `modalites-versement.xlsx` | Types, modalités et opérateurs de versement | 8 | propre | Écran « Modalités de versement » (geste réservé), fiche par fiche. |
| `objectifs-pilotage.xlsx` | Objectifs chiffrés du pilotage (à valider) | 8 | propre | Écran des objectifs de pilotage : arrêt par un rôle habilité, motif si le chiffre change. |
| `pathologies.xlsx` | Pathologies (liste de codage) | 55 | propre | Écran « Pathologies », fiche par fiche (liste à valider par un professionnel). |
| `postes-organigramme.xlsx` | Postes de l’organigramme | 16 | propre | Écran « Organigramme », fiche par fiche. |
| `primes-grille.xlsx` | Grille des primes (montants par fonction) | 11 | propre | Écran « Primes » : version datée, motif. |
| `regimes-travail.xlsx` | Régimes de travail | 8 | propre | Écran « Régimes de travail », fiche par fiche. |
| `secteurs.xlsx` | Secteurs de la clinique | 14 | propre | Écran « Secteurs » (configuration), fiche par fiche. |
| `tarifs-prestations-complet.xlsx` | Toutes les prestations tarifées, tous champs | 202 | propre | Vue complète sans perte, pour contrôle ; le rechargement passe par les classeurs au format d’import. |
| `types-pieces-certifiantes.xlsx` | Types de pièces certifiantes | 14 | propre | Écran « Types de pièces » (configuration), fiche par fiche. |

Total : 30 classeurs, 1850 lignes.

Ne sont pas exportées : les collections d'activité (patients, factures, consultations, mouvements, écritures, journaux), qui sont des données de la clinique et non de la configuration.
