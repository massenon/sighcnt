# Conformité : « exemplaire facture » (D:\PAEB\clinique_nassieratoo\docs\exemplaire facture .pdf)

Lecture des 7 pages (scan CamScanner, sans couche texte, rendu en images). Constat : ce n'est PAS un modèle de facture de la clinique.
C'est un lot de pièces de la SoBAPS SA (fournisseur, Agence régionale de Natitingou) adressées à la clinique, cliente (code client 1106035).
Aucune pièce de CNT n'a donc été modifiée : aligner la facture patient sur ce document ferait imprimer l'identité d'un tiers et des colonnes d'achat (prix unitaire HT/TTC, prix public HT) qui n'existent pas dans une facture de soins.

| Page | Pièce | Contenu relevé | Sens pour CNT |
|---|---|---|---|
| 1 | Facture de vente n° 26FNA00026 du 10/07/2026 (émetteur SoBAPS) | Référence S/BC 0393 du 09/07/2026, client, adresse, IFU du client, colonnes Référence, Désignation, Qté, PU HT, PU TTC, Prix public HT, Montant HT, Montant TTC ; TVA 18 % = 0, AIB 1 % = 1 827 ; total HT 182 725, TTC 184 552, net à payer 0 ; montant en lettres ; mention du caissier ; visa et cachet du chef d'agence ; code MECeF/DGI, QR, NIM, compteurs, heure ; coordonnées bancaires | Facture FOURNISSEUR reçue (achat), pas une pièce émise par CNT |
| 2 | Reçu de caisse n° 26RGLNA00020 (SoBAPS) | Règlement par chèque de 184 552, référence du chèque, visa du caissier | Reçu délivré à la clinique par son fournisseur |
| 3 et 4 | Facture proforma n° 26BNA00031 du 09/07/2026 | Colonnes N°, Référence, Désignation, Qté, Prix, Montant HT, TVA, Prix public HT ; Report ; total HT, AIB2 1 827, net à payer 184 552 ; mention de réservation du stock 15 jours | Proforma fournisseur reçue |
| 5 | Chèque Coris Bank n° 2495681 de 184 552 à l'ordre de SoBAPS | Paiement fait par la clinique | Justificatif de paiement d'achat |
| 6 et 7 | Bon de livraison n° 26LNA00026 du 10/07/2026 | Lot et date de péremption par ligne, réceptionnaires mandatés, visa livreur et visa client | Réception de stock (lots, péremption) |

## Rectificatif (consigne du coordinateur) : le PDF est le MODÈLE DE STRUCTURE e-MECeF
On reprend la mise en page, jamais l'identité de la SoBAPS. Le code de la facture normalisée (`packages/domaine/lib/src/caisse/mecef.dart`, `apps/poste/lib/modules/mecef/commun.dart`) était DÉJÀ construit d'après la facture 26FNA00026 (vecteurs de la maquette).

| Rubrique du modèle | État dans CNT | Preuve |
|---|---|---|
| Émetteur (bloc gauche) | Conforme : identité légale lue en base à la date de la pièce (`identiteImprimeeDe`) | mecef_test |
| Titre « Facture de vente », n° de facture, date | Conforme (numéro `FNA`-série par `prefixeSerieFacture`, date) | vecteurs MECeF |
| Client : nom, code client, IFU | Conforme ; IFU du client jamais celui de la clinique (E14) | mecef_test |
| Client : adresse, téléphone | AJOUTÉ ce jour (lus au dossier, absents si inconnus) | mecef_test « la pièce imprimée » rouge (mutation) puis vert |
| Colonnes Désignation, Qté, PU HT, PU TTC, Montant HT, Montant TTC | Conforme | test domaine `facture normalisée imprimée` |
| Colonne Référence (code prestation ou produit) | FAIT au domaine et au poste : `ligneSaisie(reference:)` pose le code (acte, analyse, chambre, produit) seulement s'il est connu ; colonne « Référence » de `factureNormalisee` présente seulement si une ligne en porte ; colonne de la facture A4 (`pieceFacture`) lit `reference` d'abord. ÉCART : la maquette n'a pas été modifiée (vecteurs inchangés car le champ est conditionnel), à reprendre par la maquette pour la parité stricte | tests domaine `modèle de facture`, m8_facturation_test |
| Colonne Prix public HT | Sans objet pour une prestation de soins (RG-02) | |
| Taxes TVA et AIB, totaux, lettres, caissier, bloc MECeF | Conformes (voir ci-dessus) | |
| Réf. client, Vendeur | FAIT : `emettreFacture(vendeur:)` pose l'agent de la session sur la pièce ; cartouche « Réf. client » (code patient) et « Vendeur » (« Facturier » sur la pro-forma) ; absents si inconnus (pièces d'avant). Journal RG-12 : celui de la création de la pièce | tests |
| Coordonnées bancaires en pied | NON FAIT : le champ doit entrer dans `champsIdentiteLegale`, donc dans la maquette (`C.CHAMPS_IDENTITE`, écrans d'identité, VERSION) et ses vecteurs, avec d'autres agents sur les générateurs. Le compte du chèque (preuve de paiement fournisseur) n'est PAS repris | à faire par la maquette |
| Reçu de règlement 26RGLNA | FAIT : formule d'accueil (« Nous avons bien reçu votre règlement... »), formule de clôture (« Recevez, cher client, nos sincères salutations. »), « Visa du caissier », dénomination lue de l'identité de la date (le littéral en dur est retiré). Tableau Date, Votre référence, Montant, Mode : déjà couvert par le cartouche et le tableau des versements. QR du reçu : NON FAIT (aucune règle de contenu) | test m8_facturation_test |
| Proforma 26BNA | Structure déjà voisine (`pieceFacture(proforma: true)`, colonnes, total en lettres, mention non fiscale). Ajouté : Facturier, Réf. client. NON FAIT : encadré « Numéro / Date », colonne N°, mention « stock réservé 15 jours » (condition commerciale de la SoBAPS, pas une règle de la clinique : à décider et à paramétrer) | |
| Facture à un tiers | Ajouté : « Code client » (code du tiers). Déjà présents : acheteur, IFU, adresse, numéro MECeF, décomposition HT, TVA, AIB, net | test |
| Bon de livraison 26LNA, lot et péremption par ligne | Bon de transfert gros vers détail : déjà Code, Lot, Péremption. Bon de dispensation (pharmacie) et PV de réception : NON FAIT, la chaîne de délivrance (`stock/delivrance.dart`) ne rattache aucun lot ni péremption à la ligne (« l'ordre des lots relève de l'écran des lots ») et le PV n'a pas de champ lot : il faut une sélection FEFO (RG-05) dans la délivrance, par la maquette, décision de conception | à faire |
| Retenue AIB 1 % sur facture fournisseur | NON VÉRIFIÉ en affichage : `m7/pv_factures_fournisseurs.dart` porte l'AIB facturé (trois champs facultatifs) et la base de retenue ; non comparé ligne à ligne au modèle (TVA 0, AIB 1 827 sur 182 725) | à faire |
| Spécimens d'impression | Recette « facture-tiers » ajoutée (`tool/specimens/directs.dart`, fiche d'exemple, IFU fictif de treize zéros) ; facture normalisée, facture, pro-forma et reçu y étaient déjà. Générateur NON relancé | |

