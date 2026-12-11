# Dossier de présentation, spécimens des pièces imprimées du poste

Ce dossier réunit **un spécimen de chaque document imprimable produit par le poste Flutter SIGH-CNT** de la **CLINIQUE NASSIERA TOO SARL** (Natitingou) : factures, ticket de caisse, reçus, ordonnance,
bulletins d’analyses, comptes rendus, certificats, bons de commande, de livraison, de sortie et de transfert, bulletins de paie, états comptables, états de stock, badge, états d’imagerie, rapports de la
Direction… Il sert à **montrer le papier** (à une réunion, à un auditeur, à l’imprimeur) sans ouvrir le logiciel.

Il complète, sans le remplacer, le dossier `presentation/` voisin, qui montre les états de la **maquette** (`prototype_html/`) : ici ce sont les PDF que **produit le poste de la cible**, par son propre
gabarit d’impression (`apps/poste/lib/impression`).

> **Ce sont des spécimens de démonstration.** Toutes les données viennent du **jeu de démonstration livré** avec le poste (`apps/poste/assets/donnees/jeu`) ; ce qu’il ne porte pas est dit plus bas.
> Aucun de ces documents n’a de valeur : une mention diagonale **« SPÉCIMEN · DONNÉES FICTIVES »** est apposée sur chaque page **après coup** (`tool/specimens/tamponner.py`), le gabarit d’impression du
> logiciel n’est pas modifié pour cela, et les vraies pièces n’ont pas cette mention.

{{CHIFFRES}}

## Ce que montrent les spécimens

Chaque pièce A4 reprend le **papier à en-tête** de la clinique, produit par le même gabarit que celui du poste (mesuré sur les PDF) :

- **en-tête** (première page seulement) : logo, dénomination, BP, téléphones, autorisation d’ouverture, **IFU**, **RCCM**, e-mail et devise « Votre santé, notre raison de vivre » ; l’identité est celle **en
  force à la date de la pièce** (depuis la correction du 11/12/2026, les deux versions datées de l’identité portent le même RCCM RB/NAT/2016-B-268 : une pièce porte ce RCCM quelle que soit sa date) ;
- le **titre** de la pièce et son sous-titre, le **cartouche** d’identification, le **tableau**, le lieu et la date (« Fait à Natitingou, le … »), les **signatures** ;
- le **pied normalisé** : dénomination, RCCM, IFU, utilisateur ayant édité, date et heure, référence `CNT-AAAAMMJJ-NNNN`, pagination « Page n / N », « Édité depuis le SIGH-CNT ».

Deux gabarits sortent de ce modèle : le **ticket de caisse 80 mm** (rouleau, bloc MECeF) et le **badge CR80** (carte 85,6 × 54 mm, recto puis verso, sans IFU ni RCCM).

L’outil joue le poste au **20/11/2026 à midi** (horloge simulée) : la date d’édition et le jour de référence des états sont ceux-là ; les pièces du jeu gardent leur propre date. La session simulée est
celle d’un **rôle** (réception, caissier, médecin…), d’où « Document généré par Caissier » dans certains pieds : ce n’est pas le nom d’un agent.

## Index par module

Le tableau de **couverture** complet (écran source, rôle, pages, particularités, documents non produits et pourquoi) est dans **[INDEX.md](INDEX.md)**. Les titres y sont écrits avec des deux-points là où
le document imprimé porte un tiret ; le nom de fichier est celui du titre. Les impressions de lignes cochées d’un tableau sans titre propre forment un seul spécimen (`transverse/`), les écrans concernés sont
listés en bas d’`INDEX.md`.

{{INDEX_PAR_MODULE}}

## Ce qui est bâti pour le spécimen (le jeu livré n'en porte pas)

Le jeu de démonstration laisse plusieurs registres vides. Pour ne pas se priver de leurs pièces, l’outil les montre à partir d’une **fiche d’exemple fictive**, bâtie sur un patient ou un agent du jeu
dans un magasin éphémère (rien n’est écrit au jeu livré) :

- **fiche d’exemple inscrite au registre, puis pièce éditée depuis l’écran** : déclaration de décès, fiche de planification familiale, fiche d’urgence SONUB/SONUC, fiche d’intervention d’ambulance,
  compte rendu de réunion, fiche de référence, rapport médical, fiche de courrier, fiche documentaire (GED), ordre de mission, reçu de participation, badge et planche de badges ;
- **fiche d’exemple inscrite au registre des avoirs, puis pièce éditée depuis l’écran** : avoir sur facture normalisée ; **fiche d’inventaire** d’exemple (trois produits du jeu, écart nul) : état d’inventaire ;
- **pièce produite par sa fabrique d’impression sur une fiche d’exemple** : facture d’avoir, attestation de remboursement et avis d’annulation, bon de sortie de stock (dispensation), décharge de sortie
  contre avis médical, bon de pansement ;
- **enregistrement par le moteur de l’écran, comme le bouton « Enregistrer »** : la visite de médecine du travail et sa **fiche d’aptitude**, la consultation de cardiologie (compte rendu) ;
- **pièce produite par sa fabrique sur une fiche du jeu** (rien de bâti) : facture, facture pro-forma, reçu détaillé, engagement de paiement, ticket de caisse 80 mm, facture normalisée MECeF,
  ordonnance, dossier de consultation, dossier complet du patient, procès-verbal de réception des réactifs.

Les noms de personnes qui paraissent dans ces fiches d’exemple sont ceux d’agents du jeu, lus au jeu ; les numéros, dates et motifs sont fictifs.

## Documents non produits

{{NB_NON_PRODUITS}} documents (ou familles de documents) n’ont pas de spécimen propre ; chacun est listé avec sa raison dans [INDEX.md](INDEX.md#documents-non-produits-et-pourquoi). Rien n’est passé
sous silence : le fichier `couverture.json` garde en outre les avertissements de l’outil.

## Comment le régénérer

Depuis `apps/poste` (Flutter installé) :

```bash
rm -rf ../../presentation/poste
SIGH_SPECIMENS=1 SIGH_SPECIMENS_SORTIE=../../presentation/poste TZ=UTC \
  flutter test --no-pub tool/specimens/generer_specimens_test.dart   # 40 à 60 minutes : ouvre ~410 écrans
python3 tool/specimens/finaliser.py ../../presentation/poste         # mention SPÉCIMEN, INDEX.md, README.md (PyMuPDF requis)
python3 tool/specimens/controler.py ../../presentation/poste         # identité de CNT présente, aucune trace de l’autre clinique, PDF lisibles
```

Ne jamais effacer `presentation/` entier : le reste du dossier vient de la maquette. Sans la variable `SIGH_SPECIMENS=1`, l’outil est **ignoré** (il ne tourne jamais dans la suite normale).
`SIGH_SPECIMENS_ECRANS` et `SIGH_SPECIMENS_RECETTES` limitent le rejeu à des préfixes d’écrans ou de pièces. Le principe et les pièges sont décrits dans `apps/poste/tool/specimens/README.md`.
