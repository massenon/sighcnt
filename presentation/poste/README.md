# Dossier de présentation, spécimens des pièces imprimées du poste

Ce dossier réunit **un spécimen de chaque document imprimable produit par le poste Flutter SIGH-CNT** de la **CLINIQUE NASSIERA TOO SARL** (Natitingou) : factures, ticket de caisse, reçus, ordonnance,
bulletins d’analyses, comptes rendus, certificats, bons de commande, de livraison, de sortie et de transfert, bulletins de paie, états comptables, états de stock, badge, états d’imagerie, rapports de la
Direction… Il sert à **montrer le papier** (à une réunion, à un auditeur, à l’imprimeur) sans ouvrir le logiciel.

Il complète, sans le remplacer, le dossier `presentation/` voisin, qui montre les états de la **maquette** (`prototype_html/`) : ici ce sont les PDF que **produit le poste de la cible**, par son propre
gabarit d’impression (`apps/poste/lib/impression`).

> **Ce sont des spécimens de démonstration.** Toutes les données viennent du **jeu de démonstration livré** avec le poste (`apps/poste/assets/donnees/jeu`) ; ce qu’il ne porte pas est dit plus bas.
> Aucun de ces documents n’a de valeur : une mention diagonale **« SPÉCIMEN · DONNÉES FICTIVES »** est apposée sur chaque page **après coup** (`tool/specimens/tamponner.py`), le gabarit d’impression du
> logiciel n’est pas modifié pour cela, et les vraies pièces n’ont pas cette mention.

**241 spécimens** en 22 rubriques, 316 pages, 9.8 Mo (le plus lourd : m04-maternite/dossier-obstetrical.pdf, 86 Ko).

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

### M1 : Patients & Dossier médical

- [Antécédents et allergies par dossier](m01-patients/antecedents-et-allergies-par-dossier.pdf) (1 p.)
- [ATTESTATION DE GROSSESSE](m01-patients/attestation-de-grossesse.pdf) (1 p.)
- [Carte d’assurance](m01-patients/carte-d-assurance.pdf) (1 p.)
- [CERTIFICAT MÉDICAL DE DÉCÈS](m01-patients/certificat-medical-de-deces.pdf) (1 p.)
- [CERTIFICAT MÉDICAL DE NON CONTRE-INDICATION AUX ACTIVITÉS PHYSIQUES ET SPORTIVES](m01-patients/certificat-medical-de-non-contre-indication-aux-activites-physiques-et-s.pdf) (1 p.)
- [CERTIFICAT MÉDICAL DE NON-INFIRMITÉ](m01-patients/certificat-medical-de-non-infirmite.pdf) (1 p.)
- [CERTIFICAT MÉDICAL DE VISITE ET DE CONTRE-VISITE](m01-patients/certificat-medical-de-visite-et-de-contre-visite.pdf) (1 p.)
- [CERTIFICAT MÉDICAL D’ACCOUCHEMENT](m01-patients/certificat-medical-d-accouchement.pdf) (1 p.)
- [CERTIFICAT MÉDICAL D’ARRÊT DE TRAVAIL ET/OU D’HOSPITALISATION](m01-patients/certificat-medical-d-arret-de-travail-et-ou-d-hospitalisation.pdf) (1 p.)
- [CERTIFICAT MÉDICAL PRÉNUPTIAL](m01-patients/certificat-medical-prenuptial.pdf) (1 p.)
- [Demandes d’analyses : patients externes](m01-patients/demandes-d-analyses-patients-externes.pdf) (1 p.)
- [Dossier complet du patient](m01-patients/dossier-complet-du-patient.pdf) (2 p.)
- [FICHE DE RÉFÉRENCE](m01-patients/fiche-de-reference.pdf) (2 p.)
- [Fiche patient](m01-patients/fiche-patient.pdf) (2 p.)
- [État d’avancement de la numérisation](m01-patients/etat-d-avancement-de-la-numerisation.pdf) (1 p.)

### M2 : RDV, Visites & Consultations

