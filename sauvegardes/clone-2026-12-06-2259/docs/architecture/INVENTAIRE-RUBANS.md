# Inventaire des rubans, méga-menus et menus du poste

Engendré par `SIGH_INVENTAIRE=1 flutter test tool/inventaire_rubans_test.dart` (poste SIGH-CBG, 29/11/2026). Un **ruban** est un domaine de la barre ; un **méga-menu** est une rangée de ce ruban (un module) ; un **menu** est un écran de la rangée.

- **Réalisé** : l'écran est branché dans le poste (`ecransPortes`) ; une page d'accueil de module (hub) est engendrée.
- **À porter** : l'écran figure au manifeste de navigation mais n'a pas encore de réalisation dans le poste ; il s'affiche « à porter ». C'est la liste de travail pour SIGH-CNT.
- **Ajouté** : écran que le logiciel ajoute au ruban par rapport à la maquette (`DonneesNavigation.ecransAjoutes`) ; il n'a pas d'équivalent dans la maquette de départ.
- Les droits ne sont pas décidés ici : le ruban n'affiche que ce que la matrice des droits (`packages/rbac/data/rbac.json`) ouvre au rôle.

## Synthèse par ruban

| Ruban | Méga-menus | Écrans | Réalisés | À porter |
|---|---:|---:|---:|---:|
| Accueil | 5 | 23 | 23 | 0 |
| Soins | 4 | 42 | 42 | 0 |
| Hospitalisation | 4 | 36 | 36 | 0 |
| Logistique | 2 | 29 | 29 | 0 |
| Finances | 4 | 59 | 59 | 0 |
| RH | 4 | 40 | 40 | 0 |
| Administration | 4 | 19 | 19 | 0 |
| Système | 3 | 64 | 63 | 1 |
| Poste mère | 5 | 28 | 28 | 0 |
| Relais en ligne | 1 | 12 | 12 | 0 |
| Pilotage | 3 | 40 | 40 | 0 |
| **Total** | 39 | **392** | **391** | **1** |

## Ruban « Accueil »

### Méga-menu « RDV, Visites & Consultations » (`M2`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Agenda | `m2-agenda` | Réalisé | `EcranAgenda` (`lib/modules/m2/ag_agenda.dart`) |  |
| Rendez-vous & visites | `m2-rendezvous` | Réalisé | `EcranRendezVous` (`lib/modules/m2/ag_rendezvous.dart`) |  |
| File d’attente | `m2-file-attente` | Réalisé | `EcranFileAttente` (`lib/modules/m2/ag_file.dart`) |  |
| File par cabinet | `m2-file-cabinet` | Réalisé | `EcranFileCabinet` (`lib/modules/m2/ag_file.dart`) |  |
| Agenda du médecin | `m2-agenda-medecin` | Réalisé | `EcranAgendaMedecin` (`lib/modules/m2/ag_registres.dart`) |  |
| Écran d’appel des patients | `m2-affichage` | Réalisé | `EcranAffichage` (`lib/modules/m2/ag_file.dart`) |  |
| Consultations & soins à domicile | `m2-domicile` | Réalisé | `EcranDomicile` (`lib/modules/m2/ag_registres.dart`) |  |
| Registre des appels | `m2-registre-appels` | Réalisé | `EcranRegistreAppels` (`lib/modules/m2/ag_registres.dart`) |  |
| Consultations | `m2-consultations` | Réalisé | `EcranConsultations` (`lib/modules/m2/cs_consultations.dart`) |  |
| Tarifs de consultation | `m2-tarifs-consultation` | Réalisé | `EcranTarifsConsultation` (`lib/modules/m2/cs_tarifs_consultation.dart`) |  |

### Méga-menu « Hospitalisés et lits » (`M3`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Visites aux hospitalisés | `m3-visites-patients` | Réalisé | `EcranVisitesPatients` (`lib/modules/m3/surv_visites.dart`) |  |
| Sorties d’hospitalisation | `m3-sorties` | Réalisé | `EcranSorties` (`lib/modules/m3/bloc_sorties.dart`) |  |
| Sortie contre avis médical | `m3-sortie-avis-medical` | Réalisé | `EcranSortieAvisMedical` (`lib/modules/m3/bloc_avis_medical.dart`) |  |
| Plan des lits | `m3-plan-lits` | Réalisé | `EcranPlanLits` (`lib/modules/m3/hos_plan_lits.dart`) |  |
| Chambres & lits | `m3-chambres` | Réalisé | `EcranChambres` (`lib/modules/m3/hos_chambres.dart`) |  |

### Méga-menu « Patients & constantes » (`M1`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Répertoire des patients | `m1-patients` | Réalisé | `EcranPatients` (`lib/modules/m1/patients.dart`) |  |
| Constantes à l’accueil | `m1-constantes` | Réalisé | `EcranConstantes` (`lib/modules/m1/releves.dart`) |  |
| Patient externe | `m1-externe` | Réalisé | `EcranExterne` (`lib/modules/m1/externe.dart`) |  |

### Méga-menu « Courriers & orientation » (`M13`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Courriers (départ / arrivée) | `m13-courriers` | Réalisé | `EcranCourriers` (`lib/modules/m13/adm_registres.dart`) |  |
| Répertoire des ambulances | `m13-repertoire-ambulances` | Réalisé | `EcranRepertoireAmbulances` (`lib/modules/m13/adm_vues.dart`) |  |

### Méga-menu « Tarification & information patient » (`CFG`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Référentiel tarifaire public | `cfg-tarifs` | Réalisé | `EcranTarifsEtPrix` (`lib/modules/cfg/cft_tarifs.dart`) |  |
| Catalogue des prestations | `cfg-catalogue` | Réalisé | `EcranCatalogueTarifaire` (`lib/modules/cfg/cfg_catalogue.dart`) |  |
| Tarifs des certificats & attestations | `cfg-certificats` | Réalisé | `EcranCertificats` (`lib/modules/cfg/cfa_pieces.dart`) |  |

## Ruban « Soins »

### Méga-menu « Patients & Dossier médical » (`M1`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Répertoire des patients | `m1-patients` | Réalisé | `EcranPatients` (`lib/modules/m1/patients.dart`) |  |
| Fiche patient | `m1-patient-profil` | Réalisé | `EcranPatientProfil` (`lib/modules/m1/patients.dart`) |  |
| Patient externe | `m1-externe` | Réalisé | `EcranExterne` (`lib/modules/m1/externe.dart`) |  |
| Antécédents & allergies | `m1-antecedents` | Réalisé | `EcranAntecedents` (`lib/modules/m1/releves.dart`) |  |
| Éléments médicaux | `m1-elements-medicaux` | Réalisé · Ajouté | `EcranElementsMedicaux` (`lib/modules/m1/elements_medicaux.dart`) |  |
| Certificats & attestations | `m1-pieces` | Réalisé | `EcranPieces` (`lib/modules/m1/pieces.dart`) |  |
| Fiche certificat / attestation | `m1-piece-fiche` | Réalisé · Ajouté |  |  |
| Constantes à l’accueil | `m1-constantes` | Réalisé | `EcranConstantes` (`lib/modules/m1/releves.dart`) |  |
| Fiches de référence | `m1-reference` | Réalisé | `EcranReference` (`lib/modules/m1/releves.dart`) |  |
| Fiches de contre-référence | `m1-contre-reference` | Réalisé | `EcranContreReference` (`lib/modules/m1/releves.dart`) |  |
| Documents numérisés | `m1-documents` | Réalisé | `EcranDocuments` (`lib/modules/m1/documents.dart`) |  |
| Plan de numérisation | `m1-numerisation` | Réalisé | `EcranNumerisation` (`lib/modules/m1/documents.dart`) |  |

### Méga-menu « Consultations & prescriptions » (`M2`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Dossiers de consultation | `m2-dossiers-consultation` | Réalisé | `EcranDossiersConsultation` (`lib/modules/m2/cs_dossiers.dart`) |  |
| Fiche de consultation | `m2-consultation-fiche` | Réalisé | `EcranFicheConsultation` (`lib/modules/m2/cs_fiche.dart`) |  |
| Pathologies & morbidité | `m2-pathologies` | Réalisé | `EcranPathologies` (`lib/modules/m2/cs_pathologies.dart`) |  |
| Ordonnances | `m2-ordonnances` | Réalisé | `EcranOrdonnances` (`lib/modules/m2/cs_ordonnances.dart`) |  |
| Prescriptions | `m2-prescriptions` | Réalisé | `EcranPrescriptions` (`lib/modules/m2/cs_prescriptions.dart`) |  |
| Salle de soins | `m2-salle-soins` | Réalisé | `EcranSalleSoins` (`lib/modules/m2/cs_prescriptions.dart`) |  |

