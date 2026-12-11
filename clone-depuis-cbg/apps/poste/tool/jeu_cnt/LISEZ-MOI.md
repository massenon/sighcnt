# Jeu de démonstration de CNT : le générateur

Décision de l'utilisateur du 10/12/2026 (A-FAIRE, GEN-JEU-1012). Le jeu livré de CNT (`apps/poste/assets/donnees/jeu/`, 175 fichiers) sort désormais
de son PROPRE générateur, déterministe. Le générateur de l'autre installation (`tool/generer_jeu_baguidi.dart`) porte une autre identité : on ne le lance
JAMAIS vers ce jeu (il refuse d'ailleurs : `GENERATEUR_AUTRE_INSTALLATION`).

## Commande (depuis `apps/poste`, une seule commande flutter à la fois sur la machine)

```
flutter test tool/generer_jeu_cnt.dart                       # écrit assets/donnees/jeu/
JEU_SORTIE=<dossier hors du dépôt> flutter test tool/generer_jeu_cnt.dart   # pour comparer
```

Avant de régénérer le jeu livré : copier l'ancien jeu avec `cp -n` dans une quarantaine datée (hors du dépôt). Après : régénérer les classeurs
(`SIGH_EXPORT_SORTIE=../../docs/donnees-livrees flutter test tool/exporter_jeu_xlsx.dart`, après une copie `cp -n` des anciens).

## Ce qu'il fait

1. Il lit la BASE : `tool/jeu_cnt/base/`, copie figée du jeu livré de CNT au 10/12/2026 (identité, référentiels, organigramme, plan comptable de
   112 comptes, rôles et droits, tarifs, produits, assureurs de la clinique). Il refuse une base dont la fiche d'identité ne porte pas le sigle « CNT ».
2. `jeu_cnt/ajouts_1012.dart` : les décisions du 10/12/2026, de façon idempotente :
   - organigramme : un seul poste « Médecins Généralistes » (PST011, rôle `medecin`), effectif 3 ; le doublon « Médecin Généraliste » (PST017) n'y est pas ;
   - plan comptable : 401100 (fournisseur de la sous-traitance du laboratoire), 706110 (accouchements), 706120 (CPN, CPoN, PF), 706130 (hospitalisation et
     suites de couches) ; un compte déjà au plan n'est pas réécrit ;
   - droits par défaut : `stock` → module Assurances (M9, voir et modifier) ; `laborantin` → « Banque de sang » et « Donneurs & transfusions » (voir et
     modifier, sans archivage).
3. `jeu_cnt/demo_cnt.dart` : quelques fiches FICTIVES pour les écrans récents : 6 patients « DÉMO », 3 grossesses (CPN) et un suivi, 2 accouchements
   (voie basse, césarienne) et leurs 2 naissances, 1 fiche SONU (préremplie par la règle du domaine pour la césarienne), 1 CPoN, 1 planification familiale
   (rendez-vous calculé par la règle du domaine), 2 soins, 2 demandes d'analyses, 1 demande d'imagerie, 1 check-liste et 1 compte rendu opératoire,
   2 donneurs et 3 poches de sang, 1 bon d'expression de besoins (pharmacie), 1 fournisseur fictif et 1 bon de commande, 1 facture pro-forma non réglée.
   Rien n'est ajouté à une collection qui porte déjà des fiches dans la base.
4. Il écrit : un fichier inchangé ressort OCTET POUR OCTET ; un fichier changé ressort une fiche par ligne, sans champ nul.

Deux exécutions produisent les mêmes octets (vérifié le 10/12/2026 : deux sorties identiques, et identiques au jeu écrit).

## Numérotation

Tous les numéros sortent des séries du domaine (`numeroFormate`) : codes patients `CNT/001/26`, accouchements `A/001/26`, naissances `N/0001/26` et N° d'ordre
`N/1/2026` (format de la clinique `N/{n}/{aaaa}`), SONU `SONU-0001`, CPN `CPN-0001`, demandes `LAB-00001`, `IME-00001`, donneurs `DON-0001`, bons
`BEB-2026-0001` et `BC-2026-0001`, facture `FN-2026-00001`.

## Ce qu'il ne fait JAMAIS

- Aucune donnée réelle : rien des extraits de patients, des exports de la clinique ni de la liste privée du personnel ; noms marqués « DÉMO », numéros
  non composables (`00 00 00 00 0n`), soignants « de démonstration » sans nom. Les patients fictifs ne sont pas assurés : aucun assureur ne s'attache à
  une personne fictive (les assureurs du référentiel de la clinique restent tels quels dans la base).
- Aucun tarif inventé : un prix vient du référentiel de la base (actes, analyses, produits).
- Aucun compte d'agent, aucun mot de passe, aucune empreinte : les comptes ne sont pas dans le jeu.
- Il ne touche pas aux fixtures des tests (`test/fixtures/jeu_reference`).

## Faire évoluer

Une décision qui change le jeu livré s'écrit comme une étape (ou un ajout à `ajouts_1012.dart`) puis on régénère. La base ne se modifie pas à la main ;
si elle doit changer (nouvelle copie du jeu de la clinique), la remplacer d'un bloc et le dire ici, avec la date.