- [Agenda : BASSONGUI Chabi Séko](m02-rdv-consultations/agenda-bassongui-chabi-seko.pdf) (1 p.)
- [Compte rendu de consultation](m02-rdv-consultations/compte-rendu-de-consultation.pdf) (1 p.)
- [DOSSIER DE CONSULTATION](m02-rdv-consultations/dossier-de-consultation.pdf) (1 p.)
- [FICHE D’APTITUDE, MÉDECINE DU TRAVAIL](m02-rdv-consultations/fiche-d-aptitude-medecine-du-travail.pdf) (1 p.)
- [IRM DU GENOU](m02-rdv-consultations/irm-du-genou.pdf) (1 p.)
- [IRM DU RACHIS LOMBAIRE](m02-rdv-consultations/irm-du-rachis-lombaire.pdf) (1 p.)
- [MAMMOGRAPHIE BILATÉRALE DE DÉPISTAGE](m02-rdv-consultations/mammographie-bilaterale-de-depistage.pdf) (1 p.)
- [Ordonnance médicale](m02-rdv-consultations/ordonnance-medicale.pdf) (1 p.)
- [RADIOGRAPHIE DU RACHIS](m02-rdv-consultations/radiographie-du-rachis.pdf) (1 p.)
- [RADIOGRAPHIE D’UN MEMBRE](m02-rdv-consultations/radiographie-d-un-membre.pdf) (1 p.)
- [SCANNER CÉRÉBRAL](m02-rdv-consultations/scanner-cerebral.pdf) (1 p.)
- [SCANNER DU RACHIS](m02-rdv-consultations/scanner-du-rachis.pdf) (1 p.)
- [Tableau de morbidité](m02-rdv-consultations/tableau-de-morbidite.pdf) (1 p.)
- [Types de consultation et prix en vigueur](m02-rdv-consultations/types-de-consultation-et-prix-en-vigueur.pdf) (1 p.)
- [À exécuter : examens réglés](m02-rdv-consultations/a-executer-examens-regles.pdf) (1 p.)
- [ÉCHOGRAPHIE PELVIENNE](m02-rdv-consultations/echographie-pelvienne.pdf) (1 p.)
- [ÉLECTROCARDIOGRAMME (ECG)](m02-rdv-consultations/electrocardiogramme-ecg.pdf) (1 p.)

### SPEC : Spécialités médicales

- [COMPTE RENDU DE CONSULTATION, CARDIOLOGIE](m02-specialites/compte-rendu-de-consultation-cardiologie.pdf) (1 p.)

### M3 : Hospitalisation

- [BON DE PANSEMENT](m03-hospitalisation/bon-de-pansement.pdf) (1 p.)
- [Bon de sortie d’hospitalisation](m03-hospitalisation/bon-de-sortie-d-hospitalisation.pdf) (1 p.)
- [Bon d’admission](m03-hospitalisation/bon-d-admission.pdf) (1 p.)
- [COMPTE RENDU OPÉRATOIRE](m03-hospitalisation/compte-rendu-operatoire.pdf) (1 p.)
- [CONSULTATION PRÉ-ANESTHÉSIQUE](m03-hospitalisation/consultation-pre-anesthesique.pdf) (1 p.)
- [Feuille de mise en observation](m03-hospitalisation/feuille-de-mise-en-observation.pdf) (1 p.)
- [Feuille de soins](m03-hospitalisation/feuille-de-soins.pdf) (1 p.)
- [Feuille de température](m03-hospitalisation/feuille-de-temperature.pdf) (2 p.)
- [Plan d’occupation des lits](m03-hospitalisation/plan-d-occupation-des-lits.pdf) (1 p.)
- [RAPPORT MÉDICAL](m03-hospitalisation/rapport-medical.pdf) (1 p.)
- [Relevés de constantes](m03-hospitalisation/releves-de-constantes.pdf) (1 p.)
- [Référentiel des lits](m03-hospitalisation/referentiel-des-lits.pdf) (1 p.)
- [Sortie contre avis médical](m03-hospitalisation/sortie-contre-avis-medical.pdf) (1 p.)

### M4 : Maternité, Naissances & Décès