### Méga-menu « Imagerie médicale » (`M2`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Poste d’imagerie médicale | `m2-dashboard-imagerie` | Réalisé | `EcranPosteImagerie` (`lib/modules/m2/img_poste.dart`) |  |
| Demandes d’imagerie médicale | `m2-imagerie-demandes` | Réalisé | `EcranDemandesImagerie` (`lib/modules/m2/img_demandes.dart`) |  |
| Tableau Échographie | `m2-imagerie` | Réalisé |  |  |
| Tableau Radiographie | `m2-imagerie-radiographie` | Réalisé |  |  |
| Tableau Mammographie | `m2-imagerie-mammographie` | Réalisé |  |  |
| Tableau Scanner | `m2-imagerie-scanner` | Réalisé |  |  |
| Tableau IRM | `m2-imagerie-irm` | Réalisé |  |  |
| Galerie des clichés | `m2-echographie-galerie` | Réalisé | `EcranGalerieClichesImagerie` (`lib/modules/m2/img_galerie.dart`) |  |

### Méga-menu « Laboratoire » (`M5`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Demandes d’analyses | `m5-demandes` | Réalisé | `EcranDemandesAnalyses` (`lib/modules/m5/dem_registre.dart`) |  |
| Demandes — maternité | `m5-demandes-maternite` | Réalisé | `EcranDemandesService` (`lib/modules/m5/dem_service.dart`) |  |
| Demandes — hospitalisation | `m5-demandes-hospitalisation` | Réalisé | `EcranDemandesService` (`lib/modules/m5/dem_service.dart`) |  |
| Saisie des résultats | `m5-resultats` | Réalisé | `EcranResultats` (`lib/modules/m5/res_resultats.dart`) |  |
| Fiche résultat de laboratoire | `m5-resultat-fiche` | Réalisé · Ajouté |  |  |
| Comparatif des résultats | `m5-resultats-comparatif` | Réalisé | `EcranComparatifResultats` (`lib/modules/m5/res_comparatif.dart`) |  |
| Impression des résultats | `m5-impression-resultats` | Réalisé | `EcranImpressionResultats` (`lib/modules/m5/res_impression.dart`) |  |
| Catalogue des analyses | `m5-catalogue` | Réalisé | `EcranCatalogueAnalyses` (`lib/modules/m5/cat_catalogue.dart`) |  |
| Unités de mesure | `m5-unites` | Réalisé | `EcranUnitesLabo` (`lib/modules/m5/cat_unites.dart`) |  |
| Valeurs de référence | `m5-valeurs-reference` | Réalisé | `EcranValeursReference` (`lib/modules/m5/cat_valeurs.dart`) |  |
| Salle de prélèvement | `m5-prelevement` | Réalisé | `EcranPrelevement` (`lib/modules/m5/dem_prelevement.dart`) |  |
| Statistiques du laboratoire | `m5-stats` | Réalisé | `EcranStatsLabo` (`lib/modules/m5/res_stats.dart`) |  |
| Réactifs & consommables | `m5-reactifs` | Réalisé | `EcranReactifsLabo` (`lib/modules/m5/cat_reactifs.dart`) |  |
| Statistiques des réactifs | `m5-reactifs-stats` | Réalisé | `EcranStatsReactifs` (`lib/modules/m5/sang_stats.dart`) |  |
| Banque de sang | `m5-banque-sang` | Réalisé | `EcranBanqueSang` (`lib/modules/m5/sang_banque.dart`) |  |
| Donneurs & transfusions | `m5-donneurs` | Réalisé | `EcranDonneurs` (`lib/modules/m5/sang_donneurs.dart`) |  |

## Ruban « Hospitalisation »

### Méga-menu « Spécialités » (`M2`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Spécialités | `m2-specialites` | Réalisé | `EcranSpecialites` (`lib/modules/m2/sp_repertoire.dart`) |  |

### Méga-menu « Médecine du travail » (`M2`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Visites de médecine du travail | `m2-mdt-visites` | Réalisé | `EcranMdtVisites` (`lib/modules/m2/sp_travail.dart`) |  |
| Entreprises clientes et salariés | `m2-mdt-entreprises` | Réalisé | `EcranMdtEntreprises` (`lib/modules/m2/sp_travail.dart`) |  |
| Conventions de visites | `m2-mdt-conventions` | Réalisé | `EcranMdtConventions` (`lib/modules/m2/sp_travail.dart`) |  |

### Méga-menu « Hospitalisation » (`M3`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Admissions | `m3-admissions` | Réalisé | `EcranAdmissions` (`lib/modules/m3/hos_admissions.dart`) |  |
| Mon service (poste de soins) | `m3-poste-soins` | Réalisé · Ajouté | `EcranPosteSoins` (`lib/modules/m3/hos_poste_soins.dart`) |  |
| Mise en observation | `m3-observation` | Réalisé | `EcranObservation` (`lib/modules/m3/hos_observation.dart`) |  |
| Feuille de température | `m3-feuille-temperature` | Réalisé | `EcranFeuilleTemperature` (`lib/modules/m3/hos_temperature.dart`) |  |
| Feuille de soins | `m3-soins` | Réalisé | `EcranSoins` (`lib/modules/m3/hos_soins.dart`) |  |
| Administration des traitements | `m3-administrations` | Réalisé | `EcranAdministrations` (`lib/modules/m3/surv_administrations.dart`) |  |
| Programmation du bloc | `m3-bloc-programmation` | Réalisé · Ajouté | `EcranBlocProgrammation` (`lib/modules/m3/bloc_programmation.dart`) |  |
| Consultation pré-anesthésique | `m3-cpa` | Réalisé | `EcranCpa` (`lib/modules/m3/bloc_cpa.dart`) |  |
| Comptes rendus opératoires | `m3-bloc-cro` | Réalisé | `EcranCro` (`lib/modules/m3/bloc_cro.dart`) |  |
| Comptes rendus d’anesthésie | `m3-cr-anesthesie` | Réalisé | `EcranCra` (`lib/modules/m3/bloc_cra.dart`) |  |
| Check-listes du bloc | `m3-bloc-checklist` | Réalisé | `EcranChecklistBloc` (`lib/modules/m3/bloc_checklist.dart`) |  |
| Dossier opératoire | `m3-bloc-dossier` | Réalisé · Ajouté | `EcranBlocDossier` (`lib/modules/m3/bloc_dossier.dart`) |  |
| Demande d’examen | `m3-demande-examen` | Réalisé | `EcranDemandeExamen` (`lib/modules/m3/bloc_demande_examen.dart`) |  |
| Bons de pansement | `m3-bons-pansements` | Réalisé | `EcranBonsPansements` (`lib/modules/m3/bloc_pansements.dart`) |  |
| Fiche de surveillance | `m3-surveillance` | Réalisé | `EcranSurveillance` (`lib/modules/m3/surv_surveillance.dart`) |  |
| Surveillance transfusionnelle | `m3-transfusion` | Réalisé | `EcranTransfusion` (`lib/modules/m3/surv_transfusion.dart`) |  |
| Score de Glasgow | `m3-glasgow` | Réalisé | `EcranGlasgow` (`lib/modules/m3/surv_glasgow.dart`) |  |
| Rapport médical | `m3-rapport` | Réalisé | `EcranRapport` (`lib/modules/m3/surv_rapport.dart`) |  |