Vérifié : domaine `emission_test` et `mecef_test` verts (68 tests), mutation rouge sur `vendeur`, fichier restauré (SHA-256) ; poste `mecef_test` vert (mutation rouge sur l'adresse) ; `impression_test` vert dans le même passage ; `m8_facturation_test` : le nouveau test de modèle passe, MAIS le test « assuré : lignes couvertes ET non couvertes → deux pièces jumelles » échoue (le clic sur « Ajouter » manque sa cible, la pièce obtenue est `FP-...` au lieu de `-A`), non lié aux changements (aucun écran touché), non démontré sur l'arbre d'avant. Non lancés : autres `m8_*`, générateur de spécimens, mutations des tests de pièces m8. Aucune règle de gestion touchée.

## Mise à jour du 29/11/2026 (suite du rectificatif)

| Rubrique | État | Preuve |
|---|---|---|
| Coordonnées bancaires en pied | FAIT : champ optionnel `coordonneesBancaires` (identité légale datée, nul par défaut, texte libre : banque, guichet, compte, clé RIB, domiciliation), saisi à `cfg-fiscalite`, imprimé « Coordonnées bancaires : ... » en pied de la facture normalisée. Compte du chèque fournisseur NON repris. Maquette : `core.js`, `configuration.js`, `VERSION` 107. Vecteur `fiscal-date.json` patché à la main (sa régénération, désormais possible, rapporte aussi la 20e obligation CNSS non rejouée par le domaine) | `impression_test` (domaine), `mecef_test` |
| Lot et péremption par ligne | FAIT : réception (saisie par ligne, refus nommé `PEREMPTION_INVALIDE`) écrit `lot` et `peremption` sur la ligne du bordereau et le mouvement d'entrée ; le PV les reprend ; registre de dispensation : `peremption` rattachée au lot FEFO ; colonnes Lot et Péremption aux bons imprimés et tiroirs | `achats_test`, `delivrance_lignes_test`, `m7_achats_test`, `m7_pv_test`, `m6_flux_test` |
| Fiche `lots` créée à la réception ; FEFO sur plusieurs lots | NON FAIT, comme SIGH-CBG (comparé : `lotFefo` identique, un seul lot par ligne, aucune création de lot à la réception). Décision de conception à prendre par la Direction | |
| Pro-forma | FAIT : encadré Numéro / Date, colonne N°, mention de réservation du stock via `caisse.proformaReservationJours` (entier, 0 par défaut = aucune mention ; « 15 jours » du fournisseur NON repris ; clause de décharge de la SoBAPS non reprise ; libellé à valider par la Direction) | `m8_facturation_test` |
| QR du reçu | NON FAIT : aucune règle de contenu fournie, rien d'inventé | |
| Retenue AIB 1 % sur facture fournisseur | VÉRIFIÉ au domaine : base 182 725, 1 %, 1 827, TTC 184 552 cohérent, 1 826 refusé (`AIB_FACTURE_INCOHERENT`) ; affichage poste non comparé visuellement | `cpd_aib_subi_test` |
| Spécimens | Recettes ajoutées (`bon-livraison`, `pv-consommables`, `facture-proforma-reservation`, `mecef-facture-coordonnees-bancaires`, bon de dispensation avec lot) ; données d'exemple signalées ; générateur non relancé, `dart analyze` propre | |