- [Attestation de naissance](m04-maternite/attestation-de-naissance.pdf) (1 p.)
- [Carte maternelle : suivi CPN](m04-maternite/carte-maternelle-suivi-cpn.pdf) (1 p.)
- [CERTIFICAT DE REPOS](m04-maternite/certificat-de-repos.pdf) (1 p.)
- [Consultation post-natale](m04-maternite/consultation-post-natale.pdf) (1 p.)
- [Dossier obstétrical](m04-maternite/dossier-obstetrical.pdf) (6 p.)
- [Déclaration de décès](m04-maternite/declaration-de-deces.pdf) (1 p.)
- [Fiche de planification familiale](m04-maternite/fiche-de-planification-familiale.pdf) (1 p.)
- [Fiche de suivi de grossesse](m04-maternite/fiche-de-suivi-de-grossesse.pdf) (1 p.)
- [Fiche d’accouchement](m04-maternite/fiche-d-accouchement.pdf) (1 p.)
- [PARTOGRAPHIE](m04-maternite/partographie.pdf) (1 p.)
- [Registre SONUB / SONUC : fiche d’urgence](m04-maternite/registre-sonub-sonuc-fiche-d-urgence.pdf) (1 p.)
- [Volet nouveau-né](m04-maternite/volet-nouveau-ne.pdf) (1 p.)

### M5 : Laboratoire

- [Activité du laboratoire d’analyses biomédicales](m05-laboratoire/activite-du-laboratoire-d-analyses-biomedicales.pdf) (1 p.)
- [Bon de demande de sang](m05-laboratoire/bon-de-demande-de-sang.pdf) (1 p.)
- [Bon de prélèvement](m05-laboratoire/bon-de-prelevement.pdf) (1 p.)
- [Bon d’expression de besoins : Laboratoire](m05-laboratoire/bon-d-expression-de-besoins-laboratoire.pdf) (1 p.)
- [Bulletin d’analyses bio-médicales](m05-laboratoire/bulletin-d-analyses-bio-medicales.pdf) (1 p.)
- [Carte de donneur de sang](m05-laboratoire/carte-de-donneur-de-sang.pdf) (1 p.)
- [Patients attendus en salle de prélèvement](m05-laboratoire/patients-attendus-en-salle-de-prelevement.pdf) (1 p.)
- [Références de laboratoire : état du stock](m05-laboratoire/references-de-laboratoire-etat-du-stock.pdf) (1 p.)
- [Référentiel des valeurs de référence](m05-laboratoire/referentiel-des-valeurs-de-reference.pdf) (7 p.)
- [Résultat d’analyse de laboratoire](m05-laboratoire/resultat-d-analyse-de-laboratoire.pdf) (1 p.)
- [Stock des réactifs et consommables](m05-laboratoire/stock-des-reactifs-et-consommables.pdf) (1 p.)
- [Tarifs des analyses de laboratoire](m05-laboratoire/tarifs-des-analyses-de-laboratoire.pdf) (2 p.)
- [Variables et valeurs de référence](m05-laboratoire/variables-et-valeurs-de-reference.pdf) (1 p.)

### M6 : Pharmacie & Stocks