### Méga-menu « Maternité, Naissances & Décès » (`M4`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Dossier obstétrical | `m4-dossier-obstetrical` | Réalisé | `EcranDossierObstetrical` (`lib/modules/m4/mat_dossier.dart`) |  |
| Suivi maternité | `m4-maternite` | Réalisé | `EcranSuiviMaternite` (`lib/modules/m4/mat_registres.dart`) |  |
| CPN & carte maternelle | `m4-cpn` | Réalisé | `EcranCpn` (`lib/modules/m4/mat_suivis.dart`) |  |
| Partogramme | `m4-partogramme` | Réalisé | `EcranPartogramme` (`lib/modules/m4/mat_partogramme.dart`) |  |
| Accouchements | `m4-accouchements` | Réalisé | `EcranAccouchements` (`lib/modules/m4/mat_registres.dart`) |  |
| Dossier bébé & soins du nouveau-né | `m4-dossier-bebe` | Réalisé | `EcranDossierBebe` (`lib/modules/m4/mat_registres.dart`) |  |
| Consultations post-natales (CPoN) | `m4-cpon` | Réalisé | `EcranCpon` (`lib/modules/m4/mat_suivis.dart`) |  |
| Planification familiale | `m4-planification` | Réalisé | `EcranPlanification` (`lib/modules/m4/mat_suivis.dart`) |  |
| Registre SONUB / SONUC | `m4-sonu` | Réalisé | `EcranSonu` (`lib/modules/m4/mat_suivis.dart`) |  |
| Registre PTME | `m4-ptme` | Réalisé | `EcranPtme` (`lib/modules/m4/mat_suivis.dart`) |  |
| Soins curatifs & urgences maternité | `m4-soins-curatifs` | Réalisé | `EcranSoinsCuratifs` (`lib/modules/m4/mat_suivis.dart`) |  |
| Comptes rendus de maternité | `m4-comptes-rendus` | Réalisé | `EcranComptesRendusMaternite` (`lib/modules/m4/mat_comptes_rendus.dart`) |  |
| Registre des naissances | `m4-naissances` | Réalisé | `EcranNaissances` (`lib/modules/m4/mat_registres.dart`) |  |
| Registre des décès | `m4-deces` | Réalisé | `EcranDeces` (`lib/modules/m4/mat_registres.dart`) |  |

## Ruban « Logistique »

### Méga-menu « Pharmacie & Stocks » (`M6`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Pharmacie interne — urgences | `m6-pharmacie-interne` | Réalisé | `EcranPharmacieInterne` (`lib/modules/m6/flux_pharmacie.dart`) |  |
| Pharmacie externe — voie orale | `m6-pharmacie-externe` | Réalisé | `EcranPharmacieExterne` (`lib/modules/m6/flux_pharmacie.dart`) |  |
| Tableau de bord stock | `m6-dashboard` | Réalisé | `EcranDashboardStock` (`lib/modules/m6/stock_dashboard.dart`) |  |
| Référentiel produits | `m6-produits` | Réalisé | `EcranProduitsStock` (`lib/modules/m6/stock_produits.dart`) |  |
| Fiche médicament / produit | `m6-produit-fiche` | Réalisé · Ajouté |  |  |
| Stock gros (magasin) | `m6-stock-gros` | Réalisé | `EcranNiveauStock` (`lib/modules/m6/stock_niveaux.dart`) |  |
| Stock détail (pharmacie) | `m6-stock-detail` | Réalisé | `EcranNiveauStock` (`lib/modules/m6/stock_niveaux.dart`) |  |
| Transferts gros → détail | `m6-transferts` | Réalisé | `EcranTransferts` (`lib/modules/m6/mvt_transferts.dart`) |  |
| Mouvements de stock | `m6-mouvements` | Réalisé | `EcranMouvements` (`lib/modules/m6/mvt_mouvements.dart`) |  |
| Lots & péremptions (FEFO) | `m6-lots` | Réalisé | `EcranLotsStock` (`lib/modules/m6/stock_lots.dart`) |  |
| Alertes & seuils | `m6-alertes` | Réalisé | `EcranAlertesStock` (`lib/modules/m6/stock_alertes.dart`) |  |
| Inventaires | `m6-inventaire` | Réalisé | `EcranInventaires` (`lib/modules/m6/mvt_inventaire.dart`) |  |
| Pertes, casses & rebuts | `m6-pertes` | Réalisé | `EcranPertes` (`lib/modules/m6/mvt_pertes.dart`) |  |
| Dispensation | `m6-dispensation` | Réalisé | `EcranDispensation` (`lib/modules/m6/flux_dispensation.dart`) |  |
| Étiquetage & emplacements | `m6-etiquetage` | Réalisé | `EcranEtiquetage` (`lib/modules/m6/flux_etiquetage.dart`) |  |
| Suivi des ventes | `m6-point-ventes` | Réalisé | `EcranPointVentes` (`lib/modules/m6/points_ventes.dart`) |  |
| Point du stock valorisé | `m6-point-stock` | Réalisé | `EcranPointStock` (`lib/modules/m6/points_stock.dart`) |  |
| Importation Grand Stock | `m6-import-grand-stock` | Réalisé |  |  |

### Méga-menu « Achats & Fournisseurs » (`M7`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Bons d’expression de besoins | `m7-besoins` | Réalisé | `EcranBesoins` (`lib/modules/m7/besoins_expression.dart`) |  |
| Bons de commande | `m7-commandes` | Réalisé | `EcranCommandes` (`lib/modules/m7/besoins_commandes.dart`) |  |
| Bons de livraison | `m7-livraisons` | Réalisé | `EcranLivraisons` (`lib/modules/m7/besoins_livraisons.dart`) |  |
| Réceptions & contrôles | `m7-receptions` | Réalisé | `EcranReceptions` (`lib/modules/m7/besoins_receptions.dart`) |  |
| Écarts de livraison | `m7-ecarts` | Réalisé | `EcranEcarts` (`lib/modules/m7/besoins_ecarts.dart`) |  |
| PV de réception — consommables | `m7-pv-reception-consommables` | Réalisé | `EcranPvReception` (`lib/modules/m7/pv_reception.dart`) |  |
| PV de réception — réactifs | `m7-pv-reception-reactifs` | Réalisé | `EcranPvReception` (`lib/modules/m7/pv_reception.dart`) |  |
| Fournisseurs | `m7-fournisseurs` | Réalisé | `EcranFournisseurs` (`lib/modules/m7/pv_fournisseurs.dart`) |  |
| Fiche fournisseur | `m7-fournisseur-fiche` | Réalisé · Ajouté |  |  |
| Factures fournisseurs | `m7-factures-fournisseurs` | Réalisé | `EcranFacturesFournisseurs` (`lib/modules/m7/pv_factures_fournisseurs.dart`) |  |
| Fiche facture fournisseur | `m7-facture-fournisseur-fiche` | Réalisé · Ajouté |  |  |

## Ruban « Finances »

### Méga-menu « Facturation & Caisse » (`M8`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Tableau de bord facturation | `m8-dashboard` | Réalisé | `EcranDashboardFacturation` (`lib/modules/m8/dashboard.dart`) |  |
| Nouvelle facture | `m8-facturation` | Réalisé | `EcranFacturation` (`lib/modules/m8/facturation.dart`) |  |
| Factures | `m8-factures` | Réalisé | `EcranFactures` (`lib/modules/m8/factures.dart`) |  |
| Fiche facture | `m8-facture-fiche` | Réalisé · Ajouté |  |  |
| Factures à un tiers | `m8-factures-tiers` | Réalisé · Ajouté | `EcranFacturesTiers` (`lib/modules/m8/factures_tiers.dart`) |  |
| Factures pro-forma | `m8-proforma` | Réalisé | `EcranProforma` (`lib/modules/m8/proforma.dart`) |  |
| Paiements | `m8-paiements` | Réalisé | `EcranPaiements` (`lib/modules/m8/paiements.dart`) |  |
| Reliquats | `m8-reliquats` | Réalisé | `EcranReliquats` (`lib/modules/m8/reliquats.dart`) |  |
| Remboursements & annulations | `m8-remboursements` | Réalisé | `EcranRemboursements` (`lib/modules/m8/remboursements.dart`) |  |
| Factures d’avoir | `m8-facture-avoir` | Réalisé | `EcranFactureAvoir` (`lib/modules/m8/avoirs.dart`) |  |
| État de caisse journalier | `m8-caisse` | Réalisé | `EcranCaisse` (`lib/modules/m8/caisse.dart`) |  |
| Sessions de caisse | `m8-sessions-caisse` | Réalisé · Ajouté | `EcranSessionsCaisse` (`lib/modules/m8/session_ecrans.dart`) |  |
| Bons de retour et remboursements | `m8-remboursements-caisse` | Réalisé · Ajouté | `EcranRemboursementsCaisse` (`lib/modules/m8/session_ecrans.dart`) |  |
| Crédits patients (avoirs à rendre) | `m8-credits-patients` | Réalisé · Ajouté | `EcranCreditsPatients` (`lib/modules/m8/credits_patients.dart`) |  |
| Paramètres de caisse | `m8-parametres-caisse` | Réalisé · Ajouté | `EcranParametresCaisse` (`lib/modules/m8/parametres_caisse.dart`) |  |
| Opérations de caisse | `m8-operations` | Réalisé | `EcranOperations` (`lib/modules/m8/operations.dart`) |  |
| Recettes par période | `m8-recettes` | Réalisé | `EcranRecettes` (`lib/modules/m8/recettes.dart`) |  |
| État de caisse par modalité | `m8-etat-caisse-modalite` | Réalisé · Ajouté | `EcranEtatCaisseModalite` (`lib/modules/m8/etat_caisse_modalite.dart`) |  |
| Rapprochement Mobile Money | `m8-rapprochement-mm` | Réalisé · Ajouté | `EcranRapprochementMobileMoney` (`lib/modules/m8/rapprochement_mobile_money.dart`) |  |

