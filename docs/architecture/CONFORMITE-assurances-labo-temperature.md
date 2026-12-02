# Conformité aux documents sources : assurances partenaires, compte rendu du laboratoire, feuille de température

Date : 29/11/2026. Sources : `D:\PAEB\clinique_nassieratoo\docs\liste_assurances_partenaires.jpeg`, `D:\PAEB\clinique_nassieratoo\reunions\resultas d'analyse labo cnt.pdf` (4 pages, lues page par page), `D:\PAEB\clinique_nassieratoo\newinfos\Feuille de température patient NASSIERA TOO .pdf` (1 page, lue).

Légende : **Conforme** (le document et la base/l'écran/l'impression disent la même chose, preuve citée) ; **Corrigé** (écart trouvé et fermé dans ce lot) ; **Ouvert** (écart connu, décision ou travail à faire, dit ici).

## 1. Compagnies d'assurance partenaires (13 lignes sur l'image)

Source technique : `data.js` de la maquette (`ASSUREURS`, étiquetée « DOC, Liste et contact des assurances partenaires »), jeu livré `apps/poste/assets/donnees/jeu/assureurs.json`, jeu sobre `apps/poste/test/fixtures/jeu_sobre/assureurs.json` (même contenu, 13 fiches).

| N° | Compagnie (image) | Téléphones (image) | Mail (image) | État |
|---|---|---|---|---|
| 1 | AFRICAINE DES ASSURANCES | 0195262340, 0195965236 | directiongenerale@african-assur.com | Conforme |
| 2 | NSIA ASSURANCE | 0153212091, 0196043695, 0196929656 | nsiabenin@groupensia.com | Conforme |
| 3 | OLEA ASSURANCE | 0169406666 | Jb.allyn@olea.africa (stocké en minuscules) | Conforme |
| 4 | SANLAM ASSURANCE | 0197511275, 0197059564 | Prestation.sante@bj.sanlamallianz.com (minuscules) | Conforme |
| 5 | TRANSVIE ASSURANCE | 0160225555, 0197804140 | a.kponou@trasvie.bj (orthographe de l'image gardée, « trasvie ») | Conforme |
| 6 | SUNU ASSURANCE | 0152197878 | Benin.iard@sunu-group.com (minuscules) | Conforme |
| 7 | DAYO ASSURANCE | 0161115844, 0169083881, 0152529898 | administration@dayo.africa | Conforme |
| 8 | SOS ASSURANCE | 0196265551, 0161392410 | infos@sos-benin.org | Conforme |
| 9 | GAB ASSURANCE | 0196100720, « 0 69550000 » | info@gabassurance.com | Conforme (30/11/2026) : le second numéro de l'image s'écrit « 0 69550000 » (9 chiffres) et la base le porte TEL QUEL. Réponse de la Direction : aucune restriction de longueur ni de format sur les numéros (texte libre). |
| 10 | BECOTRA ASSURANCE | 0159112138 | contact@becotrac.com (« becotrac » de l'image) | Conforme |
| 11 | NOBILA ASSURANCE | 0161655800, 0164218181 | contact@nobilaassurances.com | Conforme |
| 12 | ASCOMA ASSURANCE | 0197084698, 0160647171 | benin@ascoma.com | Conforme |
| 13 | ASK ASSURANCE BENIN | 0197331477, 0121303130, 0137449149 | Sariatou.adedjouma@bj.askgs.africa (minuscules ; « adedjouma » comme l'image) | Conforme |

Constats :
- Les 13 compagnies de l'image sont dans `assureurs` (13 fiches, aucune manquante, aucun nom à corriger). Aucune compagnie n'a été ajoutée ou retirée dans ce lot.
- **Convention « Signée » par défaut : VALIDÉE par la Direction de CNT (30/11/2026)** : « l'état « Signée » est posé par défaut, sans source. VALIDÉE ». L'image ne donne NI l'état de la convention NI aucun taux ; le jeu livré porte `convention: "Signée"` par défaut semé du moteur (`ass_regles.dart`, `store.js`), ce n'est plus une proposition à valider. Aucune garantie ni aucun taux n'a été inventé (la grille de garanties vient du barème versé au dossier). Les majuscules des adresses ne sont pas conservées.
- Les majuscules des adresses ne sont pas conservées (adresse électronique sans casse significative).

## 2. Compte rendu de résultats d'analyses du laboratoire (4 pages)

Le catalogue livré (`examensLabo.json`, `variablesLabo.json`, `unitesLabo.json`, `plagesReactif.json`) avait déjà été construit sur ce compte rendu (champ `source` : « fiche de résultats CNT du 21/08/2026 »). Ce lot l'a REVÉRIFIÉ rubrique par rubrique, puis a fermé les écarts de saisie et d'impression.

### 2.1 Rubriques et analyses (preuve : `apps/poste/test/labo_modele_cnt_test.dart`, 5 tests)

| Rubrique du document | État |
|---|---|
| Hématologie : Hémogramme (13 paramètres), Vitesse de sédimentation (H1, H2), Électrophorèse de l'hémoglobine | Conforme (examens NFS, VS, EHB) |
| Hématologie, Immunohématologie : Groupage sanguin Facteur Rhésus (GS-RH, DU) | Conforme (GSRH) |
| Hémostase : Temps de Prothrombine, INR (INR, TP) | Conforme (TP) |
| Sérologie : AgHBs, Ac Anti-HCV, TPHA, VDRL | Conforme |
| Sérologie : VIH (3 tests, chacun avec réactif, lot, expiration, puis conclusion) | Conforme (VIH, 13 variables) |
| Sérologie : Séro-diagnostic de Widal (réactif, TO, AO, BO, CO, TH, AH, BH, CH, commentaire), CRP (qualitatif et taux), Antistreptolysine O, Test biologique de grossesse | Conforme (SDW, CRP, ASLO, TBG) |
| Parasitologie : Goutte épaisse, Densité parasitaire | Conforme (GEDP) |
| Bactériologie : AKOP, ECBU, PV (prélèvement vaginal) | Conforme (AKOP 5 variables, ECBU, PV) |
| Biochimie : Glycémie AJ et PP, Créatinine, Azotémie, Magnésémie, Ionogramme, Transaminases, GGT, Cholestérol total et HDL, Triglycérides, Bilirubine T et C, Protidémie, Uricémie, Total PSA, PSA libre, Prolactinémie, Phosphorémie, Calcémie, Glucorachie, D-Dimère, HbA1c | Conforme (40 examens du document, tous marqués « documenté ») |

### 2.2 Valeurs de référence et unités

- Les 42 bornes chiffrées du document sont comparées une à une au catalogue (min, max) par `labo_modele_cnt_test.dart` : « < 6 » est un maximum seul, « > 0.35 » un minimum seul. **Conforme, aucune borne modifiée dans ce lot.**
- Ce que le document ne donne pas reste vide : PSA libre sans borne (le document laisse la case vide), glucorachie sans borne chiffrée (le document écrit « < 1/2 », une règle relative à la glycémie concomitante, portée comme `regle` de la variable et non comme nombre). **Conforme.**
- Les 13 unités du document (G/l, T/l, g/dl, %, fl, pg, mm, mg/l, parasites/µl, g/l, mmol/l, UI/l, ng/ml) sont au catalogue, avec leur casse. **Conforme.**
- Règle 9 : toute borne reste « à valider » par le biologiste médical. Aucune validation n'est écrite par ce lot.

### 2.3 Saisie et écran des résultats

`m5/res_*` et `m5/cat_*` n'ont pas changé : la saisie suit les variables du catalogue (type, unité, liste, binaire, ternaire, titre, réactif, lot, expiration, commentaire), déjà alignées sur le document. **Conforme** (suites `m5_resultats_test.dart`, `m5_cat_test.dart`).

### 2.4 Renseignements cliniques (écart trouvé, fermé)

Le document porte, sous l'identité du patient, une rubrique « Renseignements cliniques » (encadrée, présente même vide). Avant ce lot, la demande d'analyses n'avait AUCUN champ pour la saisir : la rubrique imprimée lisait l'indication ou le motif d'une prescription.

| Élément | État / preuve |
|---|---|
| Champ « Renseignements cliniques » (zone de texte) à la demande d'analyses du poste, `dem_registre.dart` | **Corrigé** : `m5_demandes_test.dart`, cas « les RENSEIGNEMENTS CLINIQUES du prescripteur s'écrivent sur la demande » (vert) |
| Même champ à la demande de la maquette, `m5-laboratoire.js` (champ `renseignementsCliniques`) | **Corrigé** (source de vérité ; syntaxe vérifiée, écran non repiloté dans Chrome, voir 5) |
| Règle unique : le champ propre l'emporte, puis l'indication, puis le motif (anciennes demandes), sinon vide (jamais un tiret) : `demRenseignementsCliniques` (domaine) | **Corrigé** : `hos_feuille_temperature_test.dart`, groupe « renseignements cliniques » ; mutation « ordre inversé » rouge |
| Ligne imprimée « Renseignements cliniques : ... » du compte rendu (`res_commun.dart`) et rubrique du bon d'analyses (`dem_commun.dart`) | **Corrigé** : lisent la règle unique |

### 2.5 Impression du compte rendu (`imprimerCompteRendu`, `res_commun.dart`)

| Élément du document | État |
|---|---|
| En-tête de CNT (logo, CLINIQUE NASSIERA TOO, autorisation d'ouverture, IFU, RCCM, BP, téléphones, e-mail) | **Conforme** : gabarit officiel `PieceA4`, identité lue de la configuration datée (jamais écrite en dur) |
| Cadre « Dossier N, Code ... », âge et sexe, « Examen prescrit le ... par ... », « Enregistré le ... édité le ... », nom du patient en gras | **Conforme** (cartouche : Dossier et Code, Patient, Âge et sexe, Examen prescrit, Enregistré le, Édité le) |
| Titre « Compte rendu » | **Conforme** |
| Rubrique « Renseignements cliniques » | **Corrigé** (2.4) |
| Colonnes ANALYSE, RESULTAT, Références, Antériorités | **Conforme** (quatre colonnes de même nom) |
| L'unité s'écrit DANS la colonne résultat (« 7.20 G/l »), pas dans une colonne propre | **Conforme** au document (le brief de cette mission citait une colonne « unité » : le document, lui, n'en a pas, et c'est lui qui fait foi) |
| Titres de section (Hématologie, Sérologie, Parasitologie, Bactériologie, Biochimie), sous-titres d'examen, une ligne par paramètre | **Conforme** |
| Valeur hors bornes en gras | **Ouvert, limite du gabarit** : le gabarit A4 du poste n'a pas de gras par cellule, la valeur hors bornes est suivie de « * » et la note de bas de page le dit |
| Cachet « COMPLET » en haut à droite | **Ouvert** : non porté (le poste imprime le filigrane « PROVISOIRE » tant qu'un examen n'est pas validé ; il n'écrit pas « COMPLET » quand tout l'est) |
| Pied « Dossier N édité le ... », pagination 1/4 | **Conforme** (pied normalisé : pagination, date, utilisateur, identifiant) |
| Signature du biologiste | **Ouvert, à confirmer** : le document n'en porte AUCUNE (il se termine par l'horodatage). Le poste imprime « Le Biologiste médical, Validation biologique » (demandé par la mission et conforme à la règle 9). À garder ou retirer selon la Direction. |

## 3. Feuille de température du patient hospitalisé

### 3.1 Le modèle papier (lu)

En-tête : NOM, PRENOMS, AGE, SEXE, POIDS, TAILLE, IMC, SERVICE, N° DOSSIER, CHAMBRE, LIT, MEDECIN TRAITANT, ANNEE, MOIS. Grille : sept dates (case DATE), trois colonnes par date (M matin, Mi midi, S soir), cinq échelles à gauche : TA (5 à 30), POULS (60 à 180), T (36 à 41), FR (10 à 60), DIUR (0 à 2,5 L). Pied : NOM DE L'INFIRMIERE/ER par date. **Le document ne porte NI colonne « selles », NI colonne « poids » dans la grille (le poids est dans l'en-tête), NI saturation.**

### 3.2 Conformité

| Élément du document | État / preuve |
|---|---|
| Échelles TA 5-30, pouls 60-180, T 36-41, FR 10-60, diurèse 0-2,5 L ; sept dates, M/Mi/S | **Conforme** (déjà dans `hosEchelles` du domaine et dans « Fiche de surveillance », `m3-surveillance`) |
| Tension en deux nombres, cmHg | **Conforme** (`tensionSys`, `tensionDia` ; `hosUniteTension` = cmHg) |
| Diurèse en mL | **Conforme** (`hosUniteDiurese`) |
| En-tête imprimé du patient (14 rubriques dans l'ordre du document) | **Corrigé** : `hosEnteteFeuille` (domaine) ; impression poste et maquette ; `hos_feuille_temperature_test.dart` (2 tests), `m3_temperature_test.dart` cas « MODÈLE PAPIER » (vert) |
| IMC | **Corrigé** : calculé (`hosImc`), « non calculable » sans poids ou taille, jamais zéro ; mutation « taille en dm » rouge |
| Grille imprimée M / Mi / S par tranche de sept dates, rangées DATE, TA, POULS, T, FR, DIUR, NOM DE L'INFIRMIER(ÈRE) | **Corrigé** : `hosGrillesPapier` (domaine) ; 5 tests ; mutations « moment toujours matin » et « dates dupliquées » rouges |
| Colonne de la feuille (matin, midi, soir) saisie par l'infirmier | **Corrigé** : champ `moment` (vide : l'heure désigne la colonne, règle déjà portée par `hosMomentDe`) à la saisie du poste et de la maquette ; `m3_temperature_test.dart` « un relevé saisi porte la colonne... » (vert) |
| Nom de l'infirmier(ère) de la date | **Corrigé** : champ `infirmier` à la saisie, imprimé au pied de la date |
| Libellé « Pouls » (le document dit POULS, la saisie disait « Fréquence cardiaque ») | **Corrigé** (libellé de saisie ; la clé de donnée `fc` ne change pas) |
| Détail de tous les relevés (saturation, poids, traitement) après la grille | Ajout du poste : le papier ne les porte pas, mais ils existent dans la base ; l'impression ne les fait pas disparaître |
| SERVICE | **Ouvert** : l'admission ne porte pas de service ; l'impression écrit « Hospitalisation et soins » (secteur nommé du dépôt) quand l'admission n'en a pas |
| MÉDECIN TRAITANT | **Ouvert** : l'admission n'a PAS ce champ ; la rubrique s'imprime vide (à remplir à la main, comme sur le papier) tant qu'un champ `medecinTraitant` n'est pas ajouté à l'admission. Ajouter ce champ touche l'écran des admissions, modifié en même temps par un autre agent : non fait ici. |
| Graphique à courbes du document (points reliés sur l'échelle) | **Ouvert** : l'impression porte les valeurs dans la grille ; le tracé à cinq échelles existe à l'écran « Fiche de surveillance » (`hosCourbe`) mais n'est pas reporté sur la feuille imprimée de ce lot |

### 3.3 Importation d'une fiche de température (jeu `releves-temperature`)

Jeu d'import déclaratif du moteur existant : `packages/domaine/lib/src/import/jeux_import_hospitalisation.dart` (domaine), source `import.js` + `nav.js` de la maquette (identifiant `releves-temperature`, écran `imp-releves-temperature`, hôte `m3-feuille-temperature`), écran du poste engendré par le registre (`ecransIMP`).

- Une LIGNE par case de la feuille : Code dossier, Date, Moment (Matin, Midi, Soir), Heure (facultative), T (°C), TA systolique et diastolique (cmHg), Pouls, FR, Diurèse (mL), Poids, SpO2, Nom de l'infirmier(ère). Modèle téléchargeable (.xlsx ou .csv) engendré par le moteur depuis ces colonnes (fichier `modele-import-releves-temperature`).
- Refus nommés, ligne par ligne, avec motif et geste : `DOSSIER_INCONNU`, `ADMISSION_ABSENTE` (la feuille est celle d'un patient hospitalisé : admission en cours exigée), `DATE_AVANT_ENTREE`, `DATE_FUTURE`, `RELEVE_VIDE`, `TENSION_INCOMPLETE` (deux nombres ou aucun), `DOUBLON_MAGASIN` et `DOUBLON_FICHIER` (case déjà relevée au magasin ou deux fois au fichier : jamais écrasée), `HORS_BORNES` (température 30 à 45, tension 4 à 30 et 2 à 20, diurèse 0 à 5000 : les bornes de l'écran de saisie, propositions à valider par un soignant, aucune nouvelle), `VALEUR_HORS_LISTE` (moment inconnu) et `TYPE_INVALIDE` du moteur.
- Tout ou rien (moteur) : un fichier dont une ligne est refusée n'écrit aucun relevé ; écriture dans la collection `releves`, chaque relevé portant `source`, `lotImport`, `validePar`, `dateImport`, et la mention de l'auteur (`saisiPar`) ; journal RG-12 ; annulation du lot par archivage (RG-14, annulable).
- Jeu **restreint** (donnée de soins : aucune valeur de cellule recopiée dans un refus), droit d'import par défaut : administrateur, DAF et infirmier (voir, importer, annuler), Direction (voir). Réglable par la fiche RBAC.
- Preuve : vecteurs tirés de l'écran réel de la maquette pilotée (`build/vecteurs-import.js`, 11 cas `rt-*`) rejoués en Dart (`import_test.dart`, 295 tests verts) ; `hos_feuille_temperature_test.dart` groupe « jeu d'import » (tout ou rien, écriture, journal, annulation, refus, bornes) ; 7 mutations rouges (voir 5).

## 4. Ce qui exige une décision de la Direction ou un document manquant

1. État de chaque convention d'assurance (l'image ne le donne pas) ; second numéro de GAB ASSURANCE à relire sur le papier.
2. Signature du biologiste sur le compte rendu (le document n'en porte pas) ; cachet « COMPLET ».
3. Champ « médecin traitant » (et « service ») sur l'admission pour compléter l'en-tête de la feuille de température.
4. Bornes du laboratoire : toujours « à valider » par le biologiste médical (règle 9), y compris la règle de la glucorachie.
5. Droit d'importer les feuilles de température (défaut proposé : administrateur, DAF, infirmier ; Direction en lecture).

## 5. Ce qui est vérifié et ce qui ne l'est pas

Vérifié (Windows, sans relais ni deux machines) :
- `packages/domaine` : `hos_feuille_temperature_test.dart` 16 tests verts ; `import_test.dart` 295 tests verts (dont 11 cas `rt-*` tirés de la maquette). Mutations (fichier restauré à l'identique, SHA-256 comparé avant et après) : IMC, moment de la grille, dates de la grille, RELEVE_VIDE, TENSION_INCOMPLETE, case déjà relevée, priorité des renseignements cliniques : 7 sur 7 détectées. « Rouge puis vert » : les fonctions, le jeu et le champ n'existaient pas avant ce lot (les tests ne compilaient pas / échouaient sur l'arbre d'avant).
- `apps/poste` : `flutter test` des cas ajoutés verts (impression au modèle papier, relevé saisi, renseignements cliniques, `labo_modele_cnt_test.dart`) ; `flutter analyze` des fichiers touchés : aucune erreur (23 infos, dont l'avertissement d'import `material.dart` déjà présent partout).
- Fichiers engendrés régénérés par les générateurs, jamais à la main : `rbac.json` et `manifeste.json` (`extraire.js rbac`), pages, copies du poste (`gen-poste-assets.js`), jeu de sécurité (`gen-jeu-securite.js`), `import.json` et `donnees_import.dart` (`vecteurs-import.js`), `hospitalisation.json` (`vecteurs-hospitalisation.js`).

Non vérifié :
- La page de la maquette n'a pas été re-parcourue à l'œil dans Chrome (les vecteurs la pilotent, mais le champ « Renseignements cliniques » de `m5-laboratoire.js` n'est exercé par aucun vecteur) ; Windows réel, SQLCipher, relais réel, deux machines, charge : non essayés.
- Impression réelle sur papier (aperçu et PDF non comparés à l'œil au document).
- Le vecteur de la maquette signale « Cannot read properties of null (reading 'forEach') » pendant `vecteurs-hospitalisation.js` (erreur JS d'une page de cet écran, non localisée ; la feuille de température, elle, a produit son état imprimé complet).
- Échecs de la suite du poste NON dus à ce lot, constatés pendant la mesure : `import_classeur_test.dart` « bu-exercice-clos » (accepté par le poste, refusé par la maquette) ; cinq cas de `m3_temperature_test.dart` qui lisent encore `tension` en un seul champ et un tableau sans colonne de sélection (les relevés passent à deux nombres et le tableau à la colonne de sélection, travail d'un autre agent sur `m3`). `npm run lint` signale des rôles écrits en dur dans d'autres fichiers (aucun dans les miens).
- `VERSION` de `store.js` NON incrémentée : le lot ajoute un champ facultatif (`renseignementsCliniques`, `moment`, `infirmier`) à des collections existantes et aucun jeu semé ; un champ nul ne s'écrit pas. À arbitrer si l'équipe veut tout de même la marque.