- [Bon de sortie de stock : dispensation](m06-pharmacie-stocks/bon-de-sortie-de-stock-dispensation.pdf) (1 p.)
- [Bon de transfert de stock](m06-pharmacie-stocks/bon-de-transfert-de-stock.pdf) (1 p.)
- [Bon d’expression de besoins](m06-pharmacie-stocks/bon-d-expression-de-besoins.pdf) (1 p.)
- [Bordereau de reprise du stock initial](m06-pharmacie-stocks/bordereau-de-reprise-du-stock-initial.pdf) (4 p.)
- [Constat de pertes et casses](m06-pharmacie-stocks/constat-de-pertes-et-casses.pdf) (2 p.)
- [Fiche article](m06-pharmacie-stocks/fiche-article.pdf) (1 p.)
- [Fiche de lot](m06-pharmacie-stocks/fiche-de-lot.pdf) (1 p.)
- [Point détaillé des ventes](m06-pharmacie-stocks/point-detaille-des-ventes.pdf) (1 p.)
- [Point global des ventes](m06-pharmacie-stocks/point-global-des-ventes.pdf) (1 p.)
- [Registre des pertes et casses](m06-pharmacie-stocks/registre-des-pertes-et-casses.pdf) (1 p.)
- [Registre des transferts gros → détail](m06-pharmacie-stocks/registre-des-transferts-gros-detail.pdf) (6 p.)
- [Référentiel des emplacements](m06-pharmacie-stocks/referentiel-des-emplacements.pdf) (1 p.)
- [Stock restant à la pharmacie](m06-pharmacie-stocks/stock-restant-a-la-pharmacie.pdf) (5 p.)
- [État des produits périmés](m06-pharmacie-stocks/etat-des-produits-perimes.pdf) (2 p.)
- [État du stock détail (pharmacie d’urgence)](m06-pharmacie-stocks/etat-du-stock-detail-pharmacie-d-urgence.pdf) (4 p.)
- [État du stock gros (magasin central)](m06-pharmacie-stocks/etat-du-stock-gros-magasin-central.pdf) (4 p.)
- [État détaillé des articles transférés](m06-pharmacie-stocks/etat-detaille-des-articles-transferes.pdf) (5 p.)
- [État d’inventaire](m06-pharmacie-stocks/etat-d-inventaire.pdf) (1 p.)
- [Étiquettes produits](m06-pharmacie-stocks/etiquettes-produits.pdf) (1 p.)

### M7 : Achats & Fournisseurs

- [Bon de commande](m07-achats/bon-de-commande.pdf) (1 p.)
- [Bon de livraison](m07-achats/bon-de-livraison.pdf) (1 p.)
- [Bon de livraison, lot et péremption par ligne](m07-achats/bon-de-livraison-lot-et-peremption-par-ligne.pdf) (1 p.)
- [Bons de commande](m07-achats/bons-de-commande.pdf) (1 p.)
- [Bons de livraison](m07-achats/bons-de-livraison.pdf) (1 p.)
- [Commandes en attente de réception](m07-achats/commandes-en-attente-de-reception.pdf) (1 p.)
- [Factures fournisseurs](m07-achats/factures-fournisseurs.pdf) (1 p.)
- [Fiche fournisseur](m07-achats/fiche-fournisseur.pdf) (1 p.)
- [PROCÈS-VERBAL DE RÉCEPTION](m07-achats/proces-verbal-de-reception.pdf) (1 p.)
- [Procès-verbal de réception, consommables](m07-achats/proces-verbal-de-reception-consommables.pdf) (1 p.)
- [Procès-verbal de réception, réactifs](m07-achats/proces-verbal-de-reception-reactifs.pdf) (1 p.)
- [Registre des procès-verbaux](m07-achats/registre-des-proces-verbaux.pdf) (1 p.)
- [Écarts entre commande et livraison](m07-achats/ecarts-entre-commande-et-livraison.pdf) (1 p.)
- [État des écarts de livraison](m07-achats/etat-des-ecarts-de-livraison.pdf) (1 p.)

### M8 : Facturation & Caisse

- [Attestation de remboursement](m08-facturation-caisse/attestation-de-remboursement.pdf) (1 p.)
- [Avis d’annulation de facture](m08-facturation-caisse/avis-d-annulation-de-facture.pdf) (1 p.)
- [Engagement de paiement](m08-facturation-caisse/engagement-de-paiement.pdf) (1 p.)
- [Facture d’avoir](m08-facturation-caisse/facture-d-avoir.pdf) (1 p.)
- [Facture normalisée](m08-facturation-caisse/facture-normalisee.pdf) (1 p.)
- [Facture pro-forma](m08-facturation-caisse/facture-pro-forma.pdf) (1 p.)
- [Facture pro-forma, mention de réservation d’exemple](m08-facturation-caisse/facture-pro-forma-mention-de-reservation-d-exemple.pdf) (1 p.)
- [Facture à un tiers payeur](m08-facturation-caisse/facture-a-un-tiers-payeur.pdf) (1 p.)
- [Recettes : journalière](m08-facturation-caisse/recettes-journaliere.pdf) (1 p.)
- [Reçu de paiement](m08-facturation-caisse/recu-de-paiement.pdf) (1 p.)
- [Ticket de caisse 80 mm](m08-facturation-caisse/ticket-de-caisse-80-mm.pdf) (1 p.), Rouleau 80 mm (gabarit distinct du A4) : bloc MECeF (NIM, code DGI, compteurs).
- [État des recettes](m08-facturation-caisse/etat-des-recettes.pdf) (1 p.)