### Méga-menu « Assurances & Créances » (`M9`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Tableau de bord assurances | `m9-dashboard` | Réalisé | `EcranDashboardAssurances` (`lib/modules/m9/tableau_bord.dart`) |  |
| Compagnies partenaires | `m9-compagnies` | Réalisé | `EcranCompagnies` (`lib/modules/m9/compagnies.dart`) |  |
| Fiche compagnie d’assurance | `m9-compagnie-fiche` | Réalisé · Ajouté |  |  |
| Assurés & cartes | `m9-assures` | Réalisé | `EcranAssures` (`lib/modules/m9/assures.dart`) |  |
| Conventions & garanties | `m9-conventions` | Réalisé | `EcranConventions` (`lib/modules/m9/conventions.dart`) |  |
| Prises en charge | `m9-prises-en-charge` | Réalisé | `EcranPrisesEnCharge` (`lib/modules/m9/prises_en_charge.dart`) |  |
| Factures mensuelles assureur | `m9-factures-assureur` | Réalisé | `EcranReleveAssureur` (`lib/modules/m9/releve.dart`) |  |
| Facture mère assurance | `m9-facture-mere` | Réalisé | `EcranFactureMere` (`lib/modules/m9/facture_mere.dart`) |  |
| Historique par assureur | `m9-historique` | Réalisé | `EcranHistoriqueAssureur` (`lib/modules/m9/historique.dart`) |  |
| Créances | `m9-creances` | Réalisé | `EcranCreances` (`lib/modules/m9/creances.dart`) |  |
| Relances | `m9-relances` | Réalisé | `EcranRelances` (`lib/modules/m9/relances.dart`) |  |

### Méga-menu « MECeF — Facture normalisée » (`MECEF`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Tableau de bord fiscal | `mecef-dashboard` | Réalisé | `EcranMecefTableauDeBord` (`lib/modules/mecef/ecrans.dart`) |  |
| Factures normalisées | `mecef-factures` | Réalisé | `EcranMecefFactures` (`lib/modules/mecef/ecrans.dart`) |  |
| Transmission & réponses | `mecef-transmission` | Réalisé | `EcranMecefTransmission` (`lib/modules/mecef/ecrans.dart`) |  |
| Avoirs & annulations | `mecef-avoirs` | Réalisé | `EcranMecefAvoirs` (`lib/modules/mecef/ecrans.dart`) |  |
| Journal des transactions | `mecef-journal` | Réalisé | `EcranMecefJournal` (`lib/modules/mecef/ecrans.dart`) |  |
| Boîtier de ce poste | `mecef-boitier` | Réalisé · Ajouté | `EcranMecefConfig` (`lib/modules/mecef/ecrans.dart`) |  |
| Configuration fiscale | `mecef-config` | Réalisé | `EcranMecefConfig` (`lib/modules/mecef/ecrans.dart`) |  |

### Méga-menu « Comptabilité SYSCOHADA » (`M12`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Tableau de bord comptable | `m12-dashboard` | Réalisé | `EcranDashboardCompta` (`lib/modules/m12/cpa_dashboard.dart`) |  |
| Plan comptable OHADA | `m12-plan-comptable` | Réalisé | `EcranPlanComptable` (`lib/modules/m12/cpa_plan_comptable.dart`) |  |
| Fiche compte comptable | `m12-compte-fiche` | Réalisé · Ajouté |  |  |
| Journaux comptables | `m12-journaux` | Réalisé | `EcranJournaux` (`lib/modules/m12/cpa_journaux.dart`) |  |
| Écritures comptables | `m12-ecritures` | Réalisé | `EcranEcritures` (`lib/modules/m12/cpa_ecritures.dart`) |  |
| Dépenses journalières | `m12-depenses` | Réalisé | `EcranDepenses` (`lib/modules/m12/cpa_depenses.dart`) |  |
| Grand livre | `m12-grand-livre` | Réalisé | `EcranGrandLivre` (`lib/modules/m12/cpa_grand_livre.dart`) |  |
| Balance générale & âgée | `m12-balance` | Réalisé | `EcranBalance` (`lib/modules/m12/cpa_balance.dart`) |  |
| Comptabilité analytique | `m12-analytique` | Réalisé | `EcranAnalytique` (`lib/modules/m12/cpb_analytique.dart`) |  |
| Budgets | `m12-budgets` | Réalisé | `EcranBudgets` (`lib/modules/m12/cpb_budgets.dart`) |  |
| Immobilisations & amortissements | `m12-immobilisations` | Réalisé | `EcranImmobilisations` (`lib/modules/m12/cpb_immobilisations.dart`) |  |
| Banques & rapprochements | `m12-banques` | Réalisé | `EcranBanques` (`lib/modules/m12/cpb_banques.dart`) |  |
| Compte de résultat | `m12-compte-resultat` | Réalisé | `EcranCompteResultat` (`lib/modules/m12/cpb_feuillets.dart`) |  |
| Tableau des flux de trésorerie | `m12-flux-tresorerie` | Réalisé | `EcranFluxTresorerie` (`lib/modules/m12/cpb_feuillets.dart`) |  |
| Seuil de rentabilité | `m12-seuil-rentabilite` | Réalisé | `EcranSeuilRentabilite` (`lib/modules/m12/cpb_seuil.dart`) |  |
| États financiers | `m12-etats-financiers` | Réalisé | `EcranEtatsFinanciers` (`lib/modules/m12/cpc_etats.dart`) |  |
| Exercice de référence | `m12-baseline-2025` | Réalisé | `EcranBaseline2025` (`lib/modules/m12/cpc_baseline.dart`) |  |
| Import de la liasse fiscale | `m12-liasse-import` | Réalisé | `EcranLiasseImport` (`lib/modules/m12/cpe_liasse_import.dart`) |  |
| Acompte sur impôt (AIB) | `m12-aib` | Réalisé | `EcranAib` (`lib/modules/m12/cpd_aib.dart`) |  |
| Échéances fiscales & paiements | `m12-echeances` | Réalisé | `EcranEcheances` (`lib/modules/m12/cpc_echeances.dart`) |  |
| Exercices & clôtures | `m12-cloture` | Réalisé | `EcranCloture` (`lib/modules/m12/cpc_cloture.dart`) |  |
| Bilan d’ouverture & à-nouveaux | `m12-ouverture` | Réalisé | `EcranOuverture` (`lib/modules/m12/cpc_ouverture.dart`) |  |

## Ruban « RH »

