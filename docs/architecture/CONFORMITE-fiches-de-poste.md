# Conformité : fiches de poste (description de poste)

Sources lues page par page (scans CamScanner sans couche texte, rendus en images) : `D:\PAEB\clinique_nassieratoo\newinfos\description_de_poste_1.pdf` (3 pages, « DIRECTRICE ADMINISTRATIVE (DA) », archivage 245, élaboration 01/12/2023) et `description_de_poste.pdf` (3 pages, « INFIRMIER GENERAL (IG) », archivage 213/10/CNT/DA/2023, élaboration 26/10/2023). Copies dans `docs/`. Organigramme : `docs/organigramme_nassiera_too.jpeg` (16 postes).

Lecture : toutes les pages sont lisibles. Deux réserves de lecture : la page 3 du document DA porte des traces de la page précédente en filigrane (texte de la page 2 vu par transparence), ignorées ; la mission 4 du document DA n'apparaît nulle part (la numérotation passe de 3 à 5).

## Le modèle papier (les deux documents ont la même trame)

| Rubrique du modèle | Création (formulaire) | Modification | Impression | Preuve |
|---|---|---|---|---|
| En-tête officiel de la clinique (logo, dénomination, BP, téléphones, autorisation, IFU, RCCM, e-mail) | sans objet | sans objet | Conforme : en-tête unique de la pièce, identité lue en base à la date de la pièce, jamais écrite dans la fiche | `matImprimer` / `PieceA4` (identité versionnée) |
| Titre « DESCRIPTION DE POSTE » | sans objet | sans objet | Conforme | `m10_test` impression |
| I- IDENTIFICATION DU POSTE : ELABORATION, MISE A JOUR, INTITULE DU POSTE, NUMERO D'ARCHIVAGE | Conforme : mêmes rubriques, même ordre (le formulaire d'avant commençait par l'intitulé) | Conforme (reprise de la fiche) | Conforme : grille bordée à quatre cellules, intitulé en majuscules et en gras | `m10_test` création (ordre vertical), impression IG et DA |
| STRUCTURE DE RATTACHEMENT, NIVEAU HIERARCHIQUE (N, N+1, N-1), STATUT DU TITULAIRE | Conforme (champs `rattachement`, `niveauN`, `niveauSup`, `niveauInf`, `statut`) | Conforme | Conforme : trois colonnes dont la centrale à trois sous-cellules N, N+1, N-1 | idem |
| TEXTES REGLEMENTAIRES LIES AU POSTE (liste à tirets) | Conforme (éditeur riche, une ligne par texte) | Conforme | Conforme : liste à tirets | `fdpLignes`, `m10_test` |
| Résumé succinct du poste | Conforme | Conforme | Conforme | idem |
| II- MISSIONS, ACTIVITES ET TACHES : colonnes MISSIONS, ACTIVITES ET TACHES, RESULTATS ATTENDUS | Nouveau : un champ « Missions, activités et résultats attendus » (une ligne par élément : `Mission n : …`, `Activité n : …`, `Résultat attendu : …`), relu en missions structurées ; refus nommé d'une ligne hors modèle | Conforme : le formulaire reprend les missions et les réenregistre sans perte, numéros du document compris | Conforme : une grille par mission à trois cellules (mission, activités numérotées, résultats attendus en cellule fusionnée) | tests domaine (aller-retour, 6 refus nommés), `m10_test` création et modification |
| Numérotation des missions et des activités | Les numéros saisis se gardent ; sans numéro, ils se suivent | idem | Numéros du DOCUMENT imprimés tels quels | `fdpNumerosActivites` (IG : deux « 8 », 17 à 19 sautés ; DA : 29 et 30 en double, 28 après 29, missions 1, 2, 3, 5, 6) |
| III- 1 RELATIONS FONCTIONNELLES : AU PLAN INTERNE (POSTE ET ENTITES, MOYENS DE CONTACT), AU PLAN EXTERNE (ENTITES, MOYENS DE CONTACT) | Conforme : quatre champs (`relationsInternes`, `contactsInternes`, `relationsExternes`, `contactsExternes`) | Conforme | Conforme : tableau à quatre colonnes | `m10_test` |
| III- 2 ENVIRONNEMENT ET MOYENS DE TRAVAIL (lieux à gauche, moyens à droite) | Conforme : `environnementLieux` ajouté à `environnement` | Conforme | Conforme : deux cellules | idem |
| IV- COMPETENCES ET QUALIFICATIONS REQUISES : DIPLOMES ATTENDUS, COMPETENCES TECHNIQUES (SAVOIR-FAIRE), SAVOIR-ETRE | Conforme | Conforme | Conforme : trois colonnes | idem |
| Pied « Page n sur 3 » | sans objet | sans objet | Remplacé par le pied normalisé de la clinique (pagination, date, utilisateur, identifiant), règle d'impression du dépôt | `PieceA4` |
| Signatures | sans objet | sans objet | Aucune : le modèle papier n'en porte pas. L'ancienne impression ajoutait « Le titulaire du poste » et « La Direction » : retirées | `m10_test` (aucun « Signature ») |