### M9 : Assurances & Créances

- [Attestation de prise en charge](m09-assurances/attestation-de-prise-en-charge.pdf) (1 p.)
- [Balance âgée des créances par compagnie](m09-assurances/balance-agee-des-creances-par-compagnie.pdf) (1 p.)
- [Convention de prise en charge](m09-assurances/convention-de-prise-en-charge.pdf) (1 p.)
- [FACTURE MÈRE : AFRICAINE DES ASSURANCES](m09-assurances/facture-mere-africaine-des-assurances.pdf) (1 p.)
- [FACTURE MÈRE : NSIA ASSURANCE](m09-assurances/facture-mere-nsia-assurance.pdf) (1 p.)
- [Factures avec prise en charge](m09-assurances/factures-avec-prise-en-charge.pdf) (1 p.)
- [Fiche compagnie d’assurance](m09-assurances/fiche-compagnie-d-assurance.pdf) (1 p.)
- [État des créances : tiers payeurs](m09-assurances/etat-des-creances-tiers-payeurs.pdf) (1 p.)

### MECeF : Facture normalisée

- [Avoir sur facture normalisée](mecef/avoir-sur-facture-normalisee.pdf) (1 p.)
- [Facture de vente : normalisée](mecef/facture-de-vente-normalisee.pdf) (1 p.)
- [Facture normalisée, coordonnées bancaires d’exemple](mecef/facture-normalisee-coordonnees-bancaires-d-exemple.pdf) (1 p.)
- [Journal fiscal](mecef/journal-fiscal.pdf) (1 p.)
- [Registre des avoirs](mecef/registre-des-avoirs.pdf) (1 p.)

### M10 : Ressources humaines

