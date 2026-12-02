// LE REGISTRE DES PARAMÈTRES DÉCLARÉS (lot L0) : ce que les paramètres du poste proposent, avec leur défaut SEMÉ.
//
// C'est une DONNÉE, pas du code de gestion : le poste en sème la version 0 dans la collection `parametres` au premier démarrage (même fiche sur tous les postes,
// voir [Parametres.semer]) ; la valeur en vigueur se LIT ensuite dans la base, par [Parametres.resoudre], jamais ici. Chaque lot déclare ses paramètres dans cette
// liste, avec la source de son défaut. Aucun taux, aucune date, aucun numéro n'est inventé : les six entrées ci-dessous portent les défauts que la Direction a
// arrêtés le 09/11/2026 (`docs/decisions/DECISIONS-A-VALIDER.md`, section D ; `docs/plans/PLAN-decisions-2026-11-09.md`, colonne « Défaut »).
//
// `branche: false` : le réglage s'enregistre et se synchronise, mais l'écran qu'il commande ne le lit pas encore (lot à venir) ; l'écran des paramètres le dit.
// Le lot L3 a branché `mecef.mode` (lu par la normalisation, voir `src/mecef/mode.dart`). Les lots L5 et L6 ont branché `planning.circuitPresences` et
// `planning.agentModifieDirectement` (lus par le moteur du planning RH, `src/rh/planning_rh.dart`, et par la maquette). Les lots L7 et L8 ont branché
// `paie.copieFichePaieTelephone` (`src/rh/espace_mes.dart`), `planning.badgeSertDePointage` et `planning.delaiEntrePointagesBadge` (`src/rh/pointage_badge.dart`).
// Le lot ORG2 a branché `securite.delaiVerrouPosteSecours` (`src/securite/verrou_secours.dart`, lu par le verrou de session d'un poste désigné de secours).
// Le lot U a branché `affichage.planDuSite` (`src/acces/acc_plan_du_site.dart`, lu par les pages d'erreur, la commande des paramètres et l'adresse du plan du site).
// Aucune de ces définitions n'est envoyée au téléphone (`mobile: false`) : la liste blanche est vide tant qu'un lot ne démontre pas le besoin (RG-13).

import '../comptabilite/cpc_circuit.dart';
import '../validation/demande_validation.dart' show valCleDelaiAlerteHeures, valDelaiAlerteDefautHeures;
import '../fichiers/ocr.dart' show ocrCleActif, ocrCleMoteur, ocrCleLangue, ocrCleDelai, ocrLangueDefaut, ocrDelaiDefautMs;
import '../sauvegarde/sauvegarde_horssite.dart';
import '../tableaux/sortie_tableau.dart' show cleSuppressionDefinitive, tabCleLimiteEtats, tabCleLimiteLignes, tabLimiteDefaut, tabLimiteEtatsDefaut;
import '../caisse/prix_manquant.dart' show cleEncaissementPartielSansPrix;
import '../sms/sms_definitions.dart';
import '../qualite/qual_en_ligne.dart' show qualDefinitionsEnLigne;
import '../mecef/caisse.dart' show mecefCleImprimante, mecefImprimanteDefautJson;
import 'definitions_appairage.dart' show definitionsAppairage;
import 'definitions_synchro.dart' show definitionsSynchro;
import 'definitions_imagerie.dart' show definitionsImagerie;
import 'definitions_assistant.dart' show astDefinitions;
import 'definitions_specialites.dart' show specDefinitions;
import 'definitions_hospitalisation.dart' show definitionsHospitalisation;
import 'definitions_enumerations.dart' show definitionsEnumerations;
import 'definitions_listes_m1.dart' show definitionsListesM1;
import 'definitions_numerisation.dart' show definitionsNumerisation;
import 'definitions_listes.dart' show definitionsListes, libellesFamillesListes;
import '../mobile/mob_bornes.dart' show mobDefinitionsBornes;
import 'parametres.dart';
import 'parametres_clinique.dart' show pcDefinitions;
import 'definitions_caisse.dart' show caisseSessionDefinitions;

const String _decisions = 'Décision de la Direction (DECISIONS-A-VALIDER, section D)';