### Méga-menu « Ressources humaines » (`M10`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Fiches de poste | `m10-fiches-poste` | Réalisé | `EcranFichesPoste` (`lib/modules/m10/rha_fiches_poste.dart`) |  |
| Tableau de bord RH | `m10-dashboard` | Réalisé | `EcranDashboardRh` (`lib/modules/m10/rha_dashboard.dart`) |  |
| Personnel | `m10-personnel` | Réalisé | `EcranPersonnel` (`lib/modules/m10/rha_personnel.dart`) |  |
| Fiche employé | `m10-employe-profil` | Réalisé | `EcranProfilEmploye` (`lib/modules/m10/rha_profil.dart`) |  |
| Contrats | `m10-contrats` | Réalisé | `EcranContrats` (`lib/modules/m10/rha_contrats.dart`) |  |
| Badges du personnel | `m10-badges` | Réalisé | `EcranBadges` (`lib/modules/m10/rhc_badges.dart`) |  |
| Vérifier un badge | `m10-badges-verification` | Réalisé | `EcranBadgesVerification` (`lib/modules/m10/rhc_badges_verification.dart`) |  |
| Modèles de badge | `m10-badges-modeles` | Réalisé | `EcranBadgesModeles` (`lib/modules/m10/rhc_badges_modeles.dart`) |  |
| Planche d’impression des badges | `m10-badges-impression` | Réalisé | `EcranBadgesImpression` (`lib/modules/m10/rhc_badges_impression.dart`) |  |
| Planning & gardes | `m10-planning` | Réalisé | `EcranPlanning` (`lib/modules/m10/rhb_planning.dart`) |  |
| Propositions de planning | `m10-propositions-planning` | Réalisé | `EcranPropositionsPlanning` (`lib/modules/m10/rhb_propositions.dart`) |  |
| Mon espace | `m10-mes` | Réalisé | `EcranMes` (`lib/modules/m10/rhd_mes.dart`) |  |
| Statistiques de garde | `m10-stats-gardes` | Réalisé | `EcranStatsGardes` (`lib/modules/m10/rhb_stats_gardes.dart`) |  |
| Statistiques des permanences | `m10-stats-permanences` | Réalisé | `EcranStatsPermanences` (`lib/modules/m10/rhb_stats_permanences.dart`) |  |
| Taux de présence par service | `m10-stats-presence` | Réalisé | `EcranStatsPresence` (`lib/modules/m10/rhb_stats_presence.dart`) |  |
| Présences & absences | `m10-presences` | Réalisé | `EcranPresences` (`lib/modules/m10/rhb_presences.dart`) |  |
| Congés | `m10-conges` | Réalisé | `EcranConges` (`lib/modules/m10/rha_conges.dart`) |  |
| Ordres de mission | `m10-missions` | Réalisé | `EcranMissions` (`lib/modules/m10/rha_missions.dart`) |  |
| Évaluations | `m10-evaluations` | Réalisé | `EcranEvaluations` (`lib/modules/m10/rhb_evaluations.dart`) |  |
| Sanctions | `m10-sanctions` | Réalisé | `EcranSanctions` (`lib/modules/m10/rhb_sanctions.dart`) |  |
| Primes | `m10-primes` | Réalisé | `EcranPrimes` (`lib/modules/m10/rhb_primes.dart`) |  |
| Événements du personnel | `m10-evenements` | Réalisé | `EcranEvenements` (`lib/modules/m10/rhc_evenements.dart`) |  |
| Frais de participation | `m10-participations` | Réalisé | `EcranParticipations` (`lib/modules/m10/rhc_participations.dart`) |  |
| Assurance du personnel | `m10-assurance-personnel` | Réalisé | `EcranAssurancePersonnel` (`lib/modules/m10/rhc_assurance_personnel.dart`) |  |
| Prestataires externes | `m10-prestataires` | Réalisé | `EcranPrestataires` (`lib/modules/m10/rha_prestataires.dart`) |  |
| Sécurité & entretien | `m10-securite-entretien` | Réalisé | `EcranSecuriteEntretien` (`lib/modules/m10/rhc_securite_entretien.dart`) |  |

### Méga-menu « Affectations et carrière » (`M10`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Affectation de poste | `m10-affectations` | Réalisé · Ajouté |  |  |
| Propositions à valider | `m10-remunerations-a-valider` | Réalisé · Ajouté |  |  |
| Grille salariale | `m10-grille-salariale` | Réalisé · Ajouté |  |  |

### Méga-menu « Personnel de soins » (`M14`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Prescripteurs & exécutants de soins | `m14-soignants` | Réalisé | `EcranSoignants` (`lib/modules/m14/soignants.dart`) |  |
| Fiche prescripteur / exécutant | `m14-soignant-fiche` | Réalisé · Ajouté |  |  |

### Méga-menu « Paie & Primes » (`M11`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Prêts et avances | `m11-prets-etudes` | Réalisé | `EcranPretsEtudes` (`lib/modules/m11/pai_prets.dart`) |  |
| Tableau de bord paie | `m11-dashboard` | Réalisé | `EcranDashboardPaie` (`lib/modules/m11/pai_tableau_bord.dart`) |  |
| Calcul de la paie | `m11-calcul` | Réalisé | `EcranCalculPaie` (`lib/modules/m11/pai_calcul.dart`) |  |
| Bulletins de paie | `m11-bulletins` | Réalisé | `EcranBulletins` (`lib/modules/m11/pai_bulletins.dart`) |  |
| Cotisations CNSS / ITS / VPS | `m11-cotisations` | Réalisé | `EcranCotisations` (`lib/modules/m11/pai_cotisations.dart`) |  |
| Heures supplémentaires | `m11-heures-sup` | Réalisé | `EcranHeuresSup` (`lib/modules/m11/pai_heures_avances.dart`) |  |
| Avances sur salaire | `m11-avances` | Réalisé | `EcranAvances` (`lib/modules/m11/pai_heures_avances.dart`) |  |
| Redevance ORTB | `m11-ortb` | Réalisé | `EcranOrtb` (`lib/modules/m11/pai_ortb.dart`) |  |
| Validation de la paie | `m11-validation` | Réalisé | `EcranValidationPaie` (`lib/modules/m11/pai_validation.dart`) |  |

## Ruban « Administration »

### Méga-menu « Administration & Ambulance » (`M13`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Courriers (départ / arrivée) | `m13-courriers` | Réalisé | `EcranCourriers` (`lib/modules/m13/adm_registres.dart`) |  |
| Réunions | `m13-reunions` | Réalisé | `EcranReunions` (`lib/modules/m13/adm_registres.dart`) |  |
| Événements & notifications | `m13-evenements` | Réalisé | `EcranEvenements` (`lib/modules/m10/rhc_evenements.dart`) |  |
| Plan de travail annuel (PTA) | `m13-plan-annuel` | Réalisé | `EcranPlanAnnuel` (`lib/modules/m13/pta_vues.dart`) |  |
| Notes de service | `m13-notes-service` | Réalisé | `EcranNotesService` (`lib/modules/m13/adm_vues.dart`) |  |
| Interventions ambulance | `m13-ambulance` | Réalisé | `EcranAmbulance` (`lib/modules/m13/adm_registres.dart`) |  |
| Répertoire des ambulances | `m13-repertoire-ambulances` | Réalisé | `EcranRepertoireAmbulances` (`lib/modules/m13/adm_vues.dart`) |  |
| Parc technique & maintenance | `m13-maintenance` | Réalisé | `EcranMaintenance` (`lib/modules/m13/adm_registres.dart`) |  |
| Validations en attente | `adm-validations` | Réalisé | `EcranValidations` (`lib/modules/m13/qual_validations.dart`) |  |
| Enquêtes & questionnaires | `adm-enquetes` | Réalisé | `EcranEnquetes` (`lib/modules/m13/qual_enquetes.dart`) |  |
| Satisfaction des patients | `adm-satisfaction` | Réalisé | `EcranSatisfaction` (`lib/modules/m13/qual_satisfaction.dart`) |  |

### Méga-menu « Gestion documentaire » (`GED`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Bibliothèque documentaire | `ged-bibliotheque` | Réalisé | `EcranBibliothequeGed` (`lib/modules/ged/ged_bibliotheque.dart`) |  |
| Workflow de validation | `ged-workflow` | Réalisé | `EcranWorkflowGed` (`lib/modules/ged/ged_workflow.dart`) |  |
| Archivage & conservation | `ged-archives` | Réalisé | `EcranArchivesGed` (`lib/modules/ged/ged_archives.dart`) |  |

### Méga-menu « Rapports & Impression » (`RAP`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Bibliothèque des états | `rapports-bibliotheque` | Réalisé | `EcranRapBibliotheque` (`lib/modules/rap/rap_bibliotheque.dart`) |  |
| États de la Direction | `rapports-direction` | Réalisé | `EcranRapDirection` (`lib/modules/rap/rap_direction.dart`) |  |
| Générateur de rapports | `rapports-generateur` | Réalisé | `EcranRapGenerateur` (`lib/modules/rap/rap_generateur.dart`) |  |
| Historique des éditions | `rapports-historique` | Réalisé | `EcranRapHistorique` (`lib/modules/rap/rap_historique.dart`) |  |

### Méga-menu « Importation de données » (`IMP`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Importation de données | `imp-accueil` | Réalisé | `EcranImportAccueil` (`lib/modules/imp/imp_ecrans.dart`) |  |

## Ruban « Système »