- [Agents de sécurité et d’entretien](m10-ressources-humaines/agents-de-securite-et-d-entretien.pdf) (1 p.)
- [Agents sans badge en cours](m10-ressources-humaines/agents-sans-badge-en-cours.pdf) (1 p.)
- [Badge du personnel, carte CR80](m10-ressources-humaines/badge-du-personnel-carte-cr80.pdf) (2 p.), Carte CR80 (85,6 × 54 mm), recto puis verso ; ni IFU ni RCCM.
- [Badges en cours de validité](m10-ressources-humaines/badges-en-cours-de-validite.pdf) (1 p.)
- [Badges imprimables](m10-ressources-humaines/badges-imprimables.pdf) (1 p.)
- [Barème d’évaluation : NS 131/07/DM/DA/CNT/2026](m10-ressources-humaines/bareme-d-evaluation-ns-131-07-dm-da-cnt-2026.pdf) (1 p.)
- [Contrat de travail](m10-ressources-humaines/contrat-de-travail.pdf) (1 p.)
- [DESCRIPTION DE POSTE](m10-ressources-humaines/description-de-poste.pdf) (1 p.)
- [Décision de congé](m10-ressources-humaines/decision-de-conge.pdf) (1 p.)
- [Fiche d’Évaluation du mois de SEPTEMBRE 2026](m10-ressources-humaines/fiche-d-evaluation-du-mois-de-septembre-2026.pdf) (1 p.)
- [Fiche individuelle de l’agent](m10-ressources-humaines/fiche-individuelle-de-l-agent.pdf) (1 p.)
- [Liste de collecte : participation du personnel](m10-ressources-humaines/liste-de-collecte-participation-du-personnel.pdf) (2 p.)
- [Note de service](m10-ressources-humaines/note-de-service.pdf) (1 p.)
- [Note de service : primes diverses](m10-ressources-humaines/note-de-service-primes-diverses.pdf) (1 p.)
- [Notification de sanction](m10-ressources-humaines/notification-de-sanction.pdf) (1 p.)
- [Ordre de mission](m10-ressources-humaines/ordre-de-mission.pdf) (1 p.)
- [Planche de badges (A4)](m10-ressources-humaines/planche-de-badges-a4.pdf) (2 p.), Planche de cartes CR80 (recto puis verso).
- [Planning de garde et de permanence](m10-ressources-humaines/planning-de-garde-et-de-permanence.pdf) (1 p.)
- [Planning des agents de sécurité et d’entretien](m10-ressources-humaines/planning-des-agents-de-securite-et-d-entretien.pdf) (1 p.)
- [Prestations prises en charge : Douze derniers mois](m10-ressources-humaines/prestations-prises-en-charge-douze-derniers-mois.pdf) (1 p.)
- [Primes acquises : novembre 2026](m10-ressources-humaines/primes-acquises-novembre-2026.pdf) (1 p.)
- [Registre des participations](m10-ressources-humaines/registre-des-participations.pdf) (1 p.)
- [Registre des sanctions](m10-ressources-humaines/registre-des-sanctions.pdf) (1 p.)
- [Registre des vacations](m10-ressources-humaines/registre-des-vacations.pdf) (1 p.)
- [Reçu de participation](m10-ressources-humaines/recu-de-participation.pdf) (1 p.)
- [Statistiques des permanences](m10-ressources-humaines/statistiques-des-permanences.pdf) (1 p.)
- [Taux de présence par service](m10-ressources-humaines/taux-de-presence-par-service.pdf) (1 p.)
- [État de la prise en charge du personnel](m10-ressources-humaines/etat-de-la-prise-en-charge-du-personnel.pdf) (1 p.)
- [État de rémunération : prestataire externe](m10-ressources-humaines/etat-de-remuneration-prestataire-externe.pdf) (1 p.)
- [État des gardes effectuées](m10-ressources-humaines/etat-des-gardes-effectuees.pdf) (1 p.)
- [État des participations du personnel](m10-ressources-humaines/etat-des-participations-du-personnel.pdf) (2 p.)
- [État des primes diverses](m10-ressources-humaines/etat-des-primes-diverses.pdf) (1 p.)
- [État des présences et absences](m10-ressources-humaines/etat-des-presences-et-absences.pdf) (1 p.)
- [Événements](m10-ressources-humaines/evenements.pdf) (1 p.)

### M11 : Paie & Primes

- [Bulletin de paie](m11-paie/bulletin-de-paie.pdf) (1 p.)
- [Demande d’avance sur salaire](m11-paie/demande-d-avance-sur-salaire.pdf) (1 p.)
- [Détail des cotisations : novembre 2026](m11-paie/detail-des-cotisations-novembre-2026.pdf) (1 p.)
- [Journal de paie](m11-paie/journal-de-paie.pdf) (2 p.)
- [Redevances par agent : novembre 2026](m11-paie/redevances-par-agent-novembre-2026.pdf) (1 p.)
- [État de l’impôt sur les traitements et salaires](m11-paie/etat-de-l-impot-sur-les-traitements-et-salaires.pdf) (2 p.)
- [État des cotisations CNSS](m11-paie/etat-des-cotisations-cnss.pdf) (2 p.)
- [État des redevances ORTB](m11-paie/etat-des-redevances-ortb.pdf) (2 p.)
- [État du versement patronal de solidarité](m11-paie/etat-du-versement-patronal-de-solidarite.pdf) (2 p.)

### M12 : Comptabilité SYSCOHADA

