/* =============================================================================
 * SIGH-CNT — Manifeste de navigation
 * -----------------------------------------------------------------------------
 * SOURCE UNIQUE DE VÉRITÉ pour toutes les pages et tous les liens du prototype.
 * Le méga-menu horizontal, la recherche globale, le fil d'Ariane et le plan du
 * site sont générés à partir de cet objet : aucun lien n'est écrit en dur dans
 * le HTML, ce qui garantit l'absence de lien cassé (critère de recette).
 *
 * Structure : DOMAINES > MODULES (M1..M14) > ÉCRANS
 * `roles` : liste des rôles autorisés (RBAC — CDCT §12.1). '*' = tous.
 * `icon`  : icône propre à l'écran, affichée dans les colonnes du méga-menu,
 *           dans la recherche globale et sur le plan du site.
 * ========================================================================== */
(function (global) {
  'use strict';

  /* ==========================================================================
   * L’EXTENSION DES PAGES VIT ICI, ET NULLE PART AILLEURS (23/09/2026)
   * --------------------------------------------------------------------------
   * Les pages passent en `.php` : elles sont servies par Apache, ce qui met
   * l’API des données à la MÊME ORIGINE que l’interface. Leur contenu ne
   * change pas d’une ligne — ce sont toujours les dix lignes engendrées qui
   * appellent `SIGH.mount()`, et l’interface reste construite en JavaScript.
   *
   * Le manifeste étant la SOURCE UNIQUE des liens, il suffit de changer cette
   * constante : aucun href n’est écrit à la main, donc aucun n’est à reprendre.
   * ======================================================================== */
  var EXT = '.php';

  /* --- Rôles (CDCT §5 « Acteurs et rôles » + §12.1 matrice RBAC) ----------- */
  var ROLES = {
    admin: { id: 'admin', label: 'Administrateur système', short: 'Admin', color: 'navy', home: 'dash-admin' },
    direction: { id: 'direction', label: 'Direction / Gérance', short: 'Direction', color: 'navy', home: 'dash-direction' },
    dm: { id: 'dm', label: 'Directeur Médical', short: 'Dir. Médical', color: 'info', home: 'dash-direction' },
    da: { id: 'da', label: 'Directrice Administrative', short: 'Dir. Admin.', color: 'info', home: 'dash-direction' },
    medecin: { id: 'medecin', label: 'Médecin', short: 'Médecin', color: 'info', home: 'dash-medecin' },
    infirmier: { id: 'infirmier', label: 'Infirmier / Sage-femme', short: 'Infirmier', color: 'success', home: 'dash-infirmier' },
    pharmacien: { id: 'pharmacien', label: 'Pharmacien', short: 'Pharmacien', color: 'success', home: 'dash-pharmacien' },
    /* Renommé par la Direction le 26/08/2026. L'identifiant technique reste
       « laborantin » — le changer romprait toutes les listes `roles` du
       manifeste, les surcharges enregistrées et les comptes existants, pour un
       gain nul : c'est le LIBELLÉ que lisent les agents. */
    laborantin: { id: 'laborantin', label: 'Biologiste médical', short: 'Biologiste', color: 'info', home: 'dash-laborantin' },
    stock: { id: 'stock', label: 'Gestionnaire de Stock', short: 'Gest. Stock', color: 'warning', home: 'dash-stock' },
    caissier: { id: 'caissier', label: 'Caissier', short: 'Caissier', color: 'warning', home: 'dash-caissier' },
    comptable: { id: 'comptable', label: 'Comptable', short: 'Comptable', color: 'warning', home: 'dash-comptable' },
    rh: { id: 'rh', label: 'Responsable RH', short: 'RH', color: 'navy', home: 'dash-rh' },
    reception: { id: 'reception', label: 'Réception / Accueil', short: 'Accueil', color: 'success', home: 'dash-receptionniste' },
    agentadmin: { id: 'agentadmin', label: 'Agent Administratif', short: 'Agent adm.', color: 'navy', home: 'dash-admin-agent' },
    ambulancier: { id: 'ambulancier', label: 'Ambulancier', short: 'Ambulancier', color: 'danger', home: 'dash-ambulancier' },

    /* Les cinq rôles décidés par la Direction le 24/08/2026. Ils ont leurs
       écrans, leurs comptes et leur tableau de bord : leur place est ici, au
       même titre que les quinze précédents. Le mécanisme d'enregistrement
       dynamique reste réservé aux rôles inventés en cours d'exploitation. */
    aide_soignant: { id: 'aide_soignant', label: 'Aide-soignant(e)', short: 'Aide-soign.', color: 'success', home: 'dash-aide-soignant' },
    echographiste: { id: 'echographiste', label: 'Technicien d’échographie', short: 'Échographie', color: 'info', home: 'dash-echographiste' },
    surveillant: { id: 'surveillant', label: 'Surveillant', short: 'Surveillant', color: 'success', home: 'dash-surveillant' },
    assistant_comptable: { id: 'assistant_comptable', label: 'Assistant de Direction', short: 'Assist. Dir.', color: 'warning', home: 'dash-assistant-comptable' },

    /* Les trois rôles de la PHASE 2, décidés le 31/08/2026 : les deux
       praticiens que la matrice cible des Instructions distingue du médecin,
       et le 16ᵉ rôle créé par arbitrage — l'Assistant Comptable, DISTINCT de
       l'Assistant de Direction ci-dessus. L'identifiant technique
       `aide_comptable` évite la collision avec `assistant_comptable`
       (conservé tel quel : renommer un identifiant technique romprait listes,
       surcharges et comptes — doctrine posée pour « laborantin »). */
    chirurgien: { id: 'chirurgien', label: 'Chirurgien', short: 'Chirurgien', color: 'danger', home: 'dash-chirurgien' },
    anesthesiste: { id: 'anesthesiste', label: 'Anesthésiste — Réanimateur', short: 'Anesthésiste', color: 'info', home: 'dash-anesthesiste' },
    aide_comptable: { id: 'aide_comptable', label: 'Assistant Comptable', short: 'Assist. Compta', color: 'warning', home: 'dash-aide-comptable' },
    /* LES QUATRE RÔLES DE RESPONSABLE (parité avec SIGH-CBG, 29/11/2026). Leurs identifiants techniques sont CEUX de SIGH-CBG, jamais renommés : un compte, une surcharge
       ou une fiche écrits sur l'un ne se retrouveraient plus. Aucun n'ouvre d'écran par la liste `roles` du manifeste : leur FICHE RBAC (`RBAC25` à `RBAC28`, `store.js`) accorde
       module par module et écran par écran, ce qu'une surcharge sait faire. Le rôle `sage_femme` est le rôle du RESPONSABLE de la maternité (libellé de CBG) ; « sage_femme »
       reste aussi le code d'une FONCTION de la grille des primes (deux espaces de noms distincts). Aucune personne ni aucun compte n'est créé : l'administrateur y affecte l'agent nommé.
       Création décidée sur la demande de la Direction de parité avec CBG (rôles Responsable Radiologie et Responsable Assurance du 10/11/2026, Responsable Bloc Opératoire du
       25/11/2026 chez CBG) : à valider par la Direction de la Clinique NASSIERA TOO. */
    responsable_radiologie: { id: 'responsable_radiologie', label: 'Responsable Radiologie', short: 'Resp. Radiologie', color: 'info', home: 'dash-responsable-radiologie' },
    sage_femme: { id: 'sage_femme', label: 'Responsable Maternité (sage-femme)', short: 'Resp. Maternité', color: 'success', home: 'dash-sage-femme' },
    responsable_assurance: { id: 'responsable_assurance', label: 'Responsable Assurance', short: 'Resp. Assurance', color: 'warning', home: 'dash-responsable-assurance' },
    responsable_bloc: { id: 'responsable_bloc', label: 'Responsable Bloc Opératoire', short: 'Resp. Bloc', color: 'success', home: 'dash-responsable-bloc' },
    /* LE POSTE N'EXISTE PAS. Le rôle avait été créé le 24/08/2026 sur une
       lecture erronée de la liste des comptes : KINNOU A. Ganiou est
       BIOLOGISTE MÉDICAL, ce que la Direction a rectifié depuis. Le rôle est
       conservé au référentiel — un rôle s'archive, il ne se supprime pas
, et des fiches de maintenance portent sa signature — mais il est
       ARCHIVÉ : il n'ouvre plus de session et disparaît des écrans.
       Le parc technique, lui, reste : c'est un besoin réel, tenu par
       l'administration. */
  };

  var ALL = '*';

  /* ==========================================================================
   * LES JEUX D'IMPORT : DÉCLARÉS ICI, CALCULÉS AILLEURS (lot IMP-A, 11/11/2026)
   * --------------------------------------------------------------------------
   * Le manifeste décide des ÉCRANS ; il ne disait rien de qui peut IMPORTER. Le droit d'importer était, par défaut, le droit d'éditer l'écran `imp-*` : un droit
   * déduit, et déduit du mauvais objet. Il devient un axe propre, PAR JEU, à côté du triplet [voir, éditer, annuler] des écrans et sans le modifier :
   *   voir     voit le jeu : son modèle, l'historique de SES lots, la rangée « Importation de données » du ruban ;
   *   importer vérifie un fichier et confirme l'écriture ;
   *   annuler  annule un lot (le sien ; ceux des autres relèvent de la supervision).
   * Cette table ne porte que ce qu'il faut pour DÉCIDER sans charger le moteur (`modules/import.js`, 120 Ko) : identité, hôtes du bouton, sensibilité, mode de doublon,
   * défauts de la matrice. Les colonnes, contrôles et écritures vivent au moteur ; `gen-pages` refuse un jeu du moteur sans déclaration ici, et une déclaration sans hôte.
   *
   *   ecran        la page du jeu (modèle, vérification, import, historique) : page de supervision, jamais le seul chemin ;
   *   module       le module propriétaire des données écrites : fermé, le jeu l'est aussi ;
   *   hotes        les écrans qui portent le bouton « Importer les données » (fabrique unique `K.importer`) ;
   *   sensibilite  `courante` ou `restreinte` : un jeu restreint ne recopie JAMAIS une valeur de cellule dans l'historique ni le rapport (RG-13) ;
   *   doublon      `refuser` (défaut), `ignorer` (liste fermée par la Direction : produits, fournisseurs, emplacements, courriers) ou `versionner` (prix) : déclaré par jeu,
   *                jamais choisi par l'agent ; `mettre à jour en place` n'existe pas ;
   *   rolesDefaut  la matrice D'ORIGINE (V voir, I importer, A annuler) : une surcharge de la fiche RBAC accorde autant qu'elle restreint, un rôle créé en exploitation
   *                n'y figure pas et part de zéro. Ce sont des DÉFAUTS de matrice (comme `roles` des écrans), jamais un masque d'interface : l'interface lit `droitImport`.
   * ======================================================================== */
  var IMPORTS = [
    { id: 'grand-stock', libelle: 'Importation Grand Stock', ecran: 'm6-import-grand-stock', module: 'M6', hotes: ['m6-stock-gros'],
      sensibilite: 'courante', collections: ['produits', 'lots', 'mouvements'], doublon: 'refuser',
      rolesDefaut: { admin: 'VIA', da: 'VIA', stock: 'VIA', direction: 'V', comptable: 'V', aide_comptable: 'V' } },
    { id: 'personnel', libelle: 'Importation du personnel', ecran: 'imp-personnel', module: 'M10', hotes: ['m10-personnel'],
      sensibilite: 'restreinte', collections: ['personnel'], doublon: 'refuser',
      rolesDefaut: { admin: 'VIA', da: 'VIA', direction: 'V' } },
    { id: 'patients', libelle: 'Importation du répertoire patients', ecran: 'imp-patients', module: 'M1', hotes: ['m1-patients'],
      sensibilite: 'restreinte', collections: ['patients'], doublon: 'refuser',
      rolesDefaut: { admin: 'VIA', da: 'VIA', reception: 'VIA', agentadmin: 'VIA', direction: 'V' } },
    { id: 'tarifs', libelle: 'Importation des tarifs et prix', ecran: 'imp-actes', module: 'CFG', hotes: ['cfg-tarifs'],
      sensibilite: 'courante', collections: ['tarifs', 'versionsTarif'], doublon: 'versionner',
      rolesDefaut: { admin: 'VIA', da: 'VIA', direction: 'VIA', stock: 'VIA' } },
    /* LOT T5 (11/11/2026) : les PRIX D'ACHAT des produits, versionnés par date d'effet, écrits par le MÊME chemin que les prix de prestations (`PR.proposerTarif`, famille PRODUIT : alerte Oui/Non,
       jamais d'écrasement). Le gestionnaire de stock importe (c'est son prix d'achat), la DAF et l'administrateur aussi ; le comptable lit. Le Oui d'un importateur qui ne détient pas le droit de
       décider vaut proposition. Hôtes : « Tarifs et prix » et « Référentiel produits ». */
    { id: 'tarifs-produits', libelle: 'Importation des prix d’achat', ecran: 'imp-tarifs-produits', module: 'M6', hotes: ['cfg-tarifs', 'm6-produits'],
      sensibilite: 'courante', collections: ['tarifs', 'versionsTarif'], doublon: 'versionner',
      rolesDefaut: { admin: 'VIA', da: 'VIA', stock: 'VIA', comptable: 'V' } },
    { id: 'analyses-modele', libelle: 'Importation du modèle des analyses', ecran: 'imp-analyses', module: 'M5', hotes: [],
      sensibilite: 'courante', collections: ['examensLabo'], doublon: 'refuser',
      rolesDefaut: { admin: 'VIA', da: 'VIA', laborantin: 'VIA', direction: 'V' } },
    { id: 'fournisseurs', libelle: 'Importation des fournisseurs', ecran: 'imp-fournisseurs', module: 'M7', hotes: ['m7-fournisseurs'],
      sensibilite: 'courante', collections: ['fournisseurs'], doublon: 'ignorer',
      rolesDefaut: { admin: 'VIA', da: 'VIA', stock: 'VIA', comptable: 'VIA', direction: 'V', aide_comptable: 'V' } },
    { id: 'assureurs', libelle: 'Importation des compagnies d’assurance', ecran: 'imp-assureurs', module: 'M9', hotes: ['m9-compagnies'],
      sensibilite: 'courante', collections: ['assureurs'], doublon: 'refuser',
      rolesDefaut: { admin: 'VIA', da: 'VIA', comptable: 'VIA', direction: 'V', aide_comptable: 'V' } },
    { id: 'souscripteurs', libelle: 'Importation des souscripteurs', ecran: 'imp-souscripteurs', module: 'M9', hotes: [],
      sensibilite: 'courante', collections: ['souscripteurs'], doublon: 'refuser',
      rolesDefaut: { admin: 'VIA', da: 'VIA', comptable: 'VIA', direction: 'V', aide_comptable: 'V' } },
    { id: 'plan-comptable', libelle: 'Importation du plan comptable', ecran: 'imp-plan-comptable', module: 'M12', hotes: ['m12-plan-comptable'],
      sensibilite: 'courante', collections: ['comptes'], doublon: 'refuser',
      rolesDefaut: { admin: 'VIA', da: 'VIA', comptable: 'VIA', direction: 'V', aide_comptable: 'V' } },
    { id: 'soldes-ouverture', libelle: 'Importation des soldes d’ouverture', ecran: 'imp-soldes-ouverture', module: 'M12', hotes: ['m12-ouverture'],
      sensibilite: 'restreinte', collections: ['ecritures'], doublon: 'refuser',
      rolesDefaut: { admin: 'VIA', da: 'VIA', comptable: 'VIA', direction: 'V', aide_comptable: 'V' } },
    /* LOT IMP-B1 (11/11/2026) : les cinq jeux du STOCK que détient le gestionnaire (PRD-IMP 7.2, décisions I6, I8, I13). Aucun autre profil que lui, la DAF et l'administrateur : la matrice
       d'origine ne donne ni lecture à la Direction ni droit au comptable (qui ne lit que le Grand Stock). Un jeu qui écrit des mouvements ou des stocks est RESTREINT : ses constats ne
       recopient aucune valeur. `ignorer` n'est admis que pour le référentiel produits et les emplacements (liste fermée de la Direction). */
    { id: 'produits-referentiel', libelle: 'Importation du référentiel produits', ecran: 'imp-produits-referentiel', module: 'M6', hotes: ['m6-produits'],
      sensibilite: 'courante', collections: ['produits'], doublon: 'ignorer',
      rolesDefaut: { admin: 'VIA', da: 'VIA', stock: 'VIA' } },
    { id: 'emplacements', libelle: 'Importation des emplacements de rangement', ecran: 'imp-emplacements', module: 'M6', hotes: ['m6-etiquetage'],
      sensibilite: 'courante', collections: ['emplacements'], doublon: 'ignorer',
      rolesDefaut: { admin: 'VIA', da: 'VIA', stock: 'VIA' } },
    { id: 'stock-detail-initial', libelle: 'Importation du stock détail initial', ecran: 'imp-stock-detail-initial', module: 'M6', hotes: ['m6-stock-detail'],
      sensibilite: 'restreinte', collections: ['produits', 'lots', 'mouvements'], doublon: 'refuser',
      rolesDefaut: { admin: 'VIA', da: 'VIA', stock: 'VIA' } },
    { id: 'transfert-lignes', libelle: 'Importation d’un bon de transfert', ecran: 'imp-transfert-lignes', module: 'M6', hotes: ['m6-transferts'],
      sensibilite: 'restreinte', collections: ['transferts', 'mouvements', 'produits'], doublon: 'refuser',
      rolesDefaut: { admin: 'VIA', da: 'VIA', stock: 'VIA' } },
    { id: 'inventaire-comptage', libelle: 'Importation d’un comptage d’inventaire', ecran: 'imp-inventaire-comptage', module: 'M6', hotes: ['m6-inventaire'],
      sensibilite: 'restreinte', collections: ['inventaires'], doublon: 'refuser',
      rolesDefaut: { admin: 'VIA', da: 'VIA', stock: 'VIA' } },
    /* LOT IMP-B2 (12/11/2026) : les dix autres référentiels (PRD-IMP 4 et 7.2). Matrice d'origine : l'administrateur et la DAF `VIA` partout ; la Direction `V` partout (elle voit le modèle
       et ses propres lots, rien d'autre) ; le comptable `VIA` sur ses cinq jeux (immobilisations, budgets, centres de coûts, garanties, couvertures) ; l'assistant comptable `V` sur ceux du
       comptable et JAMAIS `I` (la matrice peut le lui ouvrir sans code) ; le biologiste `VIA` sur les unités ; l'agent administratif `VIA` sur les courriers. Natures de facture, catalogue de
       l'imagerie et prestataires : la DAF et l'administrateur seulement (l'échographiste n'écrit pas le catalogue). Quatre jeux sont RESTREINTS (couvertures, immobilisations, budgets,
       courriers) : aucune valeur de cellule recopiée. `garanties` est en `versionner` (version datée), `courriers` en `ignorer` (décision I8, liste fermée de la Direction). */
    { id: 'natures-facture', libelle: 'Importation des natures de facture', ecran: 'imp-natures-facture', module: 'CFG', hotes: ['cfg-natures-facture'],
      sensibilite: 'courante', collections: ['naturesFacture'], doublon: 'refuser',
      rolesDefaut: { admin: 'VIA', da: 'VIA', direction: 'V' } },
    { id: 'centres-couts', libelle: 'Importation des centres de coûts', ecran: 'imp-centres-couts', module: 'M12', hotes: ['cfg-centres-couts'],
      sensibilite: 'courante', collections: ['centresCouts'], doublon: 'refuser',
      rolesDefaut: { admin: 'VIA', da: 'VIA', comptable: 'VIA', direction: 'V', aide_comptable: 'V' } },
    { id: 'catalogue-imagerie', libelle: 'Importation du catalogue de l’imagerie', ecran: 'imp-catalogue-imagerie', module: 'CFG', hotes: ['cfg-imagerie-catalogue'],
      sensibilite: 'courante', collections: ['examensImagerie'], doublon: 'refuser',
      rolesDefaut: { admin: 'VIA', da: 'VIA', direction: 'V' } },
    { id: 'unites-labo', libelle: 'Importation des unités de mesure', ecran: 'imp-unites-labo', module: 'M5', hotes: ['m5-unites'],
      sensibilite: 'courante', collections: ['unitesLabo'], doublon: 'refuser',
      rolesDefaut: { admin: 'VIA', da: 'VIA', laborantin: 'VIA', direction: 'V' } },
    { id: 'prestataires', libelle: 'Importation des prestataires externes', ecran: 'imp-prestataires', module: 'M10', hotes: ['m10-prestataires'],
      sensibilite: 'courante', collections: ['prestataires'], doublon: 'refuser',
      rolesDefaut: { admin: 'VIA', da: 'VIA', direction: 'V' } },
    { id: 'garanties', libelle: 'Importation des garanties des souscripteurs', ecran: 'imp-garanties', module: 'M9', hotes: ['m9-conventions'],
      sensibilite: 'courante', collections: ['garanties'], doublon: 'versionner',
      rolesDefaut: { admin: 'VIA', da: 'VIA', comptable: 'VIA', direction: 'V', aide_comptable: 'V' } },
    { id: 'couvertures-assurance', libelle: 'Importation des couvertures d’assurance', ecran: 'imp-couvertures-assurance', module: 'M9', hotes: ['m9-assures'],
      sensibilite: 'restreinte', collections: ['couverturesAssurance'], doublon: 'refuser',
      rolesDefaut: { admin: 'VIA', da: 'VIA', comptable: 'VIA', direction: 'V', aide_comptable: 'V' } },
    { id: 'immobilisations', libelle: 'Importation des immobilisations', ecran: 'imp-immobilisations', module: 'M12', hotes: ['m12-immobilisations'],
      sensibilite: 'restreinte', collections: ['immobilisations'], doublon: 'refuser',
      rolesDefaut: { admin: 'VIA', da: 'VIA', comptable: 'VIA', direction: 'V', aide_comptable: 'V' } },
    { id: 'budgets', libelle: 'Importation des budgets', ecran: 'imp-budgets', module: 'M12', hotes: ['m12-budgets'],
      sensibilite: 'restreinte', collections: ['budgets'], doublon: 'refuser',
      rolesDefaut: { admin: 'VIA', da: 'VIA', comptable: 'VIA', direction: 'V', aide_comptable: 'V' } },
    { id: 'courriers', libelle: 'Importation des courriers', ecran: 'imp-courriers', module: 'M13', hotes: ['m13-courriers'],
      sensibilite: 'restreinte', collections: ['courriers'], doublon: 'ignorer',
      rolesDefaut: { admin: 'VIA', da: 'VIA', agentadmin: 'VIA', direction: 'V' } },
    /* Lot FEUILLE DE TEMPERATURE (29/11/2026) : la feuille d'un patient hospitalise est une donnee de soins (restreinte : aucune valeur de cellule recopiee dans un refus). */
    { id: 'releves-temperature', libelle: 'Importation d’une fiche de température (patient hospitalisé)', ecran: 'imp-releves-temperature', module: 'M3', hotes: ['m3-feuille-temperature'],
      sensibilite: 'restreinte', collections: ['releves'], doublon: 'refuser',
      rolesDefaut: { admin: 'VIA', da: 'VIA', infirmier: 'VIA', direction: 'V' } },
  ];
  /* ==========================================================================
   * LES GESTES RÉSERVÉS PAR DROIT (lot B, 13/11/2026)
   * --------------------------------------------------------------------------
   * Un geste qui engage un professionnel nommé n'est pas une liste de rôles écrite dans le code : c'est un DROIT de la fiche RBAC, accordé PAR RÔLE (jamais par agent),
   * que le manifeste ne donne d'origine qu'à la liste `rolesDefaut`. Valider un seuil de variation brutale du laboratoire reste au Biologiste médical (réponse de la
   * Direction du 13/11/2026) ; l'administrateur système ne l'a pas, le technicien de laboratoire non plus, MAIS un administrateur peut l'accorder à un rôle (la fiche
   * `droitsGestes[geste] = true`) comme il peut le retirer (`false`). Le technicien n'a pas de rôle propre dans la matrice d'origine (c'est une FONCTION portée par le
   * rôle du Biologiste médical) : pour lui accorder le droit, on crée le rôle et on ouvre ce geste à ce rôle. Le droit n'ouvre PAS l'écran : l'écran se règle à part.
   * ======================================================================== */
  var GESTES = [
    { id: 'valider_seuil_labo', libelle: 'Valider un seuil de variation brutale du laboratoire', module: 'M5', ecran: 'm5-valeurs-reference',
      rolesDefaut: ['laborantin'] },
    /* Parité avec SIGH-CBG : valider un seuil PAR INTÉRIM avec la fonction de technicien de laboratoire (la fonction est portée par le rôle du Biologiste médical, pas par un rôle
       propre). Personne ne l'a d'origine ; l'accorder au rôle sous lequel le technicien se connecte l'ouvre à ses techniciens. S'ajoute au geste précédent, ne le remplace pas. */
    { id: 'valider_seuil_labo_interim', libelle: 'Valider un seuil de variation brutale avec la fonction de technicien de laboratoire', module: 'M5', ecran: 'm5-valeurs-reference',
      rolesDefaut: [] },
    /* Lot C : corriger à la main le texte lu par machine d'un scan (Direction, 13/11/2026 : « par un agent habilité, signée et journalisée »). D'ORIGINE, les rôles qui écrivent sur l'écran
       d'une pièce numérisée (courriers M13, documents du patient M1) ; la zone du scan reste exigée À PART (un scan médical de zone 2 ne se corrige que par un profil qui le lit), comme le droit
       d'écrire sur la pièce. Le droit n'ouvre aucun écran. PROPOSITION À VALIDER (aucun document ne nomme les habilités) : la liste est vérifiée contre la matrice par `packages/rbac/test`. */
    { id: 'corriger_texte_ocr', libelle: 'Corriger le texte lu par machine d\u2019un scan (correction signée et journalisée)', module: null, ecran: null,
      rolesDefaut: ['admin', 'direction', 'dm', 'da', 'medecin', 'infirmier', 'laborantin', 'reception', 'agentadmin', 'ambulancier', 'assistant_comptable', 'chirurgien'],
      defautSiEcritSur: ['M13', 'M1'] },
    /* Lot CLO C1 (14/11/2026) : régler le circuit de la clôture annuelle (qui démarre, qui clôture, qui rouvre). PRD M12 section 1 : réservé à l'administrateur et à la Directrice Administrative,
       PROPOSITION À VALIDER (la Direction n'a pas nommé qui règle). Un droit de la fiche RBAC par RÔLE, jamais un nom de rôle dans le moteur : il ne donne aucun écran. */
    /* Lot CLO-2 (C6, 15/11/2026) : voir TOUT le centre « Validations en attente » (les files de tous les postes). Les sept profils qui l'ouvraient d'origine le gardent ; les autres (biologiste,
       échographiste, praticiens du bloc) n'y voient que les familles de référentiels de leur rôle. C'était une liste de rôles écrite dans l'écran, au poste comme à la maquette : c'est
       désormais un DROIT de la fiche RBAC (migration de `ELARGIS`), réglable par rôle, jamais un nom de rôle dans l'écran. Défaut = l'ancienne liste. */
    { id: 'voir_toutes_les_validations', libelle: 'Voir toutes les files du centre « Validations en attente » (sinon : les seules familles de référentiels du rôle)', module: 'M13', ecran: 'adm-validations',
      rolesDefaut: ['da', 'admin', 'direction', 'dm', 'comptable', 'surveillant', 'agentadmin'] },
    { id: 'regler_circuit_cloture', libelle: 'Régler le circuit de la clôture annuelle (qui démarre, qui clôture, qui rouvre)', module: 'M12', ecran: 'm12-cloture',
      rolesDefaut: ['admin', 'da'] },
    /* Lot TARIF-FIX-2 (Direction, 16/11/2026 : « pas de rôle ni validation en dur dans le code ») : DÉCIDER un changement de prix (Oui ou Non, prestation comme prix d'achat), valider
       en un geste, et régler les réglages de prix de la clinique (validité d'une pro-forma, encaissement d'une pièce en attente de prix). C'était la liste `ROLES_VALIDATION_TARIFS`
       écrite dans le moteur : c'est désormais un DROIT de la fiche RBAC par rôle, réglable par la Direction. Défaut semé = l'ancienne liste (aucun changement de comportement).
       Le droit n'ouvre aucun écran (module et écran nuls : il vaut aussi au « Référentiel produits » pour un prix d'achat). */
    { id: 'decider_prix', libelle: 'Décider un changement de prix (Oui ou Non), valider un prix en un geste, régler les réglages de prix de la clinique', module: null, ecran: null,
      rolesDefaut: ['admin', 'da', 'direction'] },
    /* Lot PARAM-CLINIQUE (16/11/2026) : régler les paramètres de clinique datés (préavis de péremption, tranches de la balance âgée). Décision 5 de la Direction du 15/11/2026 : un
       réglage réservé à l'administrateur et à la DAF a son DROIT PROPRE ; d'origine l'administrateur et la Directrice Administrative, PROPOSITION À VALIDER. Il ne donne aucun écran. */
    { id: 'regler_parametres_clinique', libelle: 'Régler les paramètres de clinique (préavis de péremption, tranches de la balance âgée)', module: 'CFG', ecran: 'cfg-regles',
      rolesDefaut: ['admin', 'da'] },
    /* Parité SIGH-CBG (29/11/2026, lot numérotation) : modifier une série de numérotation des pièces (préfixe, année, séparateur, longueur du rang, remise à 1 annuelle). Une modification est une
       VERSION DATÉE qui ne s'applique qu'aux pièces à venir (une pièce émise ne se renumérote jamais) ; elle s'écrit sur le poste mère seul (famille R). Origine PROPOSÉE, à valider par la
       Direction : l'administrateur et la Directrice Administrative. Le droit n'ouvre aucun écran : la carte « Numérotation des pièces » de `cfg-fiscalite` ne porte la commande que pour qui le détient. */
    { id: 'numerotation_modifier', libelle: 'Modifier une série de numérotation des pièces', module: 'CFG', ecran: 'cfg-fiscalite',
      rolesDefaut: ['admin', 'da'] },
    /* Lot PAIE-V (20/11/2026) : régler les modalités de versement de la caisse (types de versement, modalités, opérateurs de mobile money). Droit réservé de la fiche RBAC, jamais un nom de rôle
       dans le moteur ; d'origine l'administrateur et la Directrice Administrative, PROPOSITION À VALIDER (section BI). Il n'ouvre aucun écran : la carte « Modalités de versement » de l'écran
       d'encaissement ne porte la commande que pour qui le détient. Le moteur refuse aussi sans lui (`VERSEMENT_REGLAGE_RESERVE`). */
    { id: 'regler_modalites_versement', libelle: 'Régler les modalités de versement de la caisse (types, modalités, opérateurs de mobile money)', module: 'M8', ecran: 'm8-modalites-versement',
      rolesDefaut: ['admin', 'da'] },
    /* Lot PAIE-V2 (23/11/2026, point 12) : rapprocher un versement de mobile money d'un relevé d'opérateur saisi à la main (pointage versionné et signé). Droit réservé de la fiche RBAC, défaut
       le comptable, la Directrice Administrative et l'administrateur (PROPOSITION À VALIDER, section BI) ; il ouvre l'écran `m8-rapprochement-mobile-money` (`parGeste`). */
    { id: 'rapprocher_mobile_money', libelle: 'Rapprocher le mobile money (pointer un versement contre le relevé de l’opérateur saisi à la main)', module: 'M8', ecran: 'm8-rapprochement-mobile-money',
      rolesDefaut: ['admin', 'da', 'comptable'] },
    /* Lot MAJ (17/11/2026) : lancer une mise à jour du logiciel sans perte de données (préparer la mise à jour, migrer les données, importer une base ou un export portable, annuler une mise à jour).
       UN seul droit pour la chaîne : ces quatre gestes ont le même risque (ils remplacent ou transforment le magasin du poste) et se suivent dans un même parcours ; Direction 17/11/2026 :
       l'administrateur ET la Directrice Administrative, sur la mère comme sur un fileul. D'origine admin et da, PROPOSITION À VALIDER (section BG). Le moteur refuse aussi sans lui (`MAJ_GESTE_RESERVE`). */
    { id: 'lancer_mise_a_jour', libelle: 'Lancer une mise à jour du logiciel (préparer, migrer, importer une base, annuler une mise à jour)', module: null, ecran: null,
      rolesDefaut: ['admin', 'da'] },
    /* Parité CBG (29/11/2026) : éditer les modèles de rapports (créer, modifier en version datée avec motif, dupliquer, archiver, importer). Droit réservé de la fiche RBAC, jamais un nom de
       rôle dans le moteur ; d'origine la Direction et la DAF (PROPOSITION À VALIDER). Sans lui, les commandes d'écriture sont ABSENTES et le modèle s'ouvre en lecture seule. */
    { id: 'rapports_modeles_editer', libelle: 'Éditer les modèles de rapports', module: 'RAP', ecran: 'rapports-generateur',
      rolesDefaut: ['direction', 'da'] },
    /* Parité CBG (29/11/2026) : valider une fiche d'aide de l'assistant (la rendre citable : validateur nommé et date, jamais par l'auteur de la fiche). Droit réservé de la fiche RBAC, jamais un nom
       de rôle dans le moteur ; origine PROPOSÉE, à valider par la Direction : la Direction (la DAF) et l'administrateur. Rédiger une fiche reste le droit d'écrire l'écran. */
    { id: 'fiches_aide_valider', libelle: 'Valider une fiche d’aide de l’assistant', module: 'CFG', ecran: 'cfg-fiches-aide',
      rolesDefaut: ['direction', 'da', 'admin'] },
    /* Lot SESS-CAISSE (23/11/2026, section BK de la Direction ; PRD EX-25 ; parité SIGH-CBG 29/11/2026) : la caisse par sessions. Sept droits de la fiche RBAC par RÔLE, jamais un nom de rôle dans un
       moteur. Défauts du PRD (section 8), PROPOSITIONS à valider : ouvrir et clôturer sa session (le caissier) ; valider une clôture (la DAF et le comptable, jamais l'agent de la session) ; valider
       un remboursement (gestionnaire de stock, DAF, comptable, pharmacien rouvert, section BL 3) ; approvisionner la caisse depuis le coffre (DAF, comptable) ; qualifier l'écart d'une session close
       (le comptable) ; régler les coupures et les seuils (administrateur, DAF). Sans le droit, la commande est ABSENTE et le moteur refuse aussi. */
    { id: 'ouvrir_session_caisse', libelle: 'Ouvrir sa session de caisse (fond déclaré par billetage), payer un remboursement validé, rendre ou conserver un trop-perçu', module: 'M8', ecran: 'm8-sessions-caisse',
      rolesDefaut: ['caissier'] },
    { id: 'cloturer_session_caisse', libelle: 'Clôturer sa session de caisse (comptage, écart, motif)', module: 'M8', ecran: 'm8-sessions-caisse',
      rolesDefaut: ['caissier'] },
    { id: 'valider_cloture_caisse', libelle: 'Valider la clôture d’une session de caisse (jamais celle de son propre agent)', module: 'M8', ecran: 'm8-sessions-caisse',
      rolesDefaut: ['comptable', 'da'] },
    { id: 'valider_remboursement', libelle: 'Valider un remboursement (bon de retour ou d’avoir)', module: 'M8', ecran: 'm8-remboursements-caisse',
      rolesDefaut: ['stock', 'da', 'comptable', 'pharmacien'] },
    { id: 'approvisionner_caisse', libelle: 'Approvisionner la caisse depuis le coffre', module: 'M8', ecran: 'm8-remboursements-caisse',
      rolesDefaut: ['da', 'comptable'] },
    { id: 'qualifier_ecart_caisse', libelle: 'Qualifier et valider un écart de caisse (manquant ou excédent)', module: 'M8', ecran: 'm8-sessions-caisse',
      rolesDefaut: ['comptable'] },
    { id: 'regler_coupures_caisse', libelle: 'Régler les coupures et les seuils de la caisse (coupures du franc, fond fixe, seuils d’écart et de liquidité, compte du coffre)', module: 'M8', ecran: 'm8-parametres-caisse',
      rolesDefaut: ['admin', 'da'] },
    /* Parité CBG (29/11/2026), téléphone de la Direction et « Mon service » : quatre droits de la fiche RBAC par RÔLE, jamais un nom de rôle dans le moteur. Origines PROPOSÉES, à valider par la Direction de
       CNT. `consulter_tableau_mobile` dit quels rôles portent le profil « Direction » d'un téléphone (lecture seule : tableau de bord décisionnel, pilotage, validations en attente) ; `valider_a_distance` permet
       en plus d'y déposer une décision signée que la mère applique ; `consulter_service_mobile` et `executer_service_mobile` ouvrent « Mon service » (lecture, puis « Fait » et « Administrer » signés).
       Aucun ne donne d'écran du poste. */
    { id: 'consulter_tableau_mobile', libelle: 'Consulter le tableau de bord et les validations sur un téléphone', module: null, ecran: null,
      rolesDefaut: ['direction', 'da', 'dm', 'comptable'] },
    { id: 'valider_a_distance', libelle: 'Valider à distance par une décision signée (poste rattaché, téléphone de la Direction)', module: null, ecran: null,
      rolesDefaut: ['direction'] },
    { id: 'consulter_service_mobile', libelle: 'Consulter « Mon service » sur un téléphone (patients du service du soignant)', module: null, ecran: null,
      rolesDefaut: ['infirmier', 'sage_femme', 'aide_soignant'] },
    { id: 'executer_service_mobile', libelle: 'Exécuter les soins du service depuis un téléphone (« Fait », « Administrer »)', module: null, ecran: null,
      rolesDefaut: ['infirmier', 'sage_femme'] },
    /* Lot ACCES (portage CBG, 29/11/2026) : gérer l'appairage des postes et des mobiles (émettre, modifier, annuler un code, révoquer un appareil, retirer de la liste) et trancher les demandes d'accès d'un fileul (approuver, refuser, bloquer). Droit réservé de la fiche RBAC, jamais un nom de rôle dans un moteur ; origine PROPOSÉE, à valider par la Direction : l'administrateur et la Direction. Les boutons sont ABSENTS sans lui. */
    { id: 'gerer_appairage', libelle: 'Gérer l’appairage des postes et des mobiles (codes, appareils, demandes d’accès)', module: null, ecran: null,
      rolesDefaut: ['admin', 'direction'] },
    /* Lot ACCES : accorder à un fileul qui le demande un rôle à privilèges élevés (un rôle qui détient ce geste ou gerer_appairage), après une confirmation renforcée. Origine PROPOSÉE, à valider : l'administrateur, la Direction et la DAF. */
    { id: 'approuver_acces_eleve', libelle: 'Approuver une demande d’accès à un rôle à privilèges élevés', module: null, ecran: null,
      rolesDefaut: ['admin', 'direction', 'da'] },
    /* Lot ACCES : administrer le système (poste mère). Sert à écarter des rôles demandables par un fileul ceux qui administrent le système. Origine : l'administrateur et la DAF. */
    { id: 'systeme_administrer', libelle: 'Administrer le système (poste mère)', module: null, ecran: null,
      rolesDefaut: ['admin', 'da'] },
    /* Lot ACCES : émettre un code de reprise d'un poste fileul (changement de machine). Le code remet à un poste neuf les plages de numéros et les baux de l'ancien et le révoque. Origine PROPOSÉE, à valider : l'administrateur et la Directrice Administrative. */
    { id: 'reprise_poste_emettre', libelle: 'Émettre un code de reprise d’un poste fileul', module: null, ecran: null,
      rolesDefaut: ['admin', 'da'] },
    /* Lot BLOC (portage CBG, 29/11/2026) : programmer une intervention, l'annuler (motif obligatoire), faire signer le consentement éclairé, valider un texte de consentement. Droits RÉSERVÉS de la fiche
       RBAC, jamais un nom de rôle dans le moteur ; origines PROPOSÉES, à valider par la Direction ; le droit n'ouvre aucun écran. */
    { id: 'bloc_programmer', libelle: 'Programmer une intervention au bloc', module: null, ecran: null,
      rolesDefaut: ['chirurgien', 'surveillant', 'admin', 'responsable_bloc'] },
    { id: 'bloc_annuler', libelle: 'Annuler une intervention programmée', module: null, ecran: null,
      rolesDefaut: ['chirurgien', 'surveillant', 'direction', 'admin', 'responsable_bloc'] },
    { id: 'bloc_signer_consentement', libelle: 'Faire signer le consentement éclairé d’une intervention', module: null, ecran: null,
      rolesDefaut: ['chirurgien', 'anesthesiste', 'medecin', 'infirmier', 'responsable_bloc'] },
    { id: 'bloc_valider_texte_consentement', libelle: 'Valider un texte de consentement éclairé', module: null, ecran: null,
      rolesDefaut: ['dm', 'chirurgien', 'responsable_bloc'] },
    /* Parité CBG (29/11/2026) : écrire les RUBRIQUES CHIRURGICALES du dossier de consultation (elles se lisent par tous). Remplace le test `role === 'chirurgien'` du poste : droit réservé de la fiche
       RBAC, jamais un nom de rôle dans un écran ni dans le moteur. Origine : le chirurgien (axe Fonction aussi : une fonction de chirurgien ouvre ces rubriques). À valider par la Direction. */
    { id: 'rubriques_chirurgicales', libelle: 'Écrire les rubriques chirurgicales du dossier de consultation', module: null, ecran: null,
      rolesDefaut: ['chirurgien'] },
    /* Lot SMS-R (16/11/2026) : régler la passerelle SMS (activer les envois automatiques, calculer et déposer maintenant au relais, tester l'envoi). Droit réservé de la fiche RBAC, défaut
       administrateur et Directrice Administrative (Direction, AQ 27 et 28). Aucun nom de rôle dans un moteur : le poste mère contrôle ce droit à chaque geste. */
    { id: 'regler_passerelle_sms', libelle: 'Régler la passerelle SMS (activer les envois automatiques, calculer et déposer maintenant, tester l’envoi)', module: 'CFG', ecran: 'cfg-sms',
      rolesDefaut: ['admin', 'da'] },
    /* Lot MECEF-M (16/11/2026) : le mode de facturation normalisée (boîtier ou e-MECeF) et l'imprimante de caisse se règlent par deux gestes RÉSERVÉS de la fiche RBAC, qui remplacent la
       liste de rôles écrite dans le moteur et l'écran. D'origine l'administrateur et la Directrice Administrative (Direction, 09/11/2026 pour le mode ; l'imprimante suit, PROPOSITION À VALIDER). */
    { id: 'regler_mode_mecef', libelle: 'Régler le mode de facturation normalisée (boîtier physique ou e-MECeF)', module: 'M8', ecran: 'mecef-config',
      rolesDefaut: ['admin', 'da', 'caissier'] },
    { id: 'regler_imprimante_caisse', libelle: 'Régler l’imprimante de caisse (modèle, liaison, nom)', module: 'M8', ecran: 'mecef-config',
      rolesDefaut: ['admin', 'da', 'caissier'] },
    /* Lot MECEF-CAISSE (26/11/2026, demande de la Direction) : la caisse règle le mode et l'imprimante ET TESTE le boîtier depuis son poste ; le test est un geste réservé distinct
       (jamais confondu avec le réglage). D'origine : caissier, Directrice Administrative, administrateur. Le test n'écrit rien et ne fabrique aucun numéro fiscal. */
    { id: 'tester_boitier', libelle: 'Tester la liaison avec le boîtier de facturation normalisée (sans rien émettre)', module: 'M8', ecran: 'mecef-boitier',
      rolesDefaut: ['admin', 'da', 'caissier'] },
    /* Lot TIERS (Direction, 16/11/2026, section AQ point 36) : la FACTURE À UN TIERS PAYEUR (entreprise, assureur, convention qui prend un patient en charge) est une vente normalisée DISTINCTE de la
       facture du patient. DEUX gestes réservés de la fiche RBAC, jamais une liste de rôles dans le moteur ni l'écran : ÉMETTRE (tenir la fiche du tiers, proposer et émettre la facture, enregistrer un règlement
       reçu) et CORRIGER (avoir, lettrage). D'ORIGINE, PROPOSITION À VALIDER : émettre au caissier, à la Directrice Administrative, au comptable et à l'administrateur ; corriger au comptable, à la
       Directrice Administrative et à l'administrateur (le canal de l'avoir est celui du comptable et de la DAF). La décision sur l'AIB reste le geste `imputer_aib` : le logiciel propose, il ne décide jamais. */
    { id: 'emettre_facture_tiers', libelle: 'Émettre une facture à un tiers payeur (fiche du tiers, brouillon, émission normalisée, règlement reçu)', module: 'M8', ecran: 'm8-factures-tiers',
      rolesDefaut: ['caissier', 'da', 'comptable', 'admin', 'responsable_assurance'] },
    { id: 'corriger_facture_tiers', libelle: 'Corriger une facture à un tiers payeur (avoir, lettrage et délettrage d’un règlement)', module: 'M8', ecran: 'm8-factures-tiers',
      rolesDefaut: ['comptable', 'da', 'admin'] },
    /* Lot PTA (16/11/2026) : ADOPTER le plan annuel de travail d'un exercice (date, motif, journal RG-12). Directive de la Direction : « Adoption par la Direction ». Défaut PROPOSÉ, à valider :
       la Direction et la Directrice Administrative. Après l'adoption, le contenu du plan ne se modifie plus que par version datée ; le suivi (état, pourcentage, réalisé) reste libre. */
    { id: 'adopter_plan_annuel', libelle: 'Adopter le plan annuel de travail d’un exercice (le contenu ne change plus ensuite que par version datée)', module: 'M13', ecran: 'm13-plan-annuel',
      rolesDefaut: ['direction', 'da'] },
    /* Lot CLO-3 (Direction, 16/11/2026, section AH point 3 et AQ point 1) : VALIDER une commande de stock gros (RG-04) est un DROIT de la fiche RBAC par rôle, jamais un nom écrit dans le
       moteur ni dans l'écran. D'ORIGINE la Directrice Administrative SEULE (l'administrateur et la Direction ne l'ont plus : ils ne valident pas à sa place) ; la fiche l'étend à un autre
       rôle. Le moteur revérifie (refus nommé qui cite le droit) ; la commande est ABSENTE sans le droit ; le validateur enregistré est l'agent de la session. */
    { id: 'valider_commande_stock', libelle: 'Valider une commande de stock gros avant sa transmission au fournisseur', module: 'M7', ecran: 'm7-commandes',
      rolesDefaut: ['da'] },
    /* Lot CLO-3 point 3 (Direction, 16/11/2026, section AH point 4) : qui ARBITRE un bon de besoins et qui TRAITE un besoin accordé (engagement budgétaire, achat ou distribution) sont des droits
       de la fiche RBAC, jamais des noms de rôles écrits dans l'écran, le moteur ou la tâche de notification. Défauts semés = les listes d'aujourd'hui (aucun changement de comportement). */
    { id: 'arbitrer_besoins', libelle: 'Arbitrer un bon de besoins (valider, rejeter avec motif, demander un complément)', module: 'M7', ecran: 'm7-besoins',
      rolesDefaut: ['da', 'direction', 'admin'] },
    { id: 'traiter_besoins_accordes', libelle: 'Traiter un besoin accordé (engagement budgétaire et décaissement, achat ou distribution) : reçoit la tâche « besoin accordé »', module: 'M7', ecran: 'm7-besoins',
      rolesDefaut: ['comptable', 'stock'] },
    /* Lot CLO-3 point 4 (Direction, 16/11/2026, section AH point 5 et AQ point 17) : UN DROIT PROPRE PAR RÉGLAGE, jamais une liste de rôles écrite dans le moteur ou l'écran. Les trois réglages
       réservés « administrateur et Directrice Administrative » (taille maximale des fichiers, lecture des scans OCR, mode de certification MECeF), la validation de la configuration fiscale
       (ex `ROLES_VALIDATION`) et l'autorité de dater un prix dans le passé (ex `ROLES_DATE_PASSEE`). Défauts semés = les listes d'avant le lot ; aucun de ces droits n'ouvre d'écran. */
    { id: 'regler_fichiers', libelle: 'Régler la taille maximale des fichiers déposés', module: null, ecran: null, rolesDefaut: ['admin', 'da'] },
    { id: 'regler_lecture_scans', libelle: 'Régler la lecture des scans par machine (OCR) de la clinique', module: null, ecran: null, rolesDefaut: ['admin', 'da'] },
    { id: 'dater_prix_passe', libelle: 'Dater un changement de prix dans le passé (date d\u2019effet antérieure à aujourd\u2019hui, avec un motif)', module: null, ecran: null, rolesDefaut: ['da', 'direction'] },
    /* Lot CLO-3 point 7 (Direction, 16/11/2026, section AL point 1) : PHARMACIE ET CAISSE SÉPARABLES PAR LA SEULE FICHE RBAC. Aujourd'hui un seul rôle (`caissier`) tient la caisse et la
       pharmacie, le rôle `pharmacien` est archivé (un rôle archivé ne détient rien : d'origine la pharmacie n'a donc aucun poste propre, ses tâches gardent le rôle déclaré `pharmacien`). Un poste de travail reçoit la tâche de sa file et les
       notifications de son poste ; rouvrir `pharmacien` avec `poste_pharmacie` seul (et le retirer à `caissier`) sépare les deux sans toucher au code. Ils n'ouvrent aucun écran. La
       retransmission MECeF d'une vente refusée ou expirée : `retransmettre_mecef` (une fois), `retransmettre_mecef_sans_limite` (autant de fois que nécessaire). Défauts = les listes d'avant. */
    { id: 'poste_caisse', libelle: 'Tenir le poste de la caisse (reçoit la tâche « Encaisser la prescription » et les notifications de la caisse)', module: null, ecran: null, rolesDefaut: ['caissier'] },
    { id: 'poste_pharmacie', libelle: 'Tenir le poste de la pharmacie (reçoit la tâche « Délivrer les médicaments » et les notifications de la pharmacie)', module: null, ecran: null, rolesDefaut: ['pharmacien'] },
    /* Lot EXP (16/11/2026) : sortir les lignes d'un tableau (classeur .xlsx, fichier .csv, impression des lignes cochées ou filtrées). Direction, 15/11/2026 (section AH, point 39) :
       « droit réservé réglable par rôle, défaut : les rôles qui lisent l'écran ». L'écran se règle à part (le droit n'en ouvre aucun) : d'ORIGINE, chaque rôle de la matrice le
       détient, la liste est DÉRIVÉE des rôles déclarés (jamais recopiée) ; la fiche RBAC le retire à un rôle (`droitsGestes.exporter_donnees = false`). Un rôle créé en
       exploitation part de zéro, comme pour tout geste réservé. Le composant de tableau rend la commande ABSENTE sans le droit et le moteur de sortie refuse aussi. */
    /* Lot PLAN-INDIV (16/11/2026, Direction section AQ points 9 et 10) : trois gestes réservés remplacent le nom de rôle écrit à quatre endroits (moteur et écran de la maquette, domaine,
       poste). Défaut = les rôles d'avant (administrateur et Directrice Administrative), PROPOSITION À VALIDER : régler le régime individuel d'un agent (déroge OU remplace), définir son planning
       personnalisé (versions datées), confirmer une valeur d'attente de sa fiche (salaire, catégorie, date d'embauche, numéro CNSS). Aucun ne donne d'écran. */
    { id: 'regler_regime_individuel', libelle: 'Régler le régime individuel d\u2019un agent (déroge à sa catégorie ou la remplace)', module: null, ecran: null,
      rolesDefaut: ['admin', 'da'] },
    /* Lot SURV (Direction, 16/11/2026, section AQ point 37) : le Surveillant gère les plannings de SON équipe. Défaut PROPOSÉ : il reçoit le planning personnalisé, rien d'autre. Hors de la
       lecture complète du personnel, le périmètre est celui de l'équipe (même service, jamais soi-même) : le moteur refuse un agent hors équipe (`AGENT_HORS_EQUIPE`). */
    { id: 'regler_planning_personnalise', libelle: 'Définir le planning personnalisé d\u2019un agent (hebdomadaire ou mensuel, versions datées)', module: null, ecran: null,
      rolesDefaut: ['admin', 'da', 'surveillant'] },
    /* Lot SURV : OUVRIR la fiche du personnel de son équipe, en LECTURE RESTREINTE (identité, fonction, poste, service, planning). Jamais le salaire, la catégorie, la date d'embauche, le numéro CNSS,
       l'assurance ni la paie. Ce droit ouvre l'écran `m10-fiche-equipe` (`parGeste`) : l'administrateur le retire au Surveillant ou l'attribue à un autre rôle par la fiche des droits. */
    { id: 'ouvrir_fiche_personnel_equipe', libelle: 'Ouvrir la fiche du personnel de son équipe (lecture restreinte : identité, fonction, service, planning ; jamais la paie ni la CNSS)', module: 'M10', ecran: 'm10-fiche-equipe',
      rolesDefaut: ['surveillant'] },
    { id: 'confirmer_valeur_attente_personnel', libelle: 'Confirmer une valeur d\u2019attente de la fiche du personnel (salaire, catégorie, date d\u2019embauche, numéro CNSS)', module: null, ecran: null,
      rolesDefaut: ['admin', 'da'] },
    /* Parité CBG (29/11/2026) : IMPORTER ou ARCHIVER une version de la liasse fiscale déposée et du classeur de l’exercice de référence. D'ORIGINE le comptable et la Directrice Administrative ; PROPOSITION À VALIDER
       (CBG : comptable et DAF, réglable). Le droit n'ouvre aucun écran : l'écran m12-liasse-import se lit avec M12, ses commandes sont ABSENTES sans le geste. */
    { id: 'documents_fiscaux_importer', libelle: 'Importer ou archiver la liasse fiscale déposée et le classeur de l’exercice de référence', module: 'M12', ecran: 'm12-liasse-import',
      rolesDefaut: ['comptable', 'da'] },
    /* Parité CBG (29/11/2026, texte en vigueur des pièces certifiantes) : RÉGLER le texte en vigueur d'un type de pièce (nouvelle version datée, motif et auteur ; une version ne se réécrit pas, aucun certificat délivré ne change). Origine PROPOSÉE, à valider par la Direction : le Directeur Médical et la Direction. */
    { id: 'certificat_modeles_regler', libelle: 'Régler les modèles de texte des certificats', module: 'CFG', ecran: 'cfg-types-piece',
      rolesDefaut: ['dm', 'direction'] },
    /* Parité CBG : RÉDIGER ou modifier le texte d'un certificat à la délivrance (sans le geste, le texte du modèle en vigueur est délivré tel quel, en lecture seule). Origine PROPOSÉE, à valider : le Directeur Médical, le médecin et le chirurgien. */
    { id: 'certificat_rediger_texte', libelle: 'Rédiger ou corriger le texte d’un certificat médical', module: 'M1', ecran: 'm1-pieces',
      rolesDefaut: ['dm', 'medecin', 'chirurgien'] },
    /* Parité CBG (Direction, 24/11/2026) : DÉCLENCHER la synchronisation à la main depuis l'icône de la barre supérieure (« Envoyer », « Recevoir », et à la mère seule « Envoi sur tous les postes fileuls »).
       Sans le geste ces boutons sont ABSENTS ; l'état et « Actualiser » restent lisibles. Origine PROPOSÉE, à valider par la Direction : l'administrateur, la DAF et la Direction. */
    { id: 'sync_declencher', libelle: 'Déclencher la synchronisation à la main', module: null, ecran: null,
      rolesDefaut: ['admin', 'da', 'direction'] },
    { id: 'exporter_donnees', libelle: 'Exporter ou imprimer les lignes d’un tableau (classeur .xlsx, fichier .csv, impression des lignes cochées)', module: null, ecran: null,
      rolesDefaut: Object.keys(ROLES) },
    /* Lot FISC-2 (16/11/2026, Direction, section AQ points 2 et 3) : CONFIRMER une obligation fiscale « à confirmer par la CNSS » (le versement du 15 : le bouton « Confirmer » la fait passer à « confirmée »,
       référence obligatoire, signé, journalisé, versionné par date). D'ORIGINE les trois profils qui valident la configuration fiscale ; PROPOSITION À VALIDER (la Direction n'a pas nommé qui confirme).
       Le droit n'ouvre aucun écran. */
    { id: 'confirmer_obligation_fiscale', libelle: 'Confirmer une obligation fiscale (confirmation par la CNSS ou la DGI : référence, signature, journal)', module: null, ecran: null,
      rolesDefaut: ['admin', 'da', 'direction'] },
    /* Lot FISC-2 (Direction, 16/11/2026, section AQ point 8) : IMPUTER l'AIB opération par opération (appliquer ou non, quelle ligne du barème, quel compte). Laissé au comptable : le logiciel
       propose le taux du barème à la date de l'opération, il ne décide jamais. D'ORIGINE le comptable, la Directrice Administrative et l'administrateur (les profils qui tiennent le barème) ;
       PROPOSITION À VALIDER. Le droit n'ouvre aucun écran : l'onglet « Imputations » de « Barème de l'AIB » se lit avec l'écran. */
    { id: 'imputer_aib', libelle: 'Imputer l\u2019AIB opération par opération (appliquer ou non, taux, compte), onglet « Imputations »', module: null, ecran: null,
      rolesDefaut: ['comptable', 'da', 'admin'] },
    /* LOT VAL (Direction, 16/11/2026 : « pas de rôle ni de validation en dur dans le code »). Chaque famille de validation de référentiel, la validation de la configuration fiscale, l'écriture du
       barème de l'AIB, la retransmission MECeF, le mode de facturation normalisée, trancher ou valider un flux de pont, les deux étapes du circuit de validation RH, arbitrer un besoin et la date
       d'effet antérieure d'un tarif étaient des LISTES DE RÔLES écrites dans le moteur. Ce sont désormais des DROITS de la fiche RBAC par rôle, réglables par la Direction ; défaut semé = la liste
       d'aujourd'hui, mot pour mot (aucun changement de comportement par défaut). Aucun de ces droits n'ouvre un écran. Le moteur refuse aussi et cite le droit. */
  ].concat([
    ['enquetes', 'Modèles d’enquête', 'M13', ['direction', 'da', 'admin']],
    ['labo_variables', 'Variables et unités du laboratoire (bornes suppléées)', 'M5', ['laborantin']],
    ['pathologies', 'Pathologies (tableau de morbidité)', 'M2', ['dm', 'medecin']],
    ['imagerie', 'Catalogue de l’imagerie (examens et variables)', 'CFG', ['echographiste', 'responsable_radiologie', 'dm']],
    ['checklists_bloc', 'Check-listes du bloc, échelles ASA et Mallampati', 'M3', ['responsable_bloc', 'chirurgien', 'anesthesiste']],
    ['actes', 'Tarifs des actes (valeurs d’attente)', 'CFG', ['direction', 'da', 'admin']],
    ['analyses', 'Tarifs des analyses', 'CFG', ['direction', 'da', 'admin']],
    ['valorisation_sage', 'Valorisation des références de l’inventaire initial', 'M6', ['direction', 'da', 'admin']],
    ['objectifs_pilotage', 'Objectifs de pilotage', 'M12', ['direction', 'da', 'admin']],
    ['repartition_charges', 'Répartition fixe et variable des charges', 'M12', ['comptable', 'direction', 'da', 'admin']],
    ['modeles_badge', 'Modèles de badge', 'M10', ['direction', 'da', 'admin']],
    ['jeux_import', 'Jeux d’import en proposition', 'IMP', ['direction', 'da', 'admin']],
    ['modeles_messages', 'Modèles de messages', 'CFG', ['direction', 'da', 'admin']],
    ['bareme_aib', 'Barème de l’AIB (taux par situation de l’acheteur)', 'CFG', ['direction', 'da', 'admin', 'comptable']],
    ['bareme_its', 'Barème de l’ITS', 'M11', ['direction', 'da', 'admin']],
  ].map(function (f) {
    return { id: 'valider_famille_' + f[0], libelle: 'Valider la famille « ' + f[1] + ' » du centre des validations', module: null, ecran: null, rolesDefaut: f[3] };
  })).concat([
    { id: 'valider_configuration_fiscale', libelle: 'Valider l’identité légale et la configuration fiscale (première configuration, versions datées)', module: null, ecran: null, rolesDefaut: ['direction', 'da', 'admin'] },
    { id: 'ecrire_bareme_aib', libelle: 'Écrire le barème de l’AIB (versions datées, taux par situation de l’acheteur)', module: null, ecran: null, rolesDefaut: ['comptable', 'admin', 'da'] },
    { id: 'retransmettre_mecef', libelle: 'Retransmettre une vente refusée ou expirée au MECeF (une seule fois sans le droit « sans limite »)', module: null, ecran: null, rolesDefaut: ['caissier', 'da', 'admin'] },
    { id: 'retransmettre_mecef_sans_limite', libelle: 'Retransmettre au MECeF sans limite d’essais (sinon : une seule retransmission par vente)', module: null, ecran: null, rolesDefaut: ['da', 'admin'] },
    { id: 'trancher_pair', libelle: 'Trancher un conflit de synchronisation entre deux postes', module: null, ecran: null, rolesDefaut: ['da', 'direction', 'admin'] },
    { id: 'valider_pair', libelle: 'Valider ou rejeter un flux déposé par un poste fileul', module: null, ecran: null, rolesDefaut: ['da', 'admin'] },
    { id: 'valider_etape_surveillant', libelle: 'Signer l’étape « surveillant » du circuit de validation RH (pointages, congés, missions)', module: null, ecran: null, rolesDefaut: ['surveillant', 'admin'] },
    { id: 'valider_etape_daf', libelle: 'Signer l’étape « Directrice Administrative » du circuit de validation RH', module: null, ecran: null, rolesDefaut: ['da', 'admin'] },
    { id: 'voir_toutes_les_familles_validation', libelle: 'Voir toutes les familles de référentiels du centre des validations (sinon : celles que le rôle valide)', module: null, ecran: null, rolesDefaut: ['direction', 'da', 'admin'] },
  ]);
  var GESTES_INDEX = {};
  GESTES.forEach(function (g) { GESTES_INDEX[g.id] = g; });
  var IMPORTS_INDEX = {};
  /* Le module « Importation de données » s'ouvre à l'UNION des rôles qui détiennent un jeu par défaut : liste DÉRIVÉE de la déclaration, jamais recopiée. */
  var ROLES_IMP = [];
  IMPORTS.forEach(function (j) {
    IMPORTS_INDEX[j.id] = j;
    Object.keys(j.rolesDefaut).forEach(function (r) { if (ROLES_IMP.indexOf(r) < 0) ROLES_IMP.push(r); });
  });
  /* Les seuls jeux qui admettent « ignorer les existants » (Direction, I8) : la garde de génération refuse tout autre. */
  var IMPORTS_IGNORER_PERMIS = ['produits-referentiel', 'fournisseurs', 'emplacements', 'courriers'];

  /* --- Arborescence des écrans -------------------------------------------- */
  var NAV = [
    /* ====================================================================
     * ACCUEIL — le domaine dédié de la cible (Instructions, phase 3)
     * --------------------------------------------------------------------
     * La plaque tournante administrative : rendez-vous, file, écran d'appel,
     * courriers, orientation, tarifs publics, constantes. TOUT y est ALIAS :
     * chaque écran garde sa rangée canonique (M1, M2, M13, CFG), sa page et
     * ses droits — l'ACCUEIL ne fait que les réunir là où l'agent d'accueil
     * commence sa journée.
     * ================================================================== */
    {
      domain: 'Accueil',
      icon: 'door-open',
      modules: [
        {
          /* Décision du 02/09/2026 : le bloc « RDV, Visites & Consultations »
             est DÉPLACÉ — pas dupliqué — de SOINS vers ACCUEIL : la rangée
             CANONIQUE vit ici, et SOINS n'en garde ni rangée ni alias. Le
             domaine de rattachement (fil d'Ariane, onglet courant, hub) suit
             la rangée canonique. */
          /* RANGÉE CANONIQUE DE M2 — resserrée le 06/09/2026 sur le travail
             de l'ACCUEIL : recevoir, orienter, appeler. Ce qui relève du
             GESTE CLINIQUE (fiche, pathologies, ordonnances, prescriptions,
             salle de soins) et de l'IMAGERIE vit dans le domaine SOINS, en
             rangées `secondaire` — même module, même droits, autre rangée.
             Le registre des visites a FUSIONNÉ dans « Rendez-vous & visites ». */
          code: 'M2', label: 'RDV, Visites & Consultations', icon: 'calendar-days',
          roles: ['reception', 'medecin', 'infirmier', 'dm', 'admin', 'direction'],
          items: [
            { id: 'm2-agenda', label: 'Agenda', icon: 'calendar-days' },
            { id: 'm2-rendezvous', label: 'Rendez-vous & visites', icon: 'calendar-check' },
            { id: 'm2-file-attente', label: 'File d’attente', icon: 'list-ordered' },
            { id: 'm2-file-cabinet', label: 'File par cabinet', icon: 'door-open' },
            { id: 'm2-agenda-medecin', label: 'Agenda du médecin', icon: 'calendar-check-2',
              roles: ['medecin', 'chirurgien', 'dm', 'admin', 'direction', 'reception'] },
            { id: 'm2-affichage', label: 'Écran d’appel des patients', icon: 'monitor' },
            { id: 'm2-domicile', label: 'Consultations & soins à domicile', icon: 'house' },
            { id: 'm2-registre-appels', label: 'Registre des appels', icon: 'phone-call' },
            { id: 'm2-consultations', label: 'Consultations', icon: 'stethoscope' },
          ],
        },
        {
          code: 'M1', label: 'Patients & constantes', icon: 'users', alias: true,
          items: [
            { id: 'm1-patients', label: 'Répertoire des patients', icon: 'users', alias: true },
            { id: 'm1-constantes', label: 'Constantes à l’accueil', icon: 'activity', alias: true },
            { id: 'm1-externe', label: 'Patient externe', icon: 'user-plus', alias: true },
          ],
        },
        {
          code: 'M13', label: 'Courriers & orientation', icon: 'mail', alias: true,
          items: [
            { id: 'm13-courriers', label: 'Courriers (départ / arrivée)', icon: 'mail', alias: true },
            /* Le même écran, le même libellé qu'à sa rangée canonique : un
               alias qui se nomme autrement fait croire à deux écrans. */
            { id: 'm13-repertoire-ambulances', label: 'Répertoire des ambulances', icon: 'ambulance', alias: true },
            /* « Validations en attente » a QUITTÉ cette rangée le 06/09/2026 :
               l'accueil oriente des patients, il n'arbitre pas les files de
               validation des autres postes. L'écran reste en M13. */
          ],
        },
        {
          code: 'CFG', label: 'Tarification & information patient', icon: 'tags', alias: true,
          items: [
            { id: 'cfg-tarifs', label: 'Tarifs et prix', icon: 'tags', alias: true },
            { id: 'cfg-certificats', label: 'Tarifs des certificats & attestations', icon: 'file-badge', alias: true },
          ],
        },
      ],
    },
    {
      domain: 'Soins',
      icon: 'stethoscope',
      modules: [
        {
          code: 'M1', label: 'Patients & Dossier médical', icon: 'users', roles: ALL,
          items: [
            { id: 'm1-patients', label: 'Répertoire des patients', icon: 'users' },
            { id: 'm1-patient-profil', label: 'Fiche patient', icon: 'user-round' },
            /* LE MÉDECIN ET LA SAGE-FEMME Y ENTRENT (cible du 10/10/2026).
               Ils reçoivent des patients adressés de l'extérieur et ne
               pouvaient pas leur ouvrir de dossier : il fallait passer par
               l'accueil, puis revenir. Ce qui reste fermé, et doit le rester,
               c'est LA CAISSE — lui donner ce pouvoir ouvrirait une recette
               sans acte à l'origine. */
            { id: 'm1-externe', label: 'Patient externe', icon: 'user-plus',
              roles: ['reception', 'admin', 'direction', 'da', 'laborantin',
                'medecin', 'infirmier'] },
            /* Dossier médical et dossier étendu : FUSIONNÉS dans le répertoire
               (Bug 1, arbitrage du 31/08/2026). Leurs pages subsistent hors
               ruban (STANDALONE) et renvoient — retirer une entrée du
               manifeste n'est jamais la bonne façon de fermer un écran. */
            { id: 'm1-antecedents', label: 'Antécédents & allergies', icon: 'shield-alert' },
            /* « Certificats — externes » a FUSIONNÉ ici (22/09/2026) : le
               registre porte les pièces des patients de la clinique ET des
               patients adressés de l'extérieur, en quatre onglets. Deux
               registres sur la même collection finissaient toujours par ne
               pas dire la même chose. La page subsiste hors ruban et
               renvoie — retirer une entrée du manifeste casserait tout lien
               qui la vise. */
            { id: 'm1-pieces', label: 'Certificats & attestations', icon: 'stamp' },
            { id: 'm1-constantes', label: 'Constantes à l’accueil', icon: 'thermometer' },
            { id: 'm1-reference', label: 'Fiches de référence', icon: 'share-2' },
            { id: 'm1-contre-reference', label: 'Fiches de contre-référence', icon: 'reply' },
            { id: 'm1-documents', label: 'Documents numérisés', icon: 'paperclip', scripts: ['modules/fichiers.js', 'modules/fichiers-ocr.js'] },
            { id: 'm1-numerisation', label: 'Plan de numérisation', icon: 'scan-line' },
          ],
        },
        /* --------------------------------------------------------------------
         * DEUX RANGÉES SECONDAIRES DE M2 (06/09/2026)
         * --------------------------------------------------------------------
         * La rangée CANONIQUE de M2 vit dans ACCUEIL (déplacement du
         * 02/09/2026) et porte le travail de réception. Le GESTE CLINIQUE et
         * l'IMAGERIE n'y avaient rien à faire : on ne cherche pas une
         * ordonnance ni un compte rendu d'échographie dans le menu de
         * l'accueil.
         *
         * `secondaire: true` : la rangée paraît au ruban et ses écrans y sont
         * CANONIQUES (une page, un fil d'Ariane, une entrée d'index), mais
         * elle ne crée pas de second hub et ne redéfinit pas le module. Un
         * ALIAS aurait affiché les mêmes écrans DEUX fois ; un module nouveau
         * aurait fallu réécrire dix fiches RBAC pour un simple regroupement
         * visuel. Le module reste M2 : mêmes droits, exactement.
         * ------------------------------------------------------------------ */
        {
          code: 'M2', label: 'Consultations & prescriptions', icon: 'stethoscope', secondaire: true,
          roles: ['reception', 'medecin', 'infirmier', 'dm', 'admin', 'direction'],
          items: [
            /* REFONTE ZONE 2 (14/09/2026) — le DOSSIER précède la FICHE : le
               médecin consigne l'anamnèse et l'examen IPPOA au dossier, la
               fiche en fait le récapitulatif et porte SEULE la prescription.
               L'ordre des pastilles est celui du geste. */
            { id: 'm2-dossiers-consultation', label: 'Dossiers de consultation', icon: 'folder-heart' },
            { id: 'm2-consultation-fiche', label: 'Fiche de consultation', icon: 'clipboard-list' },
            { id: 'm2-pathologies', label: 'Pathologies & morbidité', icon: 'activity' },
            { id: 'm2-ordonnances', label: 'Ordonnances', icon: 'scroll-text' },
            { id: 'm2-prescriptions', label: 'Prescriptions', icon: 'clipboard-plus' },
            { id: 'm2-salle-soins', label: 'Salle de soins', icon: 'syringe' },
          ],
        },
        {
          /* IMAGERIE MÉDICALE — et non « échographie » : la clinique fait
             aussi de l'ECG et des radiographies au catalogue. L'écran de
             saisie s'appelle « Tableau Échographie » parce que c'est le
             tableau que l'échographiste remplit ; le domaine, lui, est
             l'imagerie médicale. L'échographiste y accède par ses surcharges
             d'écran — le module M2 ne le liste pas. */
          code: 'M2', label: 'Imagerie médicale', icon: 'scan-line', secondaire: true,
          roles: ['reception', 'medecin', 'infirmier', 'dm', 'admin', 'direction'],
          items: [
            { id: 'm2-dashboard-imagerie', label: 'Poste d’imagerie médicale', icon: 'gauge' },
            { id: 'm2-imagerie-demandes', label: 'Demandes d’imagerie médicale', icon: 'scan-search' },
            { id: 'm2-imagerie', label: 'Tableau Échographie', icon: 'scan-line' },
            /* Vague 61 — quatre modalités branchées sur le même socle : même
               demande, même caisse, même compte rendu par variables. Des
               écrans d'une fabrique, pas des modules : les droits de M2
               s'appliquent tels quels. */
            { id: 'm2-imagerie-radiographie', label: 'Tableau Radiographie', icon: 'bone' },
            { id: 'm2-imagerie-mammographie', label: 'Tableau Mammographie', icon: 'ribbon' },
            { id: 'm2-imagerie-scanner', label: 'Tableau Scanner', icon: 'radiation' },
            { id: 'm2-imagerie-irm', label: 'Tableau IRM', icon: 'magnet' },
            { id: 'm2-echographie-galerie', label: 'Galerie des clichés', icon: 'images' },
          ],
        },
        {
          code: 'M3', label: 'Hospitalisation', icon: 'bed-double',
          roles: ['medecin', 'infirmier', 'dm', 'admin', 'direction', 'reception'],
          items: [
            { id: 'm3-admissions', label: 'Admissions', icon: 'log-in' },
            { id: 'm3-observation', label: 'Mise en observation', icon: 'activity' },
            { id: 'm3-plan-lits', label: 'Plan des lits', icon: 'layout-grid' },
            { id: 'm3-chambres', label: 'Chambres & lits', icon: 'bed-double' },
            { id: 'm3-feuille-temperature', label: 'Feuille de température', icon: 'thermometer' },
            { id: 'm3-soins', label: 'Feuille de soins', icon: 'heart-pulse' },
            { id: 'm3-administrations', label: 'Administration des traitements', icon: 'pill' },
            /* Phase 7 — l'anesthésie et les demandes du service. La CPA et le
               CR d'anesthésie sont les pièces du rôle anesthésiste (créé en
               phase 2) ; sa fiche RBAC lui accorde M3 en écriture. */
            { id: 'm3-cpa', label: 'Consultation pré-anesthésique', icon: 'stethoscope' },
            { id: 'm3-bloc-cro', label: 'Comptes rendus opératoires', icon: 'scissors' },
            { id: 'm3-cr-anesthesie', label: 'Comptes rendus d’anesthésie', icon: 'syringe' },
            { id: 'm3-bloc-checklist', label: 'Check-listes du bloc', icon: 'list-checks' },
            { id: 'm3-demande-examen', label: 'Demande d’examen', icon: 'clipboard-list' },
            { id: 'm3-bons-pansements', label: 'Bons de pansement', icon: 'bandage' },
            { id: 'm3-surveillance', label: 'Fiche de surveillance', icon: 'activity' },
            { id: 'm3-transfusion', label: 'Surveillance transfusionnelle', icon: 'droplets' },
            { id: 'm3-glasgow', label: 'Score de Glasgow', icon: 'brain' },
            { id: 'm3-rapport', label: 'Rapport médical', icon: 'file-text' },
            { id: 'm3-visites-patients', label: 'Visites aux hospitalisés', icon: 'users-round' },
            { id: 'm3-sorties', label: 'Sorties d’hospitalisation', icon: 'log-out' },
            { id: 'm3-sortie-avis-medical', label: 'Sortie contre avis médical', icon: 'triangle-alert' },
          ],
        },
        {
          code: 'M4', label: 'Maternité, Naissances & Décès', icon: 'baby',
          roles: ['medecin', 'infirmier', 'dm', 'admin', 'direction'],
          items: [
            /* LE DOSSIER OUVRE LA RANGÉE parce qu'il ouvre le suivi : c'est la
               pièce qu'on crée à la première CPN et qui tient toutes les
               autres — CPN, partogramme, accouchement, nouveau-né, CPoN. */
            { id: 'm4-dossier-obstetrical', label: 'Dossier obstétrical', icon: 'folder-open' },
            { id: 'm4-maternite', label: 'Suivi maternité', icon: 'baby' },
            /* Les sept écrans du rapport officiel du 27/08/2026 (phase 4). */
            { id: 'm4-cpn', label: 'CPN & carte maternelle', icon: 'clipboard-list' },
            { id: 'm4-partogramme', label: 'Partogramme', icon: 'activity' },
            { id: 'm4-accouchements', label: 'Accouchements', icon: 'heart-handshake' },
            { id: 'm4-dossier-bebe', label: 'Dossier bébé & soins du nouveau-né', icon: 'baby' },
            { id: 'm4-cpon', label: 'Consultations post-natales (CPoN)', icon: 'stethoscope' },
            { id: 'm4-planification', label: 'Planification familiale', icon: 'heart-handshake' },
            { id: 'm4-sonu', label: 'Registre SONUB / SONUC', icon: 'siren' },
            { id: 'm4-ptme', label: 'Registre PTME', icon: 'shield-check' },
            { id: 'm4-soins-curatifs', label: 'Soins curatifs & urgences maternité', icon: 'cross' },
            { id: 'm4-comptes-rendus', label: 'Comptes rendus de maternité', icon: 'file-text' },
            { id: 'm4-naissances', label: 'Registre des naissances', icon: 'book-marked' },
            { id: 'm4-deces', label: 'Registre des décès', icon: 'cross' },
          ],
        },
        {
          /* La clinique ne pratique PAS la banque de sang : garder son nom
             dans l'intitulé du module annonce une activité inexistante au seul
             endroit que tout le monde lit — le ruban. Les deux écrans restent
             au manifeste, fermés par `modulesActifs` : rouvrir l'activité
             rendrait le module en l'état, intitulé compris. */
          code: 'M5', label: 'Laboratoire', icon: 'flask-conical',
          roles: ['laborantin', 'medecin', 'dm', 'admin', 'direction'],
          items: [
            /* Ouverts aussi aux soignants : la sage-femme doit atteindre les
               résultats de son secteur. Ce qu'elle y voit est décidé par le
               filtre de données, pas par l'accès à l'écran. */
            { id: 'm5-demandes', label: 'Demandes d’analyses', icon: 'clipboard-list', roles: ['laborantin', 'medecin', 'dm', 'admin', 'direction', 'infirmier'] },
            /* Vues par service (phase 6) : une lecture du MÊME registre, pas
               une seconde collection — la sage-femme suit ses bilans,
               l'hospitalisation ses lits. */
            { id: 'm5-demandes-maternite', label: 'Demandes — maternité', icon: 'baby', roles: ['laborantin', 'medecin', 'dm', 'admin', 'direction', 'infirmier'] },
            { id: 'm5-demandes-hospitalisation', label: 'Demandes — hospitalisation', icon: 'bed', roles: ['laborantin', 'medecin', 'dm', 'admin', 'direction', 'infirmier'] },
            { id: 'm5-resultats', label: 'Saisie des résultats', icon: 'file-check-2', roles: ['laborantin', 'medecin', 'dm', 'admin', 'direction', 'infirmier'] },
            { id: 'm5-resultats-comparatif', label: 'Comparatif des résultats', icon: 'git-compare-arrows', roles: ['laborantin', 'medecin', 'dm', 'admin', 'direction', 'infirmier'] },
            { id: 'm5-impression-resultats', label: 'Impression des résultats', icon: 'printer', roles: ['laborantin', 'medecin', 'dm', 'admin', 'direction'] },
            { id: 'm5-catalogue', label: 'Catalogue des analyses', icon: 'list-checks' },
            { id: 'm5-unites', label: 'Unités de mesure', icon: 'ruler' },
            { id: 'm5-valeurs-reference', label: 'Valeurs de référence', icon: 'target' },
            { id: 'm5-prelevement', label: 'Salle de prélèvement', icon: 'syringe', roles: ['laborantin', 'infirmier', 'admin', 'direction', 'dm'] },
            { id: 'm5-stats', label: 'Statistiques du laboratoire', icon: 'chart-column' },
            { id: 'm5-reactifs', label: 'Réactifs & consommables', icon: 'test-tubes' },
            { id: 'm5-reactifs-stats', label: 'Statistiques des réactifs', icon: 'chart-column' },
            { id: 'm5-banque-sang', label: 'Banque de sang', icon: 'droplet' },
            { id: 'm5-donneurs', label: 'Donneurs & transfusions', icon: 'droplets' },
          ],
        },
      ],
    },
    {
      domain: 'Logistique',
      icon: 'package',
      modules: [
        {
          code: 'M6', label: 'Pharmacie & Stocks', icon: 'pill',
          roles: ['pharmacien', 'stock', 'da', 'comptable', 'medecin', 'admin', 'direction'],
          items: [
            { id: 'm6-pharmacie-interne', label: 'Pharmacie interne — urgences', icon: 'syringe' },
            { id: 'm6-pharmacie-externe', label: 'Pharmacie externe — voie orale', icon: 'store' },
            { id: 'm6-dashboard', label: 'Tableau de bord stock', icon: 'gauge' },
            { id: 'm6-produits', label: 'Référentiel produits', icon: 'pill' },
            { id: 'm6-stock-gros', label: 'Stock gros (magasin)', icon: 'warehouse' },
            { id: 'm6-stock-detail', label: 'Stock détail (pharmacie)', icon: 'store' },
            { id: 'm6-transferts', label: 'Transferts gros → détail', icon: 'arrow-left-right' },
            { id: 'm6-mouvements', label: 'Mouvements de stock', icon: 'arrow-down-up' },
            { id: 'm6-lots', label: 'Lots & péremptions (FEFO)', icon: 'calendar-clock' },
            { id: 'm6-alertes', label: 'Alertes & seuils', icon: 'bell-ring' },
            { id: 'm6-inventaire', label: 'Inventaires', icon: 'clipboard-check' },
            { id: 'm6-pertes', label: 'Pertes, casses & rebuts', icon: 'trash-2' },
            { id: 'm6-dispensation', label: 'Dispensation', icon: 'package-open' },
            { id: 'm6-etiquetage', label: 'Étiquetage & emplacements', icon: 'tags' },
            /* Les points du gestionnaire de stock. Ouverts aussi à la caisse,
               à la comptabilité et à la Direction : ce sont les mêmes chiffres
               que chacun recompose aujourd'hui à la main de son côté. */
            { id: 'm6-point-ventes', label: 'Suivi des ventes', icon: 'coins',
              roles: ['stock', 'da', 'comptable', 'dm', 'caissier', 'admin', 'direction', 'assistant_comptable'] },
            { id: 'm6-point-stock', label: 'Point du stock valorisé', icon: 'warehouse',
              roles: ['stock', 'da', 'comptable', 'dm', 'pharmacien', 'admin', 'direction', 'assistant_comptable'] },
            /* Premier jeu du module Importation (IMP) : il vit dans la rangée du Grand Stock, mais son moteur,
               ses modèles .xlsx et son historique de lots sont ceux du module. `scripts` ajoute à la page les
               fichiers dont elle a besoin en plus de celui de son module. */
            { id: 'm6-import-grand-stock', label: 'Importation Grand Stock', icon: 'file-up',
              roles: ['pharmacien', 'stock', 'da', 'comptable', 'medecin', 'admin', 'direction'],
              scripts: ['vendor/xlsx-mini.js', 'modules/import.js'] },
          ],
        },
        {
          code: 'M7', label: 'Achats & Fournisseurs', icon: 'truck',
          roles: ['stock', 'da', 'comptable', 'admin', 'direction'],
          items: [
            /* EXPRIMER UN BESOIN APPARTIENT À TOUT AGENT (NEINSTRUCTION2) :
               le médecin sans papier, la sage-femme sans gants, la réception
               dont l’imprimante est vide. L’écran reste en M7 — c’est là que
               le besoin devient commande — mais il s’ouvre à tous les postes,
               chacun sur SA vue. */
            { id: 'm7-besoins', label: 'Bons d’expression de besoins', icon: 'clipboard-list',
              universel: true },
            { id: 'm7-commandes', label: 'Bons de commande', icon: 'shopping-cart', roles: ['stock', 'da', 'admin', 'direction', 'comptable', 'laborantin'] },
            { id: 'm7-livraisons', label: 'Bons de livraison', icon: 'truck', roles: ['stock', 'da', 'admin', 'direction', 'comptable', 'laborantin'] },
            { id: 'm7-receptions', label: 'Réceptions & contrôles', icon: 'package-check', roles: ['stock', 'da', 'admin', 'direction', 'comptable', 'laborantin'] },
            { id: 'm7-ecarts', label: 'Écarts de livraison', icon: 'triangle-alert', roles: ['stock', 'da', 'admin', 'direction', 'comptable', 'laborantin'] },
            /* Les deux PV de la cible (phase 5) — l'assistant comptable y
               accède par sa fiche RBAC (M7 en écriture), sans figurer ici. */
            { id: 'm7-pv-reception-consommables', label: 'PV de réception — consommables', icon: 'clipboard-check',
              roles: ['stock', 'da', 'admin', 'direction', 'comptable'] },
            { id: 'm7-pv-reception-reactifs', label: 'PV de réception — réactifs', icon: 'flask-conical',
              roles: ['stock', 'da', 'admin', 'direction', 'comptable', 'laborantin'] },
            { id: 'm7-fournisseurs', label: 'Fournisseurs', icon: 'building-2' },
            { id: 'm7-factures-fournisseurs', label: 'Factures fournisseurs', icon: 'file-text' },
          ],
        },
      ],
    },
    {
      domain: 'Finances',
      icon: 'wallet',
      modules: [
        {
          code: 'M8', label: 'Facturation & Caisse', icon: 'receipt',
          /* Décision de la Direction (26/08/2026) : le DA, le comptable, le
             gestionnaire de stock ET LE DIRECTEUR MÉDICAL ont accès à la
             caisse. Les trois premiers l'avaient déjà ; lui seul manquait. */
          roles: ['caissier', 'comptable', 'da', 'stock', 'dm', 'admin', 'direction'],
          items: [
            { id: 'm8-dashboard', label: 'Tableau de bord facturation', icon: 'gauge' },
            { id: 'm8-facturation', label: 'Nouvelle facture', icon: 'file-plus-2' },
            { id: 'm8-factures', label: 'Factures', icon: 'receipt' },
            { id: 'm8-proforma', label: 'Factures pro-forma', icon: 'file-text' },
            { id: 'm8-paiements', label: 'Paiements', icon: 'banknote' },
            { id: 'm8-reliquats', label: 'Reliquats', icon: 'coins' },
            { id: 'm8-remboursements', label: 'Remboursements & annulations', icon: 'undo-2' },
            /* Phase 5 — le canal de correction d'une pièce émise. Le caissier
               le CONSULTE (surcharge d'écran) ; l'émission est au Comptable
               et à la DAF. */
            { id: 'm8-facture-avoir', label: 'Factures d’avoir', icon: 'file-minus-2' },
            /* Lot TIERS : la facture à l'entreprise (tiers payeur) qui prend un patient en charge, distincte de la facture patient ; sa créance et son lettrage. */
            { id: 'm8-factures-tiers', label: 'Factures aux tiers payeurs', icon: 'building-2' },
            { id: 'm8-caisse', label: 'État de caisse journalier', icon: 'calculator' },
            /* Lot SESS-CAISSE : la caisse par sessions. Ouvrir et clôturer sa session, voir les clôtures à valider (droits d'écran du module, gestes réservés pour les commandes) ; les bons de retour et
               les remboursements (le geste `valider_remboursement` est accordé d'origine au pharmacien, rôle rouvert, mais le module M8 ne lui est pas ouvert : la fiche RBAC lui ouvre l'écran si la Direction le décide) ; les coupures et seuils réservés au geste `regler_coupures_caisse`. */
            { id: 'm8-sessions-caisse', label: 'Sessions de caisse', icon: 'clock' },
            { id: 'm8-remboursements-caisse', label: 'Bons de retour et remboursements', icon: 'hand-coins' },
            { id: 'm8-parametres-caisse', label: 'Paramètres de caisse', icon: 'settings-2', parGeste: 'regler_coupures_caisse', parGesteEcriture: true },
            { id: 'm8-operations', label: 'Opérations de caisse', icon: 'scroll-text' },
            { id: 'm8-recettes', label: 'Recettes par période', icon: 'trending-up' },
            /* Lot PAIE-V2 : deux écrans ouverts par un GESTE réservé de la fiche RBAC (`parGeste`), jamais par une liste de rôles. */
            { id: 'm8-modalites-versement', label: 'Modalités de versement', icon: 'settings-2', parGeste: 'regler_modalites_versement', parGesteEcriture: true },
            { id: 'm8-rapprochement-mobile-money', label: 'Rapprochement mobile money', icon: 'smartphone', parGeste: 'rapprocher_mobile_money', parGesteEcriture: true },
          ],
        },
        {
          code: 'M9', label: 'Assurances & Créances', icon: 'shield-check',
          roles: ['caissier', 'comptable', 'da', 'admin', 'direction'],
          items: [
            { id: 'm9-dashboard', label: 'Tableau de bord assurances', icon: 'gauge' },
            { id: 'm9-compagnies', label: 'Compagnies partenaires', icon: 'building-2' },
            { id: 'm9-assures', label: 'Assurés & cartes', icon: 'id-card' },
            { id: 'm9-conventions', label: 'Conventions & garanties', icon: 'file-signature' },
            { id: 'm9-prises-en-charge', label: 'Prises en charge', icon: 'shield-check' },
            { id: 'm9-factures-assureur', label: 'Factures mensuelles assureur', icon: 'files' },
            { id: 'm9-facture-mere', label: 'Facture mère assurance', icon: 'layers' },
            { id: 'm9-historique', label: 'Historique par assureur', icon: 'history' },
            { id: 'm9-creances', label: 'Créances', icon: 'hourglass' },
            { id: 'm9-relances', label: 'Relances', icon: 'send' },
          ],
        },
        {
          code: 'MECEF', label: 'MECeF — Facture normalisée', icon: 'file-badge',
          roles: ['caissier', 'comptable', 'da', 'admin', 'direction'],
          items: [
            { id: 'mecef-dashboard', label: 'Tableau de bord fiscal', icon: 'gauge' },
            { id: 'mecef-factures', label: 'Factures normalisées', icon: 'file-badge' },
            { id: 'mecef-transmission', label: 'Transmission & réponses', icon: 'signal' },
            { id: 'mecef-avoirs', label: 'Avoirs & annulations', icon: 'file-minus-2' },
            { id: 'mecef-journal', label: 'Journal des transactions', icon: 'scroll-text' },
            /* Lot MECEF-CAISSE (26/11/2026) : l'écran de la CAISSE (mode, imprimante, test du boîtier), sans la fiscalité de la clinique. Réservé d'origine aux trois rôles qui détiennent les gestes. */
            { id: 'mecef-boitier', label: 'Boîtier de ce poste', icon: 'plug-zap', roles: ['caissier', 'da', 'admin'] },
            { id: 'mecef-config', label: 'Configuration fiscale', icon: 'settings-2' },
          ],
        },
        {
          code: 'M12', label: 'Comptabilité SYSCOHADA', icon: 'book-open-check',
          roles: ['comptable', 'da', 'admin', 'direction'],
          items: [
            { id: 'm12-dashboard', label: 'Tableau de bord comptable', icon: 'gauge' },
            { id: 'm12-plan-comptable', label: 'Plan comptable OHADA', icon: 'list-tree' },
            { id: 'm12-journaux', label: 'Journaux comptables', icon: 'book-open-text' },
            { id: 'm12-ecritures', label: 'Écritures comptables', icon: 'pencil-line' },
            /* La saisie des dépenses est ouverte à la caisse et à la DAF, pas
               seulement au comptable : c'est au fil de la journée qu'une
               dépense se constate, et attendre le comptable ferait ressaisir
               de mémoire en fin de mois. L'écriture qu'elle produit naît en
               BROUILLON — la validation reste comptable. */
            { id: 'm12-depenses', label: 'Dépenses journalières', icon: 'receipt-text',
              roles: ['comptable', 'da', 'caissier', 'assistant_comptable', 'admin', 'direction'] },
            { id: 'm12-grand-livre', label: 'Grand livre', icon: 'book-open-check' },
            { id: 'm12-balance', label: 'Balance générale & âgée', icon: 'scale' },
            { id: 'm12-analytique', label: 'Comptabilité analytique', icon: 'pie-chart' },
            { id: 'm12-budgets', label: 'Budgets', icon: 'target' },
            { id: 'm12-immobilisations', label: 'Immobilisations & amortissements', icon: 'building' },
            { id: 'm12-banques', label: 'Banques & rapprochements', icon: 'landmark' },
            { id: 'm12-compte-resultat', label: 'Compte de résultat', icon: 'chart-no-axes-combined' },
            /* Vague 61 — le tableau des flux au format du feuillet 8/51 de la
               liasse déposée, déposé OU calculé depuis le journal. */
            { id: 'm12-flux-tresorerie', label: 'Tableau des flux de trésorerie', icon: 'arrow-left-right' },
            { id: 'm12-seuil-rentabilite', label: 'Seuil de rentabilité', icon: 'target' },
            { id: 'm12-etats-financiers', label: 'États financiers', icon: 'file-spreadsheet' },
            { id: 'm12-baseline-2025', label: 'Baseline 2025', icon: 'history' },
            /* Parité CBG (29/11/2026) : la liasse déposée et le classeur de l’exercice de référence s'IMPORTENT en versions datées (source, date de dépôt, auteur). Écran du comptable et de la DAF. */
            { id: 'm12-liasse-import', label: 'Import de la liasse fiscale', icon: 'file-up', roles: ['comptable', 'da', 'admin', 'direction'] },
            /* Parité CBG : l'AIB à la comptabilité. Même fonction que `cfg-bareme-aib` (barème par situation de l'acheteur, imputations) ouverte aux profils de la comptabilité : le poste réutilise le MÊME écran. */
            { id: 'm12-aib', label: 'Acompte sur impôt (AIB)', icon: 'percent', roles: ['comptable', 'da', 'admin', 'direction'] },
            { id: 'm12-echeances', label: 'Échéances fiscales & paiements', icon: 'calendar-clock' },
            /* Une VUE du même registre, en lecture : ses droits sont ceux de m12-echeances (servant), jamais les siens. */
            { id: 'm12-calendrier-fiscal', label: 'Calendrier fiscal mensuel', icon: 'calendar-days', servant: 'm12-echeances' },
            { id: 'm12-cloture', label: 'Exercices & clôtures', icon: 'lock' },
            /* LE BILAN D'OUVERTURE : sans à-nouveaux, un exercice s'ouvrait
               sur un journal vide et il fallait relire tout l'historique pour
               connaître la situation au 1ᵉʳ janvier. */
            { id: 'm12-ouverture', label: 'Bilan d’ouverture & à-nouveaux', icon: 'calendar-plus' },
          ],
        },
      ],
    },
    {
      domain: 'RH',
      icon: 'users-round',
      modules: [
        {
          code: 'M10', label: 'Ressources humaines', icon: 'id-card',
          roles: ['rh', 'da', 'admin', 'direction'],
          items: [
            { id: 'm10-fiches-poste', label: 'Fiches de poste', icon: 'file-badge' },
            { id: 'm10-dashboard', label: 'Tableau de bord RH', icon: 'gauge' },
            { id: 'm10-personnel', label: 'Personnel', icon: 'users' },
            { id: 'm10-employe-profil', label: 'Fiche employé', icon: 'id-card' },
            /* Lot SURV : la fiche de l'ÉQUIPE, en lecture restreinte. Ouverte par le geste réservé `ouvrir_fiche_personnel_equipe` (`parGeste`), jamais par une liste de rôles ; elle ne porte aucune donnée de paie. */
            { id: 'm10-fiche-equipe', label: 'Fiche de mon équipe', icon: 'users', parGeste: 'ouvrir_fiche_personnel_equipe' },
            { id: 'm10-contrats', label: 'Contrats', icon: 'file-signature' },
            /* BADGES DU PERSONNEL — le badge est une PIÈCE IMPRIMÉE rattachée
               à un agent : sa place est en M10, où vivent déjà l'agent, sa
               fonction et son service. Un module séparé aurait créé une
               seconde vérité sur l'identité du personnel.
               Le registre et la vérification sont ouverts au SURVEILLANT (il
               contrôle à l'entrée) ; sa fiche RBAC les lui donne en LECTURE.
               L'Assistant de Direction, lui, n'a pas M10 au module : c'est sa
               fiche RBAC qui les lui ACCORDE nommément — l'ajouter ici
               n'aurait aucun effet et ferait croire l'inverse. */
            { id: 'm10-badges', label: 'Badges du personnel', icon: 'id-card',
              roles: ['rh', 'da', 'admin', 'direction', 'surveillant'] },
            { id: 'm10-badges-verification', label: 'Vérifier un badge', icon: 'scan-face',
              roles: ['rh', 'da', 'admin', 'direction', 'surveillant'] },
            { id: 'm10-badges-modeles', label: 'Modèles de badge', icon: 'layout-template' },
            { id: 'm10-badges-impression', label: 'Planche d’impression des badges', icon: 'printer' },
            { id: 'm10-planning', label: 'Planning & gardes', icon: 'calendar-days' },
            /* L'agent PROPOSE une modification ou un échange de son planning, le surveillant valide (lot L6, 09/11/2026). Écran de TOUT agent (`universel`, comme
               les bons de besoins) : chacun n'y voit que ses propres propositions, le surveillant, la DAF et l'administrateur voient tout et tranchent. */
            { id: 'm10-propositions-planning', label: 'Propositions de planning', icon: 'calendar-sync', universel: true },
            /* L'espace « Mes » : les données de l'agent, en lecture (lot L7, 09/11/2026). Écran de TOUT agent connecté sous son propre compte. */
            { id: 'm10-mes', label: 'Mon espace', icon: 'user-round', universel: true },
            { id: 'm10-stats-gardes', label: 'Statistiques de garde', icon: 'chart-column' },
            { id: 'm10-stats-permanences', label: 'Statistiques des permanences', icon: 'clock-9' },
            { id: 'm10-stats-presence', label: 'Taux de présence par service', icon: 'user-check' },
            { id: 'm10-presences', label: 'Présences & absences', icon: 'user-check' },
            { id: 'm10-conges', label: 'Congés', icon: 'plane' },
            { id: 'm10-missions', label: 'Ordres de mission', icon: 'briefcase' },
            { id: 'm10-evaluations', label: 'Évaluations', icon: 'clipboard-check' },
            { id: 'm10-sanctions', label: 'Sanctions', icon: 'gavel' },
            { id: 'm10-primes', label: 'Primes', icon: 'gift' },
            { id: 'm10-evenements', label: 'Événements du personnel', icon: 'calendar-heart' },
            { id: 'm10-participations', label: 'Frais de participation', icon: 'hand-coins' },
            { id: 'm10-assurance-personnel', label: 'Assurance du personnel', icon: 'shield-check' },
            { id: 'm10-prestataires', label: 'Prestataires externes', icon: 'handshake' },
            { id: 'm10-securite-entretien', label: 'Sécurité & entretien', icon: 'shield' },
          ],
        },
        {
          code: 'M11', label: 'Paie & Primes', icon: 'banknote',
          roles: ['rh', 'da', 'comptable', 'admin', 'direction'],
          items: [
            { id: 'm11-prets-etudes', label: 'Prêts et avances', icon: 'graduation-cap' },
            { id: 'm11-dashboard', label: 'Tableau de bord paie', icon: 'gauge' },
            { id: 'm11-calcul', label: 'Calcul de la paie', icon: 'calculator' },
            { id: 'm11-bulletins', label: 'Bulletins de paie', icon: 'file-text' },
            { id: 'm11-cotisations', label: 'Cotisations CNSS / ITS / VPS', icon: 'percent' },
            { id: 'm11-heures-sup', label: 'Heures supplémentaires', icon: 'clock' },
            { id: 'm11-avances', label: 'Avances sur salaire', icon: 'hand-coins' },
            { id: 'm11-ortb', label: 'Redevance ORTB', icon: 'radio' },
            { id: 'm11-validation', label: 'Validation Direction', icon: 'badge-check' },
          ],
        },
      ],
    },
    {
      domain: 'Administration',
      icon: 'building-2',
      modules: [
        {
          code: 'M13', label: 'Administration & Ambulance', icon: 'mail',
          /* L'ASSISTANT DE DIRECTION Y ENTRE (cible du 10/10/2026) : courriers,
             réunions, plan annuel, notes de service et ambulance SONT son
             métier, et il n'en voyait aucun. */
          roles: ['agentadmin', 'da', 'admin', 'direction', 'ambulancier',
            'assistant_comptable'],
          items: [
            { id: 'm13-courriers', label: 'Courriers (départ / arrivée)', icon: 'mail', scripts: ['modules/fichiers.js', 'modules/fichiers-ocr.js'] },
            { id: 'm13-reunions', label: 'Réunions', icon: 'users-round' },
            { id: 'm13-evenements', label: 'Événements & notifications', icon: 'calendar-clock' },
            { id: 'm13-plan-annuel', label: 'Plan annuel de travail', icon: 'calendar-range' },
            { id: 'm13-notes-service', label: 'Notes de service', icon: 'megaphone' },
            { id: 'm13-ambulance', label: 'Interventions ambulance', icon: 'ambulance' },
            { id: 'm13-repertoire-ambulances', label: 'Répertoire des ambulances', icon: 'phone-call',
              roles: ['reception', 'ambulancier', 'admin', 'direction', 'da', 'dm', 'infirmier', 'surveillant'] },
            /* Le parc technique n'avait pas d'écran : le tableau de bord de
               l'ingénieur biomédical comptait les pannes d'une collection que
               rien n'alimentait et renvoyait vers une adresse inexistante.
               Ouvert au biomédical et au laboratoire — c'est le laboratoire
               qui constate qu'un automate ne répond plus. */
            /* Journal des envois SMS : lecture seule pour les trois profils qui voient la passerelle. */
            { id: 'm13-sms-journal', label: 'Journal des envois SMS', icon: 'messages-square',
              roles: ['admin', 'da', 'direction'] },
            { id: 'm13-maintenance', label: 'Parc technique & maintenance', icon: 'wrench',
              roles: ['admin', 'direction', 'da', 'laborantin', 'agentadmin'] },
            /* Phase 10 — le questionnaire est une donnée : le formulaire naît
               du modèle (principe KoboCollect, hors ligne). L'accueil
               recueille, la direction lit. */
            { id: 'adm-validations', label: 'Validations en attente', icon: 'list-checks',
              /* Le biologiste, l'échographiste et les praticiens du bloc y voient les SEULES familles de leur ressort
                 (Direction, 07/11/2026) : l'écran filtre par rôle, le manifeste ouvre la porte. */
              roles: ['da', 'admin', 'direction', 'dm', 'comptable', 'surveillant', 'agentadmin',
                'laborantin', 'echographiste', 'chirurgien', 'anesthesiste'] },
            { id: 'adm-enquetes', label: 'Enquêtes & questionnaires', icon: 'clipboard-list',
              roles: ['agentadmin', 'da', 'admin', 'direction', 'reception'] },
            { id: 'adm-satisfaction', label: 'Satisfaction des patients', icon: 'thumbs-up',
              roles: ['agentadmin', 'da', 'admin', 'direction', 'dm'] },
          ],
        },
        {
          code: 'GED', label: 'Gestion documentaire', icon: 'folder-open',
          roles: ['agentadmin', 'da', 'admin', 'direction', 'comptable',
            'assistant_comptable'],
          items: [
            { id: 'ged-bibliotheque', label: 'Bibliothèque documentaire', icon: 'folder-open' },
            { id: 'ged-workflow', label: 'Workflow de validation', icon: 'git-branch' },
            { id: 'ged-archives', label: 'Archivage & conservation', icon: 'archive' },
          ],
        },
        {
          /* ==================================================================
           * IMPRIMER EST L'AFFAIRE DE TOUS, PAS « LES ÉTATS DE LA DIRECTION »
           * ------------------------------------------------------------------
           * Le module porte `roles: ALL` — et c'est juste pour la bibliothèque
           * des états : le CDCT fait de l'impression une exigence de chaque
           * poste. Mais comme ce sont les listes de CHAQUE écran qui filtrent
           * et qu'aucune n'était posée, tout le monde héritait du module : un
           * médecin, un caissier, la réception pouvaient ÉCRIRE ET ANNULER
           * dans « États de la Direction » et dans le générateur de rapports.
           *
           * L'inventaire le montrait sur dix-sept rôles, et NEINSTRUCTION du
           * 24/09/2026 le nomme : « Administration — Interdit » pour les
           * postes cliniques et de caisse. On ferme donc les trois écrans qui
           * PRODUISENT, et l'on garde ouverte la bibliothèque qui IMPRIME.
           * ================================================================ */
          code: 'RAP', label: 'Rapports & Impression', icon: 'printer', roles: ALL,
          items: [
            { id: 'rapports-bibliotheque', label: 'Bibliothèque des états', icon: 'printer' },
            { id: 'rapports-direction', label: 'États de la Direction', icon: 'chart-no-axes-combined',
              roles: ['direction', 'da', 'dm', 'admin'] },
            { id: 'rapports-generateur', label: 'Générateur de rapports', icon: 'file-cog',
              roles: ['direction', 'da', 'dm', 'admin', 'comptable', 'assistant_comptable'] },
            { id: 'rapports-historique', label: 'Historique des éditions', icon: 'history',
              roles: ['direction', 'da', 'dm', 'admin', 'comptable', 'assistant_comptable'] },
          ],
        },
      ],
    },
    {
      domain: 'Système',
      icon: 'settings',
      modules: [
        {
          code: 'M14', label: 'Sécurité & Utilisateurs', icon: 'shield',
          roles: ['admin', 'direction', 'da'],
          items: [
            { id: 'm14-utilisateurs', label: 'Utilisateurs', icon: 'user-cog' },
            { id: 'm14-securite-utilisateurs', label: 'Sécurité des utilisateurs', icon: 'shield-check', roles: ['admin'] },
            { id: 'm14-roles', label: 'Rôles & permissions (RBAC)', icon: 'key-round' },
            { id: 'm14-soignants', label: 'Prescripteurs & exécutants de soins', icon: 'user-round-cog' },
            { id: 'm14-sessions', label: 'Sessions actives', icon: 'monitor' },
            { id: 'm14-audit', label: 'Journal d’audit', icon: 'scroll-text' },
            { id: 'm14-sauvegardes', label: 'Sauvegardes & restauration', icon: 'database-backup' },
            { id: 'm14-mise-a-jour', label: 'Mettre à jour le logiciel', icon: 'package-check', roles: ['admin', 'da'] },
            { id: 'm14-taches', label: 'Tâches planifiées', icon: 'timer' },
          ],
        },
        {
          code: 'CFG', label: 'Configuration Clinique', icon: 'sliders-horizontal',
          roles: ['admin', 'da', 'direction'],
          items: [
            { id: 'cfg-organisation', label: 'Organisation & organigramme', icon: 'network' },
            { id: 'cfg-branding', label: 'Identité & papier à en-tête', icon: 'image' },
            { id: 'cfg-tarifs', label: 'Tarifs et prix', icon: 'tag' },
            { id: 'cfg-imagerie-catalogue', label: 'Catalogue de l’imagerie', icon: 'scan-line' },
            { id: 'cfg-entetes', label: 'Papier à en-tête officiel', icon: 'file-badge' },
            { id: 'cfg-types-piece', label: 'Types de pièces certifiantes', icon: 'stamp' },
            { id: 'cfg-rappels', label: 'Rappels & messages', icon: 'bell-ring' },
            { id: 'cfg-fiches-aide', label: 'Fiches d’aide de l’assistant', icon: 'book-open-text' },
            { id: 'cfg-certificats', label: 'Certificats médicaux', icon: 'file-badge' },
            { id: 'cfg-natures-facture', label: 'Natures de facture', icon: 'receipt-text' },
            { id: 'cfg-centres-couts', label: 'Centres de coûts', icon: 'target' },
            { id: 'cfg-regles', label: 'Règles métier versionnées', icon: 'shield-check' },
            { id: 'cfg-fiscalite', label: 'Paramètres fiscaux (IFU / RCCM)', icon: 'landmark' },
            { id: 'cfg-comptabilite', label: 'Paramètres comptables & obligations', icon: 'book-open-check' },
            { id: 'cfg-bareme-aib', label: 'Barème de l’AIB', icon: 'percent' },
            /* Parité CBG (29/11/2026) : les quatre validations de l'AIB (barème, base de la retenue, branchement de l'IFU, comptes), versions datées de `parametresAib`. Écran porté au poste. */
            { id: 'cfg-validations-aib', label: 'Validations de l’AIB', icon: 'percent', roles: ['admin', 'da', 'direction', 'comptable', 'aide_comptable', 'assistant_comptable'] },
            { id: 'cfg-notifications', label: 'Notifications', icon: 'bell' },
            { id: 'cfg-compte', label: 'Mon compte', icon: 'circle-user' },
            { id: 'cfg-modules', label: 'Activité des modules', icon: 'toggle-right' },
            { id: 'cfg-systeme', label: 'Paramètres système', icon: 'settings' },
            { id: 'cfg-poste', label: 'Ce poste (mode fileul / mère)', icon: 'server-cog', roles: ['admin', 'da'] },
            { id: 'cfg-synchronisation', label: 'Synchronisation', icon: 'refresh-cw', roles: ['admin', 'da'] },
            { id: 'cfg-pair', label: 'Échanges entre postes (mode pair)', icon: 'git-compare-arrows', roles: ['admin', 'da'] },
            { id: 'cfg-smtp', label: 'Messagerie (SMTP)', icon: 'mail', roles: ['admin', 'da'] },
            /* PASSERELLE SMS (Direction, 07/11/2026) : l'administrateur et la DAF règlent et testent ; la Direction lit sans modifier
               (fiche RBAC21, écran nommé). Les autres profils ne voient ni l'écran ni la carte. */
            { id: 'cfg-sms', label: 'Passerelle SMS', icon: 'message-square', roles: ['admin', 'da', 'direction'] },
          ],
        },
        /* IMPORTATION DE DONNÉES (01/11/2026, lot IMP-A le 11/11/2026) : un moteur, des jeux déclarés plus haut (`IMPORTS`). Un jeu a sa page, qui est la PAGE DE SUPERVISION :
           modèle, vérification, import et historique de ses lots. Sa visibilité vient du DROIT D'IMPORT du jeu (`jeuImport`, `droitImport`), jamais d'une liste de rôles
           écrite ici : les `roles` du module sont DÉRIVÉS de la déclaration et ne servent qu'à la matrice par module. La rangée seule est visible des autres postes (Direction,
           10/11/2026) ; le reste de l'onglet « Système » reste réservé. Le Grand Stock vit dans la rangée M6 (m6-import-grand-stock) et partage ce moteur. */
        {
          code: 'IMP', label: 'Importation de données', icon: 'file-up',
          roles: ROLES_IMP,
          items: [
            { id: 'imp-accueil', label: 'Jeux d’import et historique des lots', icon: 'files', jeuImport: '*' },
            { id: 'imp-patients', label: 'Importation du répertoire patients', icon: 'users', jeuImport: 'patients' },
            { id: 'imp-personnel', label: 'Importation du personnel', icon: 'id-card', jeuImport: 'personnel' },
            { id: 'imp-actes', label: 'Importation des tarifs et prix', icon: 'list-ordered', jeuImport: 'tarifs' },
            { id: 'imp-tarifs-produits', label: 'Importation des prix d’achat', icon: 'banknote', jeuImport: 'tarifs-produits' },
            { id: 'imp-analyses', label: 'Importation du modèle des analyses', icon: 'flask-conical', jeuImport: 'analyses-modele' },
            { id: 'imp-fournisseurs', label: 'Importation des fournisseurs', icon: 'truck', jeuImport: 'fournisseurs' },
            { id: 'imp-assureurs', label: 'Importation des compagnies d’assurance', icon: 'shield', jeuImport: 'assureurs' },
            { id: 'imp-souscripteurs', label: 'Importation des souscripteurs', icon: 'building', jeuImport: 'souscripteurs' },
            { id: 'imp-plan-comptable', label: 'Importation du plan comptable', icon: 'book-open', jeuImport: 'plan-comptable' },
            { id: 'imp-soldes-ouverture', label: 'Importation des soldes d’ouverture', icon: 'scale', jeuImport: 'soldes-ouverture' },
            { id: 'imp-produits-referentiel', label: 'Importation du référentiel produits', icon: 'package-plus', jeuImport: 'produits-referentiel' },
            { id: 'imp-emplacements', label: 'Importation des emplacements de rangement', icon: 'grid-3x3', jeuImport: 'emplacements' },
            { id: 'imp-stock-detail-initial', label: 'Importation du stock détail initial', icon: 'pill', jeuImport: 'stock-detail-initial' },
            { id: 'imp-transfert-lignes', label: 'Importation d’un bon de transfert', icon: 'arrow-left-right', jeuImport: 'transfert-lignes' },
            { id: 'imp-inventaire-comptage', label: 'Importation d’un comptage d’inventaire', icon: 'clipboard-list', jeuImport: 'inventaire-comptage' },
            { id: 'imp-natures-facture', label: 'Importation des natures de facture', icon: 'receipt-text', jeuImport: 'natures-facture' },
            { id: 'imp-centres-couts', label: 'Importation des centres de coûts', icon: 'target', jeuImport: 'centres-couts' },
            { id: 'imp-catalogue-imagerie', label: 'Importation du catalogue de l’imagerie', icon: 'scan-line', jeuImport: 'catalogue-imagerie' },
            { id: 'imp-unites-labo', label: 'Importation des unités de mesure', icon: 'ruler', jeuImport: 'unites-labo' },
            { id: 'imp-prestataires', label: 'Importation des prestataires externes', icon: 'handshake', jeuImport: 'prestataires' },
            { id: 'imp-garanties', label: 'Importation des garanties des souscripteurs', icon: 'percent', jeuImport: 'garanties' },
            { id: 'imp-couvertures-assurance', label: 'Importation des couvertures d’assurance', icon: 'id-card', jeuImport: 'couvertures-assurance' },
            { id: 'imp-immobilisations', label: 'Importation des immobilisations', icon: 'building', jeuImport: 'immobilisations' },
            { id: 'imp-budgets', label: 'Importation des budgets', icon: 'wallet', jeuImport: 'budgets' },
            { id: 'imp-courriers', label: 'Importation des courriers', icon: 'mail', jeuImport: 'courriers' },
            { id: 'imp-releves-temperature', label: 'Importation d’une fiche de température', icon: 'thermometer', jeuImport: 'releves-temperature' },
          ],
        },
      ],
    },
    /* ======================================================================
     * POSTE MÈRE (30/10/2026) — les 22 modules complémentaires du mode mère.
     * Un seul module (MERE), cinq rangées : la première est canonique, les
     * autres sont secondaires (même code, aucun second hub). Réservé à
     * l administrateur et à la DAF : c est le serveur de la clinique.
     * Source : docs/architecture/MODULES-COMPLEMENTAIRES-MERE.md
     * ==================================================================== */
    {
      domain: 'Poste mère',
      icon: 'server',
      modules: [
        {
          code: 'MERE', label: 'Exploitation de la synchronisation', icon: 'refresh-cw', roles: ['admin', 'da'],
          items: [
            { id: 'mere-supervision', label: 'Supervision', icon: 'heart-pulse' },
            { id: 'mere-synchronisation', label: 'Synchronisation', icon: 'refresh-cw' },
            { id: 'mere-appareils', label: 'Appareils et appairage', icon: 'monitor-smartphone' },
            { id: 'mere-demandes-acces', label: 'Demandes d’accès', icon: 'user-plus' },
            { id: 'mere-reprise-poste', label: 'Reprise d’un poste', icon: 'arrow-left-right' },
            { id: 'mere-conflits', label: 'Conflits et doublons', icon: 'git-compare' },
            { id: 'mere-a-traiter', label: '« À traiter » consolidé', icon: 'octagon-alert' },
            { id: 'mere-journal-operations', label: 'Journal des opérations', icon: 'list-ordered' },
            { id: 'mere-plages-baux', label: 'Plages de numéros et baux de stock', icon: 'hash' },
            { id: 'mere-lots-tournee', label: 'Lots de tournée (mobiles)', icon: 'package' },
          ],
        },
        {
          code: 'MERE', label: 'Sécurité et continuité', icon: 'shield-check', secondaire: true, roles: ['admin', 'da'],
          items: [
            { id: 'mere-journal-technique', label: 'Journal technique', icon: 'scroll-text' },
            { id: 'mere-sauvegardes', label: 'Sauvegardes et restauration', icon: 'database-backup' },
            { id: 'mere-cle-clinique', label: 'Clé de clinique', icon: 'key-round' },
            { id: 'mere-cle-restauration', label: 'Restaurer la clé de la clinique', icon: 'key-square' },
            { id: 'mere-integrite', label: 'Intégrité et altérations', icon: 'shield-alert' },
            { id: 'mere-reinit', label: 'Réinitialisation de production', icon: 'trash-2' },
          ],
        },
        {
          code: 'MERE', label: 'Liaison avec le relais', icon: 'cloud', secondaire: true, roles: ['admin', 'da'],
          items: [
            { id: 'mere-relais', label: 'Relais en ligne', icon: 'cloud' },
            { id: 'mere-indicateurs', label: 'Indicateurs publiés', icon: 'eye-off' },
            { id: 'mere-sms-passerelle', label: 'Passerelle SMS manuelle', icon: 'send' },
            { id: 'mere-sms-journal', label: 'Journal des SMS manuels', icon: 'scroll-text' },
          ],
        },
        {
          code: 'MERE', label: 'Plateforme locale', icon: 'server-cog', secondaire: true, roles: ['admin', 'da'],
          items: [
            { id: 'mere-service', label: 'Service et démarrage', icon: 'power' },
            { id: 'mere-base', label: 'Base de données locale', icon: 'database' },
            { id: 'mere-reseau', label: 'Réseau local', icon: 'network' },
            { id: 'mere-planificateur', label: 'Planificateur', icon: 'timer' },
            { id: 'mere-notifications', label: 'Notifications serveur', icon: 'bell-ring' },
          ],
        },
        {
          code: 'MERE', label: 'Cycle de vie', icon: 'rocket', secondaire: true, roles: ['admin', 'da'],
          items: [
            { id: 'mere-mise-en-service', label: 'Assistant de première mise en service', icon: 'wand-sparkles' },
            { id: 'mere-mises-a-jour', label: 'Mises à jour et compatibilité', icon: 'package-check' },
            { id: 'mere-import', label: 'Import de migration', icon: 'file-up' },
          ],
        },
      ],
    },
    /* ======================================================================
     * RELAIS EN LIGNE (30/10/2026) — le panneau superadmin de apps/web.
     * Quatre écrans existent déjà côté Laravel ; les autres sont ceux que
     * l on attend d un relais exploité. Réservé à l administrateur système.
     * Source : docs/architecture/MODULES-WEB-RELAIS.md
     * ==================================================================== */
    {
      domain: 'Relais en ligne',
      icon: 'cloud',
      modules: [
        {
          code: 'RLS', label: 'Relais en ligne (apps/web)', icon: 'cloud', roles: ['admin'],
          items: [
            { id: 'rls-tableau', label: 'Tableau de bord du relais', icon: 'layout-dashboard' },
            { id: 'rls-appareils', label: 'Appareils', icon: 'monitor-smartphone' },
            { id: 'rls-boites', label: 'Boîtes aux lettres', icon: 'inbox' },
            { id: 'rls-codes', label: 'Codes d’appairage', icon: 'ticket' },
            { id: 'rls-indicateurs', label: 'Indicateurs reçus', icon: 'activity' },
            { id: 'rls-alertes', label: 'Alertes et notifications', icon: 'bell-ring' },
            { id: 'rls-journal', label: 'Journal d’audit du relais', icon: 'scroll-text' },
            { id: 'rls-superadmin', label: 'Comptes superadmin', icon: 'user-cog' },
            { id: 'rls-parametres', label: 'Paramètres du relais', icon: 'sliders-horizontal' },
            { id: 'rls-hebergement', label: 'Hébergement', icon: 'server' },
            { id: 'rls-sauvegarde', label: 'Sauvegarde du relais', icon: 'database-backup' },
            { id: 'rls-opacite', label: 'Preuve d’opacité', icon: 'eye-off' },
          ],
        },
      ],
    },
    /* Pilotage vient en DERNIER : l’ordre cible des Instructions place les
       domaines de travail avant l’analyse. */
    {
      domain: 'Pilotage',
      icon: 'layout-dashboard',
      modules: [
        /* ====================================================================
         * DEUX RANGÉES, ET NON UNE DE VINGT.
         * --------------------------------------------------------------------
         * Le domaine ne portait qu'un seul module : vingt pastilles à la file,
         * où « Direction » et « Statistiques de la Direction » se suivaient
         * sans qu'on sache laquelle ouvrir. Ce ne sont pourtant pas des objets
         * de même nature — les unes lisent l'ACTIVITÉ DE LA CLINIQUE toutes
         * fonctions confondues, les autres montrent à un agent CE QUI
         * L'ATTEND à son poste. La coupure sépare donc deux usages, elle ne
         * range pas des cartes par commodité.
         * ================================================================== */
        {
          code: 'PIL', label: 'Pilotage & analyse', icon: 'chart-no-axes-combined', roles: ALL,
          items: [
            { id: 'dash-direction', label: 'Direction', icon: 'building-2', roles: ['direction', 'dm', 'da', 'admin'] },
            { id: 'dash-da', label: 'Statistiques de la Direction', icon: 'trending-up',
              roles: ['direction', 'dm', 'da', 'admin', 'comptable', 'assistant_comptable'] },
            { id: 'dash-croise', label: 'Tableau de bord dynamique croisé', icon: 'chart-scatter',
              roles: ['direction', 'dm', 'da', 'admin', 'comptable', 'surveillant', 'assistant_comptable'] },
            { id: 'dash-admin', label: 'Administrateur', icon: 'settings', roles: ['admin'] },
            { id: 'm4-stats-maternite', label: 'Statistiques maternité & naissances', icon: 'baby',
              roles: ['infirmier', 'medecin', 'dm', 'da', 'direction', 'admin', 'surveillant', 'sage_femme'] },
            { id: 'm2-stats-echographie', label: 'Statistiques de l’imagerie médicale', icon: 'scan-line',
              roles: ['medecin', 'dm', 'da', 'direction', 'admin', 'echographiste'] },
            /* Phase 9 — les statistiques transverses, toutes CALCULÉES. */
            { id: 'm5-stats-examens', label: 'Statistiques des examens', icon: 'flask-conical',
              roles: ['laborantin', 'medecin', 'dm', 'da', 'direction', 'admin'] },
            { id: 'm2-stats-consultations', label: 'Statistiques des consultations', icon: 'stethoscope',
              roles: ['medecin', 'dm', 'da', 'direction', 'admin'] },
            { id: 'm3-stats-bloc', label: 'Statistiques du bloc & anesthésie', icon: 'scissors',
              roles: ['medecin', 'chirurgien', 'anesthesiste', 'dm', 'da', 'direction', 'admin'] },
            /* L'HOSPITALISATION MANQUAIT au pilotage : c'est pourtant le
               séjour qui pèse le plus lourd au compte de résultat, et le seul
               dont la durée moyenne se pilote. */
            { id: 'm3-stats-hospitalisations', label: 'Statistiques des hospitalisations', icon: 'bed-double',
              roles: ['medecin', 'infirmier', 'chirurgien', 'dm', 'da', 'direction', 'admin', 'surveillant'] },
            { id: 'm10-cout-agent', label: 'Coût global de l’agent', icon: 'user-cog',
              roles: ['da', 'direction', 'admin', 'comptable'] },
            { id: 'm12-rentabilite-groupes', label: 'Recettes & charges par groupe', icon: 'scale',
              roles: ['da', 'direction', 'admin', 'comptable', 'dm'] },
            /* Vague 64 — la grille « objectif fixé / réel atteint » sur les
               quatre axes du document. Sa place est au PILOTAGE et non en
               M12 : c'est une lecture de direction, pas une pièce comptable. */
            { id: 'm12-tableau-decisionnel', label: 'Tableau de bord décisionnel', icon: 'gauge',
              roles: ['da', 'direction', 'admin', 'comptable'] },
          ],
        },
        /* ====================================================================
         * GESTION & TRÉSORERIE — DÉPLACÉE AU PILOTAGE (24/09/2026)
         * --------------------------------------------------------------------
         * Elle vivait en sous-section du domaine FINANCIER : c'est là que le
         * document la demandait. La Direction l'a rangée au PILOTAGE, et
         * c'est cohérent avec ce qu'elle contient — le besoin en fonds de
         * roulement et le coût à l'activité ne sont pas des pièces
         * comptables, ce sont des lectures de direction, comme la grille
         * objectif / réel qui les précède désormais dans la même colonne.
         *
         * Elle reste une rangée `secondaire` DE M12 : ses écrans restent
         * canoniques, le hub du module ne se dédouble pas, et surtout LES
         * DROITS NE BOUGENT PAS D'UN POUCE — un module nouveau aurait imposé
         * de reprendre seize fiches RBAC pour un simple regroupement visuel.
         * ================================================================== */
        {
          code: 'M12', label: 'Gestion & trésorerie', icon: 'gauge-circle',
          secondaire: true,
          roles: ['comptable', 'da', 'admin', 'direction'],
          items: [
            { id: 'm12-bfr', label: 'Besoin en fonds de roulement', icon: 'scale' },
            { id: 'm12-cout-activite', label: 'Coût à l’activité', icon: 'calculator' },
          ],
        },
        {
          code: 'DASH', label: 'Tableaux de bord par poste', icon: 'gauge', roles: ALL,
          items: [
            { id: 'dash-medecin', label: 'Médecin', icon: 'stethoscope', roles: ['medecin', 'dm', 'admin'] },
            { id: 'dash-infirmier', label: 'Infirmier / Sage-femme', icon: 'heart-pulse', roles: ['infirmier', 'dm', 'admin'] },

            /* Ces deux tableaux existent toujours — leur page, leurs liens, leur
               contenu — mais l'activité est FERMÉE : ils sortent du menu par
               `modulesActifs`, comme la banque de sang. Les retirer du
               manifeste aurait supprimé leur page et cassé les liens qui les
               visent. */
            /* L'ACTIVITÉ CONTINUE, seul le compte a changé. La pharmacie est
               tenue par la Caissière-Dispensatrice : son tableau lui revient.
               L'intitulé cesse de nommer un rôle qui n'ouvre plus de session. */
            { id: 'dash-pharmacien', label: 'Pharmacie', icon: 'pill',
              roles: ['caissier', 'stock', 'da', 'admin', 'direction'] },
            { id: 'dash-laborantin', label: 'Biologiste médical', icon: 'flask-conical', roles: ['laborantin', 'admin'] },
            { id: 'dash-stock', label: 'Gestionnaire de stock', icon: 'package', roles: ['stock', 'da', 'admin'] },
            { id: 'dash-caissier', label: 'Caisse', icon: 'banknote', roles: ['caissier', 'admin'] },
            { id: 'dash-comptable', label: 'Comptabilité', icon: 'calculator', roles: ['comptable', 'da', 'admin'] },
            { id: 'dash-rh', label: 'Ressources humaines', icon: 'users-round', roles: ['rh', 'da', 'admin'] },
            { id: 'dash-receptionniste', label: 'Accueil', icon: 'door-open', roles: ['reception', 'admin'] },
            { id: 'dash-admin-agent', label: 'Agent administratif', icon: 'briefcase', roles: ['agentadmin', 'admin'] },
            { id: 'dash-ambulancier', label: 'Ambulance', icon: 'ambulance', roles: ['ambulancier', 'admin'] },
            { id: 'dash-aide-soignant', label: 'Aide-soignante', icon: 'hand-heart',
              roles: ['aide_soignant', 'admin', 'dm'] },
            { id: 'dash-echographiste', label: 'Échographie', icon: 'scan-line',
              roles: ['echographiste', 'admin', 'dm'] },
            { id: 'dash-surveillant', label: 'Surveillant', icon: 'clipboard-check',
              roles: ['surveillant', 'admin', 'da', 'dm'] },
            /* Icône distincte de l'agent administratif : deux pastilles au
               même dessin dans la même rangée se lisent comme un doublon. */
            { id: 'dash-assistant-comptable', label: 'Assistant de Direction', icon: 'contact-round',
              roles: ['assistant_comptable', 'admin', 'da'] },

            /* Les trois tableaux de la phase 2 — chacun réservé à son rôle,
               plus les directions concernées. Sans tableau propre, un rôle
               retombe sur celui d'un autre profil (leçon de la vague 31). */
            { id: 'dash-chirurgien', label: 'Chirurgien', icon: 'slice',
              roles: ['chirurgien', 'admin', 'dm', 'direction'] },
            { id: 'dash-anesthesiste', label: 'Anesthésiste', icon: 'syringe',
              roles: ['anesthesiste', 'admin', 'dm', 'direction'] },
            { id: 'dash-aide-comptable', label: 'Assistant Comptable', icon: 'calculator',
              roles: ['aide_comptable', 'admin', 'da', 'direction'] },

            /* Les tableaux des quatre responsables (parité avec SIGH-CBG) : chacun réservé à son rôle, plus les directions concernées (même liste que chez CBG). */
            { id: 'dash-responsable-radiologie', label: 'Responsable Radiologie', icon: 'scan-line',
              roles: ['responsable_radiologie', 'admin', 'da', 'direction'] },
            { id: 'dash-sage-femme', label: 'Responsable Maternité', icon: 'baby',
              roles: ['sage_femme', 'admin', 'da', 'direction'] },
            { id: 'dash-responsable-assurance', label: 'Responsable Assurance', icon: 'shield-check',
              roles: ['responsable_assurance', 'admin', 'da', 'direction'] },
            { id: 'dash-responsable-bloc', label: 'Responsable Bloc Opératoire', icon: 'slice',
              roles: ['responsable_bloc', 'admin', 'dm', 'direction'] },

            /* LA MATERNITÉ EST UN POSTE, pas une spécialité du médecin : la
               sage-femme de garde y arrive avec trois questions — qui est en
               travail, quels termes tombent cette semaine, quelles grossesses
               sont à risque. Le tableau du médecin n'y répond pas. */
            { id: 'dash-maternite', label: 'Maternité', icon: 'baby',
              roles: ['infirmier', 'medecin', 'dm', 'admin', 'direction'] },

            { id: 'dash-patient', label: 'Espace patient', icon: 'user-round', roles: ['reception', 'medecin', 'admin'] },
          ],
        },
      ],
    },
  ];

  /* --- Écrans hors méga-menu (authentification, erreurs, impression) ------- */
  var STANDALONE = [
    { id: 'index', label: 'Connexion', path: '../index' + EXT, root: true, icon: 'log-in' },
    { id: 'auth-forgot', label: 'Mot de passe oublié', icon: 'key-round' },
    { id: 'auth-reset', label: 'Réinitialisation du mot de passe', icon: 'lock' },
    { id: 'auth-2fa', label: 'Vérification en 2 étapes', icon: 'smartphone' },
    { id: 'auth-lock', label: 'Écran verrouillé', icon: 'lock' },
    { id: 'error-404', label: 'Page introuvable', icon: 'file-search' },
    { id: 'error-403', label: 'Accès refusé', icon: 'shield-alert' },
    /* Le plan du site est un écran du manifeste qui ne s'en retire JAMAIS ; son affichage dépend d'un RÉGLAGE en base (`planDuSiteAffiche`, défaut non), lu
       par `ouvertParReglage` et par `can()` : aucun masquage écrit à côté. */
    { id: 'plan-du-site', label: 'Plan du site', icon: 'map', sousReglage: 'planDuSiteAffiche' },
    {
      id: 'aide-apropos', label: 'Aide & À propos', icon: 'life-buoy',
      module: 'SUP', moduleLabel: 'Aide & assistance', domain: 'Système', dansRecherche: true,
    },
    {
      id: 'parametres-hub', label: 'Paramètres système', icon: 'settings',
      module: 'SUP', moduleLabel: 'Aide & assistance', domain: 'Système', dansRecherche: false,
    },
    {
      id: 'contact-editeur', label: 'Contactez l’éditeur', icon: 'mail',
      module: 'SUP', moduleLabel: 'Aide & assistance', domain: 'Système', dansRecherche: true,
    },
    {
      id: 'sup-assistant', label: 'Assistant', icon: 'sparkles',
      module: 'SUP', moduleLabel: 'Aide & assistance', domain: 'Système', dansRecherche: true,
    },
    /* Parité CBG (29/11/2026) : LES FICHES OUVERTES PAR LA RECHERCHE GLOBALE. Chaque fiche s'ouvre PAR IDENTIFIANT (un sélecteur à recherche, prérempli par la recherche) ; hors ruban,
       ses droits sont CEUX du registre qu'elle sert (`servant`), jamais les siens : qui ne voit pas le registre ne voit pas la fiche. */
    { id: 'm8-facture-fiche', label: 'Fiche facture', icon: 'receipt-text', module: 'M8', moduleLabel: 'Facturation & Caisse', domain: 'Finances', servant: 'm8-factures' },
    { id: 'm7-facture-fournisseur-fiche', label: 'Fiche facture fournisseur', icon: 'receipt-text', module: 'M7', moduleLabel: 'Achats & Fournisseurs', domain: 'Logistique', servant: 'm7-factures-fournisseurs' },
    { id: 'm7-fournisseur-fiche', label: 'Fiche fournisseur', icon: 'truck', module: 'M7', moduleLabel: 'Achats & Fournisseurs', domain: 'Logistique', servant: 'm7-fournisseurs' },
    { id: 'm9-compagnie-fiche', label: 'Fiche compagnie d’assurance', icon: 'building-2', module: 'M9', moduleLabel: 'Assurances & Créances', domain: 'Finances', servant: 'm9-compagnies' },
    { id: 'm6-produit-fiche', label: 'Fiche médicament / produit', icon: 'pill', module: 'M6', moduleLabel: 'Pharmacie & Stocks', domain: 'Logistique', servant: 'm6-produits' },
    { id: 'cfg-acte-fiche', label: 'Fiche acte / prestation', icon: 'stethoscope', module: 'CFG', moduleLabel: 'Configuration Clinique', domain: 'Système', servant: 'cfg-tarifs' },
    { id: 'm1-piece-fiche', label: 'Fiche certificat / attestation', icon: 'file-badge', module: 'M1', moduleLabel: 'Patients & Dossier médical', domain: 'Soins', servant: 'm1-pieces' },
    { id: 'm5-resultat-fiche', label: 'Fiche résultat de laboratoire', icon: 'flask-conical', module: 'M5', moduleLabel: 'Laboratoire', domain: 'Soins', servant: 'm5-resultats' },
    { id: 'm14-soignant-fiche', label: 'Fiche prescripteur / exécutant', icon: 'user-round-cog', module: 'M14', moduleLabel: 'Sécurité & Utilisateurs', domain: 'Système', servant: 'm14-soignants' },
    { id: 'cfg-analyse-fiche', label: 'Fiche analyse', icon: 'flask-conical', module: 'CFG', moduleLabel: 'Configuration Clinique', domain: 'Système', servant: 'cfg-tarifs' },
    { id: 'm12-compte-fiche', label: 'Fiche compte comptable', icon: 'book-open', module: 'M12', moduleLabel: 'Comptabilité SYSCOHADA', domain: 'Finances', servant: 'm12-plan-comptable' },
    /* Pages fusionnées dans le répertoire (Bug 1) : hors ruban et hors
       recherche, conservées parce que liens et surcharges les visent — elles
       renvoient vers m1-patients. */
    {
      id: 'm1-dossier-medical', label: 'Dossier médical informatisé', icon: 'file-text',
      module: 'M1', moduleLabel: 'Patients & Dossier médical', domain: 'Soins',
    },
    /* Le dossier de consultation a QUITTÉ le répertoire (14/09/2026) pour son
       propre écran, m2-dossiers-consultation : l'ancienne page renvoie
       désormais là-bas. */
    {
      id: 'm1-dossier-etendu', label: 'Dossier de consultation étendu', icon: 'clipboard-plus',
      module: 'M1', moduleLabel: 'Patients & Dossier médical', domain: 'Soins',
    },
    /* LES PAGES DE SAISIE (21/09/2026) — des modales devenues des PAGES.
       Elles sont hors ruban parce qu'elles ne sont pas des destinations qu'on
       choisit dans un menu : on y arrive depuis un registre, pour une fiche
       précise ou pour en ouvrir une. Elles portent le module de leur registre
       et héritent donc EXACTEMENT de ses droits — une page de saisie qui
       s'ouvrirait plus largement que le registre qu'elle alimente serait une
       porte dérobée. */
    {
      id: 'm2-dossier-consultation-nouveau', label: 'Dossier de consultation — saisie', icon: 'clipboard-plus',
      servant: 'm2-dossiers-consultation',
      module: 'M2', moduleLabel: 'Consultations & prescriptions', domain: 'Soins',
    },
    {
      id: 'm2-ordonnance-nouvelle', label: 'Nouvelle ordonnance — saisie', icon: 'pill',
      servant: 'm2-ordonnances',
      module: 'M2', moduleLabel: 'Consultations & prescriptions', domain: 'Soins',
    },
    /* UNE page pour les CINQ modalités : elle lit la sienne dans son adresse
       (`#modalite=scanner`). Cinq pages auraient recopié cinq fois le même
       écran — c'est précisément pour l'éviter que les cinq tableaux sortent
       d'une fabrique unique. */
    {
      id: 'm2-imagerie-cr', label: 'Compte rendu d’imagerie — saisie', icon: 'file-scan',
      servant: 'm2-imagerie',
      module: 'M2', moduleLabel: 'Imagerie médicale', domain: 'Soins',
    },
    /* La feuille de comptage : on y passe une heure, la main sur le rayon.
       Hors ruban parce qu'elle ne se choisit pas dans un menu — on y arrive
       en lançant un inventaire, et elle porte son contexte dans son adresse
       (magasin, type, date, périmètre, opérateur). Module M6 : elle hérite
       EXACTEMENT des droits du registre qu'elle alimente. */
    {
      id: 'm6-inventaire-feuille', label: 'Feuille d’inventaire — comptage', icon: 'clipboard-list',
      servant: 'm6-inventaire',
      module: 'M6', moduleLabel: 'Pharmacie & Stocks', domain: 'Logistique',
    },
    /* L'ouverture d'un dossier patient : une page, parce qu'on la remplit
       devant la personne, au guichet. Module M1 — mêmes droits que le
       répertoire qu'elle alimente. */
    {
      id: 'm1-patient-nouveau', label: 'Ouvrir un dossier patient', icon: 'user-plus',
      servant: 'm1-patients',
      module: 'M1', moduleLabel: 'Patients & Dossier médical', domain: 'Accueil',
    },
    /* Le cahier de la parturiente : on l'ouvre avec elle, en plusieurs
       minutes — douze facteurs de surveillance et un plan d'accouchement. */
    {
      id: 'm4-dossier-obstetrical-nouveau', label: 'Ouvrir un dossier obstétrical', icon: 'folder-plus',
      servant: 'm4-dossier-obstetrical',
      module: 'M4', moduleLabel: 'Maternité, Naissances & Décès', domain: 'Soins',
    },
    /* Le registre des visites a FUSIONNÉ dans « Rendez-vous & visites »
       (06/09/2026) : un seul écran tient les rendez-vous pris et les passages
       sans rendez-vous. Sa page subsiste hors ruban et renvoie — retirer une
       entrée du manifeste n'est jamais la bonne façon de fermer un écran,
       elle casserait tout lien qui la vise. */
    {
      id: 'm2-visites', label: 'Registre des visites de suivi clinique', icon: 'user-check',
      module: 'M2', moduleLabel: 'RDV, Visites & Consultations', domain: 'Accueil',
    },
    /* Le catalogue tarifaire à deux prix a rejoint « Tarifs et prix » (PRD-TARIFS, lot T2) : un seul référentiel de prix, un seul écran. La page subsiste
       hors ruban et renvoie ; retirer l'entrée du manifeste casserait tout lien qui la vise. */
    {
      id: 'cfg-catalogue', label: 'Catalogue tarifaire (deux prix)', icon: 'list-ordered',
      module: 'CFG', moduleLabel: 'Configuration Clinique', domain: 'Système',
    },
    /* Les certificats des externes ont rejoint le registre unique : la page
       subsiste et renvoie, elle n'affiche plus de second registre. */
    {
      id: 'm1-certificats-externes', label: 'Certificats — patients externes', icon: 'file-badge',
      module: 'M1', moduleLabel: 'Patients & Dossier médical', domain: 'Accueil',
    },
    /* LA FICHE D'ENQUÊTE OUVERTE À UN TIERS. Elle est hors ruban ET hors
       recherche, et c'est le point essentiel : une page d'enquête qui
       afficherait la coquille de l'application serait une porte. Ni ruban,
       ni recherche, ni session, ni fil d'Ariane — elle est plus restreinte
       encore que l'aide et le contact éditeur, qui, eux, s'adressent à un
       agent connecté. Son seul laissez-passer est le jeton porté par
       l'adresse ; sans jeton valide, elle ne montre rien. */
    {
      id: 'enquete-publique', label: 'Fiche d’enquête (lien partagé)', icon: 'clipboard-list',
      module: 'M13', moduleLabel: 'Administration & Ambulance', domain: 'Administration',
    },
  ];

  /* --- Pages d'accueil de module (hubs) ------------------------------------
   * Chaque module dispose d'une page qui présente ses écrans sous forme de
   * cartes (icône, titre, description). Elle sert de point d'entrée : depuis le
   * fil d'Ariane, depuis l'intitulé du module dans le méga-menu et depuis les
   * raccourcis permanents. On navigue ainsi de page en page sans repasser par
   * le menu. Ces entrées ne figurent pas dans les colonnes du ruban.
   * ---------------------------------------------------------------------- */
  function hubId(code) { return 'hub-' + String(code).toLowerCase(); }

  /* --- Index plat : id -> { id, label, href, module, domain, roles } ------- */
  /* --------------------------------------------------------------------------
   * ALIAS DE MANIFESTE (phase 3) : un écran ne peut appartenir qu'à UNE rangée
   * canonique — c'est elle qui décide de sa page, de son module et de son fil
   * d'Ariane. Le domaine ACCUEIL, lui, RÉUNIT des écrans venus de M1, M2, M13
   * et CFG : ses rangées portent `alias: true` et ses écrans aussi. Une entrée
   * d'alias apparaît dans le ruban mais n'engendre NI page, NI hub, NI entrée
   * d'index — et ses droits sont ceux de l'écran canonique, jamais les siens.
   * ------------------------------------------------------------------------ */
  var INDEX = {};

  /** Une entrée d'écran, indexée depuis la rangée qui la porte. */
  function indexerEcran(domain, mod, item) {
    if (item.alias) return; /* l'entrée canonique fait foi */
    INDEX[item.id] = {
      id: item.id,
      label: item.label,
      href: item.id + EXT,
      module: mod.code,
      moduleLabel: mod.label,
      icon: item.icon || mod.icon,
      moduleIcon: mod.icon,
      domain: domain.domain,
      domainIcon: domain.icon,
      roles: item.roles || mod.roles || ALL,
      /* Un écran que TOUT poste peut ouvrir, quel que soit son module. */
      universel: !!item.universel,
      /* Un écran ouvert par un GESTE réservé (lecture seule) : sa visibilité vient du droit du geste, jamais d'une liste de rôles (lot SURV). */
      parGeste: item.parGeste || null,
      parGesteEcriture: !!item.parGesteEcriture,   /* lot PAIE-V2 : l'écran ouvert par le geste ÉCRIT aussi (réglage, pointage) : le geste porte alors le droit d'écrire */
      /* Fichiers de script ajoutés à la page en plus de celui de son module. */
      scripts: item.scripts || null,
      /* Un écran du ruban qui N'EST QU'UNE AUTRE VUE d'un registre porte ses droits (vue mensuelle du calendrier fiscal). */
      servant: item.servant || null,
      /* Un écran de PAGE DE JEU d'import : sa visibilité vient du droit `voir` du jeu (`'*'` : de l'un au moins des jeux), jamais d'une liste de rôles. */
      jeuImport: item.jeuImport || null,
    };
  }

  NAV.forEach(function (domain) {
    domain.modules.forEach(function (mod) {
      if (mod.alias) return; /* une rangée d'alias n'indexe rien */
      /* Une rangée SECONDAIRE indexe ses écrans — ils sont canoniques chez
         elle — mais ne crée pas de second hub : un module a UN hub, celui de
         sa rangée canonique, sinon le fil d'Ariane renverrait tantôt à l'un
         tantôt à l'autre selon l'ordre de déclaration. */
      if (mod.secondaire) {
        mod.items.forEach(function (item) { indexerEcran(domain, mod, item); });
        return;
      }
      INDEX[hubId(mod.code)] = {
        id: hubId(mod.code),
        label: mod.label,
        href: hubId(mod.code) + EXT,
        module: mod.code,
        moduleLabel: mod.label,
        icon: mod.icon,
        moduleIcon: mod.icon,
        domain: domain.domain,
        domainIcon: domain.icon,
        roles: mod.roles || ALL,
        hub: true,
        /* Le hub du module d'import suit la même règle que ses pages : il s'ouvre à qui détient un droit `voir` sur un jeu au moins. */
        jeuImport: mod.code === 'IMP' ? '*' : null,
      };
      mod.items.forEach(function (item) { indexerEcran(domain, mod, item); });
    });
  });
  STANDALONE.forEach(function (item) {
    INDEX[item.id] = {
      id: item.id,
      label: item.label,
      href: item.path || item.id + EXT,
      module: item.module || 'AUTH',
      moduleLabel: item.moduleLabel || 'Accès',
      icon: item.icon || 'lock',
      moduleIcon: item.icon || 'lock',
      domain: item.domain || 'Système',
      domainIcon: 'settings',
      roles: ALL,
      /* Hors ruban, mais accessibles à la recherche globale lorsque la page
         s'adresse à l'utilisateur plutôt qu'au parcours d'authentification. */
      standalone: !item.dansRecherche,
      /* Le registre qu'une page de saisie alimente : c'est sur LUI que ses
         droits se résolvent, et pas sur son module. */
      servant: item.servant || null,
      /* Le réglage en base dont dépend l'affichage de l'écran (null : aucun). */
      sousReglage: item.sousReglage || null,
    };
  });

  /* ==========================================================================
   * SURCHARGES RBAC — la matrice administrable
   * --------------------------------------------------------------------------
   * Le manifeste ci-dessus donne les droits d'ORIGINE. L'administrateur peut
   * les corriger depuis « Rôles & permissions » : ses décisions vivent dans la
   * collection `rbac` du magasin, une fiche par rôle, et c'est `can()` qui les
   * applique. Sans cette couche, l'écran d'édition écrivait dans le vide.
   *
   * Quatre droits par module, tels que la Direction les a demandés :
   *   voir     — le module apparaît, ses écrans s'ouvrent ;
   *   editer   — créer et modifier y est permis ;
   *   annuler  — archiver et annuler y est permis ;
   *   lectureSeule — dérivé : le module est visible mais figé.
   *
   * Le cache évite de relire le magasin à chaque appel — `can()` est appelé
   * des centaines de fois par page (ruban, recherche, fil d'Ariane).
   * ======================================================================== */
  var DROITS = ['voir', 'editer', 'annuler'];
  var _cacheRbac = null;

  function magasin() {
    return global.SIGH && global.SIGH.store ? global.SIGH.store : null;
  }

  /** Les surcharges, indexées par rôle. Relues après toute modification. */
  function surcharges() {
    if (_cacheRbac) return _cacheRbac;
    _cacheRbac = {};
    var S = magasin();
    if (!S) return _cacheRbac;
    try {
      var fiches = S.collection('rbac', { module: 'M14', entite: 'rôle', prefix: 'RBAC' }).all();
      /* Une seule fiche par rôle est la règle, mais un doublon ne doit pas
         rendre la matrice imprévisible : on FUSIONNE champ par champ, la
         dernière fiche l'emportant sur ce qu'elle définit — et seulement sur
         cela. Sans cette fusion, un second enregistrement effaçait le
         renommage et l'archivage portés par le premier. */
      fiches.forEach(function (f) {
        if (!f.role) return;
        var deja = _cacheRbac[f.role];
        if (!deja) { _cacheRbac[f.role] = f; return; }
        var fusion = Object.assign({}, deja);
        Object.keys(f).forEach(function (k) {
          if (f[k] === undefined || f[k] === null) return;
          if (k === 'droits' || k === 'droitsEcrans' || k === 'droitsImport' || k === 'droitsGestes') {
            fusion[k] = Object.assign({}, deja[k] || {}, f[k] || {});
            return;
          }
          fusion[k] = f[k];
        });
        _cacheRbac[f.role] = fusion;
      });
    } catch (e) { /* magasin indisponible : on s'en tient au manifeste */ }
    return _cacheRbac;
  }

  /** À appeler après avoir écrit une fiche de rôle. */
  function invaliderRbac() { _cacheRbac = null; appliquerRenommages(); }

  /* ==========================================================================
   * MODULES DÉSACTIVÉS
   * --------------------------------------------------------------------------
   * Une clinique n'exerce pas toutes les activités que le logiciel sait tenir.
   * Nassiera Too ne pratique ni la banque de sang ni la transfusion : laisser
   * ces écrans au ruban donnerait à croire qu'ils attendent d'être remplis.
   *
   * Un module désactivé se comporte comme un rôle archivé : il sort du menu,
   * de la recherche et de ses propres adresses. Il n'est PAS supprimé — la
   * clinique peut ouvrir l'activité demain, et ses données de démonstration
   * l'attendent intactes.
   * ======================================================================== */
  var _cacheModules = null;

  /**
   * Deux index : les ÉCRANS fermés et les MODULES entièrement fermés.
   * La distinction compte — la clinique ferme la banque de sang, pas le
   * laboratoire. Une entrée sans liste d'écrans ferme le module entier.
   */
  function modulesDesactives() {
    if (_cacheModules) return _cacheModules;
    _cacheModules = { ecrans: {}, modules: {}, fiches: [] };
    var St = magasin();
    if (!St) return _cacheModules;
    try {
      St.collection('modulesActifs').all().forEach(function (m) {
        /* Une fiche ARCHIVÉE ne ferme plus rien (RG-14) : la laisser agir
           fermerait un module depuis une fiche que l'écran de pilotage ne
           montre plus — une fermeture invisible est une fermeture
           indébrayable. */
        if (m.statut === 'archive') return;
        _cacheModules.fiches.push(m);
        if (m.actif !== false) return;
        if (m.ecrans && m.ecrans.length) {
          m.ecrans.forEach(function (id) { _cacheModules.ecrans[id] = m; });
        } else if (m.module) {
          _cacheModules.modules[m.module] = m;
        }
      });
    } catch (e) { /* magasin indisponible : tout reste ouvert */ }
    return _cacheModules;
  }

  /** Le module entier est-il ouvert ? */
  function moduleActif(code) { return !modulesDesactives().modules[code]; }

  /** L'écran est-il ouvert ? Un écran d'un module fermé l'est aussi. */
  function ecranActif(id, code) {
    var d = modulesDesactives();
    if (id && d.ecrans[id]) return false;
    if (code && d.modules[code]) return false;
    return true;
  }

  /**
   * Un écran peut dépendre d'un RÉGLAGE en base (`sousReglage` au manifeste) : ouvert seulement quand le réglage vaut vrai, quel que soit le rôle. Un écran sans
   * `sousReglage` est toujours ouvert par ce test. Le réglage est lu à la source à chaque appel, jamais mis en cache.
   */
  function ouvertParReglage(id) {
    var e = id ? INDEX[id] : null;
    if (!e || !e.sousReglage) return true;
    var St = magasin();
    try { return !!(St && St.reglage && St.reglage(e.sousReglage, false) === true); } catch (x) { return false; }
  }

  /** La fiche d'activité qui ferme un écran, pour pouvoir le DIRE. */
  function fermeturePour(id, code) {
    var d = modulesDesactives();
    return d.ecrans[id] || d.modules[code] || null;
  }

  function invaliderModules() { _cacheModules = null; }

  /** Un rôle archivé n'ouvre plus rien — ses comptes sont hors service. */
  function roleArchive(roleId) {
    var f = surcharges()[roleId];
    return !!(f && f.statut === 'archive');
  }

  /** Droits d'origine d'un rôle sur un module, lus dans le manifeste. */
  function droitsOrigine(roleId, code) {
    /* LA RANGÉE CANONIQUE SEULE FAIT FOI. La boucle retenait la DERNIÈRE
       rangée portant le code : elle ne tombait juste que parce que les
       rangées d'alias — qui ne déclarent aucun rôle, donc ouvriraient le
       module à tout le monde — étaient déclarées avant les canoniques.
       Une rangée secondaire ajoutée après aurait suffi à fausser les droits
       d'origine d'un module entier. */
    var mod = null;
    NAV.forEach(function (dom) {
      dom.modules.forEach(function (x) {
        if (x.alias || x.secondaire || mod) return;
        if (x.code === code) mod = x;
      });
    });
    /* Écran hors ruban : la matrice ne le gouverne pas — seul le manifeste
       décide. Le confondre avec un module fermé rendait l'aide et le contact
       éditeur inatteignables. */
    if (!mod) {
      return { voir: true, editer: true, annuler: true, lectureSeule: false, origine: true, horsMatrice: true };
    }
    var ouvert = !!(mod && mod.items.some(function (it) {
      var roles = it.roles || mod.roles || ALL;
      return roles === ALL || roles.indexOf(roleId) !== -1;
    }));
    /* Par défaut, qui voit un module peut y agir : c'est le comportement
       qu'avait le prototype avant que la matrice ne devienne administrable.
       Restreindre est une décision explicite de l'administrateur. */
    return { voir: ouvert, editer: ouvert, annuler: ouvert, lectureSeule: false, origine: true };
  }

  /**
   * Droits effectifs d'un rôle sur un module : manifeste, puis surcharge.
   * C'est le point unique consulté par le ruban, la recherche et les écrans.
   */
  function droits(roleId, code) {
    var base = droitsOrigine(roleId, code);
    if (base.horsMatrice) return base;
    /* Un module accordé par surcharge à un rôle absent du manifeste : la base
       est fermée, la surcharge l'ouvre. Sans cela, le rôle verrait l'écran
       sans pouvoir y agir, quoi qu'on ait coché. */
    if (roleArchive(roleId)) {
      return { voir: false, editer: false, annuler: false, lectureSeule: true, origine: false, roleArchive: true };
    }
    var f = surcharges()[roleId];
    if (!f || !f.droits || !f.droits[code]) return base;
    var o = f.droits[code];
    var d = {
      voir: o.voir != null ? !!o.voir : base.voir,
      editer: o.editer != null ? !!o.editer : base.editer,
      annuler: o.annuler != null ? !!o.annuler : base.annuler,
      origine: false,
    };
    /* La lecture seule est une conséquence, jamais une quatrième dimension
       indépendante : un module visible sans droit d'agir EST en lecture seule. */
    if (!d.voir) { d.editer = false; d.annuler = false; }
    d.lectureSeule = d.voir && !d.editer && !d.annuler;
    return d;
  }

  /**
   * Droits d'un rôle sur un ÉCRAN précis.
   *
   * L'écran l'emporte sur le module : sans cette priorité, ouvrir M1 en
   * lecture seule rouvrirait les écrans qu'on vient d'en fermer. Sans
   * surcharge d'écran, les droits du module s'appliquent — c'est le cas de la
   * quasi-totalité des écrans, et il ne faut pas avoir à les déclarer un à un.
   */
  /* ==========================================================================
   * UN ÉCRAN UNIVERSEL — OUVERT À TOUS LES POSTES, QUEL QUE SOIT LE MODULE
   * --------------------------------------------------------------------------
   * L'expression d'un besoin appartient à TOUT agent : le médecin qui n'a plus
   * de papier, la sage-femme à court de gants, la réception dont l'imprimante
   * est vide. L'écran vit en M7, que la plupart des rôles n'ouvrent pas — et
   * le réserver à la logistique reviendrait à demander aux services de passer
   * par un tiers pour dire ce qui leur manque, ce qui est exactement la
   * lenteur que le module doit supprimer.
   *
   * UNE DÉCLARATION, PAS SEIZE SURCHARGES. Écrire `m7-besoins` dans la fiche
   * de chacun des seize rôles aurait tenu — jusqu'au premier rôle créé en
   * exploitation, qui ne l'aurait pas eue. Le manifeste le porte donc une
   * fois, et le moteur l'applique.
   *
   * CE QUE `universel` NE FAIT PAS : il ne rouvre pas un module DÉSACTIVÉ
   * (`ecranActif` tranche avant, pour tous les rôles, administrateur
   * compris), il ne ressuscite pas un rôle archivé, et il cède devant une
   * surcharge d'écran EXPLICITE — un administrateur qui ferme nommément cet
   * écran à un rôle garde le dernier mot.
   * ======================================================================== */
  function estUniversel(ecranId) {
    var e = ecranId && INDEX[ecranId];
    return !!(e && e.universel);
  }

  /* ==========================================================================
   * LE DROIT D'IMPORT, PAR JEU (lot IMP-A)
   * --------------------------------------------------------------------------
   * Résolution : rôle archivé, FERMÉ ; module propriétaire des données (ou module d'import) désactivé, FERMÉ pour tous les rôles, administrateur compris ; puis la fiche RBAC
   * (`droitsImport[jeu]`, champ par champ : UNE SURCHARGE ACCORDE AUTANT QU'ELLE RESTREINT) ; à défaut, la matrice d'origine du jeu. `importer` et `annuler` supposent `voir`.
   * Un rôle créé en exploitation n'est dans aucune `rolesDefaut` : il part de zéro. Le droit d'ÉDITER l'écran hôte n'est ni nécessaire ni suffisant (le gestionnaire qui édite
   * `m6-produits` n'importe pas pour autant un jeu qu'il ne détient pas) : cette fonction ne lit JAMAIS `droitsEcran`.
   * ======================================================================== */
  function droitImport(roleId, jeuId) {
    var ferme = { voir: false, importer: false, annuler: false, jeu: jeuId };
    var j = IMPORTS_INDEX[jeuId];
    if (!j || !roleId || roleArchive(roleId)) return ferme;
    if (!ecranActif(j.ecran, j.module) || !moduleActif('IMP')) return ferme;
    var def = String(j.rolesDefaut[roleId] || '');
    var f = surcharges()[roleId];
    var o = f && f.droitsImport && f.droitsImport[jeuId];
    var d = {
      voir: o && o.voir != null ? !!o.voir : def.indexOf('V') >= 0,
      importer: o && o.importer != null ? !!o.importer : def.indexOf('I') >= 0,
      annuler: o && o.annuler != null ? !!o.annuler : def.indexOf('A') >= 0,
      jeu: jeuId, origine: !o, surchargeJeu: !!o,
    };
    if (!d.voir) { d.importer = false; d.annuler = false; }
    return d;
  }
  /** Les jeux que ce rôle voit : la matière de la rangée « Importation de données » (calculée de la matrice, jamais d'une liste de rôles). */
  function importsVisibles(roleId) {
    return IMPORTS.filter(function (j) { return droitImport(roleId, j.id).voir; }).map(function (j) { return j.id; });
  }
  /** Les jeux qu'un écran héberge sous le bouton « Importer les données » ET que ce rôle peut importer. */
  function importsDeLHote(ecranId, roleId) {
    return IMPORTS.filter(function (j) { return j.hotes.indexOf(ecranId) >= 0 && droitImport(roleId, j.id).importer; });
  }
  /** SUPERVISER les lots : détenir le droit d'ANNULER sur CHAQUE jeu déclaré. La liste des superviseurs est TIRÉE DU DROIT (aucun nom de rôle) : un profil qui peut défaire
      un lot de n'importe quel jeu peut les lire tous. */
  function superviseImport(roleId) {
    return IMPORTS.length > 0 && IMPORTS.every(function (j) { return droitImport(roleId, j.id).annuler; });
  }
  /** La capacité PAIE, lue de la matrice : écrire dans le module de la paie (M11). Elle décide de la colonne « Salaire de base » du jeu du personnel. */
  function capacitePaie(roleId) { return !!roleId && !!droits(roleId, 'M11').editer; }
  /**
   * Le droit d'un GESTE réservé, pour un rôle : rôle archivé, FERMÉ ; écran ou module désactivé, FERMÉ pour tous ; puis la fiche RBAC (`droitsGestes[geste]`, une
   * surcharge accorde autant qu'elle restreint, dans les deux sens) ; à défaut, la liste d'origine du manifeste. Un rôle créé en exploitation n'est dans aucune
   * liste d'origine : il part de zéro. Une fiche qui ne nomme pas le geste suit l'origine (ce n'est PAS « tous les droits » : la doctrine « sans fiche, tous les droits »
   * vaut pour les écrans, jamais pour un geste réservé). Cette fonction ne lit JAMAIS `droitsEcran`.
   */
  function droitGeste(roleId, gesteId) {
    var g = GESTES_INDEX[gesteId];
    if (!g || !roleId || roleArchive(roleId)) return false;
    if (!ecranActif(g.ecran, g.module)) return false;
    var f = surcharges()[roleId];
    var o = f && f.droitsGestes && f.droitsGestes[gesteId];
    if (o === true || o === false) return o;
    return g.rolesDefaut.indexOf(roleId) >= 0;
  }
  /** Les rôles qui détiennent un geste (liste DÉRIVÉE du droit, jamais recopiée). */
  function rolesAvecGeste(gesteId) {
    return Object.keys(ROLES).filter(function (r) { return droitGeste(r, gesteId); });
  }

  function droitsEcran(roleId, ecranId, code) {
    var base = droits(roleId, code);
    if (!ecranId) return base;
    var f = surcharges()[roleId];
    var o = f && f.droitsEcrans && f.droitsEcrans[ecranId];
    var cano = ecranId && INDEX[ecranId];
    if (!o && cano && cano.parGeste) {
      /* Écran ouvert par un geste : VOIR seulement (la lecture restreinte), jamais écrire ni annuler ; les commandes de l'écran ont leurs propres gestes. */
      var vg = droitGeste(roleId, cano.parGeste);
      var ecrit = !!cano.parGesteEcriture;
      return { voir: vg, editer: ecrit && vg, annuler: ecrit && vg, origine: false, parGeste: true, lectureSeule: vg && !ecrit };
    }
    if (!o && estUniversel(ecranId)) {
      /* Voir et écrire — exprimer un besoin, c'est écrire. Mais jamais
         ANNULER : retirer le bon d'un autre service n'appartient pas à
         celui qui passe par là. */
      return { voir: true, editer: true, annuler: base.annuler,
        origine: false, universel: true, lectureSeule: false };
    }
    if (!o) return base;
    var d = {
      voir: o.voir != null ? !!o.voir : base.voir,
      editer: o.editer != null ? !!o.editer : base.editer,
      annuler: o.annuler != null ? !!o.annuler : base.annuler,
      origine: false, surchargeEcran: true,
    };
    if (!d.voir) { d.editer = false; d.annuler = false; }
    d.lectureSeule = d.voir && !d.editer && !d.annuler;
    return d;
  }

  /** Le libellé d'un rôle peut être renommé (Laborantin → Biologiste médical). */
  function appliquerRenommages() {
    var sur = surcharges();

    /* Un rôle CRÉÉ par l'administrateur entre dans ROLES comme les autres :
       tout ce qui lit N.ROLES — ruban, bandeau, impressions, écran de
       connexion — le voit sans rien savoir de sa provenance. Un rôle nouveau
       n'apparaît dans AUCUNE liste `roles` du manifeste : il part donc de
       zéro, et l'administrateur lui ouvre ce qu'il veut par surcharge. C'est
       le comportement sûr — l'inverse donnerait tous les droits à un rôle
       qu'on vient d'inventer. */
    Object.keys(sur).forEach(function (r) {
      var f = sur[r];
      if (!f.nouveau || ROLES[r]) return;
      ROLES[r] = {
        id: r, label: f.libelle || r, short: f.libelleCourt || f.libelle || r,
        color: f.couleur || 'neutral', home: f.accueil || 'error-404',
        cree: true, creeLe: f.definiLe || null,
      };
    });

    Object.keys(ROLES).forEach(function (r) {
      var f = sur[r];
      if (!ROLES[r].labelOrigine) ROLES[r].labelOrigine = ROLES[r].label;
      if (!ROLES[r].shortOrigine) ROLES[r].shortOrigine = ROLES[r].short;
      ROLES[r].label = (f && f.libelle) ? f.libelle : ROLES[r].labelOrigine;
      /* L'intitulé COURT suit le long. C'est lui que portent le ruban et le
         bandeau — l'oublier laissait le rôle renommé à l'endroit le plus
         visible de l'écran, ce qui fait croire à deux rôles distincts. */
      ROLES[r].short = (f && f.libelleCourt) ? f.libelleCourt
        : ((f && f.libelle) ? f.libelle : ROLES[r].shortOrigine);
      ROLES[r].archive = !!(f && f.statut === 'archive');
    });
  }

  /**
   * Habilitation d'un rôle sur une entrée du manifeste.
   * La propriété entry.module (code) déclenche la consultation des surcharges ;
   * seul le manifeste s'applique — c'est le cas des écrans hors ruban.
   */
  /** Une surcharge D'ÉCRAN pose-t-elle explicitement un droit ? (le module n'est pas consulté) */
  function surchargeEcranExplicite(roleId, ecranId) {
    var f = surcharges()[roleId];
    var parEcran = f && f.droitsEcrans && ecranId && f.droitsEcrans[ecranId];
    return parEcran && parEcran.voir != null ? !!parEcran.voir : null;
  }
  /** Une surcharge pose-t-elle EXPLICITEMENT un droit pour cet écran ? */
  function surchargeExplicite(roleId, ecranId, code) {
    var f = surcharges()[roleId];
    if (!f) return null;
    var parEcran = f.droitsEcrans && ecranId && f.droitsEcrans[ecranId];
    if (parEcran && parEcran.voir != null) return !!parEcran.voir;
    var parModule = f.droits && code && f.droits[code];
    if (parModule && parModule.voir != null) return !!parModule.voir;
    return null;
  }

  /* ==========================================================================
   * UNE PAGE DE SAISIE PORTE LES DROITS DU REGISTRE QU'ELLE ALIMENTE
   * --------------------------------------------------------------------------
   * Les grandes saisies ont quitté les modales pour des PAGES (vagues 63-65),
   * et une page est un ÉCRAN : elle hérite donc de son module. C'est trop
   * large ou trop étroit selon le rôle — l'échographiste a M2 en LECTURE et
   * `m2-imagerie` en écriture par surcharge d'écran. Résultat : il ne pouvait
   * plus saisir un compte rendu, alors qu'il le saisissait la veille dans une
   * modale ouverte depuis un écran où il a le droit d'écrire.
   *
   * L'entrée déclare donc `servant` — l'écran dont elle prolonge le geste — et
   * c'est SUR LUI que les droits se résolvent. L'alternative aurait été
   * d'ajouter six surcharges d'écran à seize fiches de rôle : on l'aurait
   * oubliée au premier rôle créé, et le défaut serait revenu sans bruit.
   * ======================================================================== */
  function ecranDesDroits(entry) {
    if (!entry) return null;
    return entry.servant || entry.id;
  }

  function can(roleId, entry) {
    if (!entry) return false;
    if (roleArchive(roleId)) return false;

    /* ======================================================================
     * LES DRAPEAUX VIENNENT DE L'INDEX, PAS DE L'APPELANT
     * ----------------------------------------------------------------------
     * Cinq endroits fabriquent une entrée SYNTHÉTIQUE pour interroger `can`
     * — le ruban, les cartes de hub, les accès rapides, la recherche, la
     * matrice. Chacun recopie ce qu'il croit utile, et chacun oublie ce qu'il
     * ne connaît pas : le module la première fois, l'identifiant la
     * deuxième, `universel` aujourd'hui. Le défaut est revenu trois fois.
     *
     * Dès que l'appelant nomme l'écran, on RELIT donc ses propriétés à la
     * source. Un drapeau ajouté demain au manifeste sera pris en compte par
     * les cinq appelants sans qu'aucun soit retouché.
     * ==================================================================== */
    var canonique = entry.id ? INDEX[entry.id] : null;
    /* UNE PAGE DE JEU D'IMPORT se règle sur le DROIT D'IMPORT de son jeu (voir), après l'activité du module ; une surcharge d'écran qui la ferme nommément garde la main. */
    if (canonique && canonique.jeuImport) {
      if (!ecranActif(entry.id, canonique.module)) return false;
      if (surchargeEcranExplicite(roleId, entry.id) === false) return false;
      return canonique.jeuImport === '*' ? importsVisibles(roleId).length > 0 : droitImport(roleId, canonique.jeuImport).voir;
    }
    /* UN ÉCRAN OUVERT PAR UN GESTE (lot SURV) : activité ouverte, puis le droit du geste ; une surcharge d'écran qui le ferme nommément garde la main. Lecture seule (`droitsEcran`). */
    if (canonique && canonique.parGeste) {
      if (!ecranActif(entry.id, canonique.module)) return false;
      if (surchargeEcranExplicite(roleId, entry.id) === false) return false;
      return droitGeste(roleId, canonique.parGeste);
    }
    if (canonique && (canonique.universel || canonique.servant)) {
      entry = {
        id: entry.id,
        roles: entry.roles, module: entry.module || entry.code,
        universel: canonique.universel, servant: canonique.servant,
      };
    }

    var code = entry.module || entry.code;
    /* Une page de saisie se ferme si le registre qu'elle alimente est fermé :
       sinon son adresse serait une porte dérobée. */
    if (entry.servant && INDEX[entry.servant] && entry.servant !== entry.id) {
      return can(roleId, INDEX[entry.servant]);
    }

    /* Une activité que la clinique n'exerce pas se ferme pour TOUS les rôles,
       administrateur compris : ce n'est pas une habilitation, et rien ne la
       rouvre — pas même une surcharge. */
    if (!ecranActif(entry.id, code)) return false;
    /* Un écran dont l'affichage est un RÉGLAGE se ferme tant que le réglage n'est pas posé (plan du site) : même rang qu'une activité fermée. */
    if (!ouvertParReglage(entry.id)) return false;

    /* LA SURCHARGE DÉCIDE quand elle se prononce — dans les deux sens. Une
       matrice administrable qui ne saurait qu'enlever ne permettrait jamais
       de doter un rôle nouvellement créé : il n'apparaît dans aucune liste du
       manifeste, et resterait inutilisable quoi qu'on lui ouvre. */
    /* UN ÉCRAN UNIVERSEL NE CÈDE QUE DEVANT UNE SURCHARGE D'ÉCRAN (29/10/2026). Il ne doit pas céder devant la
       fermeture de son MODULE : un rôle créé « à zéro » reçoit une fiche qui ferme chaque module nommément, M7
       compris, et perdait alors « exprimer un besoin » alors que cet écran appartient à TOUT agent. Défaut
       relevé en extrayant la matrice de la maquette : six rôles (aide-soignante, échographiste, surveillant,
       assistant de direction, chirurgien, anesthésiste) n'ouvraient pas l'écran des besoins. */
    var explicite = entry.universel
      ? surchargeEcranExplicite(roleId, entry.id)
      : surchargeExplicite(roleId, entry.id, code);
    if (explicite === false) return false;
    if (explicite === true) return true;

    /* Un écran UNIVERSEL est ouvert à tout poste — après `ecranActif` et
       après une surcharge explicite, qui gardent la main. */
    if (entry.universel) return true;

    /* Sans surcharge, le manifeste fait foi. */
    var permis = entry.roles === ALL || (entry.roles && entry.roles.indexOf(roleId) !== -1);
    if (!permis) return false;
    if (!code) return true;
    return droitsEcran(roleId, entry.id, code).voir;
  }

  /** Domaine contenant un écran donné — sert à ouvrir le bon onglet du ruban. */
  function domainOf(id) {
    var e = INDEX[id];
    return e ? e.domain : null;
  }

  /**
   * Arborescence filtrée par rôle : domaines > modules > écrans habilités.
   * Les domaines et modules entièrement interdits sont retirés, de sorte que le
   * méga-menu n'affiche jamais une colonne vide.
   */
  function tree(roleId) {
    return NAV.map(function (domain) {
      var modules = domain.modules.map(function (mod) {
        var items = mod.items.filter(function (it) {
          /* Un ALIAS s'évalue avec les droits de son écran CANONIQUE : lui
             donner les rôles de sa rangée d'accueil ouvrirait par le ruban ce
             que le manifeste ferme par ailleurs. */
          var ref = it.alias ? INDEX[it.id] : null;
          return can(roleId, {
            roles: ref ? ref.roles : (it.roles || mod.roles || ALL),
            module: ref ? ref.module : mod.code,
            id: it.id,
          });
        });
        return items.length
          ? { code: mod.code, label: mod.label, icon: mod.icon, hub: hubId(mod.code), items: items }
          : null;
      }).filter(Boolean);
      return modules.length ? { domain: domain.domain, icon: domain.icon, modules: modules } : null;
    }).filter(Boolean);
  }

  /* LE RUBAN ET « PARAMÈTRES SYSTÈME » (arbitrage du 05/11/2026).
     - « Relais en ligne » QUITTE le ruban : ses écrans deviennent des cartes de hub dans « Paramètres système » (onglet Relais en ligne). Ses pages, ses droits et
       ses adresses ne bougent pas : on le retire de l'AFFICHAGE du ruban, jamais du manifeste.
     - L'onglet « Système » du ruban (menu et méga-menu) n'est affiché qu'à l'administrateur système et à la Directrice Administrative. Les autres profils
       atteignent ce qu'ils ont le droit d'ouvrir par la page « Paramètres système » (cartes de hub, filtrées par droits). Masquer n'est pas fermer : les droits
       d'un écran restent ceux de la matrice. */
  var RUBAN_HORS = ['Relais en ligne'];
  var RUBAN_SYSTEME_ROLES = ['admin', 'da'];
  /* LA RANGÉE « IMPORTATION DE DONNÉES » SEULE est visible des autres postes (Direction, 10/11/2026, réponse Q1 : la rangée seule, le reste de l'onglet reste réservé). Elle
     l'est à qui détient un droit `voir` sur un jeu : CALCULÉ de la matrice par `tree()` (une rangée vide n'y paraît jamais), jamais d'une liste de rôles. Un profil hors
     liste voit donc un onglet « Système » réduit à cette rangée, qui ne montre que ses jeux. */
  var RUBAN_SYSTEME_MODULES_OUVERTS = ['IMP'];
  function treeRuban(roleId) {
    var complet = RUBAN_SYSTEME_ROLES.indexOf(roleId) >= 0;
    return tree(roleId).map(function (d) {
      if (RUBAN_HORS.indexOf(d.domain) >= 0) return null;
      if (d.domain === 'Système' && !complet) {
        var mods = d.modules.filter(function (m) { return RUBAN_SYSTEME_MODULES_OUVERTS.indexOf(m.code) >= 0; });
        return mods.length ? Object.assign({}, d, { modules: mods }) : null;
      }
      return d;
    }).filter(Boolean);
  }
  /** Les domaines nommés, déjà filtrés par les droits du rôle : la matière des cartes de « Paramètres système ». */
  function treeParametres(roleId, domaines) {
    return tree(roleId).filter(function (d) { return domaines.indexOf(d.domain) >= 0; });
  }

  /** Module par son code (M6, MECEF…), enrichi de son domaine et de son hub. */
  function module(code) {
    var canonique = null, domaine = null, tous = [];
    NAV.forEach(function (dom) {
      dom.modules.forEach(function (mod) {
        if (mod.alias || mod.code !== code) return; /* la rangée canonique fait foi */
        /* Les rangées SECONDAIRES apportent leurs écrans au hub — sans quoi
           il n'en montrerait qu'une partie et l'on croirait le module
           amputé — mais c'est la rangée CANONIQUE qui le nomme et le situe. */
        tous = tous.concat(mod.items);
        if (mod.secondaire || canonique) return;
        canonique = mod; domaine = dom;
      });
    });
    if (!canonique) return null;
    return {
      code: canonique.code, label: canonique.label, icon: canonique.icon,
      roles: canonique.roles || ALL, items: tous,
      domain: domaine.domain, domainIcon: domaine.icon, hub: hubId(code),
    };
  }

  /** Modules mis en avant : les quatre postes de travail les plus fréquentés. */
  var RACCOURCIS = [
    { code: 'M1', court: 'Patients' },
    { code: 'M2', court: 'Consultations' },
    { code: 'M6', court: 'Pharmacie' },
    { code: 'M8', court: 'Facturation' },
  ];

  /* ==========================================================================
   * RUBRIQUES — le contenu des écrans, pour la recherche globale
   * --------------------------------------------------------------------------
   * Un écran ne se résume pas à son titre : chercher « actes » doit ouvrir le
   * référentiel tarifaire *sur son onglet Actes*, et non laisser l'utilisateur
   * le chercher à la main. Chaque rubrique déclare l'écran, l'onglet visé et
   * les mots que l'utilisateur emploiera réellement.
   *
   * Comme les entrées d'écran, ces rubriques vivent dans le manifeste : c'est
   * ici, et nulle part ailleurs, que se déclare un point d'entrée.
   * ======================================================================== */
  var RUBRIQUES = [
    { ecran: 'cfg-tarifs', onglet: 'prestations', label: 'Prestations et actes tarifés',
      motsCles: 'tarif prix acte actes soin chirurgie accouchement consultation hospitalisation chambre journée certificat prestation deux prix assuré non assuré' },
    { ecran: 'cfg-tarifs', onglet: 'analyses', label: 'Prix des analyses de laboratoire',
      motsCles: 'tarif prix analyse laboratoire biologie examen catalogue grille' },
    { ecran: 'cfg-tarifs', onglet: 'imagerie', label: 'Prix de l’imagerie médicale',
      motsCles: 'tarif prix imagerie échographie radiographie scanner IRM mammographie examen' },
    { ecran: 'cfg-tarifs', onglet: 'produits', label: 'Produits et médicaments (lecture)',
      motsCles: 'tarif prix médicament produit pharmacie prix d’achat prix de vente marge' },
    { ecran: 'cfg-tarifs', onglet: 'alertes', label: 'Changements de prix en attente',
      motsCles: 'alerte validation changement de prix proposition Oui Non décision Direction DAF en attente' },
    { ecran: 'cfg-tarifs', onglet: 'historique', label: 'Historique des prix et versions',
      motsCles: 'historique version prix date d’effet comparaison ancien nouveau' },
    { ecran: 'cfg-natures-facture', onglet: null, label: 'Natures de facture',
      motsCles: 'nature facture type émission maternité observation consultation CPN spécialiste généraliste' },
    { ecran: 'cfg-centres-couts', onglet: null, label: 'Centres de coûts',
      motsCles: 'centre de coût analytique imputation service ventilation charge comptabilité' },
    { ecran: 'cfg-organisation', onglet: 'secteurs', label: 'Secteurs de la clinique',
      motsCles: 'secteur service responsable adjoint NS 145 répartition accueil maternité bloc laboratoire' },
    { ecran: 'cfg-organisation', onglet: 'organigramme', label: 'Organigramme et postes',
      motsCles: 'organigramme poste département hiérarchie effectif titulaire rattachement' },
    { ecran: 'cfg-systeme', onglet: 'corbeille', label: 'Corbeille — éléments archivés',
      motsCles: 'corbeille archive archivé restaurer restauration supprimé suppression' },
    { ecran: 'cfg-systeme', onglet: 'installation', label: 'Installation et données',
      motsCles: 'installation technique collection données version stockage maintenance réinitialiser' },
    { ecran: 'm5-resultats', onglet: 'attente', label: 'Résultats à saisir',
      motsCles: 'résultat analyse saisie attente laboratoire biologie' },
    { ecran: 'm5-resultats', onglet: 'valides', label: 'Résultats validés',
      motsCles: 'résultat validé compte rendu biologique laboratoire' },
    { ecran: 'm6-alertes', onglet: 'rupture', label: 'Ruptures de stock',
      motsCles: 'rupture stock zéro manquant alerte' },
    { ecran: 'm6-alertes', onglet: 'seuil', label: 'Produits sous le seuil',
      motsCles: 'seuil alerte réapprovisionnement stock minimum' },
    { ecran: 'm6-alertes', onglet: 'peremption', label: 'Péremptions',
      motsCles: 'péremption périmé expiration FEFO lot date limite' },
    { ecran: 'm8-paiements', onglet: 'aregler', label: 'Factures à encaisser',
      motsCles: 'encaisser encaissement paiement règlement caisse impayé à régler' },
    { ecran: 'm8-paiements', onglet: 'historique', label: 'Historique des règlements',
      motsCles: 'historique paiement règlement reçu encaissement' },
    { ecran: 'm9-compagnies', onglet: 'assures', label: 'Assurés d’une compagnie',
      motsCles: 'assuré assurance compagnie police souscripteur carte prise en charge' },
    { ecran: 'm9-compagnies', onglet: 'factures', label: 'Factures d’une compagnie',
      motsCles: 'facture assureur compagnie créance relevé' },
    { ecran: 'm12-balance', onglet: 'generale', label: 'Balance générale',
      motsCles: 'balance générale comptabilité syscohada solde débit crédit' },
    { ecran: 'm12-etats-financiers', onglet: 'bilan', label: 'Bilan',
      motsCles: 'bilan actif passif états financiers syscohada' },
    { ecran: 'm12-flux-tresorerie', label: 'Tableau des flux de trésorerie',
      motsCles: 'flux trésorerie tft cafg liasse feuillet cash flow financement investissement' },
    { ecran: 'm12-bfr', label: 'Besoin en fonds de roulement',
      motsCles: 'bfr besoin fonds roulement encours créances stocks dettes fournisseurs trésorerie dso' },
    { ecran: 'm12-cout-activite', label: 'Coût à l’activité',
      motsCles: 'coût activité cah consommables marge séjour acte analytique revient' },
    { ecran: 'm12-tableau-decisionnel', onglet: 'grille', label: 'Grille objectif / réel',
      motsCles: 'décisionnel objectif réel pilotage dso occupation rotation seuil alerte axes' },
    { ecran: 'm12-tableau-decisionnel', onglet: 'objectifs', label: 'Objectifs & seuils du pilotage',
      motsCles: 'objectifs seuils cibles alerte pilotage paramétrage direction' },
    { ecran: 'm2-imagerie-radiographie', label: 'Radiographie',
      motsCles: 'radio radiographie rx thorax bassin rachis fracture cliché' },
    { ecran: 'm2-imagerie-mammographie', label: 'Mammographie',
      motsCles: 'mammographie sein acr birads dépistage' },
    { ecran: 'm2-imagerie-scanner', label: 'Scanner',
      motsCles: 'scanner tdm tomodensitométrie injection contraste' },
    { ecran: 'm2-imagerie-irm', label: 'IRM',
      motsCles: 'irm résonance magnétique gadolinium séquences' },
    { ecran: 'mecef-transmission', onglet: 'attente', label: 'Transmissions MECeF en attente',
      motsCles: 'mecef transmission attente dgi normalisée fiscal' },
    { ecran: 'mecef-transmission', onglet: 'rejets', label: 'Rejets MECeF',
      motsCles: 'mecef rejet erreur transmission dgi' },
    { ecran: 'm6-dashboard', onglet: 'lots', label: 'Lots et FEFO',
      motsCles: 'lot fefo péremption numéro de lot traçabilité' },
    { ecran: 'm10-dashboard', onglet: 'primes', label: 'Primes',
      motsCles: 'prime garde permanence bloc accouchement NS 132 rémunération' },
    { ecran: 'm10-dashboard', onglet: 'planning', label: 'Planning du mois',
      motsCles: 'planning garde permanence repos roulement' },
    { ecran: 'm10-badges', onglet: 'badges', label: 'Badges émis',
      motsCles: 'badge carte professionnelle personnel identification port visible' },
    { ecran: 'm10-badges', onglet: 'retires', label: 'Badges retirés (perte, départ)',
      motsCles: 'badge perdu retiré perte vol départ restitution' },
    { ecran: 'm10-badges-verification', onglet: 'verifier', label: 'Vérifier un badge présenté',
      motsCles: 'vérifier badge contrôle qr numéro de série validité entrée' },
    { ecran: 'adm-enquetes', onglet: 'partage', label: 'Liens de partage d’une enquête',
      motsCles: 'enquête lien partage jeton qr questionnaire tiers public satisfaction' },
  ];

  /* ==========================================================================
   * ACTIONS RAPIDES : le menu « Actions » de la barre supérieure
   * --------------------------------------------------------------------------
   * [libellé, icône, écran]. La liste est filtrée par les droits du profil au
   * moment de l'afficher : un raccourci vers un écran interdit promet une porte
   * fermée. Elle vit ici, avec le reste des points d'entrée, pour que le poste
   * Flutter la lise depuis la même source.
   * ======================================================================== */
  var ACTIONS_RAPIDES = [
    ['Nouveau dossier patient', 'user-plus', 'm1-patients'],
    ['Patient externe : analyses', 'user-round-plus', 'm1-externe'],
    ['Nouvelle consultation', 'stethoscope', 'm2-consultations'],
    ['Nouvelle admission', 'bed-double', 'm3-admissions'],
    ['Nouvelle facture', 'receipt', 'm8-facturation'],
    ['Encaisser un paiement', 'banknote', 'm8-paiements'],
    ['Assurés & cartes', 'id-card', 'm9-assures'],
    ['Demande d’analyse', 'flask-conical', 'm5-demandes'],
    ['Mouvement de stock', 'package', 'm6-mouvements'],
    ['Bon d’expression de besoins', 'clipboard-list', 'm7-besoins'],
    ['Éditer un état', 'printer', 'rapports-bibliotheque'],
  ];

  /* LES ÉCRANS « À ANNÉE » (arbitrage du 05/11/2026). Le sélecteur d'exercice de la barre supérieure n'apparaît que sur les écrans qui ont une notion d'année ET qui
     la SUIVENT : un sélecteur sur un écran qui l'ignore promettrait une lecture qu'il ne fait pas. Les écrans du jour (caisse, points de vente, files, tableaux
     de bord de poste) n'en ont pas besoin. La règle est déclarée ICI, jamais dans chaque écran. */
  var EXERCICE_MODULES = ['M12'];
  var EXERCICE_ECRANS = ['mecef-factures', 'mecef-avoirs', 'mecef-transmission', 'mecef-journal', 'm9-factures-assureur', 'm9-historique',
    'm8-factures', 'm8-facture-avoir', 'm8-factures-tiers', 'm7-commandes', 'm7-factures-fournisseurs', 'm11-bulletins'];
  var EXERCICE_SAUF = /dashboard|^dash-|^hub-|caisse$|point-ventes|point-stock|^m12-ouverture$/;
  function aExercice(entry) {
    if (!entry || !entry.id) return false;
    if (EXERCICE_SAUF.test(entry.id)) return false;
    return EXERCICE_MODULES.indexOf(entry.module) >= 0 || EXERCICE_ECRANS.indexOf(entry.id) >= 0;
  }

  global.SIGH = global.SIGH || {};
  global.SIGH.nav = {
    ROLES: ROLES,
    NAV: NAV,
    STANDALONE: STANDALONE,
    INDEX: INDEX,
    EXT: EXT,
    ALL: ALL,
    RACCOURCIS: RACCOURCIS,
    RUBRIQUES: RUBRIQUES,
    ACTIONS_RAPIDES: ACTIONS_RAPIDES,
    can: can,
    treeRuban: treeRuban, treeParametres: treeParametres, RUBAN_HORS: RUBAN_HORS, RUBAN_SYSTEME_ROLES: RUBAN_SYSTEME_ROLES,
    droits: droits,
    droitsEcran: droitsEcran,
    IMPORTS: IMPORTS, IMPORTS_IGNORER_PERMIS: IMPORTS_IGNORER_PERMIS, RUBAN_SYSTEME_MODULES_OUVERTS: RUBAN_SYSTEME_MODULES_OUVERTS,
    jeuImport: function (id) { return IMPORTS_INDEX[id] || null; },
    GESTES: GESTES, geste: function (id) { return GESTES_INDEX[id] || null; }, droitGeste: droitGeste, rolesAvecGeste: rolesAvecGeste,
    droitImport: droitImport, importsVisibles: importsVisibles, importsDeLHote: importsDeLHote, superviseImport: superviseImport, capacitePaie: capacitePaie,
    droitsOrigine: droitsOrigine,
    DROITS: DROITS,
    roleArchive: roleArchive,
    moduleActif: moduleActif, ecranActif: ecranActif, ouvertParReglage: ouvertParReglage, fermeturePour: fermeturePour,
    modulesDesactives: modulesDesactives,
    invaliderModules: invaliderModules,
    invaliderRbac: invaliderRbac,
    appliquerRenommages: appliquerRenommages,
    aExercice: aExercice,
    tree: tree,
    module: module,
    hubId: hubId,
    domainOf: domainOf,
    get: function (id) { return INDEX[id] || null; },
    ecranDesDroits: ecranDesDroits,
    ids: function () { return Object.keys(INDEX); },
  };

  /* Les rôles renommés le sont dès le chargement : tout ce qui lit
     N.ROLES[x].label — ruban, bandeau, impressions — suit sans le savoir. */
  appliquerRenommages();
})(window);