### Méga-menu « Sécurité & Utilisateurs » (`M14`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Utilisateurs | `m14-utilisateurs` | Réalisé | `EcranUtilisateurs` (`lib/modules/m14/utilisateurs.dart`) |  |
| Sécurité des utilisateurs | `m14-securite-utilisateurs` | Réalisé | `EcranSecuriteUtilisateurs` (`lib/modules/m14/securite_utilisateurs.dart`) |  |
| Rôles & permissions (RBAC) | `m14-roles` | Réalisé | `EcranRoles` (`lib/modules/m14/roles.dart`) |  |
| Sessions actives | `m14-sessions` | Réalisé | `EcranSessions` (`lib/modules/m14/sessions.dart`) |  |
| Journal d’audit | `m14-audit` | Réalisé | `EcranAudit` (`lib/modules/m14/audit.dart`) |  |
| Sauvegardes & restauration | `m14-sauvegardes` | Réalisé | `EcranSauvegardes` (`lib/modules/m14/sauvegardes.dart`) |  |
| Tâches planifiées | `m14-taches` | Réalisé | `EcranTaches` (`lib/modules/m14/taches.dart`) |  |

### Méga-menu « Configuration Clinique » (`CFG`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Organisation & organigramme | `cfg-organisation` | Réalisé | `EcranOrganisation` (`lib/modules/cfg/cfa_organisation.dart`) |  |
| Identité & papier à en-tête | `cfg-branding` | Réalisé | `EcranBranding` (`lib/modules/cfg/cfa_identite.dart`) |  |
| Tarifs et prix | `cfg-tarifs` | Réalisé | `EcranTarifsEtPrix` (`lib/modules/cfg/cft_tarifs.dart`) |  |
| Fiche analyse | `cfg-analyse-fiche` | Réalisé · Ajouté |  |  |
| Fiche acte / prestation | `cfg-acte-fiche` | Réalisé · Ajouté |  |  |
| Catalogue tarifaire | `cfg-catalogue` | Réalisé | `EcranCatalogueTarifaire` (`lib/modules/cfg/cfg_catalogue.dart`) |  |
| Catalogue de l’imagerie | `cfg-imagerie-catalogue` | Réalisé | `EcranImagerieCatalogue` (`lib/modules/cfg/cfa_imagerie.dart`) |  |
| Papier à en-tête officiel | `cfg-entetes` | Réalisé | `EcranEntetes` (`lib/modules/cfg/cfa_identite.dart`) |  |
| Types de pièces certifiantes | `cfg-types-piece` | Réalisé | `EcranTypesPiece` (`lib/modules/cfg/cfa_pieces.dart`) |  |
| Importation des types de pièces certifiantes | `imp-types-piece` | Réalisé · Ajouté |  |  |
| Rappels & messages | `cfg-rappels` | Réalisé | `EcranRappels` (`lib/modules/cfg/cfa_rappels.dart`) |  |
| Tarifs des certificats & attestations | `cfg-certificats` | Réalisé | `EcranCertificats` (`lib/modules/cfg/cfa_pieces.dart`) |  |
| Natures de facture | `cfg-natures-facture` | Réalisé | `EcranNaturesFacture` (`lib/modules/cfg/cfa_natures.dart`) |  |
| Opérateurs GSM (Mobile Money) | `cfg-operateurs-gsm` | Réalisé · Ajouté | `EcranOperateursGsm` (`lib/modules/cfg/cfg_operateurs_gsm.dart`) |  |
| Centres de coûts | `cfg-centres-couts` | Réalisé | `EcranCentresCouts` (`lib/modules/cfg/cfb_centres.dart`) |  |
| Règles métier versionnées | `cfg-regles` | Réalisé | `EcranRegles` (`lib/modules/cfg/cfb_regles.dart`) |  |
| Paramètres fiscaux (IFU / RCCM) | `cfg-fiscalite` | Réalisé | `EcranFiscalite` (`lib/modules/cfg/cfb_fiscal.dart`) |  |
| Paramètres comptables & obligations | `cfg-comptabilite` | Réalisé | `EcranComptabilite` (`lib/modules/cfg/cfb_fiscal.dart`) |  |
| Validations de l’AIB | `cfg-validations-aib` | Réalisé | `EcranValidationsAib` (`lib/modules/cfg/cfg_validations_aib.dart`) |  |
| Notifications | `cfg-notifications` | Réalisé | `EcranNotifications` (`lib/modules/cfg/cfb_notifications.dart`) |  |
| Fiches d’aide de l’assistant | `cfg-fiches-aide` | Réalisé | `EcranFichesAide` (`lib/modules/cfg/cfg_fiches_aide.dart`) |  |
| Mon compte | `cfg-compte` | Réalisé | `EcranCompte` (`lib/modules/cfg/cfb_compte.dart`) |  |
| Activité des modules | `cfg-modules` | Réalisé | `EcranModules` (`lib/modules/cfg/cfb_modules.dart`) |  |
| Paramètres système | `cfg-systeme` | Réalisé | `EcranSysteme` (`lib/modules/cfg/cfb_systeme.dart`) |  |
| Ce poste (mode fileul / mère) | `cfg-poste` | À porter | `ReglagesPoste` (`lib/modules/reglages_poste.dart`) |  |
| Synchronisation | `cfg-synchronisation` | Réalisé · Ajouté | `EcranSynchronisationFileul` (`lib/modules/mere/synchro_fileul_ecran.dart`) |  |
| Échanges entre postes (mode pair) | `cfg-pair` | Réalisé | `EcranPair` (`lib/modules/cfg/cfg_pair.dart`) |  |
| Messagerie (SMTP) | `cfg-smtp` | Réalisé | `EcranSmtp` (`lib/modules/cfg/cfg_smtp.dart`) |  |
| Export, import et mise à jour | `cfg-base-portable` | Réalisé | `EcranBasePortable` (`lib/modules/cfg/cfg_base_portable.dart`) |  |
| Tarifs de consultation | `m2-tarifs-consultation` | Réalisé | `EcranTarifsConsultation` (`lib/modules/m2/cs_tarifs_consultation.dart`) |  |

### Méga-menu « Importation de données » (`IMP`, non dessiné au ruban)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Jeux d’import et historique des lots | `imp-accueil` | Réalisé | `EcranImportAccueil` (`lib/modules/imp/imp_ecrans.dart`) |  |
| Importation du répertoire patients | `imp-patients` | Réalisé |  |  |
| Importation du personnel | `imp-personnel` | Réalisé |  |  |
| Importation de la grille salariale | `imp-grille-salariale` | Réalisé · Ajouté |  |  |
| Importation du catalogue des actes | `imp-actes` | Réalisé |  |  |
| Importation du catalogue des analyses | `imp-analyses` | Réalisé |  |  |
| Importation des fournisseurs | `imp-fournisseurs` | Réalisé |  |  |
| Importation des compagnies d’assurance | `imp-assureurs` | Réalisé |  |  |
| Importation des souscripteurs | `imp-souscripteurs` | Réalisé |  |  |
| Importation du plan comptable | `imp-plan-comptable` | Réalisé |  |  |
| Importation des soldes d’ouverture | `imp-soldes-ouverture` | Réalisé |  |  |
| Importation du référentiel produits | `imp-produits` | Réalisé |  |  |
| Importation du stock détail initial | `imp-stock-detail` | Réalisé |  |  |
| Importation d’un transfert gros → détail | `imp-transferts` | Réalisé |  |  |
| Importation d’un comptage d’inventaire | `imp-inventaire` | Réalisé |  |  |
| Importation des emplacements | `imp-emplacements` | Réalisé |  |  |
| Importation du registre des courriers | `imp-courriers` | Réalisé |  |  |
| Importation des natures de facture | `imp-natures-facture` | Réalisé |  |  |
| Importation des centres de coûts | `imp-centres-couts` | Réalisé |  |  |
| Importation des unités de mesure | `imp-unites-labo` | Réalisé |  |  |
| Importation du catalogue de l’imagerie | `imp-catalogue-imagerie` | Réalisé |  |  |
| Importation des prestataires externes | `imp-prestataires` | Réalisé |  |  |
| Importation des immobilisations | `imp-immobilisations` | Réalisé |  |  |
| Importation des budgets | `imp-budgets` | Réalisé |  |  |
| Importation des garanties des souscripteurs | `imp-garanties` | Réalisé |  |  |
| Importation des couvertures d’assurance | `imp-couvertures-assurance` | Réalisé |  |  |
| Importation des prix d’achat | `imp-tarifs-produits` | Réalisé |  |  |

## Ruban « Poste mère »