Écarts assumés avec le papier, à valider si la Direction les veut autrement : (1) la colonne de résultats s'intitule « RESULTATS ATTENDUS » (document DA) ; le document IG dit « RESULTATS ATTENDUS ET INDICATEURS DE PERFORMANCES » ; (2) les résultats attendus sont rangés par mission entière (cellule fusionnée), alors que le papier les groupe parfois par paquets d'activités d'une mission (DA, mission 1 : un groupe en page 1, un autre en page 2) ; (3) les filets horizontaux entre deux activités d'une même mission ne sont pas tracés (les activités sont des lignes d'une même cellule) ; (4) le titre « ENVIRRONNEMENT » du papier est écrit « ENVIRONNEMENT » ; (5) coquilles évidentes corrigées dans les textes relevés : « compatibilité » pour « comptabilité » (activité 17 du DA), « ourriers » pour « courriers », « attributs » (« leur attributs »), « planing » pour « planning ».

## Les fiches livrées (jeu livré `apps/poste/assets/donnees/jeu/fichesPoste.json` et jeu sobre `apps/poste/test/fixtures/jeu_sobre/fichesPoste.json`)

Engendrées par `node build/gen-jeu-collection.js --ecran=m10-fiches-poste --module=m10-rh.js fichesPoste` (puis `SIGH_JEU=sobre` pour le jeu sobre) depuis `prototype_html/assets/js/modules/m10-rh.js` (`documentees()`), vecteur `packages/domaine/test/vecteurs/rh.json` (section `fichesPoste`) régénéré par `build/vecteurs-rh.js`.

| Fiche | État | Contenu |
|---|---|---|
| Infirmier Général (IG) | Rédigée, relevée sur `description_de_poste.pdf` | 5 missions, 22 activités (numéros du document), 9 résultats attendus, relations, environnement, compétences, textes réglementaires |
| Assistant(e) de Direction (document intitulé « DIRECTRICE ADMINISTRATIVE (DA) ») | Rédigée, relevée sur `description_de_poste_1.pdf` | 5 missions (1, 2, 3, 5, 6 ; la 6 sans activité), 35 activités (numéros du document), 13 résultats attendus ; rubriques 245, 01/12/2023, N Décideur, N+1 DM, N-1 DAF, Bac G2 et licence en comptabilité |
| 26 autres postes | « À rédiger » : toutes les rubriques vides, affichées et imprimées « À renseigner » | Aucune mission, compétence ni relation inventée (test) |

Avant ce lot, la fiche du DA omettait la mission 5 « Responsabilités managériales » (activités 30 à 33) et la mission 6, fusionnait des activités et ne gardait aucun numéro ; le texte était paraphrasé et non relevé. Les « à préciser par la Direction » du savoir-faire, du savoir-être et des diplômes étaient une invention de placeholder : le document les donne, ils sont repris.

## Couverture de l'organigramme (16 postes)

Chaque fiche porte `posteId` (poste de l'organigramme, `postes.json`) ; `fdpPostesSansFiche` retourne les postes sans fiche active : liste VIDE sur le jeu livré (test). Correspondances décidées à la graine (table `posteDe` de la maquette, à valider) : Directrice Administrative (PST002) a la fiche « Directrice de l'Administration et des Finances » ; Assistant comptable (PST004) a la fiche « Assistant(e) de Direction » (le rôle technique `assistant_comptable` est l'Assistant de Direction, arbitrage de la Direction) ; Laborantins (PST013) ont les fiches « Biologiste médical » ; les chefs de service partagent le poste de leurs agents ; Infirmier Général, Surveillant et Infirmières relèvent des Infirmiers (PST014).

## À décider par la Direction (rien n'a été tranché ici)

1. Le document remis sous le titre « DIRECTRICE ADMINISTRATIVE (DA) » décrit en réalité l'adjoint de la DA (mission 2 « assister la DA », activité 28 « assurer l'intérim de la DA »). L'arbitrage antérieur est conservé : fiche « Assistant(e) de Direction », anomalie affichée. La fiche de la Directrice Administrative elle-même reste « À rédiger » : aucun document ne la décrit.
2. « Caissière » n'est pas un poste de l'organigramme : sa fiche à rédiger n'est rattachée à aucun poste (`posteId` absent), elle reste visible.
3. Postes à rédiger (aucun document source) : Chauffeur Coursier, Agent d'Entretien (et chef de service), Agent de Sécurité (et chef de service), Gestionnaire de Stock, Secrétaire Médical(e) (et chef de service), Caissière, Dispensatrice, Caissière-Dispensatrice, Aide-soignante (et chef de service), Sage-femme, Infirmier(ère), Infirmière, Infirmier, Surveillant, Biologiste médical (et chef de service), Échographiste, Médecin Généraliste, Comptable, Directrice de l'Administration et des Finances, Directeur Médical.
4. Mission 4 du document DA absente et activités 17 à 19 du document IG absentes : documents incomplets ou numérotation fautive, à confirmer auprès de leur auteur.

## Vérifié et non vérifié

Vérifié : `dart test test/fiche_poste_test.dart` (14 tests, rouge sur trois mutations puis vert, fichier restauré par SHA-256), `test/rha_regles_test.dart` (comptes mis à jour : 10 missions, 22 résultats attendus ; trois tests de primes échouent pour une cause étrangère, la grille de primes modifiée par un autre chantier). Le détail des tests du poste est dans le rapport de lot.

Non vérifié : rendu réel du PDF sur papier A4 d'une mission très longue (une grille de mission ne se coupe pas entre deux pages ; la plus longue, 18 activités, tient dans la page), impression physique, Windows. La maquette porte les nouvelles rubriques du formulaire, le jeu et le numéro du document à l'impression, mais pas l'éditeur de missions (le poste seul l'a) ; `VERSION` du schéma de la maquette inchangée (champs facultatifs ajoutés à une collection amorcée par son écran, aucune migration).
