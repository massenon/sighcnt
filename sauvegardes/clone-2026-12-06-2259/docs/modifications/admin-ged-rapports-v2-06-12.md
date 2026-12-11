# Administration, GED et rapports : vague 2 (Direction, 06/12/2026, source S19)

Mission : mesurer les 18 écrans demandés (administration et ambulances, gestion documentaire, rapports et impression), puis combler les manques. Règles tenues : un refus se nomme (`AdmRefus` : code, motif, geste) ; une commande interdite est absente ; rien ne se supprime (RG-14) ; aucune valeur inventée (durées de conservation, tarifs) ; « la Direction ».

## 1. Relevé (avant les travaux)

| # | Écran | Mesure | Ce qui manquait |
|---|---|---|---|
| 1 | Courriers | PARTIEL | n° chrono, sens, tiers, objet, service, scan : présents. Manquaient : confidentialité, statuts reçu / archivé, geste « imputer », bordereau de transmission, lien au patient, lettre d'orientation. |
| 2 | Réunions | PARTIEL | types, ordre du jour, résolutions, convocation et PV en PDF : présents. Manquaient : participants nominatifs (seul un nombre), plan d'actions. |
| 3 | Événements & notifications | PARTIEL | catégories, case « notifier » : présentes. Manquaient : public cible, diffusion réelle d'une notification interne. |
| 4 | PTA | EXISTE | axes, service, responsable, budget lié, calendrier trimestriel, avancement, adoption, bilan imprimé (lot PTA du 17/11). |
| 5 | Notes de service | ABSENT | seules les deux notes qui pilotent les moteurs (NS 131, NS 132) s'affichaient ; ni rédaction, ni circuit, ni accusé de lecture. |
| 6 | Interventions ambulance | PARTIEL | montant SAISI LIBREMENT, case « facturée » cochée à la main ; ni véhicule, ni compteurs, ni clôture, ni facture. |
| 7 | Répertoire des ambulances | PARTIEL | type (clinique / partenaire), disponibilité, vérification : présents. Manquaient : échéances assurance / visite, état « maintenance », disponibilité suivie par les missions, message et lien vers l'import. |
| 8 | Parc technique | PARTIEL | équipements, périodicité, entretien échu : présents. Manquaient : tickets de panne, coût, carnet d'entretien, lien aux immobilisations. |
| 9 | Validations en attente | PARTIEL | le centre ORIENTE (comptes et liens) ; aucune décision de la Direction ne s'y prenait. |
| 10 | Enquêtes | PARTIEL | modèles, questions, recueil, liens de partage, QR : présents. Pas d'activation / clôture par service, pas d'export CSV dédié (l'export du tableau existe). |
| 11 | Satisfaction | PARTIEL | notes moyennes, recommandation, commentaires, modération : présents. Manquaient : avis par service, réclamations avec action corrective. |
| 12 | Bibliothèque documentaire | PARTIEL | catégories, rattachement, validation, numéro de version affiché. Manquent : gestion des versions, statut en vigueur / en révision / obsolète, droits par rôle, import, téléchargement. |
| 13 | Workflow documentaire | PARTIEL | validation / rejet avec motif, renvoi pour correction, trace. Manque : visa du chef de service AVANT l'approbation de la Direction. |
| 14 | Archivage & conservation | PARTIEL, FAUX | durées LÉGALES INVENTÉES écrites en dur (20 / 10 / 5 ans) ; aucun verrouillage. |
| 15 | Bibliothèque des états | PARTIEL | catalogue par domaine, exécution, PDF, Excel par le tableau. Manquent : favoris, périodicité. |
| 16 | États de la Direction | PARTIEL | points de vente par période et par axe, PDF. Manquaient : encaissements comparés, encours et rejets des assurances, masse salariale, fréquentation, stock, satisfaction, N-1, rapport de gestion. |
| 17 | Générateur de rapports | PARTIEL | rapport rédigé à partir de modèles (sections, texte riche, copie figée). Pas de générateur de requêtes (source, colonnes, filtres, regroupements, calculs). |
| 18 | Historique des éditions | PARTIEL, FAUX | complété par SOIXANTE LIGNES INVENTÉES (graine 3221, état tiré au hasard) ; seule « Archiver » à l'aperçu était tracée. |

## 2. Fait

- **Domaine** (`packages/domaine/lib/src/administration/adm_v2.dart`, exporté par `adm_regles.dart` ; tests `test/adm_v2_test.dart`) : statuts et imputation du courrier, confidentialité, lettre d'orientation ; participants et plan d'actions ; diffusion d'une notification ; circuit des notes de service et accusé de lecture ; compteurs, véhicule, tarif et facturation des missions ; échéances du répertoire ; carnet d'entretien ; réclamations et avis par service ; conservation GED par paramètre et versement ; synthèse N / N-1 de la Direction ; éditions lues au journal. Disponibilité « En maintenance » ajoutée au répertoire (`adm_regles.dart`). Deux séries de numérotation (`adm.notes-service` NS-AAAA-NNN, `qualite.reclamations` REC-AAAA-NNNN). Deux paramètres (`definitions.dart`) : `ged.conservationParCategorie` (texte, semé VIDE) et `administration.joursAlerteEcheanceAmbulance` (30, à valider).
- **1 Courriers** : statut reçu / en cours / traité / archivé (l'ancien champ `traitement` reste tenu) ; confidentialité ; patient concerné (courrier médical, objet et scan masqués à qui ne tient pas le registre) ; « Imputer » (service, agent, consigne, historique) ; « Marquer traité », « Classer aux archives » ; bordereau de transmission et lettre d'orientation en PDF.
- **2 Réunions** : participants choisis au personnel (le nombre en découle), plan d'actions (action, responsable, échéance, état, retard signalé), repris au PV PDF.
- **3 Événements** : public cible (tout le personnel ou un rôle), « Diffuser une notification interne » (cloche des postes, trace, annulable).
- **5 Notes de service** : registre `notesService` : brouillon → soumise → publiée (signée par la Direction, geste `valider_ref_direction`) ou renvoyée avec motif → archivée ; notification à la publication ; accusé de lecture nominatif, suivi lus / non lus ; PDF (filigrane PROJET avant publication). Les notes NS 131 / 132 restent affichées dessous.
- **6 Missions d'ambulance** : type de course, véhicule du répertoire (refusé s'il est en maintenance, indisponible ou déjà engagé), équipage lu au personnel, compteurs au départ et au retour ; « Clôturer la mission » (refus si le retour est inférieur au départ) ; « Facturer à la caisse » : pièce émise par le moteur UNIQUE (`emettrePiece`, M2) au tarif EN VIGUEUR (forfait + km × prix au km, paramètres datés « à valider ») — plus aucun montant saisi ; « Imputer au personnel » (gratuit, hors comptabilité, valeur au tarif tracée) ; fiche de mission PDF.
- **7 Répertoire** : immatriculation, échéances assurance / visite (alerte paramétrée), état « En maintenance » ; la disponibilité suit les missions (en course au départ, disponible à la clôture) ; catalogue vide : message et « Ouvrir les importations ».
- **8 Parc technique** : carnet d'entretien (maintenance préventive, ticket de panne ouvert / en cours / résolu, réparation, coût cumulé, entrées sans coût dites), l'équipement passe en panne et revient en service par les tickets ; lien en lecture au registre des immobilisations ; carnet d'entretien PDF.
- **9 Validations en attente** : « Décisions de la Direction en attente », corbeille UNIQUE qui lit les demandes des modules : congés et ordres de mission (approuver / rejeter par `PlanningRhPoste.trancher`, refus nommés du module), notes de service soumises (publier / renvoyer avec motif) ; bons de besoins à l'étape « Validation Direction » et bons de commande en attente : lus, ouverts à leur écran (voir § 4).
- **11 Satisfaction** : onglet « Réclamations » (`reclamations`) : saisie par service, traitement, clôture refusée sans action corrective, fiche PDF ; avis par service (réclamations, note moyenne des réponses qui portent un service).
- **14 Archivage** : plus aucune durée en dur ; durée par catégorie lue au paramètre, « Durée à valider » dite à l'écran tant qu'elle n'est pas réglée (aucune échéance calculée) ; « Verser aux archives » : document approuvé seulement, verrouillage DÉFINITIF (ni modification ni archivage) ; « échue » signale, ne supprime rien ; bordereau repris.
- **16 États de la Direction** : synthèse de gestion de la période comparée à la même période N-1 (chiffre d'affaires imputé, encaissements, encours et taux de rejet des assurances, masse salariale et sa part des recettes, consultations, valeur du stock au PAMP, satisfaction ; « non calculable » n'est jamais zéro), fréquentation par service, rapport de gestion PDF, export Excel par le tableau. Aucun « DA » affiché.
- **18 Historique des éditions** : les soixante lignes inventées sont retirées ; seul le journal d'audit est lu (`admEditionsDuJournal`) avec rôle, état, filtres, format ; « Enregistrer en PDF » est désormais tracé (action « Export ») comme « Archiver » (`impression/apercu.dart`) ; export PDF du journal.

## 3. Reste

- **10 Enquêtes** : activation / clôture par service et export CSV propre ; non faits (l'export du tableau existe).
- **12 Bibliothèque** : versions, statut en vigueur / en révision / obsolète, droits par rôle, import et téléchargement « Enregistrer sous » ; non faits (demande le branchement au service des fichiers de la mère).
- **13 Workflow** : visa du chef de service avant la Direction ; non fait.
- **15 Bibliothèque des états** : favoris et périodicité ; non faits.
- **17 Générateur** : générateur de requêtes (source, colonnes, filtres, regroupements, calculs, modèle sauvegardé) ; non fait.
- **7** : pas de jeu d'import dédié aux ambulances (le bouton mène à l'accueil des importations).
- **Synchronisation** : les nouvelles collections `notesService` et `reclamations` vivent au poste et se sauvegardent ; elles ne voyagent pas encore (hunk § 4).

## 4. Hunks hors zone (décrits, non appliqués)

- `apps/poste/lib/sync/pont_activite.dart` : ajouter `'notesService'` et `'reclamations'` à `collectionsActivite` (fusion champ à champ, jamais vers un téléphone).
- `apps/poste/lib/donnees/magasin.dart` : `_modules` : `'notesService': 'M13'`, `'reclamations': 'M13'` (libellé du module au journal).
- `packages/domaine/lib/src/configuration/cfb_donnees.dart` : `cfbActiviteHorsJeu` : `'notesService'`, `'reclamations'` (vidage et archivage du jeu de démonstration).
- **Achats (M7)** : exposer `arbitrerBesoin(ContexteEcran, Fiche, Arbitrage, motif)` depuis `_envoyer` de `m7/besoins_expression.dart` (l. 570-614 : dépôt fileul, mise à jour, notifications) et `validerCommande(ContexteEcran, Fiche)` depuis `_valider` de `m7/besoins_commandes.dart` (l. 289-317) ; la corbeille les appellera au lieu d'« Ouvrir ».
- **Créances (M9)** : la perte au-delà du seuil n'a pas d'état « en attente de la Direction » : elle est refusée sur-le-champ (`assIssuePasserEnPerte`, `PERTE_AU_DELA_DU_PLAFOND`). Il faut un état `perteDemandee` sur le rejet, puis la corbeille appellera `prendreIssueRejet(issue: 'perte')` sous le geste `valider_ref_direction`.
- **Paie (M11)** : les avances naissent accordées (`statutAvance: en_cours`) ; une validation de la Direction demande un état `a_valider` et une fonction de décision.
- **Caisse (M8)** : aucun avoir « exceptionnel » n'attend la Direction ; les demandes de remboursement relèvent du superviseur de caisse (`_decider`, `m8/remboursements.dart`).
- **M10** : l'état des soins du personnel peut lire les missions d'ambulance `imputation: 'personnel'` (`valeurAuTarif`, `agentImpute`).
- **Pharmacie (M6), clone de l'autre installation** : `m6/mvt_inventaire_feuille.dart` l. 223 « magasinier, pharmacien et DA » → « magasinier, pharmacien et la Direction ».
- **RH, clone** : `rh/fiche_equipe.dart` l. 205 « (la DA ou l’administrateur) » → « (la Direction ou l’administrateur) ». `rh/fiche_poste_graine.dart` cite les descriptions de poste d'origine (« Directrice Administrative (DA) ») : citation de document, laissée à l'arbitrage.

## 5. « DA » dans le clone de l'autre installation

Remplacé par « la Direction » (textes affichés) : `m12/cpe_liasse_import.dart`, `m14/securite_utilisateurs.dart`, `pil/pil_direction.dart`, `reglages_poste.dart`, `sync/service_circuit_achats.dart`, `mobile/lib/ui/appairage.dart`, domaine `cpc_donnees.dart`, `cpd_parametres_aib.dart`, `documents_fiscaux_import.dart` (2), `facture_tiers_payeur.dart`, `facture_tiers_suite.dart`, `facture_tiers_synchro.dart`, `pil_stats_rh.dart`, `qual_validations.dart`, `tba_regles.dart` ; tests alignés (`cfg_poste_test.dart`, `dash_rh_test.dart`). Gardés : les segments de numéro (« DG/DA », « DM/DA » des certificats et des types de pièce), les références de notes de service (« NS 131/07/DM/DA/… »), les commentaires de code, les noms d'acteurs des tests.

## 6. Vérifications

(voir le rapport de l'agent : résultats exacts)