### Méga-menu « Exploitation de la synchronisation » (`MERE`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Supervision | `mere-supervision` | Réalisé | `EcranMraSupervision` (`lib/modules/mere/mra_supervision.dart`) |  |
| Synchronisation | `mere-synchronisation` | Réalisé · Ajouté | `EcranMrbSynchronisation` (`lib/modules/mere/mrb_synchronisation.dart`) |  |
| Appareils et appairage | `mere-appareils` | Réalisé | `EcranMraAppareils` (`lib/modules/mere/mra_supervision.dart`) |  |
| Demandes d’accès | `mere-demandes-acces` | Réalisé · Ajouté | `EcranDemandesAcces` (`lib/modules/mere/mrd_demandes_acces.dart`) |  |
| Reprise d’un poste | `mere-reprise-poste` | Réalisé | `EcranReprisePoste` (`lib/modules/mere/mrd_reprise_poste.dart`) |  |
| Conflits et doublons | `mere-conflits` | Réalisé | `EcranMraConflits` (`lib/modules/mere/mra_supervision.dart`) |  |
| « À traiter » consolidé | `mere-a-traiter` | Réalisé | `EcranMraATraiter` (`lib/modules/mere/mra_exploitation.dart`) |  |
| Journal des opérations | `mere-journal-operations` | Réalisé | `EcranMraJournalOperations` (`lib/modules/mere/mra_exploitation.dart`) |  |
| Plages de numéros et baux de stock | `mere-plages-baux` | Réalisé | `EcranMraPlagesBaux` (`lib/modules/mere/mra_exploitation.dart`) |  |
| Lots de tournée (mobiles) | `mere-lots-tournee` | Réalisé | `EcranMraLotsTournee` (`lib/modules/mere/mra_exploitation.dart`) |  |

### Méga-menu « Sécurité et continuité » (`MERE`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Journal technique | `mere-journal-technique` | Réalisé | `EcranJournalTechnique` (`lib/modules/mere/mrb_journal.dart`) |  |
| Sauvegardes et restauration | `mere-sauvegardes` | Réalisé | `EcranSauvegardesMere` (`lib/modules/mere/mrb_sauvegardes.dart`) |  |
| Clé de clinique | `mere-cle-clinique` | Réalisé | `EcranCleClinique` (`lib/modules/mere/mrb_cle.dart`) |  |
| Restaurer la clé de la clinique | `mere-cle-restauration` | Réalisé | `EcranCleRestauration` (`lib/modules/mere/mrd_cle_restauration.dart`) |  |
| Intégrité et altérations | `mere-integrite` | Réalisé | `EcranIntegrite` (`lib/modules/mere/mrb_integrite.dart`) |  |
| Réinitialisation de production | `mere-reinit` | Réalisé | `EcranReinitialisation` (`lib/modules/auth/acc_ecrans.dart`) |  |

### Méga-menu « Liaison avec le relais » (`MERE`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Relais en ligne | `mere-relais` | Réalisé | `EcranRelais` (`lib/modules/mere/mrb_relais.dart`) |  |
| Indicateurs publiés | `mere-indicateurs` | Réalisé | `EcranIndicateursPublies` (`lib/modules/mere/mrb_indicateurs.dart`) |  |
| Passerelle SMS | `mere-sms-passerelle` | Réalisé | `EcranSmsPasserelle` (`lib/modules/mere/mrb_sms.dart`) |  |
| Journal des envois SMS | `mere-sms-journal` | Réalisé | `EcranSmsJournal` (`lib/modules/mere/mrb_sms.dart`) |  |

### Méga-menu « Plateforme locale » (`MERE`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Service et démarrage | `mere-service` | Réalisé | `EcranMereService` (`lib/modules/mere/mrc_plateforme.dart`) |  |
| Base de données locale | `mere-base` | Réalisé | `EcranMereBase` (`lib/modules/mere/mrc_plateforme.dart`) |  |
| Réseau local | `mere-reseau` | Réalisé | `EcranMereReseau` (`lib/modules/mere/mrc_plateforme.dart`) |  |
| Planificateur | `mere-planificateur` | Réalisé | `EcranMerePlanificateur` (`lib/modules/mere/mrc_exploitation.dart`) |  |
| Notifications serveur | `mere-notifications` | Réalisé | `EcranMereNotifications` (`lib/modules/mere/mrc_exploitation.dart`) |  |

### Méga-menu « Cycle de vie » (`MERE`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Assistant de première mise en service | `mere-mise-en-service` | Réalisé | `EcranMereMiseEnService` (`lib/modules/mere/mrc_cycle.dart`) |  |
| Mises à jour et compatibilité | `mere-mises-a-jour` | Réalisé | `EcranMereMisesAJour` (`lib/modules/mere/mrc_cycle.dart`) |  |
| Import de migration | `mere-import` | Réalisé | `EcranMereImport` (`lib/modules/mere/mrc_cycle.dart`) |  |

## Ruban « Relais en ligne »

### Méga-menu « Relais en ligne (apps/web) » (`RLS`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Tableau de bord du relais | `rls-tableau` | Réalisé | `EcranRlsTableau` (`lib/modules/rls/rls_ecrans_a.dart`) |  |
| Appareils | `rls-appareils` | Réalisé | `EcranRlsAppareils` (`lib/modules/rls/rls_ecrans_a.dart`) |  |
| Boîtes aux lettres | `rls-boites` | Réalisé | `EcranRlsBoites` (`lib/modules/rls/rls_ecrans_a.dart`) |  |
| Codes d’appairage | `rls-codes` | Réalisé | `EcranRlsCodes` (`lib/modules/rls/rls_ecrans_a.dart`) |  |
| Indicateurs reçus | `rls-indicateurs` | Réalisé | `EcranRlsIndicateurs` (`lib/modules/rls/rls_ecrans_a.dart`) |  |
| Alertes et notifications | `rls-alertes` | Réalisé | `EcranRlsAlertes` (`lib/modules/rls/rls_ecrans_a.dart`) |  |
| Journal d’audit du relais | `rls-journal` | Réalisé | `EcranRlsJournal` (`lib/modules/rls/rls_ecrans_b.dart`) |  |
| Comptes superadmin | `rls-superadmin` | Réalisé | `EcranRlsSuperadmin` (`lib/modules/rls/rls_ecrans_b.dart`) |  |
| Paramètres du relais | `rls-parametres` | Réalisé | `EcranRlsParametres` (`lib/modules/rls/rls_ecrans_b.dart`) |  |
| Hébergement | `rls-hebergement` | Réalisé | `EcranRlsHebergement` (`lib/modules/rls/rls_ecrans_b.dart`) |  |
| Sauvegarde du relais | `rls-sauvegarde` | Réalisé | `EcranRlsSauvegarde` (`lib/modules/rls/rls_ecrans_b.dart`) |  |
| Preuve d’opacité | `rls-opacite` | Réalisé | `EcranRlsOpacite` (`lib/modules/rls/rls_ecrans_b.dart`) |  |

## Ruban « Pilotage »

### Méga-menu « Pilotage & analyse » (`PIL`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Direction | `dash-direction` | Réalisé | `EcranDirection` (`lib/modules/pil/pil_direction.dart`) |  |
| Statistiques de la Direction | `dash-da` | Réalisé | `EcranDa` (`lib/modules/pil/pil_direction.dart`) |  |
| Tableau de bord dynamique croisé | `dash-croise` | Réalisé | `EcranCroise` (`lib/modules/pil/pil_direction.dart`) |  |
| Administrateur | `dash-admin` | Réalisé | `EcranAdmin` (`lib/modules/pil/pil_direction.dart`) |  |
| Statistiques maternité & naissances | `m4-stats-maternite` | Réalisé | `EcranStatsMaternite` (`lib/modules/pil/pil_clinique.dart`) |  |
| Statistiques de l’imagerie médicale | `m2-stats-echographie` | Réalisé | `EcranStatsImagerie` (`lib/modules/pil/pil_clinique.dart`) |  |
| Statistiques des examens | `m5-stats-examens` | Réalisé | `EcranStatsExamens` (`lib/modules/pil/pil_clinique.dart`) |  |
| Statistiques des consultations | `m2-stats-consultations` | Réalisé | `EcranStatsConsultations` (`lib/modules/pil/pil_clinique.dart`) |  |
| Statistiques du bloc & anesthésie | `m3-stats-bloc` | Réalisé | `EcranStatsBloc` (`lib/modules/pil/pil_clinique.dart`) |  |
| Statistiques des hospitalisations | `m3-stats-hospitalisations` | Réalisé | `EcranStatsHospitalisations` (`lib/modules/pil/pil_clinique.dart`) |  |
| Coût global de l’agent | `m10-cout-agent` | Réalisé | `EcranCoutAgent` (`lib/modules/pil/pil_gestion.dart`) |  |
| Recettes & charges par groupe | `m12-rentabilite-groupes` | Réalisé | `EcranRentabiliteGroupes` (`lib/modules/pil/pil_gestion.dart`) |  |
| Tableau de bord décisionnel | `m12-tableau-decisionnel` | Réalisé | `EcranTableauDecisionnel` (`lib/modules/pil/pil_gestion.dart`) |  |
| Statistiques RH | `pil-stats-rh` | Réalisé · Ajouté | `EcranStatsRh` (`lib/modules/pil/pil_stats_rh.dart`) |  |