final List<DefinitionParametre> definitionsParametres = [
  ...definitionsSms,
  ...definitionsAppairage,
  ...definitionsSynchro,
  ...definitionsImagerie,
  ...specDefinitions,
  ...definitionsHospitalisation,
  ...definitionsListesM1,
  ...definitionsNumerisation,
  ...definitionsListes,
  ...definitionsEnumerations,
  ...astDefinitions,
  // Parité CBG (règle 6) : le délai d'une échéance urgente d'un lot était un 30 écrit dans le code.
  DefinitionParametre(
    cle: 'stock.delaiEcheanceUrgenteJours',
    famille: 'stock',
    type: TypeParametre.entier,
    defaut: 30,
    min: 1,
    max: 365,
    libelle: "Échéance urgente d'un lot (jours)",
    aide: "Un lot dont la péremption tombe dans ce délai est signalé comme urgent à l'écran des alertes de stock. Valeur d'attente reprise du code, à valider par la Direction. Entier de 1 à 365 ; hors bornes, la valeur d'attente de 30 s'applique. Se règle par une nouvelle version datée.",
    source: "Valeur d'attente reprise du code (littéral d'avant), à confirmer par la Direction",
    branche: true,
    appliquePar: 'Alertes de stock (m6)',
  ),
  // Parité CBG (règle 6) : le délai entre deux dons de sang était un 90 écrit dans le code.
  DefinitionParametre(
    cle: 'laboratoire.delaiEntreDonsSangJours',
    famille: 'laboratoire',
    type: TypeParametre.entier,
    defaut: 90,
    min: 1,
    max: 365,
    libelle: 'Banque de sang : délai minimal entre deux dons (jours)',
    aide: "Un donneur ne peut redonner qu'après ce nombre de jours. Valeur de la maquette, à valider par le biologiste (norme de collecte). Entier de 1 à 365 ; hors bornes, la valeur d'attente de 90 s'applique. Se règle par une nouvelle version datée.",
    source: "Valeur d'attente reprise du code (littéral d'avant), à confirmer par le Biologiste médical",
    branche: true,
    appliquePar: 'Banque de sang (m5)',
  ),
  DefinitionParametre(
    cle: 'mecef.mode',
    famille: 'mecef',
    type: TypeParametre.choix,
    choix: ['boitier', 'emecef'],
    libellesChoix: {'boitier': 'Boîtier physique', 'emecef': 'e-MECeF'},
    defaut: 'boitier',
    libelle: 'Mode de certification des factures',
    aide: 'Boîtier physique ou e-MECeF. Aucun numéro n\'est simulé au poste : sans adaptateur configuré, la vente reste en attente de certification. Le mode e-MECeF reste « non configuré : dossier d\'interface DGI requis ».',
    source: _decisions,
    branche: true,
    appliquePar: 'Lot L3 (MECeF)',
  ),
  // Lot MECEF-M (16/11/2026) : l'imprimante de caisse (Xprinter XP-Q800, thermique 80 mm, liaison semée « à vérifier à l'arrière de l'appareil »). Valeur JSON, versionnée par date. Réglage de
  // clinique posé à la mère, jamais vers un téléphone (famille `mecef`) ; son écran est « Configuration fiscale » (geste réservé `regler_imprimante_caisse`), pas le panneau générique.
  DefinitionParametre(
    cle: mecefCleImprimante,
    famille: 'mecef',
    type: TypeParametre.texte,
    defaut: mecefImprimanteDefautJson,
    libelle: 'Imprimante de caisse',
    aide: 'Modèle, type, largeur du rouleau, liaison (USB ou Ethernet) et nom de l\'imprimante de caisse. Réglé à « Configuration fiscale » par le droit « Régler l\'imprimante de caisse ». La liaison semée est « à vérifier à l\'arrière de l\'appareil » : rien n\'est supposé.',
    source: 'Proposition à valider : Xprinter XP-Q800, thermique, rouleau 80 mm, liaison à vérifier',
    branche: true,
    appliquePar: 'Lot MECEF-M',
  ),
  DefinitionParametre(
    cle: 'bareme_aib.chargePrelevement',
    famille: 'bareme_aib',
    type: TypeParametre.choix,
    choix: ['clinique', 'acheteur'],
    libellesChoix: {'clinique': 'La clinique', 'acheteur': 'L\'acheteur'},
    defaut: 'clinique',
    libelle: 'Qui supporte le prélèvement de l\'AIB',
    aide: 'La clinique ne subit pas d\'AIB : par défaut elle supporte le prélèvement. Texte officiel manquant : réglage non arrêté (aucun effet comptable), la valeur à la date est portée par chaque vente et listée aux achats. Réglé ici ou à l\'écran « Barème de l\'AIB », onglet « Réglages » : les mêmes règles s\'appliquent.',
    source: _decisions,
    branche: true,
    appliquePar: 'Lot L2 (AIB)',
  ),
  DefinitionParametre(
    cle: 'bareme_aib.branchementAchats',
    famille: 'bareme_aib',
    type: TypeParametre.choix,
    choix: ['desactive', 'actif'],
    libellesChoix: {'desactive': 'Désactivé (le moteur liste, n\'écrit rien)', 'actif': 'Activé (écrit ce qui est listé)'},
    defaut: 'desactive',
    libelle: 'Brancher l\'AIB sur les écritures d\'achat',
    aide: 'Différé par décision de la Direction : désactivé par défaut. L\'activation exige le compte d\'acompte, le compte de contrepartie et la charge arrêtés (refus nommé sinon).',
    source: _decisions,
    branche: true,
    appliquePar: 'Lot L2 (AIB)',
  ),
  DefinitionParametre(
    cle: 'bareme_aib.compteAcompte',
    famille: 'bareme_aib',
    type: TypeParametre.texte,
    defaut: '',
    libelle: 'Compte d\'acompte (débit)',
    aide: 'Choisi par le comptable dans le plan comptable : aucun numéro n\'est proposé d\'office (vide tant qu\'il n\'est pas choisi).',
    source: _decisions,
    branche: true,
    appliquePar: 'Lot L2 (AIB)',
  ),
  DefinitionParametre(
    cle: 'bareme_aib.compteContrepartie',
    famille: 'bareme_aib',
    type: TypeParametre.texte,
    defaut: '',
    libelle: 'Compte de contrepartie (crédit)',
    aide: 'Choisi par le comptable dans le plan comptable : une écriture s\'équilibre sur deux comptes que la clinique désigne (vide tant qu\'il n\'est pas choisi).',
    source: _decisions,
    branche: true,
    appliquePar: 'Lot L2 (AIB)',
  ),
  DefinitionParametre(
    cle: 'planning.circuitPresences',
    famille: 'planning',
    type: TypeParametre.choix,
    choix: ['surveillant', 'daf', 'surveillant_puis_daf'],
    libellesChoix: {'surveillant': 'Surveillant seul', 'daf': 'Directrice administrative seule', 'surveillant_puis_daf': 'Surveillant puis directrice administrative'},
    defaut: 'surveillant',
    libelle: 'Circuit de validation des présences et absences',
    aide: 'Surveillant seul, directrice administrative seule, ou surveillant puis directrice administrative. Congés et ordres de mission suivent le même circuit.',
    source: _decisions,
    branche: true,
    appliquePar: 'Lot L5 (circuit des présences)',
  ),
  DefinitionParametre(
    cle: 'planning.agentModifieDirectement',
    famille: 'planning',
    type: TypeParametre.booleen,
    defaut: false,
    libelle: 'L\'agent modifie directement son planning',
    aide: 'Non : l\'agent propose, le surveillant valide.',
    source: _decisions,
    branche: true,
    appliquePar: 'Lot L6 (propositions de planning)',
  ),
  DefinitionParametre(
    cle: 'paie.copieFichePaieTelephone',
    famille: 'paie',
    type: TypeParametre.booleen,
    defaut: true,
    libelle: 'Copie chiffrée de la fiche de paie sur le téléphone',
    aide: 'Oui : l\'agent garde sur son téléphone une copie chiffrée de sa propre fiche de paie ÉMISE (diffusée), jamais celle d\'un autre, jamais l\'ensemble de la paie, jamais recalculée à l\'appareil. Le réglage lui-même ne va PAS au téléphone (famille « paie » réservée) : la mère décide de publier ou de retirer la copie.',
    source: _decisions,
    branche: true,
    appliquePar: 'Lot L7 (espace « Mes »)',
  ),
  DefinitionParametre(
    cle: 'planning.badgeSertDePointage',
    famille: 'planning',
    type: TypeParametre.booleen,
    defaut: true,
    libelle: 'Le badge sert de pointage',
    aide: 'Oui : un badge vérifié valide crée une présence « à valider » au registre (arrivée, puis départ au passage suivant), qui suit le circuit de validation des présences.',
    source: _decisions,
    branche: true,
    appliquePar: 'Lot L8 (badge et pointage)',
  ),
  DefinitionParametre(
    cle: 'planning.delaiEntrePointagesBadge',
    famille: 'planning',
    type: TypeParametre.entier,
    defaut: 5,
    libelle: 'Délai minimal entre deux pointages par badge (minutes)',
    aide: 'Deux passages du même badge plus rapprochés sont refusés. Entier de 0 à 720 ; 0 ne refuse jamais. Valeur d\'attente de 5 minutes : aucun document ne la fixe, proposition à valider par la Direction.',
    source: 'Proposition à valider : aucun document ne fixe ce délai',
    branche: true,
    appliquePar: 'Lot L8 (badge et pointage)',
  ),
  DefinitionParametre(
    cle: 'securite.delaiVerrouPosteSecours',
    famille: 'securite',
    type: TypeParametre.entier,
    defaut: 5,
    libelle: 'Délai de verrou d\'un poste de secours (minutes)',
    aide: 'Un poste partagé de secours, où un agent sans téléphone ouvre sa propre session, se verrouille plus vite qu\'un poste ordinaire. Entier de 1 à 120. Valeur d\'attente de 5 minutes proposée par l\'équipe : aucun document ne la fixe, à valider par la Direction. Le délai ordinaire de 15 minutes (CDCT 12.2, politique de sécurité) ne change pas. Quel poste est « de secours » se désigne à ce poste même (donnée locale, jamais synchronisée).',
    source: 'Proposition à valider (décision P3 du 11/11/2026) : aucun document ne fixe ce délai',
    branche: true,
    appliquePar: 'Lot ORG2 (verrou d\'un poste de secours)',
  ),
  DefinitionParametre(
    cle: 'affichage.planDuSite',
    famille: 'affichage',
    type: TypeParametre.booleen,
    defaut: false,
    libelle: 'Afficher le plan du site',
    aide: 'Non par défaut (case décochée, « Installation et données », carte « Affichage ») : le plan du site (liste de tous les écrans) n\'est ni proposé dans les paramètres, ni sur les pages 403 et 404, et son adresse directe mène à la page 404. Seuls l\'administrateur et la Directrice Administrative le règlent. Réglage de la clinique : il voyage aux postes par le journal de configuration, jamais aux téléphones.',
    source: 'Demande de la Direction (DECISIONS-A-VALIDER, section J) : désactivé par défaut',
    branche: true,
    appliquePar: 'Lot U (plan du site réglable)',
  ),
  // Lot C : la lecture des scans (OCR) est un réglage de CLINIQUE posé à le poste mère, versionné par date, reçu des fileuls, JAMAIS envoyé à un téléphone (`mobile: false`, famille réservée).
  // Il se règle à l'écran « Lecture des scans (OCR) » (droit, motif, refus nommés), pas au panneau générique.
  DefinitionParametre(
    cle: ocrCleActif,
    famille: 'ocr',
    type: TypeParametre.booleen,
    defaut: false,
    libelle: 'Lecture automatique des scans (OCR)',
    aide: 'Désactivée par défaut : l\'administrateur ou la Directrice Administrative l\'active à la main, une fois un moteur installé. Réglage de la clinique, posé à le poste mère.',
    source: 'Décision de la Direction (DECISIONS-A-VALIDER, sections T et V) : désactivée par défaut, activée à la main',
    branche: true,
    appliquePar: 'Lot C (réglage OCR de clinique)',
  ),
  DefinitionParametre(
    cle: ocrCleMoteur,
    famille: 'ocr',
    type: TypeParametre.texte,
    defaut: '',
    libelle: 'Moteur d\'OCR choisi',
    aide: 'Identifiant du moteur ; vide : aucun. Chaque poste dit seulement s\'il l\'a installé. Aucun moteur n\'est livré : la Direction le choisit après un essai sur trois vrais scans. Proposition à valider : le choix du moteur est posé par la clinique.',
    source: 'Proposition à valider : la Direction n\'a pas dit qui choisit le moteur',
    branche: true,
    appliquePar: 'Lot C (réglage OCR de clinique)',
  ),
  DefinitionParametre(
    cle: ocrCleLangue,
    famille: 'ocr',
    type: TypeParametre.texte,
    defaut: ocrLangueDefaut,
    libelle: 'Langue de lecture',
    aide: 'Code de langue du moteur (« fra » pour le français).',
    source: 'Défaut : français (langue de travail de la clinique)',
    branche: true,
    appliquePar: 'Lot C (réglage OCR de clinique)',
  ),
  DefinitionParametre(
    cle: ocrCleDelai,
    famille: 'ocr',
    type: TypeParametre.entier,
    defaut: ocrDelaiDefautMs,
    libelle: 'Délai de lecture par page (millisecondes)',
    aide: 'Au-delà, la lecture de la page est arrêtée, puis se relance. Valeur d\'attente de 120 secondes : aucun document ne la fixe, à valider.',
    source: 'Proposition à valider : aucun document ne fixe ce délai',
    branche: true,
    appliquePar: 'Lot C (réglage OCR de clinique)',
  ),
  // Lot 5 (ADR-0007) : la sauvegarde hors site (relais web ou dossier distant) est un réglage de CLINIQUE posé à le poste mère, versionné par date, reçu des fileuls, JAMAIS envoyé à un téléphone
  // (`mobile: false`, famille réservée). Désactivée par défaut ; elle se règle à l'écran « Sauvegarde hors site » (droit, motif, refus nommés), pas au panneau générique.
  DefinitionParametre(
    cle: shCleActif,
    famille: 'horssite',
    type: TypeParametre.booleen,
    defaut: false,
    libelle: 'Copie hors site active',
    aide: 'Désactivée par défaut : l\'administrateur ou la Directrice Administrative l\'active à la main, une fois une destination choisie. Réglage de la clinique, posé à le poste mère.',
    source: 'Décision de la Direction (sections V et Z des décisions à valider)',
    branche: true,
    appliquePar: 'Lot 5 (sauvegarde hors site)',
  ),
  DefinitionParametre(
    cle: shCleDestinationMagasin,
    famille: 'horssite',
    type: TypeParametre.choix,
    choix: ['aucune', 'relais', 'dossier'],
    libellesChoix: {'aucune': 'Aucune', 'relais': 'Relais web', 'dossier': 'Dossier distant monté'},
    defaut: 'relais',
    libelle: 'Destination de la copie du magasin',
    aide: 'Relais web par défaut (proposition) : la copie de la base de la mère est petite (quelques Mo). Aucune : ce type de copie n\'est pas fait.',
    source: 'Proposition à valider (lot 5, section AA) : aucun document ne fixe cette valeur',
    branche: true,
    appliquePar: 'Lot 5 (sauvegarde hors site)',
  ),
  DefinitionParametre(
    cle: shCleDestinationFichiers,
    famille: 'horssite',
    type: TypeParametre.choix,
    choix: ['aucune', 'relais', 'dossier'],
    libellesChoix: {'aucune': 'Aucune', 'relais': 'Relais web', 'dossier': 'Dossier distant monté'},
    defaut: 'aucune',
    libelle: 'Destination de la copie des fichiers numérisés',
    aide: 'Aucune par défaut (proposition) : le volume des scans n\'est pas mesuré et l\'espace d\'un hébergement mutualisé est borné. À choisir par la Direction : relais web ou dossier distant monté.',
    source: 'Proposition à valider (lot 5, section AA) : aucun document ne fixe cette valeur',
    branche: true,
    appliquePar: 'Lot 5 (sauvegarde hors site)',
  ),
  DefinitionParametre(
    cle: shCleDossierMagasin,
    famille: 'horssite',
    type: TypeParametre.texte,
    defaut: '',
    libelle: 'Dossier distant du magasin',
    aide: 'Chemin complet d\'un dossier monté (partage réseau, disque d\'un autre site) ; vide : aucun. Sert si la destination est « dossier distant ». SFTP n\'est pas fait.',
    source: 'Proposition à valider (lot 5, section AA) : aucun document ne fixe cette valeur',
    branche: true,
    appliquePar: 'Lot 5 (sauvegarde hors site)',
  ),
  DefinitionParametre(
    cle: shCleDossierFichiers,
    famille: 'horssite',
    type: TypeParametre.texte,
    defaut: '',
    libelle: 'Dossier distant des fichiers',
    aide: 'Chemin complet d\'un dossier monté ; vide : aucun. Sert si la destination est « dossier distant ». SFTP n\'est pas fait.',
    source: 'Proposition à valider (lot 5, section AA) : aucun document ne fixe cette valeur',
    branche: true,
    appliquePar: 'Lot 5 (sauvegarde hors site)',
  ),
  DefinitionParametre(
    cle: shCleFrequence,
    famille: 'horssite',
    type: TypeParametre.entier,
    defaut: shFrequenceDefaut,
    libelle: 'Fréquence de la copie des fichiers (minutes)',
    aide: 'Entier de 15 à 1440. Une heure par défaut (décision de la Direction, section V) : incrémentale, peu coûteuse tant que rien ne change.',
    source: 'Décision de la Direction (DECISIONS-A-VALIDER, section V) : copie des fichiers toutes les heures',
    branche: true,
    appliquePar: 'Lot 5 (sauvegarde hors site)',
  ),
  DefinitionParametre(
    cle: shCleHeureControle,
    famille: 'horssite',
    type: TypeParametre.entier,
    defaut: shHeureControleDefaut,
    libelle: 'Heure du contrôle nocturne',
    aide: 'Entier de 0 à 23 (heure locale de la mère). Le contrôle nocturne copie le magasin et vérifie les copies hors site (décision du 13/11/2026, section V). 2 h par défaut.',
    source: 'Décision de la Direction (DECISIONS-A-VALIDER, section V) : contrôle chaque nuit ; l\'heure est une proposition',
    branche: true,
    appliquePar: 'Lot 5 (sauvegarde hors site)',
  ),
  DefinitionParametre(
    cle: shCleCopiesMagasin,
    famille: 'horssite',
    type: TypeParametre.entier,
    defaut: shCopiesMagasinDefaut,
    libelle: 'Copies du magasin gardées',
    aide: 'Entier de 2 à 60. Les plus anciennes sont archivées (restaurables), jamais supprimées tant que l\'espace le permet. 7 par défaut, comme la copie locale.',
    source: 'Proposition à valider (lot 5, section AA) : aucun document ne fixe cette valeur',
    branche: true,
    appliquePar: 'Lot 5 (sauvegarde hors site)',
  ),
  DefinitionParametre(
    cle: shCleCopiesFichiers,
    famille: 'horssite',
    type: TypeParametre.entier,
    defaut: shCopiesFichiersDefaut,
    libelle: 'Copies des fichiers gardées',
    aide: 'Entier de 2 à 60. Une copie des fichiers est un état complet (les blocs sont partagés entre copies). 14 par défaut.',
    source: 'Proposition à valider (lot 5, section AA) : aucun document ne fixe cette valeur',
    branche: true,
    appliquePar: 'Lot 5 (sauvegarde hors site)',
  ),
  DefinitionParametre(
    cle: shCleTailleBloc,
    famille: 'horssite',
    type: TypeParametre.entier,
    defaut: shTailleBlocDefaut,
    libelle: 'Taille d\'un bloc (octets)',
    aide: 'Entier de 65 536 à 4 194 304. 1 048 576 par défaut : sous la plus petite limite de requête PHP courante des hébergements mutualisés (non mesurée sur le vrai hébergement).',
    source: 'Proposition à valider (lot 5, section AA) : aucun document ne fixe cette valeur',
    branche: true,
    appliquePar: 'Lot 5 (sauvegarde hors site)',
  ),
  DefinitionParametre(
    cle: shCleBlocsControles,
    famille: 'horssite',
    type: TypeParametre.entier,
    defaut: shBlocsControlesDefaut,
    libelle: 'Blocs téléchargés et vérifiés chaque nuit',
    aide: 'Entier de 0 à 200. Chaque nuit, des blocs de la dernière copie sont téléchargés, déchiffrés et vérifiés de bout en bout (0 : seule la présence est contrôlée).',
    source: 'Proposition à valider (lot 5, section AA) : aucun document ne fixe cette valeur',
    branche: true,
    appliquePar: 'Lot 5 (sauvegarde hors site)',
  ),
  // Lot CLO (14/11/2026, PRD M12 clôture annuelle, réponses de la Direction du 11/11/2026 Q1 et Q2) : le CIRCUIT de la clôture annuelle est un réglage de BRANCHE posé à le poste mère, versionné par
  // date, reçu des fileuls, JAMAIS envoyé à un téléphone (`mobile: false`, RG-13). Chaque liste est un texte d'identifiants de rôle séparés par des virgules ; les défauts SEMÉS sont ceux de
  // la maquette (`D.REGLAGES_CLOTURE_SEMENCE`) : aucun nom de rôle n'est lu ailleurs que dans ce registre. Le droit de les régler est le geste réservé `regler_circuit_cloture` de la fiche RBAC
  // (administrateur et Directrice Administrative d'origine, proposition à valider), vérifié par `cpcControleReglageCircuit`.
  DefinitionParametre(
    cle: cpcCleDemarrer,
    famille: 'exercice',
    type: TypeParametre.texte,
    defaut: 'comptable,da,admin',
    libelle: cpcLibelleDemarrer,
    aide: 'Identifiants de rôle séparés par des virgules. Le droit d\'écrire sur l\'écran de la clôture reste exigé en plus.',
    source: 'Valeur d\'avant (liste écrite dans le moteur), reprise telle quelle',
    branche: true,
    appliquePar: 'Lot CLO C1 (circuit de clôture)',
  ),
  DefinitionParametre(
    cle: cpcCleInventaire,
    famille: 'exercice',
    type: TypeParametre.texte,
    defaut: 'comptable,admin',
    libelle: cpcLibelleInventaire,
    aide: 'Les rôles dont la saisie manuelle est acceptée dans un exercice en clôture ; les modules, eux, n\'y écrivent plus.',
    source: 'Valeur d\'avant (liste écrite dans le moteur), reprise telle quelle',
    branche: true,
    appliquePar: 'Lot CLO C1 (circuit de clôture)',
  ),
  DefinitionParametre(
    cle: cpcCleCloturer,
    famille: 'exercice',
    type: TypeParametre.texte,
    defaut: 'da,direction,admin,comptable',
    libelle: cpcLibelleCloturer,
    aide: 'Jamais la personne qui a démarré la clôture : signer n\'est pas saisir.',
    source: 'Réponse de la Direction (Q2) : la Directrice Administrative, la Direction, l\'administrateur ou le comptable',
    branche: true,
    appliquePar: 'Lot CLO C1 (circuit de clôture)',
  ),
  DefinitionParametre(
    cle: cpcCleRouvrir,
    famille: 'exercice',
    type: TypeParametre.texte,
    defaut: 'comptable,admin',
    libelle: cpcLibelleRouvrir,
    aide: 'Avec un motif d\'au moins dix caractères (contre-passation des pièces de clôture).',
    source: 'Valeur d\'avant (liste écrite dans le moteur), reprise telle quelle',
    branche: true,
    appliquePar: 'Lot CLO C1 (circuit de clôture)',
  ),
  DefinitionParametre(
    cle: cpcCleMoisOuverture,
    famille: 'exercice',
    type: TypeParametre.entier,
    defaut: 12,
    libelle: cpcLibelleMoisOuverture,
    aide: 'Entier de 1 à 12. À partir de ce mois, l\'exercice de l\'année suivante est ouvert aussi ; aucune pièce n\'est écrite.',
    source: 'Texte de spécification de la Direction : l\'exercice N+1 s\'ouvre en décembre',
    branche: true,
    appliquePar: 'Lot CLO C4 (ouverture des exercices)',
  ),
  DefinitionParametre(
    cle: cpcCleDelaiPostes,
    famille: 'exercice',
    type: TypeParametre.entier,
    defaut: 24,
    libelle: cpcLibelleDelaiPostes,
    aide: 'Entier d\'au moins 1. Avant « Démarrer la clôture », un poste sans contact depuis ce délai est signalé « état inconnu » (avertissement non bloquant).',
    source: 'Texte de spécification de la Direction : état inconnu au-delà de 24 heures',
    branche: true,
    appliquePar: 'Lot CLO-2 C5 (postes appairés)',
  ),
  // Lot CONT (14/11/2026) : une décision de validation prise sur un fileul attend la mère (qui n'est que l'applicateur mécanique). Passé ce délai, le validateur et l'administrateur sont ALERTÉS
  // (jamais bloqués, jamais validation d'office). Réglage de clinique posé à la mère, jamais vers un téléphone (famille `securite`, fermée au téléphone). Défaut semé : proposition à valider.
  DefinitionParametre(
    cle: valCleDelaiAlerteHeures,
    famille: 'securite',
    type: TypeParametre.entier,
    defaut: valDelaiAlerteDefautHeures,
    libelle: 'Délai d\'alerte d\'une décision en attente de la mère (heures)',
    aide: 'Entier d\'au moins 1. Au-delà, une alerte (jamais un blocage, jamais une validation d\'office) est adressée au profil qui valide et à l\'administrateur. Défaut semé : 4 heures (Direction, 16/11/2026).',
    source: 'Direction, 16/11/2026 : 4 heures ; remplace la proposition de 24 heures',
    branche: true,
    appliquePar: 'Lot CONT (continuité des validations)',
  ),
  // Lot EXP (16/11/2026) : la limite de lignes par export d'un tableau (classeur .xlsx, CSV, impression). Réglage de clinique posé à la mère, jamais vers un téléphone
  // (famille `securite`) : au-delà, la sortie est refusée nommée, jamais tronquée. Défaut semé : valeur d'ATTENTE mesurée sur la plus grande table du jeu de démonstration.
  DefinitionParametre(
    cle: tabCleLimiteLignes,
    famille: 'securite',
    type: TypeParametre.entier,
    defaut: tabLimiteDefaut,
    libelle: 'Lignes au plus par export d\'un tableau',
    aide: 'Entier de 1 à 100 000. Au-delà, l\'export ou l\'impression d\'un tableau est refusé en le disant (jamais un fichier tronqué) ; le geste : affiner le filtre ou cocher moins de lignes. Valeur d\'attente : 2 000.',
    source: 'Proposition à valider : la Direction n\'a fixé aucune valeur (section AH, point 40) ; 2 000 laisse sortir la plus grande table du jeu de démonstration (planning, 1 394 lignes)',
    branche: true,
    appliquePar: 'Lot EXP (sortie des tableaux)',
  ),
  // Parité CBG (29/11/2026) : la SUPPRESSION DÉFINITIVE d'une fiche archivée (onglet « Archivés », administrateur, motif, sauvegarde chiffrée) est portée mais DÉSACTIVÉE : la Direction de CNT ne l'a
  // pas accordée (RG-14 : archivage seul). Réglage de clinique posé à la mère, jamais vers un téléphone. Défaut semé : `non`.
  DefinitionParametre(
    cle: cleSuppressionDefinitive,
    famille: 'securite',
    type: TypeParametre.choix,
    choix: ['non', 'oui'],
    libellesChoix: {'non': 'Désactivée : l’archivage reste la seule voie', 'oui': 'Accordée : l’administrateur supprime définitivement une fiche archivée, avec motif'},
    defaut: 'non',
    libelle: 'Suppression définitive d’une fiche archivée',
    aide: 'Désactivée par défaut. Accordée, l’onglet « Archivés » des registres propose « Suppression définitive » à l’administrateur (geste réservé « Administrer le système »), avec un motif obligatoire, une sauvegarde chiffrée relue avant et un refus nommé si la fiche est encore utilisée. Irréversible.',
    source: 'Décision de la Direction de CBG (29/11/2026), à valider par la Direction de CNT : désactivée tant qu’elle ne l’a pas accordée',
    branche: true,
    appliquePar: 'Suppression définitive (onglets Archivés)',
  ),
  // Parité CBG (29/11/2026) : « Imprimer la sélection » peut produire UNE PIÈCE COMPLÈTE PAR LIGNE cochée (chacune sur sa page) ; au-delà de cette limite d'états l'impression est refusée nommée.
  // Réglage de clinique posé à la mère, jamais vers un téléphone. Défaut semé : valeur d'ATTENTE, proposition à valider (la Direction n'a fixé aucune valeur).
  DefinitionParametre(
    cle: tabCleLimiteEtats,
    famille: 'securite',
    type: TypeParametre.entier,
    defaut: tabLimiteEtatsDefaut,
    libelle: 'États au plus imprimés d’un coup (une pièce par ligne cochée)',
    aide: 'Entier de 1 à 100 000. Quand « Imprimer la sélection » produit une pièce complète par ligne cochée, au-delà de ce nombre l’impression est refusée en le disant ; le tableau unique n’est pas concerné. Valeur d’attente : 100.',
    source: 'Proposition à valider (parité SIGH-CBG, 29/11/2026) : la Direction de CNT n’a fixé aucune valeur ; 100 est la valeur d’attente de SIGH-CBG',
    branche: true,
    appliquePar: 'Sortie des tableaux (impression de la sélection, une pièce par page)',
  ),
  // Lot TARIF-FIX-2 (16/11/2026, Direction, section AL point 2) : une pièce qui porte une ligne SANS PRIX s'encaisse-t-elle pour le reste ? Par défaut non (la pièce
  // entière attend le prix). Réglage de clinique posé à la mère, jamais vers un téléphone. Défaut semé : proposition à valider (section AM).
  DefinitionParametre(
    cle: cleEncaissementPartielSansPrix,
    famille: 'caisse',
    type: TypeParametre.choix,
    choix: ['non', 'oui'],
    libellesChoix: {'non': 'La pièce entière attend le prix (rien ne s’encaisse)', 'oui': 'Le reste de la pièce s’encaisse (la ligne sans prix attend)'},
    defaut: 'non',
    libelle: 'Encaisser le reste d’une pièce en attente de prix',
    aide: 'Une ligne sans prix (prix à valoriser, prix à définir) ne s’encaisse jamais. Par défaut la pièce entière attend le prix ; « oui » permet d’encaisser les autres lignes. Proposition à valider : non.',
    source: 'Proposition à valider : la Direction a dit « par défaut la pièce attend le prix » (section AL, point 2)',
    branche: true,
    appliquePar: 'Lot TARIF-FIX-2 (prescrire toujours, bloquer seulement l’encaissement)',
  ),
  // Lot PARAM-CLINIQUE (16/11/2026, décisions 10 et 14) : le préavis de péremption (RG-05) et les deux bornes de la balance âgée. Famille `clinique` (réglage de BRANCHE : posé à la mère,
  // jamais vers un téléphone), réglée à l'écran « Règles métier versionnées » (geste réservé, bornes, motif, refus nommés), pas au panneau générique.
  ...pcDefinitions,
  // Lot SESS-CAISSE : les reglages de la caisse par sessions (sessions obligatoires, fond fixe, seuils d'ecart et de liquidite, comptes, tiroirs).
  ...caisseSessionDefinitions,
  // Lot SAT (16/11/2026, ADR-0009) : la satisfaction en ligne (réglage d'ouverture, désactivé par défaut) et ses points de collecte.
  ...qualDefinitionsEnLigne,
  // Parité CBG : les bornes de plausibilité de saisie du téléphone, liste blanche mobile.
  ...mobDefinitionsBornes(),
];