- [401000 : Fournisseurs](m12-comptabilite/401000-fournisseurs.pdf) (1 p.)
- [Balance analytique](m12-comptabilite/balance-analytique.pdf) (1 p.)
- [Balance générale des comptes](m12-comptabilite/balance-generale-des-comptes.pdf) (1 p.)
- [Besoin en fonds de roulement](m12-comptabilite/besoin-en-fonds-de-roulement.pdf) (1 p.)
- [Bilan](m12-comptabilite/bilan.pdf) (2 p.)
- [Bilan d’ouverture : à-nouveaux](m12-comptabilite/bilan-d-ouverture-a-nouveaux.pdf) (1 p.)
- [Compte de résultat](m12-comptabilite/compte-de-resultat.pdf) (2 p.)
- [Compte de résultat : exercice 2025](m12-comptabilite/compte-de-resultat-exercice-2025.pdf) (2 p.)
- [Comptes bancaires de la clinique](m12-comptabilite/comptes-bancaires-de-la-clinique.pdf) (1 p.)
- [Coût à l’activité : marge sur consommables](m12-comptabilite/cout-a-l-activite-marge-sur-consommables.pdf) (1 p.)
- [Exercices comptables](m12-comptabilite/exercices-comptables.pdf) (1 p.)
- [Fiche de synthèse des principaux indicateurs financiers](m12-comptabilite/fiche-de-synthese-des-principaux-indicateurs-financiers.pdf) (2 p.)
- [Fiche d’immobilisation & plan d’amortissement](m12-comptabilite/fiche-d-immobilisation-plan-d-amortissement.pdf) (1 p.)
- [Grand livre](m12-comptabilite/grand-livre.pdf) (2 p.)
- [Journal comptable](m12-comptabilite/journal-comptable.pdf) (2 p.)
- [Journaux comptables](m12-comptabilite/journaux-comptables.pdf) (1 p.)
- [Justificatif de paiement : obligation fiscale](m12-comptabilite/justificatif-de-paiement-obligation-fiscale.pdf) (1 p.)
- [Lignes du compte 401000](m12-comptabilite/lignes-du-compte-401000.pdf) (1 p.)
- [Marge sur consommables par groupe de prestation](m12-comptabilite/marge-sur-consommables-par-groupe-de-prestation.pdf) (1 p.)
- [Nature des charges : proposition corrigeable](m12-comptabilite/nature-des-charges-proposition-corrigeable.pdf) (1 p.)
- [Pièce de dépense](m12-comptabilite/piece-de-depense.pdf) (1 p.)
- [Plan comptable SYSCOHADA](m12-comptabilite/plan-comptable-syscohada.pdf) (3 p.)
- [Périodes comptables : exercice 2026](m12-comptabilite/periodes-comptables-exercice-2026.pdf) (1 p.)
- [Report des immobilisations à l’actif du bilan](m12-comptabilite/report-des-immobilisations-a-l-actif-du-bilan.pdf) (1 p.)
- [Résultat par centre de coûts](m12-comptabilite/resultat-par-centre-de-couts.pdf) (1 p.)
- [Seuil de rentabilité](m12-comptabilite/seuil-de-rentabilite.pdf) (1 p.)
- [Tableau des flux de trésorerie](m12-comptabilite/tableau-des-flux-de-tresorerie.pdf) (2 p.)
- [Versions du barème](m12-comptabilite/versions-du-bareme.pdf) (1 p.)
- [État de rapprochement bancaire](m12-comptabilite/etat-de-rapprochement-bancaire.pdf) (1 p.)
- [État des dépenses de trésorerie](m12-comptabilite/etat-des-depenses-de-tresorerie.pdf) (7 p.)

### M13 : Administration & Ambulance

- [Bilan du plan annuel de travail](m13-administration/bilan-du-plan-annuel-de-travail.pdf) (1 p.)
- [Compte rendu de réunion](m13-administration/compte-rendu-de-reunion.pdf) (1 p.)
- [Détail des actions](m13-administration/detail-des-actions.pdf) (1 p.)
- [Fiche de courrier](m13-administration/fiche-de-courrier.pdf) (1 p.)
- [Fiche d’intervention : ambulance](m13-administration/fiche-d-intervention-ambulance.pdf) (1 p.)
- [Fiche d’équipement](m13-administration/fiche-d-equipement.pdf) (1 p.)
- [Modèles](m13-administration/modeles.pdf) (1 p.)
- [Plan annuel de travail](m13-administration/plan-annuel-de-travail.pdf) (1 p.)
- [Registre du courrier](m13-administration/registre-du-courrier.pdf) (2 p.)
- [Tous les événements](m13-administration/tous-les-evenements.pdf) (1 p.)

