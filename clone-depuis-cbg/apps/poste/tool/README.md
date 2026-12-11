# Générateur du jeu de démonstration Nassiera Too

> **10/12/2026 — LE JEU LIVRÉ DE CNT A SON PROPRE GÉNÉRATEUR : `tool/generer_jeu_cnt.dart`** (base figée `tool/jeu_cnt/base/`, décisions du 10/12/2026,
> données de démonstration fictives ; voir `tool/jeu_cnt/LISEZ-MOI.md`). Le générateur décrit ci-dessous reste celui de l'autre installation : on ne le lance
> toujours pas vers `assets/donnees/jeu`.

> **AVERTISSEMENT (08/12/2026) — NE PAS LANCER CE GÉNÉRATEUR VERS LE JEU LIVRÉ DE CE DÉPÔT.** Le jeu livré de la Clinique Nassiera Too
> (`assets/donnees/jeu/`, 175 fichiers) est **MAINTENU** : il porte sa propre grille tarifaire (versions et prix de départ), son plan comptable
> (112 comptes), ses banques, ses produits et ses rôles ; il ne sort PAS de ce générateur (164 fichiers sur 175 diffèrent de sa sortie). Le lancer
> sans `JEU_SORTIE` l'a écrasé le 08/12/2026 (restauré depuis la sauvegarde, voir `docs/prd/DECISIONS-2026-11-21.md`). Le générateur refuse
> désormais d'écrire dans `assets/donnees/jeu` quand la fiche d'identité qui s'y trouve diffère de celle qu'il engendre (refus
> `GENERATEUR_AUTRE_INSTALLATION`). Pour comparer, écrire ailleurs : `JEU_SORTIE=<dossier hors du dépôt>`. Toute modification du jeu livré se
> fait par des retouches ciblées des fichiers JSON.

Décision J12 de la Direction (08/11/2026), écrite pour le jeu de DÉMONSTRATION : ce générateur engendre, de façon déterministe, un jeu de démonstration
(175 fichiers JSON). Dans ce dépôt, ce n'est PAS le jeu livré (voir l'avertissement ci-dessus) : sa sortie ne sert qu'aux essais et aux comparaisons.

## Commande (depuis `apps/poste`)

```
JEU_SORTIE=<dossier hors du dépôt> flutter test tool/generer_jeu_baguidi.dart
```

Elle tourne sous Flutter et non sous `dart run` : le magasin du poste importe `package:flutter` (donc `dart:ui`). Dans ce dépôt, `JEU_SORTIE` est
OBLIGATOIRE en pratique : sans lui, la sortie visée est `assets/donnees/jeu` et le générateur refuse (`GENERATEUR_AUTRE_INSTALLATION`). Le test
`test/generer_jeu_baguidi_test.dart` prouve le déterminisme (deux exécutions, mêmes octets), la conservation des 175 noms de fichier, l'absence de champ
nul, et que chaque fichier du jeu livré existe et se lit comme du JSON ; il ne compare PAS le jeu livré à la sortie du générateur. Ne jamais
« relancer la commande » pour mettre le jeu livré à jour.

## Architecture

- `generer_jeu_baguidi.dart` : point d'entrée et liste ORDONNÉE des étapes (socle, personnes, clinique, rh_paie, stock_finance).
- `jeu_baguidi/contexte.dart` : le `Contexte` (magasin en mémoire, tirage seedé Mulberry32 graine 20261108 avec un flux par étape `tirageDe('nom')`,
  horloge fixe 07/11/2026 12:00, fenêtre 01/08 au 07/11/2026, `remplacer` / `ajouter` / `reference`) et l'écriture des fichiers (une fiche par ligne,
  aucun champ nul, `[]` pour une collection vide, journal d'audit livré vide).
- `jeu_baguidi/socle.dart` : référentiels (plan comptable, actes et tarifs, assureurs, entreprises, secteurs, postes, calendrier fiscal).
- `jeu_baguidi/personnes.dart` : personnel, comptes, soignants, vacataires fictifs.
- `jeu_baguidi/specialites.dart` : les quatorze fiches de `specialites` (données du domaine, `specFichesDeBase`), la fiche d'aptitude comme pièce TPC15, les conventions de
  visites des entreprises fictives, et le champ `specialite` posé sur les consultations de démonstration qui en relèvent (aucune consultation créée).
- `jeu_baguidi/module_clinique.dart`, `module_rh_paie.dart`, `module_stock_finance.dart` : un fichier par sous-lot, déjà branchés, vides.
  Chaque sous-lot ne modifie QUE son fichier (et peut en ajouter d'autres à côté). L'ordre d'exécution est celui des dépendances : la clinique produit
  les patients, le stock et la finance lisent tout ce qui précède.

## Règles pour les sous-lots

- Toute écriture métier passe par les moteurs de `packages/domaine` (facture, encaissement, avoir, écriture) : RG-03 et RG-10 tiennent par construction.
- Aucun `DateTime.now()`, aucun `dart:math` : `Contexte.maintenant` et `ctx.tirageDe('votre_etape')`.
- `ctx.reference(nom)` lit le jeu de référence de la clinique d'origine, PSEUDONYMISÉ : à n'employer que pour du générique (catalogues), jamais pour
  des personnes. `node tools/baguidi/controle-identite.mjs` refuse tout nom d'origine et tout pseudonyme de test dans le jeu livré.
- Aucun numéro de téléphone ou d'urgence inventé, aucun mot de passe, aucune empreinte.

## Mots de passe

Les neuf comptes (`admin@cnt-clinique.bj`, `m-001@cnt-clinique.bj` à `m-008@…`) sont ACTIFS et SANS secret. Le haché d'un mot de passe vit dans la
collection technique `identifiants`, jamais livrée. Un compte sans haché n'ouvre pas de session (état « mot de passe à définir »).
- Administrateur : à la première mise en service, le poste lui tire un mot de passe provisoire aléatoire, affiché une fois à l'écran de connexion, avec
  changement obligatoire (`ServiceIdentifiants.amorcerAdministrateur`).
- Les huit autres : l'administrateur ouvre « Utilisateurs » (m14), action « Définir le mot de passe » (« Générer un mot de passe provisoire », case
  « changement obligatoire à la première connexion » cochée par défaut).

## Fichiers de données

`donnees/plan-comptable-syscohada-revise.csv` : plan SYSCOHADA révisé (1 332 comptes, colonnes `Code;Libellé`), norme publique.
`test/fixtures/jeu_reference/` : copie pseudonymisée du jeu d'origine, jeu de TEST (`Magasin.dossierJeuDeTest`) et source des référentiels génériques.