/// Le libellé d'une famille de paramètres, pour les onglets de l'écran des paramètres. Une famille absente de la table s'affiche sous son identifiant.
final Map<String, String> libellesFamillesParametres = {
  ...libellesFamillesListes,
  'mecef': 'MECeF',
  'bareme_aib': 'AIB',
  'planning': 'Planning et présences',
  'paie': 'Paie',
  'securite': 'Sécurité',
  'affichage': 'Affichage',
  'ocr': 'Lecture des scans (OCR)',
  'horssite': 'Sauvegarde hors site',
  'sms': 'Envois automatiques de SMS',
  'assistant': 'Assistant',
  'exercice': 'Clôture annuelle',
  'caisse': 'Caisse',
  'clinique': 'Paramètres de clinique',
  'stock': 'Stock et pharmacie',
  'laboratoire': 'Laboratoire et banque de sang',
  'satisfaction': 'Satisfaction en ligne',
  'mere': 'Poste mère et appairage',
  'mobile': 'Téléphone : bornes de saisie',
  'imagerie': 'Imagerie médicale',
  'specialites': 'Spécialités et médecine du travail',
  'listes_m2': 'Listes de référence : consultations',
  'hospitalisation': 'Hospitalisation et soins',
  'listes_m1': 'Listes de référence : patients',
  'numerisation': 'Numérisation des dossiers papier',
};

/// La définition d'une clé, ou `null`.
DefinitionParametre? definitionDeParametre(String cle) {
  for (final d in definitionsParametres) {
    if (d.cle == cle) return d;
  }
  return null;
}