### Méga-menu « Gestion & trésorerie » (`M12`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Besoin en fonds de roulement | `m12-bfr` | Réalisé | `EcranBfr` (`lib/modules/m12/cpc_bfr.dart`) |  |
| Coût à l’activité | `m12-cout-activite` | Réalisé | `EcranCoutActivite` (`lib/modules/m12/cpc_cout_activite.dart`) |  |

### Méga-menu « Tableaux de bord par poste » (`DASH`)

| Menu (écran) | Identifiant | État | Réalisation dans le poste | Description |
|---|---|---|---|---|
| Médecin | `dash-medecin` | Réalisé | `EcranDashMedecin` (`lib/modules/dash/tba_medecin.dart`) |  |
| Infirmier / Sage-femme | `dash-infirmier` | Réalisé | `EcranDashInfirmier` (`lib/modules/dash/tba_infirmier.dart`) |  |
| Pharmacie | `dash-pharmacien` | Réalisé | `EcranDashPharmacien` (`lib/modules/dash/tba_pharmacien.dart`) |  |
| Biologiste médical | `dash-laborantin` | Réalisé | `EcranDashLaborantin` (`lib/modules/dash/tba_laborantin.dart`) |  |
| Gestionnaire de stock | `dash-stock` | Réalisé | `EcranDashStock` (`lib/modules/dash/tba_stock.dart`) |  |
| Caisse | `dash-caissier` | Réalisé | `EcranDashCaissier` (`lib/modules/dash/tba_caissier.dart`) |  |
| Comptabilité | `dash-comptable` | Réalisé | `EcranDashComptable` (`lib/modules/dash/tba_comptable.dart`) |  |
| Ressources humaines | `dash-rh` | Réalisé | `EcranDashRh` (`lib/modules/dash/tba_rh.dart`) |  |
| Accueil | `dash-receptionniste` | Réalisé | `EcranDashReception` (`lib/modules/dash/tba_reception.dart`) |  |
| Agent administratif | `dash-admin-agent` | Réalisé | `EcranDashAgentAdmin` (`lib/modules/dash/tba_agent_admin.dart`) |  |
| Ambulance | `dash-ambulancier` | Réalisé | `EcranDashAmbulancier` (`lib/modules/dash/tbb_postes.dart`) |  |
| Aide-soignante | `dash-aide-soignant` | Réalisé | `EcranDashAideSoignant` (`lib/modules/dash/tbb_postes.dart`) |  |
| Échographie | `dash-echographiste` | Réalisé | `EcranDashEchographiste` (`lib/modules/dash/tbb_postes.dart`) |  |
| Surveillant | `dash-surveillant` | Réalisé | `EcranDashSurveillant` (`lib/modules/dash/tbb_postes.dart`) |  |
| Assistant de Direction | `dash-assistant-comptable` | Réalisé | `EcranDashAssistantDirection` (`lib/modules/dash/tbb_postes.dart`) |  |
| Chirurgien | `dash-chirurgien` | Réalisé | `EcranDashChirurgien` (`lib/modules/dash/tbb_bloc.dart`) |  |
| Responsable Bloc Opératoire | `dash-responsable-bloc` | Réalisé · Ajouté | `EcranDashResponsableBloc` (`lib/modules/dash/tbb_responsable_bloc.dart`) |  |
| Anesthésiste | `dash-anesthesiste` | Réalisé | `EcranDashAnesthesiste` (`lib/modules/dash/tbb_bloc.dart`) |  |
| Assistant Comptable | `dash-aide-comptable` | Réalisé | `EcranDashAideComptable` (`lib/modules/dash/tbb_bloc.dart`) |  |
| Responsable Radiologie | `dash-responsable-radiologie` | Réalisé | `EcranDashResponsableRadiologie` (`lib/modules/dash/tbb_radiologie.dart`) |  |
| Responsable Maternité | `dash-sage-femme` | Réalisé | `EcranDashSageFemme` (`lib/modules/dash/tbb_responsables.dart`) |  |
| Responsable Assurance | `dash-responsable-assurance` | Réalisé | `EcranDashResponsableAssurance` (`lib/modules/dash/tbb_assurance.dart`) |  |
| Maternité | `dash-maternite` | Réalisé | `EcranDashMaternite` (`lib/modules/dash/tbb_maternite.dart`) |  |
| Espace patient | `dash-patient` | Réalisé | `EcranDashPatient` (`lib/modules/dash/tbb_patient.dart`) |  |

## Écrans à porter (liste de travail pour SIGH-CNT)

**Système** (1)
- Configuration Clinique › Ce poste (mode fileul / mère) (`cfg-poste`)

## Écrans ajoutés au ruban (hors maquette)

- `mecef-boitier` : Boîtier de ce poste (Finances › MECeF — Facture normalisée)
- `cfg-operateurs-gsm` : Opérateurs GSM (Mobile Money) (Système › Configuration Clinique)
- `m8-etat-caisse-modalite` : État de caisse par modalité (Finances › Facturation & Caisse)
- `m8-factures-tiers` : Factures à un tiers (Finances › Facturation & Caisse)
- `m8-rapprochement-mm` : Rapprochement Mobile Money (Finances › Facturation & Caisse)
- `m8-sessions-caisse` : Sessions de caisse (Finances › Facturation & Caisse)
- `m8-remboursements-caisse` : Bons de retour et remboursements (Finances › Facturation & Caisse)
- `m8-credits-patients` : Crédits patients (avoirs à rendre) (Finances › Facturation & Caisse)
- `m8-parametres-caisse` : Paramètres de caisse (Finances › Facturation & Caisse)
- `m1-elements-medicaux` : Éléments médicaux (Soins › Patients & Dossier médical)
- `m3-bloc-programmation` : Programmation du bloc (Hospitalisation › Hospitalisation)
- `m3-bloc-dossier` : Dossier opératoire (Hospitalisation › Hospitalisation)
- `dash-responsable-bloc` : Responsable Bloc Opératoire (Pilotage › Tableaux de bord par poste)
- `m3-poste-soins` : Mon service (poste de soins) (Hospitalisation › Hospitalisation)
- `m8-facture-fiche` : Fiche facture (Finances › Facturation & Caisse)
- `m7-facture-fournisseur-fiche` : Fiche facture fournisseur (Logistique › Achats & Fournisseurs)
- `m7-fournisseur-fiche` : Fiche fournisseur (Logistique › Achats & Fournisseurs)
- `m9-compagnie-fiche` : Fiche compagnie d’assurance (Finances › Assurances & Créances)
- `m6-produit-fiche` : Fiche médicament / produit (Logistique › Pharmacie & Stocks)
- `cfg-acte-fiche` : Fiche acte / prestation (Système › Configuration Clinique)
- `m1-piece-fiche` : Fiche certificat / attestation (Soins › Patients & Dossier médical)
- `m5-resultat-fiche` : Fiche résultat de laboratoire (Soins › Laboratoire)
- `m14-soignant-fiche` : Fiche prescripteur / exécutant (RH › Personnel de soins)
- `cfg-analyse-fiche` : Fiche analyse (Système › Configuration Clinique)
- `m12-compte-fiche` : Fiche compte comptable (Finances › Comptabilité SYSCOHADA)
- `mere-synchronisation` : Synchronisation (Poste mère › Exploitation de la synchronisation)
- `cfg-synchronisation` : Synchronisation (Système › Configuration Clinique)
- `mere-demandes-acces` : Demandes d’accès (Poste mère › Exploitation de la synchronisation)
- `m10-affectations` : Affectation de poste (RH › Affectations et carrière)
- `pil-stats-rh` : Statistiques RH (Pilotage › Pilotage & analyse)
- `m10-remunerations-a-valider` : Propositions à valider (RH › Affectations et carrière)
- `m10-grille-salariale` : Grille salariale (RH › Affectations et carrière)
- `imp-grille-salariale` : Importation de la grille salariale (Système › Importation de données)
- `imp-types-piece` : Importation des types de pièces certifiantes (Système › Configuration Clinique)