### M14 : Sécurité & Utilisateurs

- [Fiche de compte utilisateur](m14-securite/fiche-de-compte-utilisateur.pdf) (1 p.)
- [Fichiers de sauvegarde disponibles](m14-securite/fichiers-de-sauvegarde-disponibles.pdf) (1 p.)
- [Journal des sauvegardes](m14-securite/journal-des-sauvegardes.pdf) (2 p.)
- [Journal d’audit](m14-securite/journal-d-audit.pdf) (3 p.)
- [Matrice des droits d’accès (RBAC)](m14-securite/matrice-des-droits-d-acces-rbac.pdf) (2 p.)
- [Politique de sécurité des comptes](m14-securite/politique-de-securite-des-comptes.pdf) (1 p.)
- [Sessions](m14-securite/sessions.pdf) (1 p.)

### GED : Gestion documentaire

- [Bordereau d’archivage documentaire](ged/bordereau-d-archivage-documentaire.pdf) (3 p.)
- [Cycle de vie des documents](ged/cycle-de-vie-des-documents.pdf) (1 p.)
- [Documents en attente de validation](ged/documents-en-attente-de-validation.pdf) (1 p.)
- [Fiche documentaire](ged/fiche-documentaire.pdf) (1 p.)

### RAP : Rapports & Impression

- [Journal des éditions](rap-etats/journal-des-editions.pdf) (1 p.)
- [Point mensuel : par client](rap-etats/point-mensuel-par-client.pdf) (1 p.)
- [Rapport d’activité](rap-etats/rapport-d-activite.pdf) (1 p.)

### PIL : Pilotage & analyse

- [Détail par examen](pil-pilotage/detail-par-examen.pdf) (1 p.)
- [Rapport d’activité : Direction](pil-pilotage/rapport-d-activite-direction.pdf) (1 p.)
- [Statistiques des hospitalisations](pil-pilotage/statistiques-des-hospitalisations.pdf) (1 p.)
- [Tableau de bord décisionnel](pil-pilotage/tableau-de-bord-decisionnel.pdf) (1 p.)

### DASH : Tableaux de bord par poste

- [Situation du patient](dash-tableaux-de-bord/situation-du-patient.pdf) (1 p.)

### CFG : Configuration Clinique

- [Aperçu du papier à en-tête](cfg-configuration/apercu-du-papier-a-en-tete.pdf) (1 p.)
- [Axes analytiques](cfg-configuration/axes-analytiques.pdf) (1 p.)
- [Grille tarifaire](cfg-configuration/grille-tarifaire.pdf) (5 p.)
- [Matrice de traçabilité des règles métier](cfg-configuration/matrice-de-tracabilite-des-regles-metier.pdf) (1 p.)
- [Matrice « document collecté → rôle dans le logiciel »](cfg-configuration/matrice-document-collecte-role-dans-le-logiciel.pdf) (1 p.)
- [Natures proposées à l’émission](cfg-configuration/natures-proposees-a-l-emission.pdf) (1 p.)
- [ORGANIGRAMME DE LA CLINIQUE NASSIERA TOO](cfg-configuration/organigramme-de-la-clinique-nassiera-too.pdf) (1 p.)
- [Répartition des secteurs de la clinique](cfg-configuration/repartition-des-secteurs-de-la-clinique.pdf) (1 p.)

### Transverse : gabarit commun des listes filtrées

- [Sélection : lignes cochées d’un tableau](transverse/selection-lignes-cochees-d-un-tableau.pdf) (1 p.), Gabarit commun de l'impression des lignes cochées d'un tableau sans titre propre ; les écrans concernés sont listés plus bas.
- [Sélection : liste filtrée d’un registre](transverse/selection-liste-filtree-d-un-registre.pdf) (1 p.), Gabarit commun des « Imprimer la sélection » de plusieurs registres.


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

7 documents (ou familles de documents) n’ont pas de spécimen propre ; chacun est listé avec sa raison dans [INDEX.md](INDEX.md#documents-non-produits-et-pourquoi). Rien n’est passé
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
