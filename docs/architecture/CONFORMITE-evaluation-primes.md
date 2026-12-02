# Conformité : évaluation du rendement, barème NS 131, primes NS 132

Documents sources lus (images, 29/11/2026), `D:\PAEB\clinique_nassieratoo\docs\` :

- `exemple_fiche_evaluation_mois.pdf` (2 pages : la fiche d'évaluation du mois de juillet 2026, puis la note de service NS 132) ;
- `fiche_crtitere_evaluation.jpeg` (même fiche d'évaluation, image seule) ;
- `fiche_crtitere_evaluation_advanced.jpeg` (note de service NS 131/07/DM/DA/CNT/2026 du 13/07/2026, critères et sanctions) ;
- `notes_de_services.jpeg` (note de service NS 132/07/DM/DA/CNT/2026 du 13/07/2026, primes diverses).

Règle suivie (CLAUDE.md règle 6, Direction 09/11/2026) : tout chiffre (pourcentage, montant de prime) est en base avec un défaut semé, modifiable à l'écran, daté ; aucun n'est écrit dans le code.

## 1. Fiche d'évaluation du mois (`m10-evaluations`, impression `imprimerFiche`)

| Rubrique du modèle papier | État | Preuve |
|---|---|---|
| Titre « Fiche d'Évaluation du mois de JUILLET 2026 » | Conforme (période en majuscules) | `apps/poste/test/m10_evaluations_test.dart` (« Imprimer la fiche ») |
| « Nom et prénoms : » | Conforme | idem |
| « Numéro matricule, Ancienneté : N ans M mois, Catégorie / Échelon » | Conforme ; l'ancienneté est celle du MOIS DE LA FICHE (le 28 de la période, comme la paie), plus celle du jour | idem, `rhbMoisDePeriode` |
| Colonnes « N° », « Éléments d'évaluation », « 1) Résultat 2) Sanction 3) Prélèvement » | Conforme, dans un seul tableau bordé (`BlocFormulaire`) | idem |
| Quatre éléments 01 Ponctualité et assiduité, 02 Exécution des tâches, 03 Attitude envers les patients, 04 Respect de la hiérarchie | Conforme, lus au barème en base | idem |
| « TOTAL À PRÉLEVER » | Conforme | idem |
| Colonnes « N° », « Éléments de solde » : 01 Salaire de base, 02 Prime d'ancienneté, 03 Prime de garde, 04 Prime de permanence, 05 Prime d'accueil, Autre prime, Salaire brut, Salaire brut restant | Conforme ; « Autre prime » = les forfaits de la grille (hors accueil) dus à l'agent, lus en base à la date de la période, et elle entre dans le brut | idem, `rhbSolde(autrePrime)` |
| « Fait à Natitingou, le … » et « La Directrice Administrative » (signature) | Conforme dans le principe : UNE seule signature (la Direction administrative) ; l'ancienne ligne « L'Évaluateur » et « L'Agent » est retirée ; l'intitulé imprimé est « La Direction » (arbitrage de la Direction du 27/11/2026, la mention du lieu « Natitingou » est écrite dans le gabarit de pièce, pas dans cet écran) | idem |
| En-tête officiel (logo, adresse, autorisation, IFU, RCCM, e-mail) | Fait par le gabarit commun de pièce, identité lue de la configuration | gabarit `PieceA4` |
| Création, édition | Existaient (`Nouvelle évaluation`, `Modifier`), lecture du barème à la date de l'évaluation (`dateBareme`) | tests existants de `m10_evaluations_test.dart` |

À valider : la fiche papier de l'exemple porte « Catégorie/Echelon : E3-1 », « Salaire de base 60000 » et « Prime d'accueil 7000 » ; ce sont des valeurs d'exemple d'un agent, non semées.

## 2. Barème NS 131 (4 éléments, 3 niveaux)

| Élément de la note | Moyenne (1 à 2 fautes) | Faible à mauvaise (3 et plus) | Jeu livré (`baremeNS131`) | Preuve |
|---|---|---|---|---|
| 1 Ponctualité et assiduité (retard, sortie non autorisée, absence au poste, assemblée de bavardage, dormir aux heures de travail, usage de portable) | moins 6 % du salaire brut | moins 10 % | 6 / 10 : conforme | `packages/domaine/test/rhb_regles_test.dart` « LE BARÈME DU JEU EST CELUI DE LA NOTE NS 131 » |
| 2 Exécution des tâches (tâches non exécutées, tâches mal exécutées) | moins 10 % | 15 % | 10 / 15 : conforme | idem |
| 3 Attitudes envers les patients (parler mal au malade, dispute avec malade, insulter ou critiquer le malade, renvoi de malade) | moins 6 % | moins 10 % | 6 / 10 : conforme | idem |
| 4 Respect de la hiérarchie (manque de courtoisie, indiscrétion, manque d'intégrité) | moins 6 % | 10 % | 6 / 10 : conforme | idem |
| Résultat « Bonne » : aucune sanction | 0 | | `bonne: 0` | idem |

Constats et corrections de cette passe :

- Les pourcentages du jeu livré (`apps/poste/assets/donnees/jeu/baremeNS131.json` et la fixture `jeu_sobre`) étaient déjà EXACTS ; seule la source de lecture était en cause.
- Le code portait encore le barème en dur : constante `rhbCriteres` (6/10, 10/15, 6/10, 6/10) et `rhbPrelevement`, repli de `rhbCriteresALaDate`, impression de la note (`imprimerNoteNs131`), valeurs par défaut `5` et `10` du formulaire « Nouveau critère », liste `admCriteresNs131` de l'écran des notes de service. Tout est retiré : sans fiche en base, AUCUN critère et aucun prélèvement ; avant la date d'effet de la note, aucun critère n'est en vigueur (écart voulu avec la maquette, qui répondait par son barème écrit).
- La note de service imprimée (`imprimerNoteNs131`) lit le barème en vigueur en base ; texte repris du modèle (« 1 à 2 : moins X % du salaire brut », « 3 et plus : moins Y % du salaire brut », niveaux « Bonne », « Moyenne (1er niveau de faute) », « Faible à mauvaise (2e niveau de faute) »), sans tiret.
- Modification du barème à l'écran des évaluations : version datée (la version sortante rejoint `historiqueBareme` avec sa période) et MOTIF OBLIGATOIRE (champ « Motif », gardé avec la version et au journal RG-12). Le retrait d'un critère exigeait déjà un motif. Preuve : tests « modifier un critère SANS motif est refusé » et les tests de portée.
- La garde `rien de chiffré en dur` (`rhb_regles_test.dart`) lit les sources et échoue si un pourcentage de sanction ou un montant de prime revient dans le domaine ou dans les écrans.

À décider par la Direction : la « porte du barème » (réglage `baremeModifiable`, fermée par défaut, ouverte depuis « Paramètres système ») reste telle quelle. Tant qu'elle est fermée, la modification du barème est ABSENTE de l'écran des évaluations. Si la Direction veut que « Modifier ce critère » soit toujours offert au profil habilité, il suffit de la laisser ouverte ; ce choix n'a pas été fait ici (arbitrage hérité, non revu).

## 3. Primes NS 132 (grille et historique en base)

Lecture de la note, colonnes AIDE SOIGNANT, CAISSIÈRE, ACCUEIL, INFIRMIER, SAGE-F., TSL (étoile bleue : prime qui varie selon le nombre, `occurrence` ; étoile rouge : prime fixe, `fixe`) :

| Prime | Mode | Montants relevés | Jeu livré (`grillePrimes`) |
|---|---|---|---|
| Permanence | occurrence | 600, 600, 700, 800, 800, 800 | conforme |
| Garde | occurrence | 900, 900, 900, 1 500, 1 500, 1 500 | conforme |
| Aide bloc | occurrence | 500 pour aide soignant, caissière, accueil, infirmier, sage-femme (TSL vide) | conforme |
| Prime de bloc fixe | fixe | 10 000 aide soignant, 10 000 infirmier | conforme |
| « HYDRTUBATION » (sic, lu « Hydrotubation ») | occurrence | 1 300 infirmier | conforme ; libellé corrigé de la faute de frappe du document, à confirmer |
| Accouchement | occurrence | 1 000 sage-femme | conforme |
| Caisse | fixe | 10 000 caissière | conforme |
| Urgence | occurrence | 2 500 TSL | conforme |
| Incinération | fixe | 5 000 aide soignant | conforme |
| Accueil | fixe | 7 000 accueil | conforme |
| Circoncision | occurrence | 1 000, dans la colonne INFIRMIER (mesure sur l'image : le montant est entre les colonnes ACCUEIL et SAGE-F., sous INFIRMIER) | CORRIGÉ : le jeu portait sage-femme ; maintenant infirmier |

Constats et corrections de cette passe :

- Correction de la colonne de la circoncision dans le jeu livré, la fixture `jeu_sobre` et la maquette (`data.js`). La lecture repose sur la position du chiffre, partiellement recouvert par le cachet de la note : À CONFIRMER auprès de la Direction.
- Les montants étaient aussi écrits en dur dans le code : `rhbPrimesOrigine` (domaine RH), `paiPrimesNs132` (moteur de paie), repli de `rhaMontantPrime`, liste `admPrimesNs132` de l'écran des notes de service, impression de la note NS 132. Tout est retiré. Le moteur de paie lit la liste des primes et leurs montants dans `grillePrimes` / `historiquePrimes` (`paiPrimesDeLaBase`, `paiMontantPrime`) ; une prime que la base ne porte pas vaut 0. Avant la première version datée que la base porte, c'est cette première version qui répond (repli lu en base, jamais du code).
- La note NS 132 imprimée (`_imprimerNote` de `rhb_primes.dart`) lit la grille en base à la date du jour, les colonnes sont celles que la grille porte, étoile par ligne (variable ou fixe).
- Écran `m10-primes` : « Nouvelle prime », « Modifier cette prime » (version datée, portée à choisir), « Retirer cette prime » (motif obligatoire, archivage logique RG-14, date de fin) existent et n'ont pas été modifiés.
- Primes que les documents ne chiffrent pas : aucune n'est semée en plus (aucune prime d'ancienneté chiffrée par taux dans les notes ; la fiche porte seulement la ligne « Prime d'ancienneté » et « Autre prime » sans montant).

## 4. Critère de rémunération et effet sur la paie (`m11`)

Chaîne : évaluation du mois (`evaluations`, `prelevementPct` calculé au barème en base à la date de l'évaluation) vers `paiCalculer` (`pai_moteur.dart`) qui lit l'évaluation de la période de l'agent, applique `prelevementPct` au BRUT (salaire de base, ancienneté, primes, heures supplémentaires validées) puis calcule les cotisations sur le brut après sanction ; le bulletin imprime la ligne « Sanction » (base, taux, montant) et la retient dans le total des retenues. Une évaluation archivée ne compte pas ; la sanction ne s'ajoute pas deux fois (test `paie_test.dart`, « une sanction NS 131 diminue le BRUT »).

À signaler (non modifié, hors des documents lus) :

- La prime d'ancienneté est calculée à 2 % du salaire de base par année à partir de 2 ans, taux et seuil écrits dans `pai_moteur.dart` et `rhb_regles.dart`. Aucun des documents lus ne le donne. À valider par la Direction, puis à passer en paramètre de clinique en base. Sur la fiche d'évaluation, cette prime est imprimée mais, par fidélité à la maquette (écart E652), n'entre pas dans le « Salaire brut » de la fiche, alors que la paie l'ajoute au brut : une incohérence à trancher.
- Le libellé du bulletin est « Sanction » (terme de la note de service) et non « retenue de rendement ».
- Le lieu « Natitingou » de la ligne « Fait à » est écrit dans le gabarit de pièce, pas lu de la configuration.

## Ce qui est vérifié, et ce qui ne l'est pas

Vérifié (résultats réels du 29/11/2026) :

- `cd packages/domaine && dart test test/rhb_regles_test.dart test/paie_test.dart test/adm_regles_test.dart test/rha_regles_test.dart` : 217 verts. La garde `rien de chiffré en dur` et les tests du barème en base échouent quand un pourcentage ou un montant revient dans le code (mutations rouges : un critère de repli `6/10` dans `rhbCriteresALaDate`, puis un repli `1500` dans `paiMontantPrime` ; fichiers restaurés à l'identique, SHA-256 comparé).
- `cd apps/poste && flutter test test/m10_evaluations_test.dart` : 32 verts (dont la fiche au modèle papier, la note NS 131 lue en base, le refus d'une modification sans motif). Mutation rouge : un pourcentage de la note imprimée remplacé par un 6 en dur fait échouer « Imprimer la note » ; fichier restauré (SHA-256).
- `flutter test test/m13_test.dart --name m13-notes-service` : 2 verts (écran et parité N1 de `m13-notes-service`, qui lit maintenant la base).
- `flutter analyze` sur les trois écrans touchés : aucun avertissement hors `flutter/material.dart` déprécié (déjà partout).

Vecteurs : `rhb.json`, `rh.json`, `administration.json` ne sont PAS régénérés en bloc (la maquette courante diffère déjà de ces vecteurs par le travail en cours d'autres lots : colonnes de sélection, consentement SMS, etc., ce qui aurait cassé des tests étrangers). Seuls les chemins de la circoncision ont été repris de la régénération (`rhb.json` montants et ligne de grille, `rh.json` onglet « Primes » d'EMP10 et EMP18, `administration.json` note NS 132) ; `adm_notes_donnees.dart` est engendré. `paie.json` n'a pas pu être régénéré : `vecteurs-paie.js` échoue sur la maquette courante (`querySelectorAll` d'un bouton absent), cause étrangère à cette passe ; il porte encore la circoncision de la sage-femme dans sa liste `ns132`, sans effet sur les tests (le moteur lit désormais la grille des vecteurs).

Échecs constatés hors de cette zone, non causés par elle (relancés sur les vecteurs d'avant ma passe) : `m10_test` « création personnel », `m13_test` réunions et ambulance (et leurs parités N1), et dans le domaine `acces`, `cfb_regles`, `droit_import`, `droits_a_chaud`, `hos_regles`, `listes_reference_portage`, `mob_droits`, `noms_en_dur`, `ruban`.

Non vérifié : impression PDF réelle sous Windows et sur papier, comparaison visuelle avec la fiche papier (la fiche est un tableau bordé du moteur de formulaire, pas un fac-similé au millimètre), le reste de la suite du poste (non lancé, trop longue), l'écran « Primes » en mutation (son code d'écran n'a pas changé hors l'impression de la note).
