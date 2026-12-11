# Parcours patient v2 — 06/12/2026

Demande de la Direction du 06/12/2026 : spécification des 24 écrans « RDV / consultations, hospitalisés et lits, patients et constantes, courriers et ambulances, tarification », puis des 12 écrans « Patients & dossier médical ». Cette note dit ce qui est fait, ce qui est prouvé, et ce qui reste. Rien n'y est inventé : ce qui n'a pas de source est marqué.

## 1. Priorité 1 — listes de praticiens vides sur un poste neuf : FAIT

Cause : sur un poste installé la collection `soignants` est livrée vide ; les listes qui ne lisaient qu'elle n'offraient personne, alors que le médecin et l'infirmier étaient saisis en RH.

| Où | Avant | Après |
|---|---|---|
| `m2/praticiens_commun.dart` (NEUF) | — | Une lecture : soignants habilités ∪ personnel actif (RH), sans doublon (la fiche de soignant l'emporte, par `personnelId` puis par nom). Les capacités « prescrit », « exécute », « médecin » sont LUES de la table des capacités par fonction (`secHabilitationsMetier`, `mobPeutPrescrire`), les fonctions paramédicales de `tbbFonctionsParamedicales`. Aucune fonction écrite dans le fichier. |
| `m2/ag_file.dart` « Praticien attendu » | `soignants` seuls | soignants ∪ RH qui prescrivent |
| `m2/cs_prescriptions.dart` prescripteur, exécutant, salle de soins | `soignants` seuls | soignants ∪ RH ; le NOM accompagne l'identifiant (un agent RH n'a pas de fiche de soignant où le moteur le relirait) |
| `m3/surv_commun.dart` (administrations, transfusion, Glasgow, rapport) | `soignants` seuls | soignants ∪ RH (le moteur de l'administration reçoit la même liste) |
| `m3/bloc_commun.dart` (CRO, check-list), `m3/bloc_pansements.dart` | `soignants` seuls | soignants ∪ RH |
| `m3/bloc_demande_examen.dart` prescripteur | `soignants` seuls | `praticiensPrescripteurs` de `m5/dem_commun.dart` (fonction partagée, non modifiée) |
| `m2/cs_commun.dart`, `m3/hos_commun.dart`, `m2/ag_commun.dart`, `m3/bloc_cro.dart`, `m3/surv_rapport.dart` | `'medecin'`, `['medecin','sage_femme','chirurgien']`, `['infirmier','sage_femme','aide_soignant']` en dur | lecture de `praticiens_commun.dart` |
| Domicile (`m2/ag_registres.dart`) | « Praticien » = médecins | « Intervenant » = médecin, infirmier, sage-femme |

Cliquet `roles_en_dur_global_test.dart` : 11 sites RETIRÉS (5 fichiers), aucun ajouté ; il passe.

Preuve : `apps/poste/test/parcours_praticiens_livraison_test.dart` construit le magasin d'un poste installé (`LivraisonJeu.collectionsLivrees()` + épuration), y crée un médecin, un infirmier, une sage-femme, un aide-soignant et un comptable en RH, et vérifie chaque liste (9 cas).

## 2. Priorité 2 — circuit du patient : FAIT pour l'essentiel

Règles : `packages/domaine/lib/src/consultation/ag_circuit.dart` (NEUF). Écran : `m2/ag_circuit_vue.dart` (NEUF).

- **« Enregistrer l'arrivée »** (détail d'un rendez-vous, agenda et « Rendez-vous & visites ») : le patient entre en file de consultation à l'étape « en attente des constantes », rattaché à son rendez-vous et à son praticien ; le rendez-vous passe en cours. Refus nommés : `RDV_DEJA_HONORE`, `RDV_NON_HONORE`, `DOSSIER_REQUIS`, `ARRIVEE_DEJA_ENREGISTREE`. « Envoyer aux constantes » : le même geste pour une venue déjà en cours (passage sans rendez-vous).
- **Étapes** : en attente des constantes → prêt pour le médecin → en consultation → clôturé. Deux étapes se DÉDUISENT, sans double saisie : un relevé de constantes postérieur à l'arrivée rend le patient prêt ; la consultation terminée du rendez-vous clôt le ticket. Un ticket d'avant le circuit reste hors circuit et se comporte comme avant.
- **Appel** : refusé (`CONSTANTES_ATTENDUES`, avec son geste) tant que les constantes manquent, sauf urgence.
- **Réaffecter à un autre médecin** (file d'attente) : motif obligatoire, l'ancien praticien reste écrit (`reaffectations`). Refus : `MOTIF_REQUIS`, `MEME_PRATICIEN`, `CIRCUIT_CLOS`.
- **Statut de facturation** des rendez-vous (colonne et filtre) : à facturer / envoyé en caisse / facturé MECeF / pris en charge M10 — LU sur les factures, jamais saisi ; « — » tant que la personne n'est pas venue. **« Envoyer en caisse »** ouvre la facture de fin de prise en charge EXISTANTE (`blocFactureFinPriseEnCharge`, prix du référentiel) : aucun second circuit.
- **Écran d'appel** : box par praticien (praticien, ticket en cours, suivants), « Suivant », « Répéter », « Plein écran » (sans la coque ni commande). Le ticket est anonyme (numéro seul) ; le motif n'y figure jamais.
- **Alerte d'anomalie vitale** dans la file du médecin : les constantes hors bornes du relevé pris depuis l'arrivée, par la règle existante `patAnormale` (aucune borne écrite).

Reste (priorité 2) :

1. **Ticket nominatif** : le mode existe (`agLibelleAppel(nominatif: true)`) et l'écran lit le réglage `accueil.appelNominatif`, mais ce réglage N'EST PAS DÉCLARÉ au registre des paramètres (`packages/domaine/lib/src/parametres/definitions.dart`, hors zone, fichier partagé). Tant qu'il ne l'est pas, l'écran reste anonyme. Hunk à poser : une `DefinitionParametre(cle: 'accueil.appelNominatif', type: TypeParametre.booleen, defaut: false, branche: true, …)`.
2. « Constantes saisies » à la main (relevé papier) : la règle existe (`agPatchPret`), pas la commande à l'écran.
3. La clôture explicite du ticket à l'envoi en caisse n'est pas écrite (elle se déduit de la consultation terminée).

## 3. Priorité 3 — manques

FAIT :

- **Tarif du rendez-vous, du passage et du domicile** : il ne se SAISIT plus, il se CHOISIT parmi les types de consultation du référentiel tarifaire (`m2/ag_tarif.dart`, NEUF ; `typesConsultation` / `prixDuType`). Les valeurs proposées d'office (3 000, 10 000, 5 000) sont RETIRÉES. Sans type choisi : « à valider », jamais zéro.
- **Lits** (`hos_etat_lits.dart` au domaine, `m3/hos_etat_lits_vue.dart`, NEUFS) : états « à nettoyer » et « hors service » au plan des lits ; la sortie (ordinaire et contre avis médical) rend le lit À NETTOYER ; « Fin de bionettoyage », « Mettre hors service » (motif obligatoire, refusé sur un lit occupé), « Remettre en service » ; une admission sur un lit non disponible est refusée (`LIT_A_NETTOYER`, `LIT_HORS_SERVICE`).
- **Répertoire des patients** : filtres « Prise en charge » (assurance M9 / personnel M10 / particulier), « Situation » (à jour / débiteur), « Tranche d'âge » (tranches RÉGLÉES de la clinique), « Groupe sanguin » ; pastille « Débiteur » dans la liste (règle existante `assDettePatient`).
- **Allergies** : fonction de contrôle exposée, `patControleAllergie(patient, produit)` et `patLeverAlerteAllergie(…)` (`pat_allergies.dart`, NEUF) — voir §5.
- **Catalogues livrés vides** : types de pièce et ambulances disent comment se remplir.

RESTE (non fait, par écran) : agenda vues jour / semaine / mois, couleur par service ou médecin, planning du jour imprimé ; agenda du médecin (cabinet / hospitalisation / domicile, bloquer une plage, PDF) ; domicile (zone, compte rendu et constantes à domicile, feuille de route, facturation) ; appels (convertir en rendez-vous, déclencher une ambulance, statut) ; consultation (diagnostic CIM-10 avec import d'un fichier de référence — aucune nomenclature n'a été fabriquée —, certificat ou arrêt depuis la consultation) ; tarifs de consultation jour / garde-nuit / férié ; visites aux hospitalisés (observations, constantes, prescriptions vers la pharmacie interne, proposer la sortie) ; sortie (ordonnance de sortie, compte rendu d'hospitalisation PDF) ; contre avis médical (facture des soins réalisés) ; plan des lits (assureur, transfert de lit) ; chambres (maintenance au niveau de la chambre) ; constantes (glycémie, EVA, courbe, alerte au médecin par notification) ; patient externe (soins, statuts, client libre) ; courriers (lien patient, lettre d'orientation PDF) ; ambulances (facturation du transport au prix du référentiel ; le montant reste saisi) ; tarification (service d'imputation, « remboursable assurance » au catalogue) ; frais de déplacement à domicile (toujours saisis : aucune prestation du référentiel ne les porte).

## 4. Les 12 écrans « Patients & dossier médical » — MESURE

| # | Écran | État | Ce qui existe | Ce qui manque |
|---|---|---|---|---|
| 1 | Répertoire | PARTIEL | recherche, filtres sexe, couverture, quartier ; export ; depuis ce lot : prise en charge M9 / M10 / particulier, situation, tranche d'âge, groupe sanguin, pastille Débiteur | filtre période d'inscription ; « Fusionner les doublons » (absent) |
| 2 | Fiche patient | PARTIEL | identité, personne à prévenir, profession, couverture, factures et reliquats, alerte débiteur, impression | photo ; titulaire / ayant droit ; bandeau rouge permanent ; historique filtrable par type d'épisode ; carte patient. `m1/fiche.dart` est hors zone |
| 3 | Patient externe | PARTIEL | demandes d'analyses et d'imagerie, envoi en caisse, bulletin imprimé | rattachement obligatoire si assurance ou crédit ; client libre ; statuts |
| 4 | Antécédents & allergies | PARTIEL | listes d'antécédents et d'allergies, saisie libre, traitement en cours | catégories, sévérité, statut actif / résolu, alerte critique ; l'alerte bloquante à la prescription est EXPOSÉE mais pas branchée (§5) |
| 5 | Éléments médicaux | PARTIEL | référentiels d'allergies et d'antécédents, groupe sanguin | rhésus séparé, électrophorèse, courbes de croissance, suivi CPN, notes d'évolution, courbe |
| 6-7 | Certificats et fiche | PARTIEL | registre, types, médecin signataire, montant et règlement, texte modifiable, correction par nouveau certificat | statut brouillon / validé et « Valider et verrouiller » ; ITT ; statut de paiement en trois valeurs |
| 8 | Constantes | PARTIEL | poids, taille, IMC calculé, tension, pouls, FR, SpO₂, température, anomalies ; alerte dans la file du médecin (ce lot) | périmètres crânien et brachial ; glycémie, EVA |
| 9-10 | Référence et contre-référence | PARTIEL | fiche, centre destinataire, agent référent, moyen de transport, contre-référence liée, indicateurs | statuts émise / transféré ; constantes de départ ; liaison visible dans l'historique de la fiche ; compte rendu externe joint |
| 11 | Documents numérisés | PARTIEL | dépôt, type, rattachement au dossier, prévisualisation | « Supprimer » = archiver : AUCUNE commande d'archivage n'existe à l'écran |
| 12 | Plan de numérisation | PARTIEL | lots de reprise, avancement, état imprimé | statuts scanné / indexé / rejeté par document |

Deux points de la recette à ARBITRER par la Direction (rien n'a été modifié) :

- **IMC** : la règle portée de la maquette arrondit à UNE décimale (75 kg / 175 cm → 24,5), et ses vecteurs le fixent ; la recette demande 24,49. Passer à deux décimales modifie une règle vérifiée par vecteurs.
- **Tension 160/95 → alerte** : aucune borne de tension n'existe au référentiel (`patAnormale` ne porte que température, pouls, fréquence respiratoire, SpO₂). En écrire une serait l'inventer. La température de 39,2 °C, elle, alerte bien.

## 4 bis. Les 6 écrans « Consultations & prescriptions » — MESURE

| # | Écran | État | Ce qui existe | Ce qui manque |
|---|---|---|---|---|
| 1 | Dossiers de consultation | PARTIEL | registre, états (en attente, en consultation, en attente labo / imagerie, clôturés), impression, export | colonnes spécialité et diagnostic CIM-10, statut financier ; filtres médecin, spécialité, diagnostic, couverture M9 / M10 / particulier |
| 2 | Fiche de consultation | PARTIEL | motif, anamnèse, examen, hypothèses, ordonnance, analyses, imagerie, rapport médical imprimé ; note d'allergie médicamenteuse du dossier | bandeau rouge permanent avec les dernières constantes ; diagnostic CIM-10 ; onglets soins infirmiers et certificat / arrêt ; proposer une hospitalisation ; historique des consultations |
| 3 | Pathologies & morbidité | PARTIEL | référentiel (code, chapitre, déclaration obligatoire), tableau de morbidité, cas à déclaration obligatoire, impression, export | import d'un fichier CIM-10 (aucune nomenclature n'a été fabriquée) ; ventilation par tranche d'âge et sexe ; rapport mensuel. Les tranches demandées (< 1 an, 1-4, 5-14, 15-49, ≥ 50) ne sont PAS semées : le réglage existant des tranches (`listes.m5.tranchesAgeStatistiques`) porte d'autres bornes, et un second réglage relève du registre des paramètres (hors zone) |
| 4 | Ordonnances | PARTIEL | prescription par le moteur, facture en caisse, pharmacie informée, impression ; **contrôle d'allergie BLOQUANT posé dans ce lot** (levée par le prescripteur seul, motif écrit sur l'ordonnance, `allergiesLevees`) | statut de délivrance en trois valeurs ; « Transmettre à la pharmacie » (fonction de la pharmacie, hors zone) ; bon M10 ; PDF « Enregistrer sous » |
| 5 | Prescriptions (labo + imagerie) | PARTIEL | registre des prescriptions d'ordonnance et de soins, règlement, archivage | vue transversale labo + imagerie, filtres type / urgence / statut, envoi en caisse ou M10, résultat, bulletin PDF |
| 6 | Salle de soins | PARTIEL | administrations dues, exécutant (soignants habilités ET personnel RH depuis ce lot), blocage tant que la prescription n'est pas réglée, horodatage | statut de paiement en trois valeurs, consommables tracés, fiche de soins imprimée |

Recette demandée : « consultation avec un médecin créé en RH » et « pansement exécuté par un infirmier RH » sont couverts par la priorité 1 (listes et moteur) ; « diagnostic CIM-10 → morbidité » ne l'est pas (CIM-10 absent).

## 5. Hunks hors zone

Posés (deux dépôts) :

- `packages/domaine/lib/sigh_domaine.dart` : deux lignes d'export (`pat_allergies.dart`, `hos_etat_lits.dart`).
- `packages/domaine/test/roles_en_dur_global_test.dart` : cinq tolérances retirées, une ligne de motif.

À poser par leurs propriétaires :

- **Dispensation en pharmacie (hors zone)** — le contrôle est déjà posé à l'ordonnance (`m2/cs_ordonnances.dart`) ; à la dispensation : appeler `patControleAllergie(patient, produit)` ; si elle rend une alerte, REFUSER en affichant `alerte.message`, et n'accepter la ligne qu'après `patLeverAlerteAllergie(alerte, prescripteur:, auteur:, motif:, maintenant:)`, dont le résultat s'écrit sur la ligne et au journal. La correspondance lit `dci`, `classe` / `classeTherapeutique` puis `designation` du produit : le référentiel des produits ne porte aujourd'hui NI DCI NI classe, la correspondance ne se fait donc que par la désignation tant que ces champs ne sont pas importés.
- **Registre des paramètres** : `accueil.appelNominatif` (§2).
- **`m1/fiche.dart`** : bandeau rouge, historique filtrable, lien des références (non écrits).

## 6. Vérifications

| Contrôle | Résultat |
|---|---|
| `dart test` : `ag_circuit_test`, `pat_allergies_test`, `hos_etat_lits_test`, `roles_en_dur_global_test` | 22 tests, tous passent |
| `flutter analyze` : `lib/modules/m1`, `m2`, `m3`, `m13/adm_vues.dart`, `cfg/cfa_pieces.dart` et les tests du lot | 74 remarques, toutes `deprecated_member_use` préexistantes ; aucune erreur, aucun avertissement |
| `node tools/baguidi/controle-identite.mjs` | 0 |
| `inventaire-en-dur.mjs --cliquet` | 4 écarts, tous dans des fichiers d'autres chantiers (`rh/assurance_personnel.dart`, `rh/rh_v2_regles.dart`, `m10/rhe_hybrides.dart`) ; aucun dans ce lot |
| Tests widget du lot : `parcours_praticiens_livraison_test`, `parcours_circuit_test`, `parcours_lits_test` ; relance de `m2_accueil_test`, `m3_plan_lits_test`, `m3_admissions_test`, `m3_bloc_test` | 117 tests, tous passent |
| Relance de `m2_consultation_test`, `m1_test`, `m13_test`, `cfg_pieces_test`, `m3_administrations_test`, `m3_rapport_test`, `m3_glasgow_test`, `m3_transfusion_test`, `m3_chambres_test` | tous passent (135 avec les écrans de la parité déjà parcourus) |
| `parite_ecrans_test` | ÉCHEC hors de ce lot : « m9-relances est déclaré porté mais il manque : registre des relances » (écran des assurances, autre chantier). Le test s'arrête à ce premier écart : les écrans qu'il aurait vérifiés ensuite ne le sont pas |

Un seul test existant a été adapté : `m2_accueil_test`, écran d'appel (le numéro appelé se lit désormais aussi dans le box de la consultation : `findsWidgets` au lieu de `findsOneWidget`).

Le contrôle d'allergie de l'ordonnance est analysé et couvert au domaine (`pat_allergies_test`) ; son parcours à l'écran (modale de levée) n'a PAS de test widget.

Non vérifié : aucune suite complète n'a été lancée ; le mobile ne suit pas le circuit ; la synchronisation des nouveaux champs (`etape`, `rdvId`, `etat` du lit) passe par les collections existantes et n'a pas été rejouée au banc.
