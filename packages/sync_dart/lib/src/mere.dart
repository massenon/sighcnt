/// LE POSTE MÈRE — service de synchronisation (spec §1-§10). Port Dart du banc `packages/sync/banc/mere.js` :
/// mêmes routes, mêmes refus nommés, mêmes familles de fusion. Le dépôt est SQLite ou PostgreSQL (`Depot`) : la cible
/// est « le PostgreSQL du serveur local » (`--db=postgres://…`). Aucune règle n'est inventée ici : le banc est l'exécutable
/// de référence. Toute opération sur le dépôt passe par le `Verrou` : une seule connexion, une seule opération à la fois.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:sigh_domaine/sigh_domaine.dart'
    show
        CodeMaj,
        anneeCreationDossier,
        codePatient,
        lireCodePatient,
        reCodePatient,
        PlageNumeros,
        rattacherPlagesAnciennes,
        refusChevauchementPlage,
        debutProchainePlage,
        IdentiteClinique,
        cfbEstFicheDuJeuConservee,
        cfbFichesDuJeuConservees,
        cfbMotifArchivageJeuDemo,
        mrbCleFenetreReinit,
        mereCleDelaiSauvegardeQuotidienne,
        pcCleMajAgeCopie,
        pcCleMajEcartVersion,
        pcCleMajRetourArriere,
        pcResoudreFiches,
        ReglagesMaj,
        formatDonneesCourant,
        hosCollectionsFusion,
        hosDecider,
        hosRefusDroit,
        champRoleAuteur,
        DroitsGestes,
        jugerEcartVersion,
        MatriceDroits,
        Parametres,
        RefusMobile,
        cfbEssentielles,
        collectionsFiscalesJamaisMobile,
        paCollectionsConfiguration,
        collectionsAchatsJamaisMobile,
        collectionsAchatsSynchronisees,
        collectionsGestionJamaisMobile,
        collectionsIdentiteJamaisMobile,
        collectionsGestionSynchronisees,
        collectionsVersementsConfiguration,
        collectionsSessionsConfiguration,
        refusRejeuVersement,
        refusEcritureFicheAide,
        refusRejeuPointage,
        refusRejeuSessionCloturee,
        colMouvementsCaisse,
        pointagesDuVersement,
        qualCollectionsJamaisMobile,
        cpcRefusRejeuBudget,
        cpcRefusRejeuPiece,
        idCollectionOptions,
        referenceCommandeDefinitive,
        numeroSessionDefinitif,
        Numerotation,
        refusRejeuNumeroSession,
        refusRejeuFactureTiers,
        refusRejeuReferenceCommande,
        refusRejeuValidationCommande,
        mobMotifFonctionNonHabilitee,
        mobPeutPrescrire,
        mobRefusAffectation,
        mobProfilDirection,
        valCollectionDemandes,
        gesteValiderADistance,
        gesteConsulterTableauMobile,
        decisionSigneeDeposeeControler,
        decisionSigneeNormaliserDepot,
        decisionRefusPublicationSuspendue,
        mobGenresService,
        mobRefusPublicationSuspendue,
        mobRefusServiceNonAffecte,
        mobDepotServiceControler,
        mobDepotServiceNormaliser,
        mobPeutExecuterService,
        mobRefusFonctionPiece,
        parCollectionParametres,
        parCollectionUsages,
        smsGesteRegler,
        valCollectionValidations,
        appEvtPremiereConnexion,
        uaCollectionComptes,
        uaCollectionEmpreintes,
        UaFicheCompte,
        uaComptesDuPoste,
        uaRefusEmpreinteDuPoste,
        appEvtCodeEmis,
        appEvtCodeAnnule,
        appEvtCodeModifie,
        appEvtCodeRetire,
        appEvtCodeExpire,
        appEvtAppareilAppaire,
        appEvtAppareilModifie,
        appEvtAppareilRevoque,
        appEvtEchec,
        appLibelleEvenement,
        appRefusMotif,
        appRefusValidite,
        cleValiditeCodeAppairage,
        appairageSansExpirationSecondes,
        seuilEntierA;

import 'commun.dart';
import 'console_exploitation.dart';
import 'reglages_mere.dart' show seuilMere;
import 'demande_acces.dart';
import 'depot.dart';
import 'pont.dart';
import 'fichiers_mere.dart';
import 'horssite_mere.dart';
import 'sms_mere.dart';
import 'synchro_sante.dart';
import 'satisfaction_mere.dart';
import 'sauvegarde_horssite.dart' show ErreurSauvegarde;
import 'pont_pair.dart';
import 'stockage_fichiers.dart';
import 'supervision.dart';

part 'mere_relais.dart';

/// Une famille par collection (PRD §8) : A fiche descriptive · B journal · C pièce émise · D agrégat à invariant ·
/// R référentiel (la mère seule écrit).
final familles = <String, String>{
  ...familleDeBase,
  // La CONFIGURATION de la clinique (PRD-POSTE-premiere-installation) : référentiels, droits, comptes. Famille R : la mère seule écrit, les postes fileuls la reprennent.
  for (final n in collectionsConfigurationPoste) n: 'R',
  // L0 : les paramètres versionnés par date (une fiche = une version immuable, la mère seule écrit) et leurs usages par les pièces (ajout seul, écrits par les postes).
  parCollectionParametres: 'R',
  parCollectionUsages: 'B',
  // Les validations écrites des artefacts du code (lot V) : le publicateur du poste mère les pousse avec la configuration, donc la mère DOIT les connaître. Sans cette
  // ligne, la première fiche refusée (`collection_inconnue`) arrêtait la publication (`pousser` s'interrompt à la première erreur) et rien de ce qui suit, prix compris,
  // n'atteignait les fileuls (lot T6).
  valCollectionValidations: 'R',
  // Lot IDENT : les OPTIONS D'IMPRESSION de la clinique (logo de part et d'autre, filigrane) voyagent comme l'identité (la mère seule écrit, les postes reçoivent). Avant ce lot elles vivaient
  // dans `reglages`, que la mère ne diffuse pas : posées sur un poste, elles y restaient.
  idCollectionOptions: 'R',
};
const familleDeBase = <String, String>{
  'patients': 'A', 'rendezvous': 'A',
  // Lot CLO-2 (C5) : le statut des exercices (identité commune `EXO-<année>`) : fiche descriptive, champ à champ.
  'exercices': 'A',
  // L'ACTIVITÉ que le pont du poste synchronise (E2130) : des fiches descriptives, sans invariant entre fiches. Factures, stock, écritures et lits en restent
  // exclus tant que leurs règles de fusion (numérotation, RG-03, unicité du lit) ne sont pas posées.
  'releves': 'A', 'observations': 'A', 'visites': 'A', 'appels': 'A', 'consultations': 'A', 'dossiersConsultation': 'A', 'antecedents': 'A',
  // Les hachés des mots de passe : écrits par le poste où l'agent change son mot de passe, dans les DEUX sens (E2131).
  'identifiants': 'A',
  // Les pièces et les compteurs que le pont fusionne par des règles PROPRES à chaque famille (E2140 à E2146) : voir `fusion_activite.dart` du poste.
  'avoirs': 'A', 'ecritures': 'A', 'mouvements': 'A', 'lots': 'A', 'admissions': 'A',
  // Les VARIATIONS de stock (une fiche par variation, jamais modifiée) : le stock se reconstitue par addition.
  'deltasCompteurs': 'A',
  // Un battement par poste : de quoi compter les postes d'une clinique.
  'postesClinique': 'A',
  'constantes': 'B', 'notes': 'B',
  'cpn': 'B', 'cpon': 'B', 'surveillances': 'B', 'orientations': 'B', // suite du mobile (E1650 à E1660)
  'factures': 'C', 'prescriptions': 'C',
  'stock': 'D',
  'tarifs': 'R', 'chambres': 'R', 'produits': 'R', 'transcriptions': 'B',
  // Lot T6 (PRD-TARIFS) : le référentiel de prix unique. `tarifs` (l'identité d'une prestation) est déjà R ; `versionsTarif` (une fiche immuable par version) l'est aussi : la
  // mère seule écrit, un fileul reçoit. Les DEMANDES de prix d'un fileul (proposition, décision, retrait) sont des fiches descriptives que le fileul dépose et que la mère
  // complète du verdict : famille A, champ à champ, dans les deux sens.
  'versionsTarif': 'R', 'propositionsTarif': 'A',
  // Parité CBG : les versions importées de la liasse déposée et du classeur de baseline (la mère seule écrit, un fileul reçoit, jamais vers un téléphone).
  'documentsFiscaux': 'R',
  // Lot numérotation (parité CBG, 29/11/2026) : les versions datées des séries de numérotation (la mère seule écrit, un fileul les reçoit : une version ne s'applique qu'aux pièces à venir).
  'seriesNumerotation': 'R',
  // Parité CBG (décision AC du 23/11/2026) : l'instantané daté du stock, une fiche par jour qui ne se réécrit jamais : la mère seule l'écrit, un fileul le reçoit (famille B, ajout seul).
  'instantanesStock': 'B',
  // Lot IMP-C : la demande d'import d'un fileul (A : le fileul dépose, la mère complète du verdict, champ à champ dans les deux sens).
  'demandesImport': 'A',
  // Lot CONT : la DÉCISION de validation d'un référentiel prise sur un fileul (signée : qui, quand, motif). Le fileul la dépose, la mère l'applique MÉCANIQUEMENT (mêmes contrôles sous le rôle
  // de l'auteur) et complète du verdict sur la même fiche, champ à champ dans les deux sens. Jamais vers un téléphone (RG-13).
  'demandesValidation': 'A',
  // Lot IDENT : la DEMANDE d'identité d'un fileul habilité (version datée de l'identité légale et/ou options d'impression, signée). Le fileul la dépose, la mère revérifie le droit de la fiche RBAC
  // sous le rôle de l'auteur, ajoute la version et complète du verdict sur la même fiche, champ à champ dans les deux sens. Jamais vers un téléphone (RG-13).
  'demandesIdentite': 'A',
  // Lot MECEF-CAISSE : la DEMANDE de réglage MECeF (mode, imprimante) d'un fileul habilité, signée. Le fileul la dépose, la mère revérifie le geste réservé sous le rôle de l'auteur, pose le réglage
  // (registre des paramètres, qui descend aux fileuls) et complète du verdict sur la même fiche. Jamais vers un téléphone (RG-13).
  'demandesMecef': 'A',
  // Lot D5 : les METADONNÉES des fichiers numérisés voyagent par le journal comme toute fiche (le binaire voyage à part, par empreinte, `fichiers_mere.dart`). Le courrier et le
  // document du patient portent `fichier` ; le registre `fichiers` est une fiche par empreinte, AJOUT SEUL (famille B).
  'courriers': 'A', 'documentsPatient': 'A', 'fichiers': 'B',
  // Lot OCR-prep : une lecture OCR est une version immuable du texte d'un fichier (famille B : ajout seul, identité commune).
  'lecturesOcr': 'B',
  // Lot SYNC-CFG (décision 26) : budgets, immobilisations et couvertures d'assurance, écrits à n'importe quel poste. Famille A (champ à champ) : une couverture se CLÔT sur sa propre
  // fiche quand la suivante prend effet, un budget se corrige, un bien se cède ; l'identité est commune par le contenu (`identiteSyncGestion`). Jamais vers un téléphone (RG-13).
  'budgets': 'A', 'immobilisations': 'A', 'couverturesAssurance': 'A',
  // Lot SAT (ADR-0009) : les réponses de satisfaction (ouvertes par la mère, ajout seul, identité `REPW-<id>` ou posée au guichet) et les liens de collecte (un lien se révoque : fiche descriptive). Jamais vers un téléphone.
  'reponsesEnquetes': 'B', 'jetonsEnquete': 'A',
  // Lot PLAN-INDIV : le planning personnalisé d'un agent (une version datée figée par fiche, identité commune par le contenu). Jamais vers un téléphone (RG-13).
  'planningsPersonnalises': 'A',
  // Lot PTA : le plan annuel de travail et son adoption (famille A, identité par le contenu, jamais vers un téléphone). Les référentiels du plan et le réglage des signataires sont de la
  // configuration de la mère : ils voyagent par le canal de configuration (`cfbEssentielles`), non par cette table.
  'planAnnuel': 'A', 'adoptionsPlan': 'A',
  // Lot TIERS : la facture à un tiers payeur, ses avoirs, règlements et lettrages (famille A, identité par le contenu, jamais vers un téléphone). Une pièce émise ne se réécrit jamais au rejeu.
  'tiersPayeurs': 'A', 'facturesTiers': 'A', 'avoirsTiers': 'A', 'reglementsTiers': 'A', 'lettragesTiers': 'A',
  // Lot PAIE-V : le versement de caisse d'une pièce (famille A, identité par le contenu, jamais vers un téléphone). La mère refuse au rejeu un versement qui ferait dépasser le dû.
  'versementsCaisse': 'A',
  // Lot SESS-CAISSE (PRD EX-24) : la session de caisse (UN poste la tient), son journal de mouvements (remboursements, alimentations, trop-perçus, régularisations) et ses bons de retour voyagent
  // (famille A, identité par le contenu, jamais vers un téléphone). La mère refuse au rejeu un encaissement daté après la clôture de sa session (`refusRejeuSessionCloturee`).
  'sessionsCaisse': 'A', 'mouvementsCaisse': 'A', 'bonsRetour': 'A',
  // Lot PAIE-V2 (point 12) : le pointage mobile money (rapprochement par la référence), une fiche signée par version, famille A, identité par le contenu, jamais vers un téléphone. La mère refait le contrôle au rejeu.
  'pointagesMobileMoney': 'A',
  // Lot CMD (AQ point 1) : la commande de stock gros voyage. Famille A, identité commune par le contenu (`identiteSyncCommande`), référence provisoire par poste que la mère remplace par le rang
  // définitif à l'adoption, validation seulement par décision signée appliquée à la mère. Jamais vers un téléphone (RG-13).
  'commandes': 'A',
  // Parité CBG : les versions de modèles de rapports (une fiche figée par version) et les fiches d'aide de l'assistant (la VALIDATION ne s'écrit qu'à la mère, `refusEcritureFicheAide`). Famille A, identité
  // par le contenu (`identiteSyncGestion`), jamais vers un téléphone.
  'modelesRapports': 'A', 'fichesAide': 'A',
  // La programmation du bloc (portage de SIGH-CBG) : salles, interventions, consentements signés et textes de consentement. Famille A, identifiants préfixés du poste, jamais vers un téléphone
  // (`collectionsBlocJamaisMobile`, donnée médicale nominative, RG-13).
  'sallesBloc': 'A', 'interventionsBloc': 'A', 'consentementsBloc': 'A', 'textesConsentementBloc': 'A',
  // L'HOSPITALISATION QUI VOYAGE DES FILEULS (portage de SIGH-CBG) : la feuille de soins, les ordres médicaux (`taches` de type `acte`) et les administrations sont des fiches complétées par plusieurs
  // postes, mais NON fusionnées « dernier geste gagne » : la mère applique les règles du domaine à chaque écriture (`hosDecider` : un acte fait ne se défait jamais, double administration nommée, version la
  // plus récente d'un ordre avec historique, annulation qui l'emporte, droit relu dans sa matrice). `prescriptions` (famille C) reçoit aussi celles des postes (`origine` différente de `mobile`).
  // Jamais vers un téléphone brut (`collectionsHospitalisationJamaisMobile`) : le téléphone ne reçoit que la vue « Mon service » établie par la mère.
  'soins': 'A', 'taches': 'A', 'administrations': 'A',
};
const essentielles = {'tarifs', 'versionsTarif', 'chambres'};

/// Les collections de CONFIGURATION que la mère diffuse aux POSTES : les essentielles du paramétrage plus les comptes. Les noms viennent du domaine (la même
/// liste que le vidage des jeux de test conserve), jamais recopiés ici. Le poste en choisit l'usage ; la mère ne fait que les accepter et les journaliser.
final Set<String> collectionsConfigurationPoste = {...cfbEssentielles, 'utilisateurs', ...paCollectionsConfiguration, ...collectionsVersementsConfiguration, ...collectionsSessionsConfiguration}
    .difference({'rolesBase', 'modulesManifeste', 'reglages', 'audit'})
    .difference(familleDeBase.keys.toSet());

/// Ce qu'un MOBILE ne reçoit JAMAIS : les hachés des mots de passe (`identifiants`). Le téléphone reçoit toute la configuration de la clinique (référentiels,
/// droits, modules, comptes sans secret : Direction, 03/11/2026) mais il ne vérifie pas les mots de passe du poste, il a son code PIN ; un téléphone perdu ne
/// doit pas emporter les empreintes de tous les comptes (RG-13). La rémunération du personnel n'est publiée à personne.
final Set<String> collectionsPosteSeulement = {'identifiants'};

/// Le PRIX ne part JAMAIS vers un téléphone (lot T6, RG-13) : ni le référentiel (`tarifs`, `versionsTarif`), ni les demandes d'un fileul (`propositionsTarif`) avec leurs
/// refus et leurs motifs. Aucun lecteur de prix n'existe à `apps/mobile` ; l'exclusion est posée ici, au chemin de lecture du mobile, comme celle des hachés.
const Set<String> collectionsPrixJamaisMobile = {'tarifs', 'versionsTarif', 'propositionsTarif'};

/// La PROGRAMMATION DU BLOC ne part jamais vers un téléphone : donnée médicale nominative (RG-13), aucun écran du mobile ne la lit.
const Set<String> collectionsBlocJamaisMobile = {'sallesBloc', 'interventionsBloc', 'consentementsBloc', 'textesConsentementBloc'};

/// L'hospitalisation des postes : soins, ordres, administrations (donnée médicale nominative, RG-13) ne partent JAMAIS brutes vers un téléphone ; il reçoit la vue « Mon service » de son service.
/// Les prescriptions des POSTES non plus : le téléphone ne voit que les pièces qu'un téléphone a créées (`sqlPrescriptionsDesMobilesSeules`).
const Set<String> collectionsHospitalisationJamaisMobile = {'soins', 'taches', 'administrations'};

/// La lecture d'un mobile ne montre, parmi les prescriptions, que celles créées par un APPAREIL MOBILE (l'auteur est l'appareil de l'opération `creer`, jamais un champ de la fiche).
const String sqlPrescriptionsDesMobilesSeules = " AND NOT (collection='prescriptions' AND fiche NOT IN (SELECT o.fiche FROM operations o JOIN appareils a ON a.uuid=o.appareil WHERE o.collection='prescriptions' AND o.type='creer' AND a.role='mobile'))";

/// Les DEMANDES D'IMPORT d'un fileul portent les lignes d'un fichier (patients, personnel, prix, soldes) puis un verdict nommé : jamais vers un téléphone (lot IMP-C, RG-13).
const Set<String> collectionsImportJamaisMobile = {'demandesImport'};

/// Les DÉCISIONS DE VALIDATION d'un fileul (qui a décidé, de quoi, avec quel motif, verdict de la mère) ne vont JAMAIS vers un téléphone (lot CONT, RG-13).
const Set<String> collectionsValidationJamaisMobile = {'demandesValidation'};

/// Parité CBG (décision AC du 23/11/2026) : l'instantané daté du stock est volumineux et aucun écran du téléphone ne le lit : il ne part JAMAIS vers un téléphone.
const Set<String> collectionsInstantanesJamaisMobile = {'instantanesStock'};

/// Les FICHIERS NUMÉRISÉS ne vont JAMAIS vers un téléphone (lot D5, RG-13) : ni le binaire (les routes `/fichiers/*` refusent tout appareil mobile), ni les fiches qui le portent
/// (courriers, documents du patient, y compris les pièces de zone 1 : pièce d'identité, carte d'assurance), ni le registre par empreinte et son texte indexé. Aucun écran du
/// téléphone ne les lit ; un téléphone perdu n'emporte ni scan ni texte de scan.
const Set<String> collectionsFichiersJamaisMobile = {'courriers', 'documentsPatient', 'fichiers', 'lecturesOcr'};

// Lot SYNC-CFG : budgets, immobilisations et couvertures d'assurance ne vont JAMAIS vers un téléphone (RG-13) : `collectionsGestionJamaisMobile`, lue du domaine.

const _clinique = IdentiteClinique.confirmationReinit;
const _deriveMaxMs = 2 * 60 * 1000;
const autorise = <String, Set<String>>{
  'reception': {'patients', 'rendezvous', 'constantes', 'orientations'},
  'soignant': {'patients', 'constantes', 'notes', 'rendezvous', 'prescriptions', 'cpn', 'cpon', 'surveillances', 'demandesValidation'},
  // « Mon service » (parité CBG) : le soignant dépose « Fait » et « Administrer » en dépôts SIGNÉS dans `demandesValidation` (genres `service_*` seulement : `refusDepotServiceMobile`).
  // Le téléphone de la Direction (parité CBG, 29/11/2026) CONSULTE ; la seule chose qu'il dépose est une DÉCISION SIGNÉE de validation (collection `demandesValidation`, genre `referentiel_signe`)
  // que la mère contrôle à l'arrivée (`refusDecisionMobile`) puis applique mécaniquement, comme la décision d'un fileul (lot CONT).
  mobProfilDirection: <String>{'demandesValidation'},
};

/// La prescription d'un mobile est une pièce ÉMISE : la mère REFAIT le contrôle d'habilitation (un bouton absent sur le téléphone ne protège rien).
/// La règle est celle du domaine (`PR.peutPrescrire` de la maquette, vecteurs de `mobile.json`), jamais recopiée ici. La fonction est celle que la
/// mère a FIXÉE à l'appairage et relue dans sa table des appareils (E1600) : le téléphone ne la déclare plus.
Map<String, Object?>? refusPrescriptionMobile(Map op, Appareil app) {
  final champs = ((op['champs'] ?? {}) as Map).cast<String, Object?>();
  final fonction = app.fonction ?? '';
  final nature = '${champs['nature'] ?? ''}';
  if (mobPeutPrescrire(fonction, nature)) return null;
  return {
    'id': op['id'], 'statut': 'refusee', 'code': 'droit_refuse',
    'motif': mobMotifFonctionNonHabilitee(fonction, nature),
    'geste': 'Demander la prescription à un médecin',
  };
}

/// Le contrôle de la fonction écrite sur une note ou une prescription d'un mobile soignant : refus nommé ou `null`.
Map<String, Object?>? refusFonctionMobile(Map op, Appareil app) {
  final champs = ((op['champs'] ?? {}) as Map).cast<String, Object?>();
  final r = mobRefusFonctionPiece(fixee: app.fonction, declaree: champs['fonction'] == null ? '' : '${champs['fonction']}');
  return r == null ? null : refusDe('${op['id']}', r);
}

Map<String, Object?> refusDe(String id, RefusMobile r) => {'id': id, 'statut': 'refusee', 'code': r.code, 'motif': r.motif, 'geste': r.geste};

const _ddl = '''
  CREATE TABLE IF NOT EXISTS meta (k TEXT PRIMARY KEY, v TEXT);
  CREATE TABLE IF NOT EXISTS operations (seq {AUTO}, id TEXT UNIQUE, appareil TEXT, epoch BIGINT, hlc BIGINT, collection TEXT, fiche TEXT, type TEXT, champs TEXT, famille TEXT);
  CREATE TABLE IF NOT EXISTS resultats (id TEXT PRIMARY KEY, corps TEXT);
  CREATE TABLE IF NOT EXISTS fiches (collection TEXT, id TEXT, data TEXT, fieldseq TEXT, archive INTEGER, PRIMARY KEY (collection, id));
  CREATE TABLE IF NOT EXISTS appareils (uuid TEXT PRIMARY KEY, etiquette TEXT, role TEXT, etat TEXT, jeton_hash TEXT, jeton_expire BIGINT,
    renouv_hash TEXT, dernier_contact BIGINT, dernier_seq BIGINT DEFAULT 0, derive_ms BIGINT DEFAULT 0, profil TEXT, fonction TEXT);
  CREATE TABLE IF NOT EXISTS codes (code TEXT PRIMARY KEY, etiquette TEXT, role TEXT, expire BIGINT, utilise INTEGER DEFAULT 0, profil TEXT, fonction TEXT);
  CREATE TABLE IF NOT EXISTS conflits (id {AUTO}, collection TEXT, fiche TEXT, champ TEXT, a TEXT, b TEXT, appareil TEXT, etat TEXT DEFAULT 'ouvert', decision TEXT);
  CREATE TABLE IF NOT EXISTS plages (appareil TEXT, nom TEXT, debut BIGINT, fin BIGINT);
  CREATE TABLE IF NOT EXISTS baux (appareil TEXT, article TEXT, reste BIGINT, PRIMARY KEY (appareil, article));
  CREATE TABLE IF NOT EXISTS pair_ops (id TEXT PRIMARY KEY, json TEXT, seq BIGINT);
  CREATE TABLE IF NOT EXISTS pair_curseurs (appareil TEXT PRIMARY KEY, n BIGINT);
  CREATE TABLE IF NOT EXISTS pair_sortie (n BIGINT PRIMARY KEY, enveloppe TEXT, depose INTEGER DEFAULT 0);
  CREATE TABLE IF NOT EXISTS acks (marque TEXT, appareil TEXT, PRIMARY KEY (marque, appareil));
  CREATE TABLE IF NOT EXISTS portee (appareil TEXT, collection TEXT, fiche TEXT, PRIMARY KEY (appareil, collection, fiche));
  CREATE TABLE IF NOT EXISTS sortie (appareil TEXT, n BIGINT, charge TEXT, depose INTEGER DEFAULT 0, PRIMARY KEY (appareil, n));
  CREATE TABLE IF NOT EXISTS evenements (id {AUTO}, quand BIGINT, niveau TEXT, source TEXT, message TEXT);
  CREATE TABLE IF NOT EXISTS appairage_journal (id {AUTO}, quand BIGINT, type TEXT, ref TEXT, appareil TEXT, etiquette TEXT, role TEXT, utilisateur TEXT, utilisateur_libelle TEXT,
    profil TEXT, par TEXT, motif TEXT, motif_code TEXT)
''';

/// MIGRATION DES SÉRIES DE CODES DE DOSSIER (séries annuelles, parité SIGH-CBG E3830, 29/11/2026). Avant elle, la mère tenait UN compteur (`next_patient`, parti de [rangInitialSeriePatients])
/// et ses plages ne portaient pas d'année : tous les codes qu'elle attribuait étaient de l'année en cours au moment de la mise à jour. À la première ouverture, ce compteur devient celui de
/// l'année courante et les plages sans année lui sont rattachées. Une base neuve ouvre sa série de l'année à [rangInitialSeriePatients], comme avant (les codes des postes non rattachés restent
/// ainsi au-dessous) ; les années suivantes repartent à 1. Limite : une mère mise à jour APRÈS le changement d'année rattacherait ses plages antérieures à la nouvelle année (la migration se livre
/// avant le 1er janvier).
/// Le premier rang de la série de l'année où une base de mère NAÎT (et où elle est réinitialisée ou restaurée) : 1000, la convention d'origine du carnet de la mère (les codes attribués par un
/// poste encore autonome restent au-dessous). Les années suivantes repartent à 1.
const int rangInitialSeriePatients = 1000;

Future<void> migrerSeriesPatients(Depot base) async {
  try {
    await base.exec('ALTER TABLE plages ADD COLUMN annee BIGINT');
  } catch (_) {/* déjà présente */}
  if (await base.meta('series_patients_depuis') != null) return;
  final annee = DateTime.now().year;
  final herite = await base.meta('next_patient');
  if (await base.meta(Mere.cleSeriePatients(annee)) == null) await base.poserMeta(Mere.cleSeriePatients(annee), herite == null ? rangInitialSeriePatients : int.parse(herite));
  // Les plages sans année sont rattachées à l'année que leurs CODES déjà attribués désignent (un compteur unique numérotait alors tous les dossiers : le rang identifie l'année du code, RG-01,
  // aucun code n'est réécrit) ; une plage dont aucun code n'a été attribué prend l'année courante, comme avant (limite documentée plus haut).
  final sansAnnee = [
    for (final r in await base.select("SELECT appareil, nom, debut, fin, annee FROM plages WHERE nom='patients' AND annee IS NULL")) r
  ];
  if (sansAnnee.isNotEmpty) {
    final codes = [for (final r in await base.select("SELECT ${base.champJson('data', 'code')} AS c FROM fiches WHERE collection='patients'")) r['c']];
    final rat = rattacherPlagesAnciennes([for (final r in sansAnnee) PlageNumeros.depuis(r)!], codes, reference: DateTime.now(), anneeParDefaut: annee);
    for (final e in rat.rattachees.entries) {
      await base.exec("UPDATE plages SET annee=? WHERE nom='patients' AND annee IS NULL AND appareil=? AND debut=? AND fin=?",
          [e.value, sansAnnee[e.key]['appareil'], sansAnnee[e.key]['debut'], sansAnnee[e.key]['fin']]);
    }
  }
  await base.exec("DELETE FROM meta WHERE k='next_patient'");
  await base.poserMeta('series_patients_depuis', annee);
}

class Appareil {
  Appareil(this.uuid, this.role, [this.profil, this.fonction, this.utilisateur, this.service]);

  /// Le SERVICE (aile) du soignant, FIXÉ à l'appairage par le code (23/11/2026) et lu dans la table de la mère ; jamais celui que le téléphone déclare. `null` : aucun service.
  final String? service;

  /// L'UTILISATEUR SYSTÈME attribué à l'appareil par son code (24/11/2026), lu dans la table de la mère à chaque échange ; `null` : appareil partagé (ou téléphone non attribué).
  final String? utilisateur;
  final String uuid;
  final String role;
  final String? profil;

  /// La fonction du soignant, FIXÉE à l'appairage par le code (E1600) et lue dans la table de la mère à chaque dépôt ; jamais celle du téléphone.
  final String? fonction;
}

class Fiche {
  Fiche(this.data, this.fieldseq, this.archive);
  Map<String, Object?> data;
  Map<String, Object?> fieldseq;
  bool archive;
}

class ConfigMere {
  ConfigMere({
    required this.port,
    required this.dbChemin,
    this.admin = 'admin-banc',
    this.codeTtl,
    this.jetonTtl = 24 * 3600 * 1000,
    this.relais = '',
    this.secretRelais = 'secret-mere',
    this.restaurer = false,
    this.cleBase64 = '',
    this.dossierSauvegardes = 'sauvegardes',
    this.heureSauvegarde = 2,
    this.conservation = 7,
    this.cleStockage = '',
    this.droits = 'matrice',
    this.matriceChemin = '',
    this.dossierFichiers = '',
    this.formatDonnees = formatDonneesCourant,
    this.delaiReponseMs = delaiReponseDefautMs,
    this.ecouteReseau = false,
  });

  /// `true` : la mère écoute sur TOUTES les interfaces du réseau local (les fileuls d'AUTRES machines la joignent par `http://adresse:port`) ; `false` (défaut des bancs et des tests) : cette machine seulement
  /// (127.0.0.1). Le poste réel l'ouvre au démarrage de la mère (réglage `SIGH_ECOUTE`, `reseau` par défaut, `local` pour la fermer) ; chaque requête reste soumise aux secrets et aux jetons.
  final bool ecouteReseau;

  /// Lot R80 : le délai de réponse du relais, en millisecondes (réglage de clinique relu par le poste au démarrage).
  final int delaiReponseMs;

  /// Le format des données de CETTE mère (lot MAJ). La mère se met à jour d'abord : un fileul hors tolérance reçoit `426 schema_incompatible` (jamais d'écriture de sa part).
  final int formatDonnees;

  /// Le dossier des fichiers numérisés de la mère (`<aa>/<sha256>.<ext>`, chiffrés au repos avec [cleStockage]). Vide : la mère ne tient pas de fichiers, ses routes `/fichiers/*`
  /// répondent 503 `FICHIERS_NON_ACTIVES` (un fileul garde ses fichiers chez lui, sans erreur).
  final String dossierFichiers;

  /// Les droits de l'échange entre pairs : `matrice` (production : la matrice RBAC engendrée `rbac.json`) ou `banc` (la table des rôles du banc d'essai).
  final String droits;

  /// Chemin de `rbac.json` ; vide : cherché en remontant depuis le dossier courant (`packages/rbac/data/rbac.json`).
  final String matriceChemin;

  /// La clé (hexadécimale, 256 bits) qui chiffre la base SQLite de la mère au repos ; `''` : base en clair (bancs, développement).
  final String cleStockage;
  final int port;

  /// Chemin SQLite, `:memory:` ou `postgres://utilisateur:mot_de_passe@hôte:port/base`.
  final String dbChemin;
  final String admin;
  /// SURCHARGE de lancement (`--code-ttl`, en millisecondes) de la durée de validité d'un code d'appairage (un banc qui éprouve l'expiration). `null` (production) : la durée est le RÉGLAGE de la
  /// mère [cleValiditeCodeAppairage], daté et borné, lu à chaque émission (voir `Mere.validiteCodeMs`) ; jamais une valeur écrite ici.
  final int? codeTtl;
  final int jetonTtl;
  /// Le relais de la clinique et le secret de la mère. NON finals : la mère démarrée par l'activation reçoit ceux saisis à l'écran (reprise R91),
  /// un redémarrage les relit de sa base.
  String relais;
  String secretRelais;
  final bool restaurer;
  final String cleBase64;

  /// Sauvegarde quotidienne, CHIFFRÉE avec la clé de clinique : dossier, heure locale de déclenchement, nombre conservé.
  final String dossierSauvegardes;
  final int heureSauvegarde;
  final int conservation;
}


class Mere {
  Mere._(this.cfg, this.base);

  final ConfigMere cfg;
  final Depot base;
  final Verrou verrou = Verrou();
  late final Pont pont = Pont(this);
  late final PontPair pair = PontPair(this);

  /// Les demandes d'accès d'un poste fileul (canal chiffré sans clé de clinique, approbation, relance, relais).
  late final DemandesAccesMere acces = DemandesAccesMere(this);

  /// L'adresse du relais web de la clinique (vide : pas de relais).
  String get adresseRelais => cfg.relais;

  /// Le port d'écoute du serveur de la mère (essais et banc).
  int get portEcoute => _serveur!.port;
  HttpServer? _serveur;
  Timer? _sauvegardeur;

  /// Le stockage des fichiers numérisés de la mère (`null` : non activé), et ses routes.
  StockageFichiers? stockageFichiers;
  FichiersMere? fichiersMere;

  /// Lot 5 (ADR-0007) : la copie hors site (relais web ou dossier distant), désactivée par défaut ; planificateur, journal technique, alertes, restauration.
  late final HorsSiteMere horsSite;

  /// Lot SMS-R (ADR-0008) : les envois automatiques de SMS calculés à la mère et déposés au relais.
  late final SmsMere sms;
  /// Lot SAT (ADR-0009) : la satisfaction en ligne (publie la clé publique et les liens anonymes, relève, ouvre, juge, écrit), désactivée par défaut.
  late final SatisfactionMere satisfaction;

  /// [relaisActive] et [secretActive] : l'adresse et le secret saisis à l'activation (reprise R91). Ils sont gardés dans la base de la mère (chiffrée au repos),
  /// car un redémarrage ne les retrouve nulle part ailleurs : sans eux la mère démarrerait avec `relais: ''` et le pont resterait inactif.
  static Future<Mere> creer(ConfigMere cfg, {String relaisActive = '', String secretActive = ''}) async {
    final base = await Depot.ouvrir(cfg.dbChemin, cfg.cleStockage);
    await base.initialiser(_ddl);
    // Migration (E1600) : une base d'avant la fonction authentifiée reçoit les colonnes ; un appareil déjà appairé garde `fonction` à NULL et la mère
    // refuse alors ses pièces en le disant (nouvel appairage).
    for (final (t, c) in const [('codes', 'profil'), ('codes', 'fonction'), ('appareils', 'fonction'), ('codes', 'reprise')]) {
      try {
        await base.exec('ALTER TABLE $t ADD COLUMN $c TEXT');
      } catch (_) {/* déjà présente */}
    }
    // APPAIRAGE (CRUD, portage du 29/11/2026) : un code a une RÉFÉRENCE (jamais le code lui-même à l'écran), peut être annulé ou retiré de la liste (RG-14 : jamais supprimé) ; l'appareil garde
    // l'utilisateur attribué, la date et le motif de sa révocation ; un code de demande d'accès ne sert qu'au poste demandeur (`pour_appareil`).
    for (final (t, c, ty) in const [
      ('codes', 'ref', 'TEXT'), ('codes', 'utilisateur', 'TEXT'), ('codes', 'utilisateur_libelle', 'TEXT'), ('codes', 'annule', 'INTEGER DEFAULT 0'), ('codes', 'motif', 'TEXT'),
      ('codes', 'cree_le', 'BIGINT'), ('codes', 'masque', 'INTEGER DEFAULT 0'), ('codes', 'expire_note', 'INTEGER DEFAULT 0'), ('codes', 'appareil', 'TEXT'), ('codes', 'par', 'TEXT'),
      ('codes', 'pour_appareil', 'TEXT'), ('codes', 'service', 'TEXT'), ('appareils', 'service', 'TEXT'), ('appareils', 'utilisateur', 'TEXT'), ('appareils', 'utilisateur_libelle', 'TEXT'), ('appareils', 'appaire_le', 'BIGINT'),
      ('appareils', 'revoque_le', 'BIGINT'), ('appareils', 'motif_revocation', 'TEXT'), ('appareils', 'code_ref', 'TEXT'),
      // L'UTILISATEUR ATTRIBUÉ (24/11/2026) : la date de sa PREMIÈRE connexion sur l'appareil et « mot de passe défini » (oui/non), jamais le secret.
      ('appareils', 'premiere_connexion', 'BIGINT'), ('appareils', 'mdp_defini', 'INTEGER DEFAULT 0'), ('appareils', 'profil_version', 'BIGINT'), ('appareils', 'version', 'TEXT'),
    ]) {
      try {
        await base.exec('ALTER TABLE $t ADD COLUMN $c $ty');
      } catch (_) {/* déjà présente */}
    }
    if (await base.meta('epoch') == null) await base.poserMeta('epoch', 1);
    await migrerSeriesPatients(base);
    if (await base.meta('reinit_ouverte') == null) await base.poserMeta('reinit_ouverte', 0);
    if (relaisActive.isNotEmpty) {
      await base.poserMeta('relais_adresse', relaisActive);
      await base.poserMeta('relais_secret', secretActive);
      cfg.relais = relaisActive;
      cfg.secretRelais = secretActive;
    } else {
      // ADR-0010 (déplacement du relais) : l'adresse et le secret posés par « Changer de relais » (ou à l'activation) l'emportent sur ceux du lancement.
      final adresse = await base.meta('relais_adresse') ?? '';
      if (adresse.isNotEmpty) {
        cfg.relais = adresse;
        cfg.secretRelais = await base.meta('relais_secret') ?? cfg.secretRelais;
      }
    }
    final m = Mere._(cfg, base);
    m.sms = SmsMere(
        base: base,
        verrou: m.verrou,
        cle: () => base64.decode(m.pont.cleBase64),
        relais: cfg.relais,
        secretRelais: cfg.secretRelais,
        evenement: m.evenementAsync);
    await m.sms.initialiser();
    if (cfg.dossierFichiers.isNotEmpty) {
      m.stockageFichiers = StockageFichiers(cfg.dossierFichiers, cle: cfg.cleStockage.isEmpty ? null : [for (var i = 0; i + 1 < cfg.cleStockage.length; i += 2) int.parse(cfg.cleStockage.substring(i, i + 2), radix: 16)]);
      m.fichiersMere = FichiersMere(m, m.stockageFichiers!);
    }
    await m.pont.initialiser();
    await m.pair.initialiser();
    m.horsSite = HorsSiteMere(
        base: base,
        verrou: m.verrou,
        cle: () => base64.decode(m.pont.cleBase64),
        relais: cfg.relais,
        secretRelais: cfg.secretRelais,
        dossierSauvegardes: cfg.dossierSauvegardes,
        evenement: m.evenementAsync,
        stockage: m.stockageFichiers,
        cleStockage: cfg.cleStockage.isEmpty ? null : [for (var i = 0; i + 1 < cfg.cleStockage.length; i += 2) int.parse(cfg.cleStockage.substring(i, i + 2), radix: 16)]);
    m.satisfaction = SatisfactionMere(
        base: base,
        verrou: m.verrou,
        cle: () => base64.decode(m.pont.cleBase64),
        relais: cfg.relais,
        secretRelais: cfg.secretRelais,
        evenement: m.evenementAsync,
        ecrireReponse: (id, champs) => m.verrou.executer(() => base.tx(() => m.traiter({'id': 'sat-${uuid7()}', 'collection': 'reponsesEnquetes', 'fiche': id, 'type': 'creer', 'champs': champs, 'hlc': maintenantMs(), 'vu': const <String, Object?>{}}, Appareil('mere', 'mere')))));
    return m;
  }

  // --- fiches ------------------------------------------------------------------------------
  /// L'HOSPITALISATION D'UN POSTE (23/11/2026) : le droit relu dans la matrice de la mère, puis la décision du domaine (`hosDecider`). `null` : la suite ordinaire de `traiter` s'applique (création d'une
  /// fiche nouvelle, avec les marques que la règle ajoute ; archivage permis). Sinon le résultat nommé de l'opération. Rien n'est recopié ici : la règle est celle du domaine.
  Future<Map<String, Object?>?> traiterHospitalisation(Map op, Appareil app, String collection, String ficheId, String type, Map<String, Object?> champsOp, Fiche? f) async {
    final id = op['id'];
    Map<String, Object?> refus(String code, String motif, String geste) => {'id': id, 'statut': 'refusee', 'code': code, 'motif': motif, 'geste': geste};
    if (app.role != 'mere') {
      final rbac = [for (final r in await base.select("SELECT data FROM fiches WHERE collection='rbac' AND archive=0")) (jsonDecode(r['data'] as String) as Map).cast<String, Object?>()];
      final d = hosRefusDroit(collection, type, champsOp, gestes: DroitsGestes(fiches: rbac));
      if (d != null) return refus(d.code, d.motif, d.geste);
    }
    champsOp.remove(champRoleAuteur);
    final maintenant = DateTime.fromMillisecondsSinceEpoch(maintenantMs(), isUtc: true).toIso8601String();
    Map<String, Object?>? prescription;
    var administrations = <Map<String, Object?>>[];
    if (collection == 'administrations' || collection == 'prescriptions') {
      final pid = collection == 'prescriptions' ? ficheId : '${champsOp['prescriptionId'] ?? ''}';
      if (collection == 'administrations') {
        final p = await lire('prescriptions', pid);
        if (p != null) prescription = {...p.data, 'id': pid, if (p.archive) 'statut': 'archive'};
      }
      administrations = [
        for (final r in await base.select("SELECT data FROM fiches WHERE collection='administrations' AND archive=0 AND ${base.champJson('data', 'prescriptionId')}=?", [pid]))
          (jsonDecode(r['data'] as String) as Map).cast<String, Object?>()
      ];
    }
    final actuel = f == null ? null : <String, Object?>{...f.data, 'id': ficheId, if (f.archive) 'statut': 'archive'};
    final fusion = f != null && type == 'creer' && collection != 'administrations';
    final dec = hosDecider(
        collection: collection, type: fusion ? 'modifier' : type, champs: champsOp, actuel: actuel, maintenant: maintenant, prescription: prescription, administrations: administrations);
    final alertes = [for (final a in dec.alertes) {...a.versJson(), 'le': maintenant}];
    for (final a in dec.alertes) {
      // Le journal technique ne porte jamais de donnée de santé : le code et la fiche, pas le motif.
      await evenement('alerte', 'hospitalisation', '${a.code} : fiche $ficheId ($collection)');
    }
    if (f == null) {
      if (dec.refus != null) return refus(dec.refus!.code, dec.refus!.motif, dec.refus!.geste);
      champsOp.addAll(dec.ecrire);
      if (alertes.isNotEmpty) champsOp['alertesHospitalisation'] = alertes;
      return null;
    }
    if (type == 'archiver') return dec.refus == null ? null : refus(dec.refus!.code, dec.refus!.motif, dec.refus!.geste);
    if (collection == 'administrations' && type == 'creer') return null;
    final ecrit = <String, Object?>{...dec.ecrire};
    if (alertes.isNotEmpty) ecrit['alertesHospitalisation'] = [...((f.data['alertesHospitalisation'] as List?) ?? const []), ...alertes];
    int? seq;
    if (ecrit.isNotEmpty) {
      seq = await journaliser(op, ecrit, app.uuid);
      for (final e in ecrit.entries) {
        f.data[e.key] = e.value;
        f.fieldseq[e.key] = seq;
      }
      await ecrire(collection, ficheId, f);
    }
    if (dec.refus != null) return refus(dec.refus!.code, dec.refus!.motif, dec.refus!.geste);
    return {'id': id, 'statut': 'acceptee', 'seq': seq ?? await seqMax(), if (seq == null) 'rejeu': true, if (fusion) 'fusion': true};
  }

  /// Applique au registre de numérotation du domaine les versions ACTIVES de `seriesNumerotation` écrites à la mère (une fiche par version datée ; famille R). Sans fiche : les semences.
  Future<void> appliquerSeriesNumerotation() async {
    final fiches = <Map<String, Object?>>[];
    for (final r in await base.select("SELECT data, archive FROM fiches WHERE collection='seriesNumerotation'")) {
      final d = (jsonDecode(r['data'] as String) as Map).cast<String, Object?>();
      fiches.add({...d, if ((r['archive'] as int) != 0) 'statut': 'archive'});
    }
    Numerotation.appliquer(fiches);
  }

  Future<Fiche?> lire(String c, String id) async {
    final r = await base.select('SELECT * FROM fiches WHERE collection=? AND id=?', [c, id]);
    if (r.isEmpty) return null;
    final x = r.first;
    return Fiche((jsonDecode(x['data'] as String) as Map).cast<String, Object?>(),
        (jsonDecode(x['fieldseq'] as String) as Map).cast<String, Object?>(), (x['archive'] as int) != 0);
  }

  Future<void> ecrire(String c, String id, Fiche f) => base.exec('''
    INSERT INTO fiches(collection,id,data,fieldseq,archive) VALUES(?,?,?,?,?)
    ON CONFLICT(collection,id) DO UPDATE SET data=excluded.data, fieldseq=excluded.fieldseq, archive=excluded.archive''',
      [c, id, enJson(f.data), enJson(f.fieldseq), f.archive ? 1 : 0]);

  Future<int> journaliser(Map op, Map<String, Object?> champs, String appareil) async {
    final r = await base.select(
        'INSERT INTO operations(id,appareil,epoch,hlc,collection,fiche,type,champs,famille) VALUES(?,?,?,?,?,?,?,?,?) RETURNING seq',
        [op['id'], appareil, await base.metaInt('epoch'), op['hlc'] ?? 0, op['collection'], op['fiche'], op['type'], enJson(champs), familles[op['collection']]]);
    if (collectionsSmsSurveillees.contains(op['collection'])) sms.signaler();
    return r.first['seq'] as int;
  }

  /// Journal technique de la mère (RG-12) : erreurs, alertes, gestes d'administration. Jamais de donnée de santé.
  /// Vrai si la fenêtre est ouverte ET non échue. Une fenêtre échue (ou ouverte sans heure connue) est refermée et l'événement est écrit.
  Future<bool> reinitOuverte() async {
    if (await base.meta('reinit_ouverte') != '1') return false;
    final depuis = await base.metaInt('reinit_ouverte_ms');
    final duree = await fenetreReinit();
    if (depuis > 0 && maintenantMs() - depuis <= duree.inMilliseconds) return true;
    await base.poserMeta('reinit_ouverte', 0);
    await base.poserMeta('reinit_ouverte_ms', 0);
    await evenement('info', 'administration', 'Fenêtre de réinitialisation refermée (échéance de ${duree.inMinutes} minutes)');
    return false;
  }

  /// La durée EN VIGUEUR de la fenêtre de réinitialisation : le réglage daté `mere.fenetreReinitMinutes` lu au registre de la mère (règle de paramétrage de la Direction, 09/11/2026), sinon sa
  /// valeur d'attente semée (30 minutes, bornes de 1 à 120). Jamais une constante du code.
  Future<Duration> fenetreReinit() async => Duration(minutes: await seuilMere(base, mrbCleFenetreReinit, DateTime.fromMillisecondsSinceEpoch(maintenantMs())));

  Future<void> evenement(String niveau, String source, String message, {int? quand}) =>
      base.exec('INSERT INTO evenements(quand,niveau,source,message) VALUES(?,?,?,?)', [quand ?? maintenantMs(), niveau, source, message]);

  /// À appeler HORS verrou (alerte venue d'une minuterie, erreur interne d'une requête).
  void evenementAsync(String niveau, String source, String message) {
    unawaited(verrou.executer(() => evenement(niveau, source, message)).catchError((Object _) {}));
  }

  /// RG-01 : LA SÉRIE DES CODES DE DOSSIER EST ANNUELLE (séries annuelles, E3830) : un compteur PAR ANNÉE, `next_patient_<AAAA>`. Une année qui n'a pas encore de compteur commence
  /// au-dessus de ce que la mère sait déjà d'elle (codes de cette année détenus, plages de cette année allouées), donc à 1 pour une année neuve : la série repart à 1 au changement
  /// d'année, et un code attribué n'est jamais réattribué.
  static String cleSeriePatients(int annee) => 'next_patient_$annee';

  Future<int> _debutSeriePatients(int annee) async {
    final v = await base.meta(cleSeriePatients(annee));
    if (v != null) return int.parse(v);
    var max = 0;
    for (final r in await base.select("SELECT ${base.champJson('data', 'code')} AS c FROM fiches WHERE collection='patients'")) {
      final c = lireCodePatient(r['c']);
      if (c != null && int.parse(c.annee) == annee % 100 && c.rang > max) max = c.rang;
    }
    final f = (await base.select("SELECT CAST(COALESCE(MAX(fin),0) AS BIGINT) AS f FROM plages WHERE nom='patients' AND annee=?", [annee])).first['f'] as int;
    return (f > max ? f : max) + 1;
  }

  /// Réserve [taille] rangs CONSÉCUTIFS de la série [annee], à partir d'au moins [minimum]. Sans transaction propre : l'appelant la tient.
  Future<int> reserverRangsPatients(int annee, int taille, int minimum) async {
    var debut = await _debutSeriePatients(annee);
    if (minimum > debut) debut = minimum;
    await base.poserMeta(cleSeriePatients(annee), debut + taille);
    return debut;
  }

  /// L'année demandée pour une plage de dossiers : celle que le poste demandeur donne (l'année de création des dossiers qu'il va coder), sinon l'année en cours.
  static int anneePlage(Object? annee) {
    final a = int.tryParse('${annee ?? ''}'.split('.').first);
    return a != null && a >= 2000 && a <= 2099 ? a : DateTime.now().year;
  }

  /// Alloue une plage de numéros de dossier à [appareil] (RG-01). [minimum] : le plus petit rang acceptable (le poste demandeur connaît ses propres dossiers ;
  /// une plage qui commencerait en dessous réattribuerait un code déjà donné). Une plage de DOSSIERS appartient à UNE année ([annee], l'année courante à défaut) : ses codes ne servent
  /// qu'aux dossiers créés cette année-là. Une plage ne se superpose jamais à une autre de la même série et de la même année (refus nommé).
  Future<Map<String, Object?>> allouerPlage(String appareil, Object nom, int taille, int minimum, {Object? annee}) => base.tx(() async {
        Future<List<PlageNumeros>> attribuees() async => [
              for (final r in await base.select('SELECT appareil, nom, debut, fin, annee FROM plages')) PlageNumeros.depuis(r)!,
            ];
        Future<void> verifier(int debut, int fin, int? an) async {
          final r = refusChevauchementPlage(await attribuees(), nom: '$nom', annee: an, debut: debut, fin: fin);
          if (r != null) throw Err(409, r.code, r.motif, {'geste': r.geste, ...r.extra});
        }

        if ('$nom' == 'patients') {
          final a = anneePlage(annee);
          final debut = await reserverRangsPatients(a, taille, minimum);
          final fin = debut + taille - 1;
          await verifier(debut, fin, a);
          await base.exec('INSERT INTO plages(appareil,nom,debut,fin,annee) VALUES(?,?,?,?,?)', [appareil, nom, debut, fin, a]);
          return {'debut': debut, 'fin': fin, 'annee': a};
        }
        // Une série NOMMÉE à remise annuelle demande sa plage POUR UNE ANNÉE : un carnet par nom ET par année, la plage porte son année. Sans année demandée : un carnet par nom, plage sans année.
        final an = annee == null ? null : anneePlage(annee);
        final cle = an == null ? 'next_plage_$nom' : 'next_plage_${nom}_$an';
        var debut = await base.metaInt(cle);
        if (debut < 1) debut = debutProchainePlage(await attribuees(), nom: '$nom', annee: an);
        if (minimum > debut) debut = minimum;
        final fin = debut + taille - 1;
        await verifier(debut, fin, an);
        await base.poserMeta(cle, fin + 1);
        if (an == null) {
          await base.exec('INSERT INTO plages(appareil,nom,debut,fin) VALUES(?,?,?,?)', [appareil, nom, debut, fin]);
          return {'debut': debut, 'fin': fin};
        }
        await base.exec('INSERT INTO plages(appareil,nom,debut,fin,annee) VALUES(?,?,?,?,?)', [appareil, nom, debut, fin, an]);
        return {'debut': debut, 'fin': fin, 'annee': an};
      });

  Future<num> reserve(String article) async =>
      (await base.select('SELECT CAST(COALESCE(SUM(reste),0) AS BIGINT) AS s FROM baux WHERE article=?', [article])).first['s'] as num;

  Future<int> seqMax() async => (await base.select('SELECT CAST(COALESCE(MAX(seq),0) AS BIGINT) AS s FROM operations')).first['s'] as int;

  // --- le cœur : une opération → un résultat NOMMÉ -----------------------------------------------
  Future<Map<String, Object?>> traiter(Map op, Appareil app) async {
    final id = op['id'];
    final collection = op['collection'] as String;
    final fam = familles[collection];
    Map<String, Object?> refus(String code, String motif, String geste) =>
        {'id': id, 'statut': 'refusee', 'code': code, 'motif': motif, 'geste': geste};
    if (fam == null) return refus('collection_inconnue', 'Collection inconnue : $collection', 'Mettre le poste à jour');
    final type = op['type'];
    if (type == 'supprimer') return refus('suppression_interdite', 'Aucune suppression physique (RG-14).', 'Archiver la fiche');
    if (fam == 'R' && app.role != 'mere') {
      return refus('droit_refuse', 'Un référentiel ne se modifie qu’à la console de la mère.', 'Demander la modification à l’administrateur');
    }
    final ficheId = op['fiche'] as String;
    final champsOp = ((op['champs'] ?? {}) as Map).cast<String, Object?>();
    final f = await lire(collection, ficheId);

    // L'UTILISATEUR ATTRIBUÉ (24/11/2026) : un poste fileul attribué n'écrit que l'empreinte du mot de passe de SON utilisateur ; l'empreinte d'un compte révoqué ne s'accepte de
    // personne. Refus nommé (règle du domaine), journal technique sans secret (le compte et le poste, jamais l'empreinte).
    if (collection == uaCollectionEmpreintes && app.role == 'fileul') {
      final compte = await lire(uaCollectionComptes, ficheId);
      final r = uaRefusEmpreinteDuPoste(utilisateurAttribue: app.utilisateur, compteId: ficheId, compte: compte?.data, compteArchive: compte?.archive ?? false);
      if (r != null) {
        await evenement('alerte', 'comptes', '${r.code} : empreinte du compte $ficheId refusée (poste ${app.uuid})');
        return refus(r.code, r.motif, r.geste);
      }
    }

    // LOT CLO-2 (C5, E3) : la mère refait au REJEU la garde des exercices que le poste n'a pu faire s'il n'avait pas reçu le statut. Refus nommé, jamais un blocage du poste
    // (la pièce est mise de côté, dite, réessayée dès qu'elle change). Les pièces de la mère elle-même ont passé sa propre garde.
    if (collection == 'ecritures' && (type == 'creer' || type == 'modifier') && app.role != 'mere') {
      final exercices = <Map<String, Object?>>[
        for (final r in await base.select("SELECT data FROM fiches WHERE collection='exercices' AND archive=0")) (jsonDecode(r['data'] as String) as Map).cast<String, Object?>()
      ];
      final r = cpcRefusRejeuPiece(exercices, {...?f?.data, ...champsOp}, op: type == 'creer' ? 'inserer' : 'modifier');
      if (r != null) return refus(r.code, r.motif, r.geste);
    }

    // L'HOSPITALISATION : soins, ordres, prescriptions et administrations d'un poste. La mère applique les règles du domaine (droit relu, acte fait jamais défait, double administration,
    // version d'un ordre, annulation) ; elle ne les recopie pas.
    if (hosCollectionsFusion.contains(collection) && app.role != 'mobile' && (type == 'creer' || type == 'modifier' || type == 'archiver') &&
        (collection != 'taches' || '${champsOp['type'] ?? f?.data['type'] ?? ''}' == 'acte') && (collection != 'prescriptions' || ('${champsOp['origine'] ?? ''}' != 'mobile' && '${f?.data['origine'] ?? ''}' != 'mobile'))) {
      final r = await traiterHospitalisation(op, app, collection, ficheId, '$type', champsOp, f);
      if (r != null) return r;
    }

    // LOT CMD : la MÈRE refait la garde RG-04 sur ce qu'un AUTRE POSTE écrit : une validation de commande écrite directement sur la fiche est REFUSÉE au rejeu (refus nommé). Seule la mère écrit une
    // validation, en appliquant une décision signée déposée dans `demandesValidation`.
    if (collection == 'commandes' && app.role != 'mere' && (type == 'creer' || type == 'modifier')) {
      final r = (type == 'modifier' ? refusRejeuReferenceCommande(f?.data, {...?f?.data, ...champsOp}) : null) ?? refusRejeuValidationCommande(f?.data, {...?f?.data, ...champsOp});
      if (r != null) return refus(r.code, r.motif, r.geste);
    }

    // LOT SESS-CAISSE (EX-24) : un numéro de session DÉFINITIF ne se réécrit jamais (refus nommé `SESSION_NUMERO_FIGE`) ; seule la mère l'attribue, à l'adoption.
    if (collection == 'sessionsCaisse' && app.role != 'mere' && type == 'modifier') {
      final r = refusRejeuNumeroSession(f?.data, {...?f?.data, ...champsOp});
      if (r != null) return refus(r.code, r.motif, r.geste);
    }

    // PARITÉ CBG : la VALIDATION d'une fiche d'aide ne s'écrit qu'à la mère (un poste rattaché la dépose), une fiche validée ne se réécrit pas ; une version de modèle de rapport est figée (refus nommés).
    if (collection == 'fichesAide' && app.role != 'mere' && ((type == 'creer' && f == null) || type == 'modifier')) {
      final r = refusEcritureFicheAide(type, champsOp, actuelle: f?.data);
      if (r != null) return refus(r.code, r.motif, r.geste);
    }
    if (collection == 'modelesRapports' && app.role != 'mere' && type == 'modifier' && f != null) {
      for (final k in f.data.keys) {
        if (k.startsWith('_') || !champsOp.containsKey(k)) continue;
        if ('${f.data[k]}' != '${champsOp[k]}') return refus('MODELE_RAPPORT_FIGE', 'Une version de modèle de rapport ne se réécrit pas : le champ « $k » est figé.', 'Enregistrer une nouvelle version avec son motif');
      }
    }

    // LOT TIERS : une facture à un tiers payeur ÉMISE ne se réécrit jamais : la mère refuse au rejeu l'écriture d'un autre poste qui change un champ figé ou un numéro MECeF déjà posé (refus nommé).
    if (collection == 'facturesTiers' && app.role != 'mere' && type == 'modifier') {
      final r = refusRejeuFactureTiers(f?.data, {...?f?.data, ...champsOp});
      if (r != null) return refus(r['code']!, r['motif']!, r['geste']!);
    }

    // LOT SESS-CAISSE (PRD EX-24, Direction, 23/11/2026) : la MÈRE refuse au rejeu un versement ou un mouvement de caisse d'un AUTRE poste daté APRÈS la clôture de sa session (une session close ne se
    // réécrit jamais, l'encaissement d'un fileul coupé de la mère qui arrive trop tard est refusé, nommé). La régularisation d'écart du comptable passe (elle n'est pas un encaissement).
    if ((collection == 'versementsCaisse' || collection == colMouvementsCaisse) && app.role != 'mere' && type == 'creer' && f == null && '${champsOp['sessionId'] ?? ''}'.isNotEmpty) {
      final rs = await base.select('SELECT data FROM fiches WHERE collection=? AND id=?', ['sessionsCaisse', '${champsOp['sessionId']}']);
      final session = rs.isEmpty ? null : (jsonDecode(rs.first['data'] as String) as Map).cast<String, Object?>();
      final r = refusRejeuSessionCloturee(collection, champsOp, session);
      if (r != null) return refus(r.code, r.motif, r.geste ?? 'Rattacher l’opération à la session ouverte du caissier');
    }

    // LOT PAIE-V : la MÈRE refait au rejeu le contrôle du versement d'un AUTRE poste (même fonction que la garde du magasin du poste, domaine) : un versement qui, ajouté à ceux déjà reçus pour la pièce,
    // ferait dépasser le dû de la part du patient (deux fileuls qui encaissent la même pièce hors ligne), sans référence exigée, sur une modalité archivée à sa date ou sur la part d'un assureur est
    // REFUSÉ (refus nommé, rien n'est écrit) ; un versement déjà enregistré ne se réécrit jamais (`VERSEMENT_FIGE`).
    if (collection == 'versementsCaisse' && app.role != 'mere' && (type == 'creer' || type == 'modifier')) {
      if (type == 'modifier') {
        final avant = f?.data;
        if (avant != null) {
          for (final k in avant.keys) {
            if (k.startsWith('_') || k == 'statut' || !champsOp.containsKey(k)) continue;
            if ('${avant[k]}' != '${champsOp[k]}') {
              return refus('VERSEMENT_FIGE', 'Un versement enregistré ne se réécrit jamais : le champ « $k » est figé.', 'Corriger par un avoir ou un remboursement');
            }
          }
        }
      } else if (f == null) {
        // La pièce se désigne par son NUMÉRO (le même sur tous les postes : l'identifiant local d'une pièce née chez un fileul n'est pas celui de la mère), à défaut par son identifiant.
        final numero = '${champsOp['factureNumero'] ?? ''}';
        final pieces = <Map<String, Object?>>[
          for (final r in await base.select("SELECT data FROM fiches WHERE collection='factures' AND archive=0")) (jsonDecode(r['data'] as String) as Map).cast<String, Object?>()
        ];
        final facData = pieces.where((p) => numero.isNotEmpty ? '${p['numero']}' == numero : p['id'] == champsOp['factureId']).firstOrNull;
        if (facData == null) return refus('VERSEMENT_PIECE_INTROUVABLE', 'La pièce du versement n’est pas connue de la mère.', 'Attendre la synchronisation de la pièce');
        final deja = <Map<String, Object?>>[
          for (final r in await base.select("SELECT data FROM fiches WHERE collection='versementsCaisse' AND archive=0")) (jsonDecode(r['data'] as String) as Map).cast<String, Object?>()
        ].where((v) => numero.isNotEmpty && '${v['factureNumero'] ?? ''}'.isNotEmpty ? '${v['factureNumero']}' == numero : v['factureId'] == champsOp['factureId']).fold<double>(0, (n, v) => n + (v['montant'] is num ? (v['montant'] as num).toDouble() : 0));
        final modalites = <Map<String, Object?>>[
          for (final r in await base.select("SELECT data FROM fiches WHERE collection='modalitesVersement' AND archive=0")) (jsonDecode(r['data'] as String) as Map).cast<String, Object?>()
        ];
        final r = refusRejeuVersement(facData, champsOp, deja, modalites);
        if (r != null) return refus(r.code, r.motif, r.geste ?? 'Rendre le trop-perçu ou corriger par un avoir');
      }
    }

    // LOT PAIE-V2 : la MÈRE refait au rejeu le contrôle d'un POINTAGE mobile money arrivé d'un autre poste (même fonction que la garde du magasin du poste, domaine) : versement connu et de mobile money,
    // référence égale, écart motivé, version SUIVANTE, écart et état cohérents, signature ; un pointage déjà posé ne se réécrit jamais (`POINTAGE_FIGE`).
    if (collection == 'pointagesMobileMoney' && app.role != 'mere' && (type == 'creer' || type == 'modifier')) {
      if (type == 'modifier') {
        final avant = f?.data;
        if (avant != null) {
          for (final k in avant.keys) {
            if (k.startsWith('_') || k == 'statut' || !champsOp.containsKey(k)) continue;
            if ('${avant[k]}' != '${champsOp[k]}') return refus('POINTAGE_FIGE', 'Un pointage signé ne se réécrit jamais : le champ « $k » est figé.', 'Poser une version suivante');
          }
        }
      } else if (f == null) {
        final versements = <Map<String, Object?>>[
          for (final r in await base.select("SELECT data FROM fiches WHERE collection='versementsCaisse' AND archive=0")) (jsonDecode(r['data'] as String) as Map).cast<String, Object?>()
        ];
        String norme(Object? x) => '${x ?? ''}'.replaceAll(RegExp(r'\s+'), '').toUpperCase();
        final cible = versements.where((v) => v['factureNumero'] == champsOp['factureNumero'] && v['operateur'] == champsOp['operateur'] && norme(v['referenceTransaction']) == norme(champsOp['referenceTransaction'])).firstOrNull;
        final pointages = <Map<String, Object?>>[
          for (final r in await base.select("SELECT data FROM fiches WHERE collection='pointagesMobileMoney' AND archive=0")) (jsonDecode(r['data'] as String) as Map).cast<String, Object?>()
        ];
        final existants = pointagesDuVersement(pointages, cible?['id'], versement: cible);
        final demain = DateTime.now().toUtc().add(const Duration(days: 1)).toIso8601String().substring(0, 10);
        final r = refusRejeuPointage(cible, existants, champsOp, demain);
        if (r != null) return refus(r.code, r.motif, r.geste ?? 'Rejouer le pointage depuis l’état courant du versement');
      }
    }

    // LOT SYNC-CFG : le BUDGET d'un exercice CLOS reçu d'un autre poste est refusé au rejeu, comme une pièce (même garde que le magasin du poste, `cpcGardeBudgets`). Refus nommé.
    if (collection == 'budgets' && app.role != 'mere') {
      final exercices = <Map<String, Object?>>[
        for (final r in await base.select("SELECT data FROM fiches WHERE collection='exercices' AND archive=0")) (jsonDecode(r['data'] as String) as Map).cast<String, Object?>()
      ];
      final r = cpcRefusRejeuBudget(exercices, {...?f?.data, ...champsOp});
      if (r != null) return refus(r.code, r.motif, r.geste);
    }

    // L0 : une version de paramètre est une fiche IMMUABLE. La mère REFAIT le contrôle du poste (même fonction, domaine) : version croissante, type, date d'effet,
    // valeur déjà utilisée par une pièce (usages relevés des postes), téléphone interdit pour un paramètre réservé. Un refus est nommé, jamais avalé.
    if (collection == parCollectionParametres) {
      if (type != 'creer') return refus('version_immuable', 'Une version de paramètre ne se réécrit jamais : on ajoute une version.', 'Ajouter une nouvelle version avec sa date d’effet');
      if (f != null) return refus('fiche_existe', 'Cette version existe déjà.', 'Aucun');
      final existantes = [
        for (final r in await base.select("SELECT data FROM fiches WHERE collection=?", [parCollectionParametres]))
          (jsonDecode(r['data'] as String) as Map).cast<String, Object?>()
      ].where((d) => d['cle'] == champsOp['cle']).toList();
      final usages = [
        for (final r in await base.select("SELECT data FROM fiches WHERE collection=?", [parCollectionUsages])) (jsonDecode(r['data'] as String) as Map).cast<String, Object?>()
      ];
      final r = Parametres.validerChamps(champsOp, existantes, usages);
      if (r != null) return refus(r.code, r.motif, r.geste);
    }

    if (fam == 'D') {
      if (type == 'creer') {
        if (app.role != 'mere') return refus('droit_refuse', 'Le stock initial s’ouvre à la console de la mère.', 'Contacter l’administrateur');
        final seq = await journaliser(op, champsOp, app.uuid);
        await ecrire(collection, ficheId, Fiche({'qte': nb(champsOp['qte'])}, {'qte': seq}, false));
        return {'id': id, 'statut': 'acceptee', 'seq': seq};
      }
      if (type == 'sortie') {
        if (f == null) return refus('fiche_inconnue', 'Article inconnu : $ficheId', 'Vérifier la référence');
        final q = nb(champsOp['qte']);
        final bail = await base.select('SELECT reste FROM baux WHERE appareil=? AND article=?', [app.uuid, ficheId]);
        var surBail = false;
        if (op['bail'] == true && bail.isNotEmpty && (bail.first['reste'] as num) >= q) {
          await base.exec('UPDATE baux SET reste=reste-? WHERE appareil=? AND article=?', [q, app.uuid, ficheId]);
          surBail = true;
        } else {
          final dispo = (f.data['qte'] as num) - await reserve(ficheId);
          if (dispo < q) {
            return refus('invariant_viole', 'Stock insuffisant pour $ficheId : disponible $dispo, demandé $q (RG-03).',
                'Réduire la quantité ou attendre un réapprovisionnement');
          }
        }
        f.data['qte'] = (f.data['qte'] as num) - q;
        final seq = await journaliser(op, {'qte': q}, app.uuid);
        f.fieldseq['qte'] = seq;
        await ecrire(collection, ficheId, f);
        return {'id': id, 'statut': 'acceptee', 'seq': seq, 'surBail': surBail};
      }
      return refus('type_invalide', 'Opération non prévue sur le stock : $type', 'Utiliser une sortie');
    }

    if (fam == 'B') {
      if (type != 'creer') return refus('journal_immuable', 'Un journal ne se modifie pas : on ajoute une ligne.', 'Ajouter une nouvelle ligne');
      // Lot D5 : le registre des fichiers est une fiche PAR EMPREINTE. Deux postes qui déposent le même fichier créent la même fiche : la seconde création est ACCEPTÉE SANS EFFET
      // (la première fait foi, jamais deux fiches ni un refus bruyant à « traiter »).
      if (f != null && (collection == 'fichiers' || collection == 'lecturesOcr')) return {'id': id, 'statut': 'acceptee', 'seq': await seqMax(), 'rejeu': true};
      if (f != null) return refus('fiche_existe', 'Cette ligne existe déjà.', 'Aucun');
      final seq = await journaliser(op, champsOp, app.uuid);
      await ecrire(collection, ficheId, Fiche({...champsOp}, {for (final k in champsOp.keys) k: seq}, false));
      return {'id': id, 'statut': 'acceptee', 'seq': seq};
    }

    // A, C et R : fusion par champ
    if (type == 'creer') {
      // Lot CLO-2 (C5) : l'exercice `EXO-<année>` est une identité COMMUNE (chaque poste en dérive la fiche) : la seconde création est ACCEPTÉE SANS EFFET, jamais un refus bruyant
      // à « traiter ». Ses changements d'état arrivent ensuite par des modifications champ à champ.
      if (f != null && collection == 'exercices') return {'id': id, 'statut': 'acceptee', 'seq': await seqMax(), 'rejeu': true};
      // Lot SYNC-CFG : budget, bien, couverture portent une identité COMMUNE par le contenu. Deux postes coupés de la mère qui créent la même fiche : la seconde création est une FUSION
      // champ à champ, jamais un refus bruyant à « traiter » ; les mêmes valeurs sont acceptées sans effet, un champ que la première n'a pas posé s'ajoute, une valeur différente d'un champ
      // déjà écrit est un CONFLIT nommé (`fusionnee`), jamais un écrasement silencieux.
      if (f != null && (collectionsGestionSynchronisees.contains(collection) || collectionsAchatsSynchronisees.contains(collection))) {
        // Lot CMD : la référence d'une commande déjà adoptée ne se réécrit JAMAIS (la seconde création porte une autre référence provisoire) ; le reste fusionne champ à champ.
        final differents = <String, Object?>{
          for (final e in champsOp.entries)
            if (!(collection == 'commandes' && e.key == 'reference' && '${f.data['reference'] ?? ''}'.isNotEmpty) &&
                !(collection == 'sessionsCaisse' && e.key == 'numero' && '${f.data['numero'] ?? ''}'.isNotEmpty) &&
                enJson(f.data[e.key]) != enJson(e.value))
              e.key: e.value
        };
        if (differents.isEmpty) return {'id': id, 'statut': 'acceptee', 'seq': await seqMax(), 'rejeu': true};
        return traiter({...op, 'type': 'modifier', 'champs': differents, 'vu': const <String, Object?>{}}, app);
      }
      if (f != null) return refus('fiche_existe', 'Cette fiche existe déjà.', 'Aucun');
      final champs = {...champsOp};
      String? numero;
      if (collection == 'patients') {
        final code = '${champs['code'] ?? ''}';
        final m = reCodePatient.firstMatch(code);
        if (code.isEmpty || code.startsWith('PROV-')) {
          // L'année du code est celle de la CRÉATION du dossier (sa date, sinon l'horloge du geste), pas celle du jour où il est synchronisé (séries annuelles, E3830).
          final annee = anneeCreationDossier(champs['dateCreation'], nb(op['hlc']).toInt() == 0 ? maintenantMs() : nb(op['hlc']).toInt());
          var n = await reserverRangsPatients(annee, 1, 0);
          // Un dossier provisoire n'est jamais refusé pour un code que la mère choisit elle-même : un rang déjà pris (dossier de la mère d'avant les séries) est sauté.
          while ((await base.select("SELECT 1 FROM fiches WHERE collection='patients' AND ${base.champJson('data', 'code')}=?", [codePatient(n, annee)])).isNotEmpty) {
            n = await reserverRangsPatients(annee, 1, n + 1);
          }
          champs['code'] = codePatient(n, annee);
          numero = '${champs['code']}';
        } else if (m == null) {
          return refus('numero_invalide', 'Code patient mal formé : $code', 'Laisser le poste attribuer le code');
        } else {
          final n = int.parse(m.group(1)!);
          // La MÈRE fait foi : ses dossiers déjà existants (d'avant les plages) ne sont pas refusés ; l'unicité du code est contrôlée juste après.
          // La plage doit être de la MÊME ANNÉE que le code : un rang d'une plage 2026 ne code pas un dossier de 2027 (séries annuelles, E3830).
          final ok = app.role == 'mere'
              ? [1]
              : await base.select('SELECT 1 FROM plages WHERE appareil=? AND nom=? AND debut<=? AND fin>=? AND annee % 100 = ?', [app.uuid, 'patients', n, n, int.parse(m.group(2)!)]);
          if (ok.isEmpty) return refus('numero_hors_plage', 'Le code $code n’appartient pas à la plage de ce poste.', 'Demander une nouvelle plage');
        }
        final dup = await base.select("SELECT 1 FROM fiches WHERE collection='patients' AND ${base.champJson('data', 'code')}=?", ['${champs['code']}']);
        if (dup.isNotEmpty) return refus('doublon_numero', 'Code patient déjà attribué : ${champs['code']}', 'Demander une nouvelle plage');
      }
      // Lot numérotation (parité CBG) : les formats des numéros sont ceux des versions DATÉES de `seriesNumerotation` que la mère détient (un fileul a pu produire sa référence provisoire sous une
      // version plus récente que les semences) : le registre du domaine est relu de la base avant d'attribuer un rang définitif.
      if (collection == 'commandes' || collection == 'sessionsCaisse') await appliquerSeriesNumerotation();
      // Lot CMD : la MÈRE attribue le rang DÉFINITIF d'une commande créée sur un fileul (référence provisoire `BC-AAAA-P<poste>-nnnn`) ; une référence définitive ne se réécrit jamais.
      String? champNumero;
      if (collection == 'commandes') {
        final prov = '${champs['reference'] ?? ''}';
        final refs = <String>[
          for (final r in await base.select("SELECT data FROM fiches WHERE collection='commandes'")) '${(jsonDecode(r['data'] as String) as Map)['reference'] ?? ''}'
        ];
        final def = referenceCommandeDefinitive(prov, refs);
        if (def != null) {
          champs['reference'] = def;
          numero = def;
          champNumero = 'reference';
        }
      }
      // Lot SESS-CAISSE (EX-24) : la MÈRE attribue le rang DÉFINITIF d'une session ouverte sur un fileul (numéro provisoire `SC-AAAA-P<poste>-nnnn`) ; un numéro définitif ne se réécrit jamais.
      if (collection == 'sessionsCaisse') {
        final prov = '${champs['numero'] ?? ''}';
        final nums = <String>[
          for (final r in await base.select("SELECT data FROM fiches WHERE collection='sessionsCaisse'")) '${(jsonDecode(r['data'] as String) as Map)['numero'] ?? ''}'
        ];
        final def = numeroSessionDefinitif(prov, nums);
        if (def != null) {
          champs['numero'] = def;
          numero = def;
          champNumero = 'numero';
        }
      }
      String? doublon;
      if (collection == 'patients' && champs['nom'] != null && '${champs['nom']}'.isNotEmpty && champs['naissance'] != null && '${champs['naissance']}'.isNotEmpty) {
        final nomK = '${champs['nom']}'.trim().toLowerCase();
        for (final r in await base.select("SELECT id,data FROM fiches WHERE collection='patients'")) {
          final d = (jsonDecode(r['data'] as String) as Map);
          if ('${d['nom'] ?? ''}'.trim().toLowerCase() == nomK && '${d['naissance'] ?? ''}' == '${champs['naissance']}') {
            doublon = r['id'] as String;
            break;
          }
        }
      }
      final seq = await journaliser(op, champs, app.uuid);
      await ecrire(collection, ficheId, Fiche(champs, {for (final k in champs.keys) k: seq}, false));
      if (doublon != null) {
        await base.exec('INSERT INTO conflits(collection,fiche,champ,a,b,appareil) VALUES(?,?,?,?,?,?)',
            [collection, ficheId, 'doublon_possible', enJson(doublon), enJson(ficheId), app.uuid]);
      }
      return {'id': id, 'statut': 'acceptee', 'seq': seq, 'numero': ?numero, 'champNumero': ?champNumero, 'doublon_possible': ?doublon};
    }
    if (f == null) return refus('fiche_inconnue', 'Fiche inconnue : $ficheId', 'Rafraîchir le poste');
    if (type == 'archiver' || type == 'restaurer') {
      f.archive = type == 'archiver';
      final seq = await journaliser(op, {}, app.uuid);
      await ecrire(collection, ficheId, f);
      return {'id': id, 'statut': 'acceptee', 'seq': seq};
    }
    if (type == 'modifier') {
      if (f.archive) return refus('fiche_archivee', 'La fiche est archivée : restaurez-la d’abord (RG-14).', 'Restaurer la fiche');
      if (fam == 'C' && (f.data['emise'] == true)) {
        return refus('piece_emise_immuable', 'Une pièce émise ne se réécrit jamais : émettre un avoir.', 'Établir une pièce de correction');
      }
      final appliques = <String, Object?>{};
      final conflits = <Map<String, Object?>>[];
      final vu = ((op['vu'] ?? {}) as Map);
      for (final e in champsOp.entries) {
        final dejaVu = nb(vu[e.key]);
        final courant = (f.fieldseq[e.key] == null) ? 0 : nb(f.fieldseq[e.key]);
        if (courant > dejaVu && enJson(f.data[e.key]) != enJson(e.value)) {
          final r = await base.select('INSERT INTO conflits(collection,fiche,champ,a,b,appareil) VALUES(?,?,?,?,?,?) RETURNING id',
              [collection, ficheId, e.key, enJson(f.data[e.key]), enJson(e.value), app.uuid]);
          conflits.add({'conflit': r.first['id'], 'champ': e.key});
        } else {
          appliques[e.key] = e.value;
        }
      }
      int? seq;
      if (appliques.isNotEmpty) {
        seq = await journaliser(op, appliques, app.uuid);
        for (final k in appliques.keys) {
          f.data[k] = appliques[k];
          f.fieldseq[k] = seq;
        }
        await ecrire(collection, ficheId, f);
      }
      return conflits.isNotEmpty
          ? {'id': id, 'statut': 'fusionnee', 'seq': seq, 'conflits': conflits}
          : {'id': id, 'statut': 'acceptee', 'seq': seq};
    }
    return refus('type_invalide', 'Type d’opération inconnu : $type', 'Mettre le poste à jour');
  }

  // --- authentification ---------------------------------------------------------------------------
  Future<Appareil> auth(HttpRequest req) async {
    final m = RegExp(r'^Bearer ([^.]+)\.(.+)$').firstMatch(req.headers.value('authorization') ?? '');
    if (m == null) throw Err(401, 'jeton_invalide', 'Jeton absent.');
    final r = await base.select('SELECT * FROM appareils WHERE uuid=?', [m.group(1)]);
    if (r.isEmpty) throw Err(401, 'jeton_invalide', 'Appareil inconnu.');
    final a = r.first;
    if (a['etat'] == 'revoque') throw Err(401, 'appareil_revoque', 'Cet appareil a été révoqué.');
    if (sha256hex(m.group(2)!) != a['jeton_hash']) throw Err(401, 'jeton_invalide', 'Jeton invalide.');
    if (maintenantMs() > (a['jeton_expire'] as int)) throw Err(401, 'jeton_expire', 'Jeton expiré.');
    await base.exec('UPDATE appareils SET dernier_contact=? WHERE uuid=?', [maintenantMs(), a['uuid']]);
    // Le CHEMIN du dernier échange d'un poste (décision du 24/11/2026 : réseau local d'abord, relais en secours) : affiché au tableau des appareils.
    if (a['role'] == 'fileul' && await base.meta('chemin:${a['uuid']}') != 'local') await base.poserMeta('chemin:${a['uuid']}', 'local');
    return Appareil(a['uuid'] as String, a['role'] as String, a['profil'] as String?, a['fonction'] as String?, a['utilisateur'] as String?, a['service'] as String?);
  }

  /// Les réglages de la mise à jour, LUS EN BASE : la version datée du paramètre de clinique (collection `parametres`, posée par le poste mère), à défaut la méta de la mère, à défaut
  /// le défaut semé : jamais une constante du code.
  Future<ReglagesMaj> reglagesMaj() async {
    final jour = DateTime.now().toIso8601String().substring(0, 10);
    final fiches = <Map<String, Object?>>[];
    try {
      for (final r in await base.select("SELECT id, data FROM fiches WHERE collection='parametres' AND archive=0")) {
        fiches.add({...(jsonDecode(r['data'] as String) as Map).cast<String, Object?>(), 'id': r['id']});
      }
    } catch (_) {/* collection absente : défaut */}
    Future<int> lire(String cle, String meta, int defaut) async {
      final r = pcResoudreFiches(fiches, cle, jour);
      if (r.origine == 'version' && r.valeur != null) return r.valeur!.toInt();
      return base.metaInt(meta, defaut);
    }

    return ReglagesMaj(
        ecartVersionTolere: await lire(pcCleMajEcartVersion, 'maj_ecart_tolere', ReglagesMaj.defaut.ecartVersionTolere),
        ageMaxCopieHeures: await lire(pcCleMajAgeCopie, 'maj_age_copie_h', ReglagesMaj.defaut.ageMaxCopieHeures),
        retourArriereMinutes: await lire(pcCleMajRetourArriere, 'maj_retour_min', ReglagesMaj.defaut.retourArriereMinutes));
  }

  /// 426 : le format des données du fileul est hors tolérance (ou non dit : non calculable n'est pas compatible). Un téléphone n'a pas de base à migrer, il n'est pas concerné.
  /// Le refus est nommé (code de protocole, code MAJ, motif, geste) ; le fileul n'envoie ni ne reçoit rien, ses saisies restent dans sa file.
  Future<void> controlerFormat(HttpRequest req, Appareil app) async {
    if (app.role == 'mobile') return;
    final brut = int.tryParse(req.headers.value('x-sigh-format') ?? '');
    await base.poserMeta('format_appareil_${app.uuid}', brut ?? '');
    // La VERSION que l'appareil annonce (le format de ses données) : la colonne « Version » du tableau des appareils (manuel de configuration, 3.11).
    if (brut != null) await base.exec('UPDATE appareils SET version=? WHERE uuid=?', ['format $brut', app.uuid]);
    final refus = jugerEcartVersion(formatMere: cfg.formatDonnees, formatFileul: brut, reglages: await reglagesMaj());
    if (refus == null) return;
    await evenement('avertissement', 'format', 'Appareil ${app.uuid} refusé (426) : ${refus.motif}');
    throw Err(426, CodeMaj.protocole426, refus.motif, {'code_maj': refus.code, 'geste': refus.geste, 'format_mere': cfg.formatDonnees});
  }

  /// L'icône de synchronisation de la barre supérieure (24/11/2026) : l'état RÉEL de la liaison au relais, et les trois gestes (envoyer, recevoir, demander aux fileuls). Droit d'administration ;
  /// un refus se nomme (`code`, `motif`, `geste`).
  Future<Map<String, Object?>> routeSynchroBarre(String cle, HttpRequest req) async {
    adminOk(req);
    switch (cle) {
      case 'GET /admin/synchro/liaison':
        return liaisonRelaisMere(this);
      case 'POST /admin/synchro/envoyer':
        return pont.envoyerMaintenant();
      case 'POST /admin/synchro/recevoir':
        return pont.recevoirMaintenant();
      case 'POST /admin/synchro/fileuls':
        return demanderSynchroFileuls(this);
    }
    throw Err(404, 'commande_inconnue', 'Cette commande de synchronisation n’existe pas.');
  }

  void adminOk(HttpRequest req) {
    if (req.headers.value('x-admin') != cfg.admin) throw Err(403, 'admin_requis', 'Accès administrateur requis.');
  }

  Future<Map<String, Object?>> emettreJetons(String uuid) async {
    final secret = hexAlea(24);
    final renouv = hexAlea(24);
    await base.exec('UPDATE appareils SET jeton_hash=?, jeton_expire=?, renouv_hash=? WHERE uuid=?',
        [sha256hex(secret), maintenantMs() + cfg.jetonTtl, sha256hex(renouv), uuid]);
    return {'jeton': '$uuid.$secret', 'renouvellement': '$uuid.$renouv'};
  }

  /// LE JOURNAL D'APPAIRAGE (RG-12) : une ligne par événement du CRUD (code émis, modifié, annulé, expiré, retiré ; appareil appairé, modifié, révoqué ; demande d'accès ; échec nommé).
  /// Jamais le code ni un secret. Le poste de la mère le relit (`GET /admin/appairage/journal`) et en fait les notifications de la cloche ; le journal technique en garde la trace.
  Future<void> journalAppairage(String type,
      {String? ref, String? appareil, Object? etiquette, Object? role, Object? utilisateur, Object? utilisateurLibelle, Object? profil, Object? par, String? motif, String? motifCode}) async {
    String? t(Object? v) => v == null || '$v'.trim().isEmpty ? null : '$v'.trim();
    await base.exec('INSERT INTO appairage_journal(quand,type,ref,appareil,etiquette,role,utilisateur,utilisateur_libelle,profil,par,motif,motif_code) VALUES(?,?,?,?,?,?,?,?,?,?,?,?)',
        [maintenantMs(), type, ref, appareil, t(etiquette), t(role), t(utilisateur), t(utilisateurLibelle), t(profil), t(par), t(motif), t(motifCode)]);
    await evenement('info', 'appairage', '${appLibelleEvenement(type)} : ${t(etiquette) ?? appareil ?? ''}${t(utilisateurLibelle) == null ? '' : ' (${t(utilisateurLibelle)})'}');
  }

  /// Les codes émis, non utilisés, non annulés et ÉCHUS depuis le dernier passage : un événement « code expiré » chacun, une seule fois.
  Future<void> noterCodesExpires() async {
    final echus = await base.select('SELECT * FROM codes WHERE utilise=0 AND COALESCE(annule,0)=0 AND COALESCE(expire_note,0)=0 AND expire<?', [maintenantMs()]);
    for (final c in echus) {
      await base.exec('UPDATE codes SET expire_note=1 WHERE code=?', [c['code']]);
      await journalAppairage(appEvtCodeExpire, ref: c['ref'] as String?, etiquette: c['etiquette'], role: c['role'], utilisateur: c['utilisateur'], utilisateurLibelle: c['utilisateur_libelle'], profil: c['profil']);
    }
  }

  /// Un utilisateur système n'a qu'UN appairage actif (appareil non révoqué ou code en attente). [sauf] : la référence d'un code ou l'uuid d'un appareil à ignorer (modification).
  Future<void> refuserSiUtilisateurDejaAppaire(String? utilisateur, {String? sauf}) async {
    if (utilisateur == null || utilisateur.isEmpty) return;
    final app = await base.select("SELECT uuid FROM appareils WHERE utilisateur=? AND etat<>'revoque'", [utilisateur]);
    final codes = await base.select('SELECT ref FROM codes WHERE utilisateur=? AND utilise=0 AND COALESCE(annule,0)=0 AND expire>?', [utilisateur, maintenantMs()]);
    if (app.any((a) => a['uuid'] != sauf) || codes.any((c) => c['ref'] != sauf)) {
      throw Err(409, 'utilisateur_deja_appaire', 'Cet utilisateur système a déjà un appairage actif ou un code en attente.',
          {'geste': 'Révoquer son appareil ou annuler son code, puis émettre le nouveau code'});
    }
  }

  /// L'attribution portée par un corps de requête : l'utilisateur système (identifiant de compte) et son libellé d'affichage (nom et rôle, donné par la console).
  ({String? utilisateur, String? libelle}) attributionDe(Map<String, Object?> b) {
    final u = '${b['utilisateur'] ?? ''}'.trim();
    if (u.isEmpty) return (utilisateur: null, libelle: null);
    if (!RegExp(r'^[A-Za-z0-9_.:-]{1,64}$').hasMatch(u)) throw Err(422, 'utilisateur_invalide', 'Utilisateur système invalide.', {'geste': 'Choisir l’utilisateur dans la liste'});
    final l = '${b['utilisateur_libelle'] ?? ''}'.trim();
    return (utilisateur: u, libelle: l.isEmpty ? u : (l.length > 120 ? l.substring(0, 120) : l));
  }

  /// La DURÉE DE VALIDITÉ d'un code d'appairage, en millisecondes : le RÉGLAGE de la mère [cleValiditeCodeAppairage] en vigueur AUJOURD'HUI (version datée, hors bornes ou illisible : la valeur
  /// d'attente de la définition, jamais zéro), relu dans SA base à chaque émission. 0 = SANS EXPIRATION : le code reste à usage unique et annulable. La surcharge `cfg.codeTtl` l'emporte (bancs).
  Future<int> validiteCodeMs() async {
    final surcharge = cfg.codeTtl;
    if (surcharge != null) return surcharge;
    final fiches = [
      for (final r in await base.select('SELECT data FROM fiches WHERE collection=?', [parCollectionParametres])) (jsonDecode(r['data'] as String) as Map).cast<String, Object?>()
    ];
    final j = DateTime.fromMillisecondsSinceEpoch(maintenantMs());
    final jour = '${j.year.toString().padLeft(4, '0')}-${j.month.toString().padLeft(2, '0')}-${j.day.toString().padLeft(2, '0')}';
    final minutes = seuilEntierA(fiches, cleValiditeCodeAppairage, jour);
    return minutes == 0 ? appairageSansExpirationSecondes * 1000 : minutes * 60 * 1000;
  }

  // --- L'UTILISATEUR ATTRIBUÉ (Direction, 24/11/2026) -------------------------------------------------------------------------------------------
  /// L'INSTANTANÉ DE COMPTES d'un poste fileul : les fiches `utilisateurs` et `identifiants` qu'il a le droit de détenir (règle du domaine `uaComptesDuPoste` : un poste attribué, le
  /// seul compte de son utilisateur ; un poste partagé, les comptes, sans l'empreinte des comptes qui n'ouvrent pas de session sur lui). Rendu avec une version (`v`, empreinte du
  /// contenu) : le poste la renvoie au tirage suivant et ne reçoit l'instantané que s'il a changé (création, modification, révocation, changement d'attribution).
  Future<Map<String, Object?>> comptesDuPoste(Appareil app) async {
    final lignes = await base.select("SELECT collection,id,data,fieldseq,archive FROM fiches WHERE collection IN ('$uaCollectionComptes','$uaCollectionEmpreintes') ORDER BY collection,id");
    final comptes = <UaFicheCompte>[
      for (final r in lignes)
        if (r['collection'] == uaCollectionComptes) (id: '${r['id']}', data: (jsonDecode(r['data'] as String) as Map).cast<String, Object?>(), archive: (r['archive'] as int) != 0)
    ];
    final ailleurs = {
      for (final r in await base.select("SELECT utilisateur FROM appareils WHERE role='fileul' AND etat<>'revoque' AND uuid<>? AND COALESCE(utilisateur,'')<>''", [app.uuid])) '${r['utilisateur']}'
    };
    final sel = uaComptesDuPoste(utilisateurAttribue: app.utilisateur, comptes: comptes, attribuesAilleurs: ailleurs);
    final fiches = [
      for (final r in lignes)
        if ((r['collection'] == uaCollectionComptes && sel.comptes.contains(r['id'])) || (r['collection'] == uaCollectionEmpreintes && sel.empreintes.contains(r['id'])))
          {'collection': r['collection'], 'id': r['id'], 'data': jsonDecode(r['data'] as String), 'fieldseq': jsonDecode(r['fieldseq'] as String), 'archive': (r['archive'] as int) != 0}
    ];
    return {'v': sha256hex(enJson(fiches)), 'fiches': fiches};
  }

  /// La PREMIÈRE CONNEXION de l'utilisateur attribué sur son appareil (code d'appairage consommé, mot de passe défini) : datée une fois, « mot de passe défini » à oui, une ligne au
  /// journal d'appairage (RG-12, sans secret) qui devient la notification « Première connexion de X ». Sans utilisateur attribué : rien.
  Future<void> noterPremiereConnexion(String uuid) async {
    final r = await base.select('SELECT etiquette,role,utilisateur,utilisateur_libelle,profil,premiere_connexion FROM appareils WHERE uuid=?', [uuid]);
    if (r.isEmpty || '${r.first['utilisateur'] ?? ''}'.isEmpty) return;
    final a = r.first;
    if (a['premiere_connexion'] != null) {
      await base.exec('UPDATE appareils SET mdp_defini=1 WHERE uuid=?', [uuid]);
      return;
    }
    await base.exec('UPDATE appareils SET premiere_connexion=?, mdp_defini=1 WHERE uuid=?', [maintenantMs(), uuid]);
    await journalAppairage(appEvtPremiereConnexion,
        appareil: uuid, etiquette: a['etiquette'], role: a['role'], utilisateur: a['utilisateur'], utilisateurLibelle: a['utilisateur_libelle'], profil: a['profil']);
  }

  /// L'IDENTITÉ ATTRIBUÉE qu'un téléphone affiche (nom, rôle, agent rattaché, fonction), lue de la fiche du compte à la mère ; `null` : téléphone non attribué. Jamais d'empreinte.
  Future<Map<String, Object?>?> identiteAttribuee(String? utilisateur, String? libelle) async {
    if (utilisateur == null || utilisateur.isEmpty) return null;
    final f = await lire(uaCollectionComptes, utilisateur);
    final d = f?.data ?? const <String, Object?>{};
    String? v(Object? x) => x == null || '$x'.trim().isEmpty ? null : '$x'.trim();
    return {
      'id': utilisateur,
      'nom': v(d['nomComplet']) ?? v(d['nom']) ?? v(d['identifiant']) ?? v(libelle) ?? utilisateur,
      'identifiant': ?v(d['identifiant']),
      'role': ?v(d['role']),
      'agent': ?(v(d['employeId']) ?? v(d['personnelId'])),
      'fonction': ?v(d['fonction']),
      'libelle': ?v(libelle),
    };
  }

  /// La durée de validité choisie à l'émission (bornée par la définition du réglage), sinon le réglage de la clinique.
  Future<int> validiteChoisieMs(Map<String, Object?> b) async {
    final v = b['validite_min'];
    final r = appRefusValidite(v);
    if (r != null) throw Err(422, r.code, r.motif, {'geste': r.geste});
    if (v == null || '$v'.trim().isEmpty) return validiteCodeMs();
    return (num.parse('$v'.trim())).toInt() * 60 * 1000;
  }

  /// Un poste ne se reprend qu'UNE fois : une fois ses plages et ses baux passés à un nouveau poste, il est révoqué ET plus rien ne lui appartient. Refus nommé (409) avant tout effet.
  Future<void> refuserSiDejaRepris(String uuid) async {
    final deja = await base.select('SELECT 1 AS x FROM codes WHERE reprise=? AND utilise=1', [uuid]);
    if (deja.isNotEmpty) throw Err(409, 'deja_repris', 'Ce poste a déjà été repris par un autre poste : ses plages de numéros et ses baux ne sont plus les siens.');
  }

  /// L'affectation d'un code de mobile (profil, fonction), validée par le domaine : refus 422 nommé.
  /// Le SERVICE (aile) est facultatif, propre au soignant, et obligatoire quand sa fonction ouvre « Mon service » (essai du 25/11/2026) : le domaine le juge. La Direction est jugée sur le geste
  /// réservé de la matrice EN FORCE (fiches `rbac` de la mère), jamais sur une liste de rôles.
  Future<({String profil, String? fonction, String? service})> affectationMobile(Map<String, Object?> b) async {
    final profil = '${b['profil'] ?? ''}';
    final fonction = '${b['fonction'] ?? ''}';
    final service = '${b['service'] ?? ''}'.trim();
    final rbac = [for (final r in await base.select("SELECT data FROM fiches WHERE collection='rbac' AND archive=0")) (jsonDecode(r['data'] as String) as Map).cast<String, Object?>()];
    final r = mobRefusAffectation(profil, fonction, gestes: DroitsGestes(fiches: rbac), service: service);
    if (r != null) throw Err(422, r.code, r.motif, {'geste': r.geste});
    return (profil: profil, fonction: profil == 'reception' ? null : fonction, service: service.isEmpty ? null : service);
  }

  /// Le profil d'un POSTE fileul (parité CBG, 24/11/2026) : l'identifiant d'un rôle de la matrice, fixé par le code ; facultatif (sans profil, le poste n'est pas borné, « poste partagé »).
  /// Forme contrôlée ici, existence et archivage par la console.
  String? profilPoste(Map<String, Object?> b) {
    final p = '${b['profil'] ?? ''}'.trim();
    if (p.isEmpty) return null;
    if (!RegExp(r'^[a-z0-9_]{1,40}$').hasMatch(p)) throw Err(422, 'profil_invalide', 'Profil « $p » invalide : un identifiant de rôle de la matrice est attendu.', {'geste': 'Choisir le profil dans la liste'});
    return p;
  }

  String codeAppairage() {
    const alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    return List.generate(8, (_) => alphabet[r.nextInt(alphabet.length)]).join();
  }

  /// LA VALIDATION DEPUIS LE TÉLÉPHONE DE LA DIRECTION (parité CBG) : la mère CONTRÔLE la décision signée à l'arrivée, chez elle. Refus nommé (`PUBLICATION_SUSPENDUE`, `EMPREINTE_INVALIDE`,
  /// `VALIDATION_A_DISTANCE_RESERVEE`...) et RIEN n'est écrit ; sinon `null`, et la demande est écrite dans `demandesValidation` sous le rôle FIXÉ à l'appairage, sans aucun champ de verdict venu
  /// du téléphone. Le droit réservé est lu dans la matrice de la mère (fiches `rbac`), à chaque dépôt : le retirer coupe la validation sans réappairage. Le canal suit l'interrupteur de publication.
  Future<Map<String, Object?>?> refusDecisionMobile(Map op, Appareil app) async {
    Map<String, Object?> refus(String code, String motif, String geste) => {'id': op['id'], 'statut': 'refusee', 'code': code, 'motif': motif, 'geste': geste};
    if (op['collection'] != valCollectionDemandes || op['type'] != 'creer') {
      return refus('droit_refuse', 'Un téléphone de la Direction ne fait que déposer une décision signée (une création).', 'Déposer une nouvelle décision signée');
    }
    if (!await pont.indicateurs.publicationOuverte()) {
      final r = decisionRefusPublicationSuspendue;
      return refus(r.code, r.motif, r.geste);
    }
    final fonction = app.fonction ?? '';
    final rbac = [for (final r in await base.select("SELECT data FROM fiches WHERE collection='rbac' AND archive=0")) (jsonDecode(r['data'] as String) as Map).cast<String, Object?>()];
    final gestes = DroitsGestes(fiches: rbac);
    final champs = ((op['champs'] ?? {}) as Map).cast<String, Object?>();
    final r = decisionSigneeDeposeeControler(champs, fonctionAppairee: fonction, peutADistance: gestes.peut(fonction, gesteValiderADistance) && gestes.peut(fonction, gesteConsulterTableauMobile));
    if (r != null) return refus(r.code, r.motif, r.geste);
    op['champs'] = decisionSigneeNormaliserDepot(champs, fonctionAppairee: fonction);
    return null;
  }

  /// « FAIT » ET « ADMINISTRER » DEPUIS LE TÉLÉPHONE D'UN SOIGNANT (parité CBG) : la mère CONTRÔLE le dépôt signé à l'arrivée, chez elle. Refus nommé (`PUBLICATION_SUSPENDUE`, `GENRE_INCONNU`,
  /// `EMPREINTE_INVALIDE`, `EXECUTION_RESERVEE`, `SOIN_NON_HABILITE`, `SERVICE_NON_AFFECTE`...) et RIEN n'est écrit ; sinon `null`, et le dépôt est écrit dans `demandesValidation` sous le rôle et le
  /// service FIXÉS à l'appairage, sans aucun champ de verdict venu du téléphone. Le geste réservé est lu dans la matrice de la mère (fiches `rbac`) à chaque dépôt.
  Future<Map<String, Object?>?> refusDepotServiceMobile(Map op, Appareil app) async {
    Map<String, Object?> refus(String code, String motif, String geste) => {'id': op['id'], 'statut': 'refusee', 'code': code, 'motif': motif, 'geste': geste};
    if (op['type'] != 'creer') {
      return refus('droit_refuse', 'Un téléphone de soignant ne fait que déposer un geste signé (une création).', 'Déposer un nouveau geste signé');
    }
    final champs = ((op['champs'] ?? {}) as Map).cast<String, Object?>();
    if (!mobGenresService.contains('${champs['genre'] ?? ''}')) {
      return refus('droit_refuse', 'Un téléphone de soignant ne dépose, dans cette collection, que « Fait » et « Administrer ».', 'Utiliser un poste');
    }
    if (!await pont.indicateurs.publicationOuverte()) {
      final r = mobRefusPublicationSuspendue;
      return refus(r.code, r.motif, r.geste);
    }
    if ((app.service ?? '').isEmpty) {
      final r = mobRefusServiceNonAffecte;
      return refus(r.code, r.motif, r.geste);
    }
    final fonction = app.fonction ?? '';
    final rbac = [for (final r in await base.select("SELECT data FROM fiches WHERE collection='rbac' AND archive=0")) (jsonDecode(r['data'] as String) as Map).cast<String, Object?>()];
    final r = mobDepotServiceControler(champs, fonctionAppairee: fonction, peutExecuter: mobPeutExecuterService(DroitsGestes(fiches: rbac), fonction));
    if (r != null) return refus(r.code, r.motif, r.geste);
    op['champs'] = mobDepotServiceNormaliser(champs, fonctionAppairee: fonction, service: app.service, utilisateur: app.utilisateur);
    return null;
  }

  /// E1559 : une pièce du soignant ne se rattache qu'à un dossier DE SA TOURNÉE (le lot que la mère lui a déposé) : un patient hors lot est refusé en le disant.
  Future<Map<String, Object?>?> refusHorsLot(Map op, Appareil app) async {
    final champs = ((op['champs'] ?? {}) as Map).cast<String, Object?>();
    final patientId = '${champs['patientId'] ?? ''}';
    if (patientId.isNotEmpty && (await base.select("SELECT 1 FROM portee WHERE appareil=? AND collection='patients' AND fiche=?", [app.uuid, patientId])).isNotEmpty) return null;
    return refusDe('${op['id']}', const RefusMobile('patient_hors_lot', 'Ce patient n’est pas dans le lot de ce téléphone.', 'Recevoir le lot du jour à la prochaine synchronisation'));
  }

  /// L'envoi d'un lot, commun aux postes (P1) et aux mobiles (P2/P3).
  Future<Map<String, Object?>> pousser(Appareil app, Map b) async {
    final epoch = await base.metaInt('epoch');
    if (b['epoch'] != epoch) throw Err(409, 'epoch_inconnue', 'Époque inconnue de la mère.', {'epoch_mere': epoch});
    final derive = (maintenantMs() - (b['horloge'] is num ? (b['horloge'] as num).toInt() : maintenantMs())).abs();
    await base.exec('UPDATE appareils SET derive_ms=? WHERE uuid=?', [derive, app.uuid]);
    final resultats = await base.tx(() async {
      final sortie = <Map<String, Object?>>[];
      for (final o in ((b['ops'] ?? []) as List)) {
        final op = (o as Map);
        final deja = await base.select('SELECT corps FROM resultats WHERE id=?', [op['id']]);
        if (deja.isNotEmpty) {
          sortie.add({...(jsonDecode(deja.first['corps'] as String) as Map).cast<String, Object?>(), 'rejeu': true});
          continue;
        }
        Map<String, Object?> r;
        if (app.role == 'mobile' && !(autorise[app.profil] ?? <String>{}).contains(op['collection'])) {
          r = {
            'id': op['id'], 'statut': 'refusee', 'code': 'droit_refuse',
            'motif': 'Le profil « ${app.profil} » ne couvre pas la collection ${op['collection']}.', 'geste': 'Utiliser un poste',
          };
        } else if (app.role == 'mobile' && app.profil == mobProfilDirection) {
          // La décision signée du téléphone de la Direction : contrôlée ICI (refus nommé, rien d'écrit), puis écrite comme demande que la mère applique (`ServiceDemandesValidation`).
          r = (await refusDecisionMobile(op, app)) ?? await traiter(op, app);
        } else if (app.role == 'mobile' && app.profil == 'soignant' && op['collection'] == valCollectionDemandes) {
          // « Fait » / « Administrer » depuis « Mon service » : contrôlé ICI (refus nommé, rien d'écrit), puis écrit comme dépôt que la mère applique par les gestes existants.
          r = (await refusDepotServiceMobile(op, app)) ?? await traiter(op, app);
        } else if (app.role == 'mobile' && app.profil == 'soignant' && const ['notes', 'prescriptions'].contains(op['collection']) && op['type'] == 'creer' && await refusHorsLot(op, app) != null) {
          r = (await refusHorsLot(op, app))!;
        } else if (app.role == 'mobile' && app.profil == 'soignant' && const ['notes', 'prescriptions'].contains(op['collection']) && op['type'] == 'creer' && refusFonctionMobile(op, app) != null) {
          r = refusFonctionMobile(op, app)!;
        } else if (app.role == 'mobile' && op['collection'] == 'prescriptions' && op['type'] == 'creer' && refusPrescriptionMobile(op, app) != null) {
          r = refusPrescriptionMobile(op, app)!;
        } else {
          // La fonction ÉCRITE sur la pièce est celle que la mère tient pour l'appareil, jamais celle du téléphone.
          if (app.role == 'mobile' && app.profil == 'soignant' && const ['notes', 'prescriptions'].contains(op['collection']) && op['type'] == 'creer') {
            op['champs'] = {...((op['champs'] ?? {}) as Map).cast<String, Object?>(), 'fonction': app.fonction};
          }
          r = await traiter(op, app);
        }
        // L'utilisateur attribué a défini (ou changé) son mot de passe sur son poste : la première fois, c'est sa PREMIÈRE CONNEXION (datée, notifiée, sans secret).
        if (app.role == 'fileul' && op['collection'] == uaCollectionEmpreintes && (r['statut'] == 'acceptee' || r['statut'] == 'fusionnee') && op['fiche'] == app.utilisateur) {
          await noterPremiereConnexion(app.uuid);
        }
        if (app.role == 'mobile' && r['statut'] == 'acceptee' && op['type'] == 'creer') {
          await base.exec('INSERT INTO portee(appareil,collection,fiche) VALUES(?,?,?) ON CONFLICT DO NOTHING', [app.uuid, op['collection'], op['fiche']]);
        }
        // E1559 : le COMPTE RENDU de la transcription (écrit par un poste) revient au téléphone qui a émis la prescription, et à lui seul.
        if (r['statut'] == 'acceptee' && op['collection'] == 'transcriptions' && op['type'] == 'creer') {
          final champsT = ((op['champs'] ?? {}) as Map).cast<String, Object?>();
          final src = await base.select("SELECT appareil FROM operations WHERE collection='prescriptions' AND fiche=?", ['${champsT['prescriptionId'] ?? ''}']);
          if (src.isNotEmpty) {
            await base.exec('INSERT INTO portee(appareil,collection,fiche) VALUES(?,?,?) ON CONFLICT DO NOTHING', [src.first['appareil'], 'transcriptions', op['fiche']]);
          }
        }
        await base.exec('INSERT INTO resultats(id,corps) VALUES(?,?)', [op['id'], enJson(r)]);
        sortie.add(r);
      }
      return sortie;
    });
    return {'resultats': resultats, 'seq_max': await seqMax()};
  }

  // --- routes ---------------------------------------------------------------------------------------
  Future<Object?> route(String cle, HttpRequest req, Map<String, Object?> b, Map<String, String> q) async {
    switch (cle) {
      case 'POST /admin/code':
        adminOk(req);
        final code = codeAppairage();
        final roleCode = '${b['role'] ?? 'fileul'}';
        final aff = roleCode == 'mobile' ? await affectationMobile(b) : (profil: profilPoste(b), fonction: null, service: null);
        // REPRISE D'IDENTITÉ (changement de machine d'un fileul) : le code désigne le poste qu'un nouveau poste REMPLACE. Le poste remplacé doit exister et être un fileul.
        final reprise = b['reprise'] == null || '${b['reprise']}'.isEmpty ? null : '${b['reprise']}';
        if (reprise != null) {
          final anc = await base.select('SELECT role,etat FROM appareils WHERE uuid=?', [reprise]);
          if (anc.isEmpty || anc.first['role'] != 'fileul') throw Err(404, 'appareil_inconnu', 'Le poste à reprendre est inconnu de la mère (ou n’est pas un fileul).');
          await refuserSiDejaRepris(reprise);
        }
        final att = attributionDe(b);
        await refuserSiUtilisateurDejaAppaire(att.utilisateur);
        final ttl = await validiteChoisieMs(b);
        final expire = maintenantMs() + ttl;
        final ref = uuid7();
        await base.exec('INSERT INTO codes(code,etiquette,role,expire,profil,fonction,service,reprise,ref,utilisateur,utilisateur_libelle,cree_le,par) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?)',
            [code, b['etiquette'] ?? '', roleCode, expire, aff.profil, aff.fonction, aff.service, reprise, ref, att.utilisateur, att.libelle, maintenantMs(), b['par']]);
        await journalAppairage(appEvtCodeEmis, ref: ref, etiquette: b['etiquette'], role: roleCode, utilisateur: att.utilisateur, utilisateurLibelle: att.libelle, profil: aff.profil, par: b['par']);
        // La DURÉE DE VALIDITÉ est le RÉGLAGE de la mère (daté, borné), jamais une valeur écrite dans la console : elle est rendue avec le code.
        return {'code': code, 'ref': ref, 'expire': expire, 'validite_s': ttl ~/ 1000};
      case 'POST /appairage':
        final r = await base.select('SELECT * FROM codes WHERE code=?', ['${b['code'] ?? ''}']);
        // Un ÉCHEC d'appairage est nommé ET journalisé (sans le code saisi) : la cloche des gestionnaires de l'appairage le dit.
        Future<Never> echec(String code, String motif, [Map<String, Object?>? c]) async {
          await journalAppairage(appEvtEchec, ref: c?['ref'] as String?, etiquette: c?['etiquette'], role: c?['role'] ?? 'fileul', utilisateurLibelle: c?['utilisateur_libelle'], motifCode: code);
          throw Err(403, code, motif);
        }
        if (r.isEmpty) await echec('code_invalide', 'Code d’appairage inconnu.');
        final c = r.first;
        if (((c['annule'] ?? 0) as int) != 0) await echec('code_annule', 'Ce code a été annulé sur la mère.', c);
        if ((c['utilise'] as int) != 0) await echec('code_utilise', 'Ce code a déjà servi (usage unique).', c);
        if (maintenantMs() > (c['expire'] as int)) await echec('code_expire', 'Ce code a expiré.', c);
        // Un code émis à l'APPROBATION d'une demande d'accès ne sert qu'au poste qui a déposé la demande : saisi ailleurs, il est inconnu.
        final pour = '${c['pour_appareil'] ?? ''}';
        if (pour.isNotEmpty && pour != '${b['uuid'] ?? ''}') await echec('code_invalide', 'Code d’appairage inconnu.', c);
        // Un poste ne se reprend qu'UNE fois : deux codes de reprise émis pour le même poste, le second à passer est refusé AVANT de se consumer.
        final aReprendre = c['reprise'] as String?;
        if (aReprendre != null && aReprendre.isNotEmpty) await refuserSiDejaRepris(aReprendre);
        await base.exec('UPDATE codes SET utilise=1, appareil=? WHERE code=?', [b['uuid'], c['code']]);
        await base.exec('INSERT INTO appareils(uuid,etiquette,role,etat,appaire_le,profil,fonction,utilisateur,utilisateur_libelle,code_ref) VALUES(?,?,?,?,?,?,?,?,?,?)',
            [b['uuid'], c['etiquette'], c['role'], 'actif', maintenantMs(), c['profil'], c['fonction'], c['utilisateur'], c['utilisateur_libelle'], c['ref']]);
        await journalAppairage(appEvtAppareilAppaire,
            ref: c['ref'] as String?, appareil: '${b['uuid']}', etiquette: c['etiquette'], role: c['role'], utilisateur: c['utilisateur'], utilisateurLibelle: c['utilisateur_libelle'], profil: c['profil']);
        // REPRISE D'IDENTITÉ : les plages de numéros et les baux du poste remplacé passent au nouveau (ce qui rend ses saisies en file REJOUABLES : un code de dossier ne s'accepte que dans la
        // plage de son poste) ; l'ancien est RÉVOQUÉ (RG-14 : il reste au registre). Les opérations déjà confirmées ne bougent pas.
        final repriseDe = c['reprise'] as String?;
        Map<String, Object?>? reprisePassee;
        if (repriseDe != null && repriseDe.isNotEmpty) {
          final nPlages = (await base.select('SELECT COUNT(*) AS n FROM plages WHERE appareil=?', [repriseDe])).first['n'];
          final nBaux = (await base.select('SELECT COUNT(*) AS n FROM baux WHERE appareil=?', [repriseDe])).first['n'];
          reprisePassee = {'de': repriseDe, 'plages': nPlages, 'baux': nBaux};
          await base.exec('UPDATE plages SET appareil=? WHERE appareil=?', [b['uuid'], repriseDe]);
          await base.exec('UPDATE baux SET appareil=? WHERE appareil=?', [b['uuid'], repriseDe]);
          await base.exec("UPDATE appareils SET etat='revoque' WHERE uuid=?", [repriseDe]);
          await evenement('info', 'appairage', 'Reprise d’identité : le poste $repriseDe est remplacé par ${b['uuid']} (plages et baux repris, ancien poste révoqué)');
        }
        return {
          'epoch': await base.metaInt('epoch'),
          ...await emettreJetons(b['uuid'] as String),
          if (c['profil'] != null) 'profil': c['profil'],
          if (c['utilisateur'] != null) 'utilisateur': c['utilisateur'],
          if (reprisePassee != null) 'reprise': reprisePassee
        };
      case 'POST /renouveler':
        final m = RegExp(r'^([^.]+)\.(.+)$').firstMatch('${b['renouvellement'] ?? ''}');
        final rr = m == null ? null : await base.select('SELECT * FROM appareils WHERE uuid=?', [m.group(1)]);
        if (rr == null || rr.isEmpty || rr.first['etat'] == 'revoque') throw Err(401, 'appareil_revoque', 'Appareil révoqué.');
        final a = rr.first;
        if (sha256hex(m!.group(2)!) != a['renouv_hash']) {
          await base.exec("UPDATE appareils SET etat='revoque' WHERE uuid=?", [a['uuid']]);
          throw Err(401, 'appareil_revoque', 'Renouvellement rejoué : appareil révoqué par précaution.');
        }
        return emettreJetons(a['uuid'] as String);
      case 'POST /sync/push':
        final appPush = await auth(req);
        await controlerFormat(req, appPush);
        return pousser(appPush, b);
      case 'GET /sync/pull':
        final app = await auth(req);
        await controlerFormat(req, app);
        final epoch = await base.metaInt('epoch');
        if ((int.tryParse(q['epoch'] ?? '') ?? -1) != epoch) throw Err(409, 'epoch_inconnue', 'Époque inconnue de la mère.', {'epoch_mere': epoch});
        final depuis = int.tryParse(q['depuis'] ?? '') ?? 0;
        final limite = min(int.tryParse(q['limite'] ?? '') ?? 500, 500);
        final page = await tirerPour(app, depuis, limite, q: q);
        await base.exec('UPDATE appareils SET dernier_seq = CASE WHEN dernier_seq > ? THEN dernier_seq ELSE ? END WHERE uuid=?', [depuis, depuis, app.uuid]);
        // ADR-0010 : le relais EN VIGUEUR et, après un changement de relais, l'ordre de s'y relier (le poste garde toutes ses données ; il redemande ses lettres de créance).
        final annonce = app.role == 'fileul' && pont.actif ? {'adresse': adresseRelais, 'a_relier': await base.meta('a_reappairer:${app.uuid}') == '1'} : null;
        return {...page, 'epoch': epoch, 'relais': ?annonce};
      case 'POST /sync/plage':
        final app2 = await auth(req);
        final taille = max(1, min(nb(b['taille']).toInt() == 0 ? 50 : nb(b['taille']).toInt(), 1000));
        return allouerPlage(app2.uuid, b['nom'] ?? 'patients', taille, nb(b['minimum']).toInt(), annee: b['annee']);
      case 'POST /admin/plage':
        // La MÈRE, poste qui crée aussi des dossiers, prend ses numéros dans le même carnet que les fileuls : jamais deux plages qui se chevauchent.
        adminOk(req);
        return allouerPlage('mere', b['nom'] ?? 'patients', max(1, min(nb(b['taille']).toInt() == 0 ? 50 : nb(b['taille']).toInt(), 1000)), nb(b['minimum']).toInt(), annee: b['annee']);
      case 'POST /sync/bail':
        final app3 = await auth(req);
        return base.tx(() async {
          final f = await lire('stock', '${b['article']}');
          if (f == null) throw Err(422, 'fiche_inconnue', 'Article inconnu : ${b['article']}');
          final dispo = (f.data['qte'] as num) - await reserve('${b['article']}');
          final accorde = max(0, min(nb(b['qte']), dispo));
          await base.exec('INSERT INTO baux(appareil,article,reste) VALUES(?,?,?) ON CONFLICT(appareil,article) DO UPDATE SET reste=baux.reste+excluded.reste',
              [app3.uuid, b['article'], accorde]);
          final reste = (await base.select('SELECT reste FROM baux WHERE appareil=? AND article=?', [app3.uuid, b['article']])).first['reste'];
          return {'accorde': accorde, 'reste': reste};
        });
      case 'POST /sync/ack-resync':
        final app4 = await auth(req);
        await base.exec('INSERT INTO acks(marque,appareil) VALUES(?,?) ON CONFLICT DO NOTHING', ['${b['marque']}', app4.uuid]);
        return {'ok': true};
      case 'POST /admin/revoquer':
        adminOk(req);
        await base.exec("UPDATE appareils SET etat='revoque' WHERE uuid=?", [b['uuid']]);
        await evenement('info', 'administration', 'Appareil révoqué : ${b['uuid']}');
        pont.revoquerAuRelais('${b['uuid']}');
        return {'ok': true};
      // --- LE CRUD DE L'APPAIRAGE (portage du 29/11/2026). Aucune suppression (RG-14) : un code s'ANNULE ou se RETIRE DE LA LISTE, un appareil se RÉVOQUE ; la ligne reste au registre. ---
      case 'POST /admin/appareil/tourner-cle':
        // ADR-0010 : une clé d'appareil neuve pour un poste relié au relais (soupçon de fuite, rotation périodique). Rien ne se perd : la bascule se fait à un rang annoncé.
        adminOk(req);
        final tc = await pont.tournerCle('${b['uuid'] ?? ''}');
        await journalAppairage(appEvtAppareilModifie, appareil: '${b['uuid']}', par: b['par'], motif: 'clé du relais tournée');
        return tc;
      case 'POST /admin/appareil/revoquer':
        adminOk(req);
        final refusMotif = appRefusMotif('${b['motif'] ?? ''}');
        if (refusMotif != null) throw Err(422, refusMotif.code, refusMotif.motif, {'geste': refusMotif.geste});
        final ar = await base.select('SELECT * FROM appareils WHERE uuid=?', ['${b['uuid'] ?? ''}']);
        if (ar.isEmpty) throw Err(404, 'appareil_inconnu', 'Appareil inconnu de la mère.', {'geste': 'Actualiser le tableau'});
        if (ar.first['etat'] == 'revoque') throw Err(409, 'deja_revoque', 'Cet appareil est déjà révoqué.', {'geste': 'Actualiser le tableau'});
        await base.exec("UPDATE appareils SET etat='revoque', revoque_le=?, motif_revocation=? WHERE uuid=?", [maintenantMs(), '${b['motif']}'.trim(), b['uuid']]);
        final a0 = ar.first;
        await journalAppairage(appEvtAppareilRevoque,
            appareil: '${b['uuid']}', etiquette: a0['etiquette'], role: a0['role'], utilisateur: a0['utilisateur'], utilisateurLibelle: a0['utilisateur_libelle'], profil: a0['profil'], par: b['par'], motif: '${b['motif']}');
        pont.revoquerAuRelais('${b['uuid']}');
        return {'ok': true};
      case 'POST /admin/appareil/modifier':
        adminOk(req);
        final am = await base.select('SELECT * FROM appareils WHERE uuid=?', ['${b['uuid'] ?? ''}']);
        if (am.isEmpty) throw Err(404, 'appareil_inconnu', 'Appareil inconnu de la mère.', {'geste': 'Actualiser le tableau'});
        final a1 = am.first;
        if (a1['etat'] == 'revoque') throw Err(409, 'appareil_revoque', 'Un appareil révoqué ne se modifie plus.', {'geste': 'Émettre un nouveau code'});
        final etiq = b.containsKey('etiquette') ? '${b['etiquette'] ?? ''}'.trim() : a1['etiquette'];
        if (etiq == null || '$etiq'.isEmpty) throw Err(422, 'nom_requis', 'Le nom de l’appareil est obligatoire.', {'geste': 'Saisir le nom'});
        var util = a1['utilisateur'] as String?, utilLib = a1['utilisateur_libelle'] as String?;
        if (b.containsKey('utilisateur')) {
          final att = attributionDe(b);
          await refuserSiUtilisateurDejaAppaire(att.utilisateur, sauf: '${b['uuid']}');
          util = att.utilisateur;
          utilLib = att.libelle;
        }
        // Le profil d'un MOBILE se fixe par son code (profil et fonction relus à chaque dépôt) : il ne change que par un nouvel appairage. Celui d'un POSTE fileul change ici et se DATE (version du profil).
        var profil = a1['profil'] as String?;
        var versionProfil = a1['profil_version'];
        if (b.containsKey('profil') && a1['role'] == 'fileul') {
          final p = profilPoste(b);
          if (p != profil) {
            profil = p;
            versionProfil = maintenantMs();
          }
        }
        await base.exec('UPDATE appareils SET etiquette=?, utilisateur=?, utilisateur_libelle=?, profil=?, profil_version=? WHERE uuid=?', [etiq, util, utilLib, profil, versionProfil, b['uuid']]);
        await journalAppairage(appEvtAppareilModifie, appareil: '${b['uuid']}', etiquette: etiq, role: a1['role'], utilisateur: util, utilisateurLibelle: utilLib, profil: profil, par: b['par']);
        // Un TÉLÉPHONE dont l'utilisateur attribué change reçoit sa nouvelle identité (nom, rôle, agent) par un message chiffré : il la signe et l'affiche sans nouvel appairage.
        if (a1['role'] == 'mobile' && util != a1['utilisateur']) await pont.publier('${b['uuid']}', {'type': 'attribution', 'utilisateur': await identiteAttribuee(util, utilLib)});
        return {'ok': true, 'profil_version': versionProfil};
      case 'POST /admin/code/retirer':
        // RETIRER DE LA LISTE un code clos (expiré ou annulé), avec motif : jamais de suppression physique (RG-14), le code reste au registre et au journal d'appairage.
        adminOk(req);
        final cx = await base.select('SELECT * FROM codes WHERE ref=?', ['${b['ref'] ?? ''}']);
        if (cx.isEmpty) throw Err(404, 'code_inconnu', 'Code d’appairage inconnu de la mère.', {'geste': 'Actualiser le tableau'});
        final c1 = cx.first;
        if ((c1['utilise'] as int) != 0) throw Err(409, 'code_utilise', 'Ce code a déjà servi : il fait partie de l’appairage de l’appareil.', {'geste': 'Actualiser le tableau'});
        if (((c1['annule'] ?? 0) as int) == 0 && maintenantMs() <= (c1['expire'] as int)) {
          throw Err(409, 'code_ouvert', 'Ce code est encore valable : l’annuler avant de le retirer de la liste.', {'geste': 'Annuler le code'});
        }
        final rmr = appRefusMotif('${b['motif'] ?? ''}');
        if (rmr != null) throw Err(422, rmr.code, rmr.motif, {'geste': rmr.geste});
        await base.exec('UPDATE codes SET masque=1 WHERE ref=?', [b['ref']]);
        await journalAppairage(appEvtCodeRetire,
            ref: '${b['ref']}', etiquette: c1['etiquette'], role: c1['role'], utilisateur: c1['utilisateur'], utilisateurLibelle: c1['utilisateur_libelle'], profil: c1['profil'], par: b['par'], motif: '${b['motif']}'.trim());
        return {'ok': true};
      case 'POST /admin/code/modifier':
      case 'POST /admin/code/annuler':
        adminOk(req);
        final cr = await base.select('SELECT * FROM codes WHERE ref=?', ['${b['ref'] ?? ''}']);
        if (cr.isEmpty) throw Err(404, 'code_inconnu', 'Code d’appairage inconnu de la mère.', {'geste': 'Actualiser le tableau'});
        final c0 = cr.first;
        if ((c0['utilise'] as int) != 0) throw Err(409, 'code_utilise', 'Ce code a déjà servi : modifier l’appareil appairé.', {'geste': 'Actualiser le tableau'});
        if (((c0['annule'] ?? 0) as int) != 0) throw Err(409, 'code_annule', 'Ce code est déjà annulé.', {'geste': 'Actualiser le tableau'});
        if (cle == 'POST /admin/code/annuler') {
          final rm = appRefusMotif('${b['motif'] ?? ''}');
          if (rm != null) throw Err(422, rm.code, rm.motif, {'geste': rm.geste});
          await base.exec('UPDATE codes SET annule=1, motif=? WHERE ref=?', ['${b['motif']}'.trim(), b['ref']]);
          await journalAppairage(appEvtCodeAnnule,
              ref: '${b['ref']}', etiquette: c0['etiquette'], role: c0['role'], utilisateur: c0['utilisateur'], utilisateurLibelle: c0['utilisateur_libelle'], profil: c0['profil'], par: b['par'], motif: '${b['motif']}');
          return {'ok': true};
        }
        if (maintenantMs() > (c0['expire'] as int)) throw Err(409, 'code_expire', 'Ce code a expiré : le régénérer.', {'geste': 'Régénérer le code'});
        final etiqC = b.containsKey('etiquette') ? '${b['etiquette'] ?? ''}'.trim() : '${c0['etiquette'] ?? ''}';
        if (etiqC.isEmpty) throw Err(422, 'nom_requis', 'Le nom de l’appareil est obligatoire.', {'geste': 'Saisir le nom'});
        var utilC = c0['utilisateur'] as String?, libC = c0['utilisateur_libelle'] as String?;
        if (b.containsKey('utilisateur')) {
          final att = attributionDe(b);
          await refuserSiUtilisateurDejaAppaire(att.utilisateur, sauf: '${b['ref']}');
          utilC = att.utilisateur;
          libC = att.libelle;
        }
        final profilC = b.containsKey('profil') && c0['role'] != 'mobile' ? profilPoste(b) : c0['profil'] as String?;
        await base.exec('UPDATE codes SET etiquette=?, utilisateur=?, utilisateur_libelle=?, profil=? WHERE ref=?', [etiqC, utilC, libC, profilC, b['ref']]);
        await journalAppairage(appEvtCodeModifie, ref: '${b['ref']}', etiquette: etiqC, role: c0['role'], utilisateur: utilC, utilisateurLibelle: libC, profil: profilC, par: b['par']);
        return {'ok': true};
      case 'GET /admin/appairage/journal':
        adminOk(req);
        await noterCodesExpires();
        final depuisJ = int.tryParse(q['depuis'] ?? '') ?? 0;
        return {
          'evenements': (await base.select('SELECT * FROM appairage_journal WHERE id>? ORDER BY id LIMIT 200', [depuisJ])).toList(),
        };
      case 'POST /admin/lot':
        adminOk(req);
        return pont.lot(b);
      // LES TROIS LECTURES D'EXPLOITATION DE LA CONSOLE (parité CBG, 24/11/2026) : servies sous le verrou de la route, sans le reprendre ; aucune n'écrit (`console_exploitation.dart`).
      case 'GET /admin/plages-baux':
        adminOk(req);
        return lirePlagesEtBaux(this);
      case 'GET /admin/operations':
        adminOk(req);
        return lireJournalOperations(this, q);
      case 'GET /admin/lots':
        adminOk(req);
        return lireLotsTournee(this);
      case 'POST /admin/debloquer':
        adminOk(req);
        await base.poserMeta('bloque:${b['uuid']}', '');
        return {'ok': true};
      case 'POST /admin/resync':
        adminOk(req);
        final m2 = '${maintenantMs()}';
        await base.poserMeta('resync', m2);
        return {'marque': m2};
      case 'GET /admin/pair/etat':
        adminOk(req);
        return pair.etat();
      case 'POST /admin/pair/trancher':
        adminOk(req);
        return pair.trancher(b);
      case 'GET /admin/etat':
        adminOk(req);
        final marque = await base.meta('resync');
        final marqueOk = (marque == null || marque.isEmpty) ? null : marque;
        return {
          'epoch': await base.metaInt('epoch'),
          'seq_max': await seqMax(),
          'appareils': (await base.select('SELECT uuid,etiquette,role,etat,dernier_contact,dernier_seq,derive_ms,profil,fonction,service,utilisateur,utilisateur_libelle,version,profil_version,appaire_le,revoque_le,motif_revocation,premiere_connexion,mdp_defini FROM appareils')).toList(),
          // ADR-0010 : les appareils « À réappairer » après un changement de relais, et le relais en vigueur.
          'a_reappairer': [for (final r in await base.select("SELECT k FROM meta WHERE k LIKE 'a_reappairer:%' AND v='1'")) '${r['k']}'.substring('a_reappairer:'.length)],
          // LES TÉLÉPHONES APPAIRÉS AVANT L'UTILISATEUR ATTRIBUÉ (24/11/2026) : leur code ne portait aucun utilisateur ; le téléphone n'a pas l'empreinte du code et garde le code PIN. La console
          // les dit « à réappairer » (un code attribué ouvre la première connexion par mot de passe).
          'a_reappairer_pin': [
            for (final r in await base.select(
                "SELECT a.uuid FROM appareils a LEFT JOIN codes c ON c.ref=a.code_ref WHERE a.role='mobile' AND a.etat<>'revoque' AND COALESCE(a.utilisateur,'')<>'' AND COALESCE(c.utilisateur,'')='' AND a.premiere_connexion IS NULL"))
              '${r['uuid']}'
          ],
          'relais_adresse': adresseRelais,
          // Le chemin du dernier échange de chaque poste fileul (`local` ou `relais`) ; absent : jamais échangé.
          'chemins': {for (final r in await base.select("SELECT k, v FROM meta WHERE k LIKE 'chemin:%'")) '${r['k']}'.substring('chemin:'.length): '${r['v']}'},
          // L'ALERTE DE SILENCE PAR POSTE (parité CBG, lot G) : les appareils que le relais dit silencieux, relevés par le pont ; un appareil revenu en sort de lui-même.
          'silences': jsonDecode(await base.meta('silences_relais') ?? '[]'),
          // Les codes ÉMIS et pas encore saisis (jamais le code lui-même, seulement sa RÉFÉRENCE) : le tableau des appareils montre « Code émis » dès l'émission.
          'codes': (await base.select('SELECT ref,etiquette,role,profil,fonction,expire,cree_le,utilisateur,utilisateur_libelle FROM codes WHERE utilise=0 AND COALESCE(annule,0)=0 AND expire>? ORDER BY expire DESC', [maintenantMs()])).toList(),
          // Les codes jamais utilisés et EXPIRÉS ou ANNULÉS (RG-14 : ils restent au registre et au journal d'appairage) ; les 100 derniers. « Retirer de la liste » les masque, sans les supprimer.
          'codes_clos': (await base.select(
                  'SELECT ref,etiquette,role,profil,fonction,expire,cree_le,utilisateur,utilisateur_libelle,COALESCE(annule,0) AS annule,motif FROM codes '
                  'WHERE utilise=0 AND COALESCE(masque,0)=0 AND (COALESCE(annule,0)=1 OR expire<=?) ORDER BY expire DESC LIMIT 100',
                  [maintenantMs()]))
              .toList(),
          'derives': (await base.select('SELECT uuid FROM appareils WHERE derive_ms>?', [_deriveMaxMs])).map((x) => x['uuid']).toList(),
          'conflits_ouverts': (await base.select("SELECT COUNT(*) AS n FROM conflits WHERE etat='ouvert'")).first['n'],
          'resync': {
            'marque': marqueOk,
            'acks': marqueOk == null ? [] : (await base.select('SELECT appareil FROM acks WHERE marque=?', [marqueOk])).map((x) => x['appareil']).toList(),
          },
          'reinit_ouverte': await reinitOuverte(),
          'nb_operations': (await base.select('SELECT COUNT(*) AS n FROM operations')).first['n'],
          'rep_seq': await base.metaInt('rep_seq'),
          'rep_n': await base.metaInt('rep_n'),
          'alertes': pont.alertes,
          'restauration': await base.meta('restauration'),
          'bloques': (await base.select("SELECT k FROM meta WHERE k LIKE 'bloque:%' AND v<>''")).map((x) => (x['k'] as String).substring(7)).toList(),
          'depot': base.dialecte,
        };
      case 'POST /admin/sauvegarder':
        adminOk(req);
        return {'fichier': await sauvegarderChiffre(prefixe: 'manuelle')};
      case 'GET /admin/synchronisation':
        // Décision U 12 : l'écran « Synchronisation » du poste mère (santé des fileuls et des téléphones, battement, boîte du relais, publication).
        adminOk(req);
        return etatSynchronisationMere(this);
      // Indicateurs agrégés de la clinique publiés au relais (port de CBG, ADR-0007 de CBG) : état et réglages, aperçu exact, réglage, publication immédiate.
      case 'GET /admin/indicateurs-clinique':
        adminOk(req);
        return pont.indicateurs.etat();
      case 'GET /admin/indicateurs-clinique/apercu':
        adminOk(req);
        return {'instantane': await pont.indicateurs.instantane()};
      case 'POST /admin/indicateurs-clinique/reglages':
        adminOk(req);
        return pont.indicateurs.regler(b);
      case 'POST /admin/indicateurs-clinique/publier':
        adminOk(req);
        return pont.indicateurs.publier();
      // « Mon service » (parité CBG) : le poste de la mère remet la vue de chaque service ; la mère la livre au seul téléphone de ce service.
      case 'POST /admin/mon-service':
        adminOk(req);
        return {'envoyes': await pont.indicateurs.diffuserMonService(((b['services'] ?? const {}) as Map).cast<String, Object?>(), forcer: b['forcer'] == true)};
      case 'GET /admin/supervision':
        adminOk(req);
        final controles = await controlesMere(this);
        return {'etat': etatGlobal(controles), 'controles': controles, 'depot': base.dialecte, 'quand': maintenantMs()};
      case 'GET /admin/journal':
        adminOk(req);
        final lim = min(int.tryParse(q['limite'] ?? '') ?? 100, 500);
        return (await base.select('SELECT id,quand,niveau,source,message FROM evenements ORDER BY id DESC LIMIT ?', [lim])).toList();
      case 'GET /admin/liste':
        adminOk(req);
        final lignes = await base.select('SELECT id,data,archive FROM fiches WHERE collection=? ORDER BY id', [q['collection'] ?? '']);
        return [
          for (final r in lignes) {'id': r['id'], 'data': jsonDecode(r['data'] as String), 'archive': (r['archive'] as num) != 0}
        ];
      case 'GET /admin/fiche':
        adminOk(req);
        final f = await lire(q['collection'] ?? '', q['id'] ?? '');
        return f == null ? {'absente': true} : {'data': f.data, 'fieldseq': f.fieldseq, 'archive': f.archive};
      case 'GET /admin/compte':
        adminOk(req);
        return {'n': (await base.select('SELECT COUNT(*) AS n FROM fiches WHERE collection=? AND archive=0', [q['collection']])).first['n']};
      case 'GET /admin/cle/empreinte':
        // L'EMPREINTE de la clé de clinique (SHA-256 des octets de la clé, jamais la clé) : l'écran « Clé de clinique » la montre, à noter sur le scellé ; le poste neuf la contrôle à la restauration de la clé.
        adminOk(req);
        return {'empreinte': empreinteCleOctets(base64.decode(pont.cleBase64))};
      case 'GET /admin/empreinte':
        adminOk(req);
        final rows = (await base.select('SELECT collection,id,data,archive FROM fiches ORDER BY collection,id')).toList();
        return {'empreinte': sha256hex(enJson(rows)), 'n': rows.length};
      case 'GET /admin/conflits':
        adminOk(req);
        return (await base.select('SELECT * FROM conflits ORDER BY id')).toList();
      case 'POST /admin/trancher':
        adminOk(req);
        return base.tx(() async {
          final r = await base.select('SELECT * FROM conflits WHERE id=?', [b['id']]);
          if (r.isEmpty || r.first['etat'] != 'ouvert') throw Err(422, 'conflit_inconnu', 'Conflit inexistant ou déjà tranché.');
          final c = r.first;
          if (b['decision'] == 'b') {
            final f = (await lire(c['collection'] as String, c['fiche'] as String))!;
            final val = jsonDecode(c['b'] as String);
            final op = {'id': 'tranche-${c['id']}-${uuid7()}', 'collection': c['collection'], 'fiche': c['fiche'], 'type': 'modifier', 'champs': {c['champ']: val}, 'hlc': maintenantMs()};
            final seq = await journaliser(op, {c['champ'] as String: val}, 'mere');
            f.data[c['champ'] as String] = val;
            f.fieldseq[c['champ'] as String] = seq;
            await ecrire(c['collection'] as String, c['fiche'] as String, f);
          }
          await base.exec("UPDATE conflits SET etat='tranche', decision=? WHERE id=?", [b['decision'], c['id']]);
          return {'ok': true};
        });
      case 'POST /admin/referentiel':
        adminOk(req);
        return base.tx(() async {
          final existe = await lire('${b['collection']}', '${b['fiche']}');
          final champs = ((b['champs'] ?? {}) as Map).cast<String, Object?>();
          // `type: restaurer` : la mère remet en activité une fiche qu'elle a archivée (D6, RG-14) ; toute autre valeur est ignorée.
          final restaure = b['type'] == 'restaurer' && existe != null;
          final op = <String, Object?>{
            'id': 'ref-${uuid7()}', 'collection': b['collection'], 'fiche': b['fiche'], 'type': restaure ? 'restaurer' : (existe != null ? 'modifier' : 'creer'),
            'champs': champs, 'hlc': maintenantMs(), 'vu': <String, Object?>{},
          };
          if (existe != null && !restaure) op['vu'] = {for (final k in champs.keys) k: nb(existe.fieldseq[k])};
          return traiter(op, Appareil('mere', 'mere'));
        });
      case 'POST /admin/stock':
        adminOk(req);
        return base.tx(() => traiter({
              'id': 'stk-${uuid7()}', 'collection': 'stock', 'fiche': b['article'], 'type': 'creer', 'champs': {'qte': b['qte']}, 'hlc': maintenantMs(),
            }, Appareil('mere', 'mere')));
      case 'POST /admin/reinit-fenetre':
        adminOk(req);
        await base.poserMeta('reinit_ouverte', b['ouvrir'] == true ? 1 : 0);
        await base.poserMeta('reinit_ouverte_ms', b['ouvrir'] == true ? maintenantMs() : 0);
        return {'ouverte': b['ouvrir'] == true, 'duree_minutes': (await fenetreReinit()).inMinutes};
      case 'POST /admin/reinitialiser':
        adminOk(req);
        return reinitialiser(b);
    }
    throw Err(404, 'route_inconnue', 'Route inconnue.');
  }

  /// Les collections que la mise en production ne touche JAMAIS à la mère : les essentielles du moteur, les référentiels (famille R : la mère seule les écrit, donc aussi la configuration
  /// diffusée aux postes), les hachés de mots de passe, le battement des postes et les variations de compteur.
  Set<String> get collectionsConserveesParArchivage => {
        ...essentielles,
        for (final e in familles.entries)
          if (e.value == 'R') e.key,
        'identifiants',
        'postesClinique',
        'deltasCompteurs',
      };

  /// `POST /admin/reinitialiser` : la mise en production de la mère (parité CBG, décision D6 de la Direction du 09/11/2026, RG-14). DEUX modes, et le défaut ARCHIVE :
  ///
  /// * `archiver` (défaut, motif OBLIGATOIRE) : chaque fiche ACTIVE des collections d'activité passe à l'état archivé par deux opérations standard du journal (`modifier` des marques, puis
  ///   `archiver`), donc propagées aux fileuls et aux mobiles comme n'importe quel archivage, sans purge ni changement d'époque. Les brouillons sont archivés comme les autres. L'époque et la
  ///   numérotation ne bougent pas : un code archivé n'est jamais réattribué (RG-01). Rend le bilan par collection.
  /// * `supprimer` (exige `suppression_physique: true`) : le vidage destructif d'origine, qui CONTREDIT RG-14. Gardé pour remettre à neuf une mère d'essai.
  ///
  /// Mêmes garde-fous dans les deux cas : fenêtre ouverte (réglage `mere.fenetreReinitMinutes`), nom de la clinique à l'identique, second profil, sauvegarde préalable non désactivable.
  Future<Map<String, Object?>> reinitialiser(Map<String, Object?> b) async {
    final mode = '${b['mode'] ?? 'archiver'}';
    if (mode != 'archiver' && mode != 'supprimer') throw Err(422, 'mode_invalide', 'Mode de réinitialisation inconnu : $mode (archiver ou supprimer).');
    if (!await reinitOuverte()) throw Err(403, 'reinit_fermee', 'La réinitialisation est fermée : l’administrateur doit ouvrir la fenêtre.');
    if (b['confirmation'] != _clinique) throw Err(422, 'confirmation_invalide', 'Saisir le nom de la clinique pour confirmer.');
    if (b['second'] == null || b['second'] == '' || b['second'] == false) throw Err(422, 'second_profil_requis', 'Un second profil (Direction) doit confirmer.');
    final motif = '${b['motif'] ?? ''}'.trim();
    if (mode == 'archiver' && motif.isEmpty) throw Err(422, 'motif_requis', 'Un motif est obligatoire pour archiver le jeu de démonstration (journalisé, RG-12).');
    if (mode == 'supprimer' && b['suppression_physique'] != true) {
      throw Err(422, 'suppression_physique_non_confirmee', 'La suppression physique contredit RG-14 : la confirmer explicitement (suppression_physique), ou archiver le jeu de démonstration.');
    }
    final sauvegarde = await base.sauvegarder('avant-reinit');
    if (mode == 'archiver') {
      await evenement('alerte', 'administration', 'Archivage du jeu de démonstration (motif : $motif ; second profil : ${b['second']} ; sauvegarde préalable : $sauvegarde)');
      final conservees = collectionsConserveesParArchivage;
      final archivees = <String, int>{}, brouillons = <String, int>{};
      final marques = <String, Object?>{'_archiveLe': DateTime.now().toIso8601String(), '_archivePar': 'mere', '_motifArchivage': cfbMotifArchivageJeuDemo};
      Future<void> archiver(String c, String id, Fiche f) async {
        // Deux opérations STANDARD que tout récepteur (fileul, mobile, restauration du relais) sait déjà rejouer : aucun type nouveau, donc aucun récepteur à toucher.
        final seq = await journaliser({'id': 'archi-m-${uuid7()}', 'collection': c, 'fiche': id, 'type': 'modifier', 'hlc': maintenantMs()}, marques, 'mere');
        await journaliser({'id': 'archi-a-${uuid7()}', 'collection': c, 'fiche': id, 'type': 'archiver', 'hlc': maintenantMs()}, <String, Object?>{}, 'mere');
        f.archive = true;
        f.data.addAll(marques);
        for (final k in marques.keys) {
          f.fieldseq[k] = seq;
        }
        await ecrire(c, id, f);
        archivees[c] = (archivees[c] ?? 0) + 1;
      }

      await base.tx(() async {
        final collections = [for (final r in await base.select('SELECT DISTINCT collection FROM fiches ORDER BY collection')) r['collection'] as String];
        for (final c in collections) {
          if (conservees.contains(c)) continue;
          for (final r in await base.select('SELECT id FROM fiches WHERE collection=? AND archive=0 ORDER BY id', [c])) {
            final id = r['id'] as String;
            final f = (await lire(c, id))!;
            if (f.data['statut'] == 'brouillon') brouillons[c] = (brouillons[c] ?? 0) + 1;
            await archiver(c, id, f);
          }
        }
        // Les fiches FICTIVES des collections conservées (`cfbFichesDuJeuConservees`) sont du jeu : archivées aussi ; une fiche réelle n'est jamais touchée.
        for (final c in cfbFichesDuJeuConservees.keys) {
          for (final r in await base.select('SELECT id FROM fiches WHERE collection=? AND archive=0 ORDER BY id', [c])) {
            final id = r['id'] as String;
            final f = (await lire(c, id))!;
            if (cfbEstFicheDuJeuConservee(c, f.data)) await archiver(c, id, f);
          }
        }
        await base.poserMeta('reinit_ouverte', 0);
        await base.poserMeta('reinit_ouverte_ms', 0);
      });
      final total = archivees.values.fold<int>(0, (a, n) => a + n);
      await evenement('info', 'administration',
          'Archivage du jeu de démonstration : $total fiche(s) archivée(s) dans ${archivees.length} collection(s), dont ${brouillons.values.fold<int>(0, (a, n) => a + n)} brouillon(s)');
      return {'mode': 'archiver', 'sauvegarde': sauvegarde, 'epoch': await base.metaInt('epoch'), 'archivees': archivees, 'brouillons': brouillons, 'total': total, 'motif': cfbMotifArchivageJeuDemo};
    }
    await evenement('alerte', 'administration', 'Réinitialisation des données : SUPPRESSION PHYSIQUE (sauvegarde préalable : $sauvegarde)');
    await base.tx(() async {
      final liste = essentielles.map((c) => "'$c'").join(',');
      await base.exec('DELETE FROM operations WHERE collection NOT IN ($liste)');
      await base.exec('DELETE FROM fiches WHERE collection NOT IN ($liste)');
      for (final t in ['resultats', 'conflits', 'plages', 'baux', 'acks', 'portee']) {
        await base.exec('DELETE FROM $t');
      }
      await base.poserMeta('epoch', await base.metaInt('epoch') + 1);
      await base.poserMeta('reinit_ouverte', 0);
      await base.poserMeta('reinit_ouverte_ms', 0);
      await base.exec("DELETE FROM meta WHERE k LIKE 'next_patient%'");
      await base.poserMeta(Mere.cleSeriePatients(DateTime.now().year), rangInitialSeriePatients);
      await base.poserMeta('marqueur_epoch', 1);
    });
    return {'mode': 'supprimer', 'sauvegarde': sauvegarde, 'epoch': await base.metaInt('epoch')};
  }

  /// Lot 5 : les routes d'administration de la copie hors site, HORS verrou (elles travaillent sur le réseau et le disque ; seules les lectures et écritures de la base prennent le verrou).
  Future<Object?> routeHorsSite(String cle, HttpRequest req, Map<String, Object?> b, Map<String, String> q) async {
    adminOk(req);
    try {
      switch (cle) {
        case 'GET /admin/horssite/etat':
          return await horsSite.etat();
        case 'GET /admin/horssite/copies':
          return {'copies': await horsSite.copies(q['type'] ?? 'magasin')};
        case 'POST /admin/horssite/lancer':
          return await horsSite.lancer('${b['type']}', manuel: true);
        case 'POST /admin/horssite/controler':
          return await horsSite.controler();
        case 'POST /admin/horssite/restaurer':
          return await horsSite.restaurer(type: '${b['type']}', copie: '${b['copie']}', cible: '${b['cible']}');
      }
    } on ErreurSauvegarde catch (e) {
      final statut = switch (e.code) {
        'HORSSITE_DESACTIVEE' || 'COPIE_EN_COURS' || 'CIBLE_EXISTE' => 409,
        'SAUVEGARDE_TROP_GROSSE' => 413,
        'ESPACE_RELAIS_INSUFFISANT' => 507,
        'DOSSIER_INTROUVABLE' => 503,
        _ => (e.refus.plus['statut'] as int?) ?? 422,
      };
      throw Err(statut, e.code, e.refus.motif, {'geste': e.refus.geste, ...e.refus.plus});
    }
    throw Err(404, 'route_inconnue', 'Route inconnue.');
  }

  MatriceDroits? _matriceSms;

  /// Le geste réservé `regler_passerelle_sms` (fiche RBAC, défaut administrateur et DAF) : contrôlé ICI à chaque geste d'écriture de la passerelle, sur le rôle déclaré par le poste
  /// (`x-sigh-role`). Sans rôle, sans matrice lisible ou sans le droit : refus nommé (403), jamais un accès par défaut.
  void exigerGesteSms([String? role]) {
    if (role == null || role.isEmpty) throw Err(403, 'ROLE_REQUIS', 'le rôle de l\'agent n\'est pas déclaré', {'geste': 'Mettre le poste à jour.'});
    final MatriceDroits m;
    try {
      m = _matriceSms ??= chargerMatriceRbac(cfg.matriceChemin);
    } on ErreurFichier catch (e) {
      throw Err(503, e.refus.code, e.refus.motif, {'geste': e.refus.geste});
    }
    if (!m.droitGeste(role, smsGesteRegler)) {
      throw Err(403, 'GESTE_RESERVE', 'le réglage de la passerelle SMS est un droit réservé de la fiche RBAC', {'geste': 'Demander à l\'administrateur ou à la Directrice Administrative.'});
    }
  }

  /// Lot SMS-R : les routes d'administration des envois automatiques de SMS, HORS verrou (réseau). Réservées à la mère de cette machine (secret d'administration).
  Future<Object?> routeSms(String cle, HttpRequest req, Map<String, Object?> b, Map<String, String> q) async {
    adminOk(req);
    try {
      switch (cle) {
        case 'GET /admin/sms/etat':
          return await sms.etat();
        case 'POST /admin/sms/passe':
          exigerGesteSms(req.headers.value('x-sigh-role'));
          return await sms.passe(manuel: true);
        case 'POST /admin/sms/tester':
          exigerGesteSms(req.headers.value('x-sigh-role'));
          return await sms.tester('${b['numero'] ?? ''}');
        case 'GET /admin/sms/journal':
          return {'messages': await sms.journal()};
        // Les SMS composés à la main (passerelle manuelle, port de CBG) : lecture libre, écriture réservée au geste `regler_passerelle_sms` (contrôlé ici, jamais seulement à l'écran).
        case 'GET /admin/sms/manuel':
          return await sms.manuelEtat();
        case 'POST /admin/sms/manuel/reglage':
          exigerGesteSms(req.headers.value('x-sigh-role'));
          return await sms.manuelRegler(b);
        case 'POST /admin/sms/manuel/envoyer':
          exigerGesteSms(req.headers.value('x-sigh-role'));
          return await sms.manuelEnvoyer(b);
        case 'POST /admin/sms/manuel/releve':
          exigerGesteSms(req.headers.value('x-sigh-role'));
          return {'changes': await sms.manuelReleverStatuts()};
      }
    } on ErreurSms catch (e) {
      throw Err(e.statut, e.code, e.motif, {'geste': e.geste});
    }
    throw Err(404, 'route_inconnue', 'Route inconnue.');
  }

  /// Sauvegarde chiffrée (AES-256-GCM, clé de clinique) : le fichier en clair n'existe que le temps de l'écriture.
  /// Conserve les `conservation` dernières ; rend le chemin du fichier chiffré. Appelée sous le verrou.
  Future<String> sauvegarderChiffre({String prefixe = 'quotidienne'}) async {
    final clair = await base.sauvegarder(prefixe, dossier: cfg.dossierSauvegardes);
    final fichier = File(clair);
    final chiffre = File('$clair.enc');
    chiffre.writeAsBytesSync(await pont.env.chiffrerOctets(fichier.readAsBytesSync(), 'sauvegarde-mere'));
    fichier.deleteSync();
    final dossier = Directory(cfg.dossierSauvegardes);
    final anciennes = dossier.listSync().whereType<File>().where((f) => f.path.contains('.$prefixe-') && f.path.endsWith('.enc')).toList()..sort((a, b) => a.path.compareTo(b.path));
    for (final f in anciennes.take(anciennes.length > cfg.conservation ? anciennes.length - cfg.conservation : 0)) {
      f.deleteSync();
    }
    await base.poserMeta('derniere_sauvegarde', maintenantMs());
    await evenement('info', 'sauvegarde', 'Sauvegarde chiffrée : ${chiffre.path}');
    return chiffre.path;
  }

  /// CHANGER DE RELAIS (ADR-0010, portage de SIGH-CBG) : la mère se relie à un NOUVEAU relais (adresse et secret). Le nouveau relais est ÉPROUVÉ d'abord (battement, activation) : un refus
  /// ne change rien. Les appareils passés par le relais sont marqués « À réappairer » (un poste qui joint la mère se relie seul, en gardant toutes ses données et en redéposant ce
  /// qui n'était pas accusé) ; les boîtes du nouveau relais repartent au rang 1 ; chaque téléphone reçoit l'annonce avec l'adresse du nouveau relais. Les services qui ont gardé l'ancienne
  /// adresse (SMS, copie hors site) la relisent au redémarrage de la mère.
  Future<Object?> changerRelais(HttpRequest req, Map<String, Object?> b) async {
    adminOk(req);
    final adresse = normaliserAdresseRelais('${b['adresse'] ?? ''}');
    final secret = '${b['secret'] ?? ''}';
    if (!adresseRelaisValide(adresse)) {
      throw Err(422, 'adresse_relais_invalide', 'L’adresse « $adresse » n’est pas celle d’un relais.', {'geste': 'Saisir l’adresse complète du nouveau relais, en https://'});
    }
    if (secret.isEmpty) throw Err(422, 'secret_requis', 'Le secret de la mère du NOUVEAU relais est obligatoire.', {'geste': 'Recopier RELAIS_SECRET_MERE du fichier .env du nouveau relais'});
    if (adresse == adresseRelais) throw Err(409, 'meme_relais', 'C’est déjà le relais de la clinique.', {'geste': 'Saisir l’adresse du nouveau relais'});
    final delai = Duration(milliseconds: cfg.delaiReponseMs);
    final c = HttpClient()..connectionTimeout = delai;
    try {
      for (final (chemin, corps) in [
        ('/mere/battement', <String, Object?>{}),
        ('/mere/activer', <String, Object?>{'uuid': '${b['uuid'] ?? 'mere'}', 'etiquette': '${b['etiquette'] ?? 'Poste mère'}'}),
      ]) {
        final r = await c.postUrl(Uri.parse('$adresse$chemin')).timeout(delai);
        r.headers.contentType = ContentType.json;
        r.headers.set('x-mere', secret);
        r.add(utf8.encode(enJson(corps)));
        final rep = await r.close().timeout(delai);
        final t = await utf8.decoder.bind(rep).join().timeout(delai);
        if (rep.statusCode >= 400) {
          final j = t.trim().startsWith('{') ? (jsonDecode(t) as Map) : const {};
          throw Err(409, '${j['code'] ?? 'relais_refuse'}', 'Le nouveau relais refuse la mère (${j['code'] ?? rep.statusCode}) : rien n’a changé.', {'geste': 'Vérifier le secret de la mère du nouveau relais (RELAIS_SECRET_MERE), puis recommencer'});
        }
      }
    } on Err {
      rethrow;
    } catch (_) {
      throw Err(503, 'relais_injoignable', 'Le nouveau relais ne répond pas à $adresse : rien n’a changé.', {'geste': 'Vérifier l’adresse (https, certificat valide) et que le relais est installé, puis recommencer'});
    } finally {
      c.close(force: true);
    }
    final ancienne = adresseRelais;
    // Avant de quitter l'ancien relais, la mère dépose dans la boîte de chaque téléphone actif l'annonce « à réappairer » (avec l'adresse du nouveau relais). Au mieux : ancien relais éteint, le téléphone le dira.
    if (ancienne.isNotEmpty && pont.actif) {
      try {
        await verrou.executer(() async {
          for (final t in await base.select("SELECT uuid FROM appareils WHERE etat='actif' AND role='mobile'")) {
            await pont.publier('${t['uuid']}', {'type': 'a_reappairer', 'adresse': adresse});
          }
        });
        await pont.expedier().timeout(delai * 4);
      } catch (_) {/* ancien relais injoignable : rien n'empêche le changement */}
    }
    final marques = await verrou.executer(() async {
      await base.poserMeta('relais_adresse', adresse);
      await base.poserMeta('relais_secret', secret);
      cfg.relais = adresse;
      cfg.secretRelais = secret;
      await base.poserMeta('rep_n', 0);
      await base.poserMeta('rep_seq', 0);
      // La file de sortie est celle des boîtes de l'ANCIEN relais (rangs 1, 2, … par appareil) : les boîtes du nouveau repartent au rang 1 ; ce qui n'était pas relevé est republié.
      await base.exec('DELETE FROM sortie');
      var n = 0;
      for (final a in await base.select("SELECT uuid, role FROM appareils WHERE etat='actif'")) {
        final uuid = '${a['uuid']}';
        final parRelais = a['role'] == 'mobile' || (await base.meta('cle_relais:$uuid') ?? '').isNotEmpty;
        for (final k in const ['recu_n', 'bloque', 'sortie_n', 'sortie_seq', 'droits_ok', 'parametres_ok', 'fr_seq', 'fr_abo', 'fr_ack', 'fr_poste', 'fr_resync', 'cle_relais', 'cle_relais_prec', 'cle_bascule_n', 'accuse_vers_mere', 'accuse_vers_mobile', 'comptes_v']) {
          await base.exec('DELETE FROM meta WHERE k=?', ['$k:$uuid']);
        }
        if (parRelais) {
          await base.poserMeta('a_reappairer:$uuid', 1);
          n++;
        }
      }
      await base.exec("DELETE FROM meta WHERE k LIKE 'cle_code:%'");
      await evenement('info', 'relais', 'Relais changé : $ancienne → $adresse ; $n appareil(s) à réappairer');
      await journalAppairage(appEvtAppareilModifie, etiquette: 'Relais de la clinique', par: b['par'], motif: 'relais changé : $n appareil(s) à réappairer');
      return n;
    });
    return {'ok': true, 'adresse': adresse, 'a_reappairer': marques};
  }

  /// Le code d'un mobile : la base d'abord (sous verrou), puis le relais (réseau, hors verrou : une panne d'Internet ne doit jamais bloquer les postes de la clinique).
  /// Un téléphone ne parle qu'au relais (manuel de configuration, 3.8) :
  ///  * sans relais configuré, AUCUN code n'est créé et le refus est nommé (`relais_non_configure`) ;
  ///  * un relais qui ne répond pas (`relais_injoignable`) ou qui refuse le code (`relais_refuse_code`) : le code jamais émis est ANNULÉ (il reste au registre, RG-14, avec ce motif),
  ///    aucun téléphone ne peut l'utiliser, et le refus est nommé avec son geste ; jamais une erreur brute.
  Future<Object?> codeMobile(HttpRequest req, Map<String, Object?> b) async {
    adminOk(req);
    if (!pont.actif) {
      throw Err(409, 'relais_non_configure', 'La mère n’a pas de relais configuré : un téléphone ne peut pas s’appairer, aucun code n’a été créé.',
          {'geste': 'Renseigner l’adresse et le secret du relais (écran Relais, « Changer de relais »), puis générer le code'});
    }
    final code = codeAppairage();
    final aff = await affectationMobile(b);
    final ref = uuid7();
    final (:ttl, :att, :expire) = await verrou.executer(() async {
      final att = attributionDe(b);
      await refuserSiUtilisateurDejaAppaire(att.utilisateur);
      final ttl = await validiteChoisieMs(b);
      final expire = maintenantMs() + ttl;
      await base.exec('INSERT INTO codes(code,etiquette,role,expire,profil,fonction,service,ref,utilisateur,utilisateur_libelle,cree_le,par) VALUES(?,?,?,?,?,?,?,?,?,?,?,?)',
          [code, b['etiquette'] ?? '', 'mobile', expire, aff.profil, aff.fonction, aff.service, ref, att.utilisateur, att.libelle, maintenantMs(), b['par']]);
      return (ttl: ttl, att: att, expire: expire);
    });
    // Le relais ne reçoit que l'empreinte ET, comme étiquette d'affichage (jamais une autorité), le profil et la fonction du code, avec la MÊME échéance que celle annoncée à la console.
    try {
      await pont.declarerCode(sha256hex(code), profil: aff.profil, fonction: aff.fonction, expireLe: expire);
    } catch (e) {
      final refuse = e is Err && e.statut != 0;
      final motifLigne = refuse
          ? 'relais_refuse_code (${e.code}) : code jamais émis. Vérifier le secret de la mère et l’adresse du relais, puis générer un nouveau code'
          : 'relais_injoignable : code jamais émis. Vérifier l’adresse du relais et la connexion, puis générer un nouveau code';
      await verrou.executer(() => base.exec('UPDATE codes SET annule=1, motif=?, expire_note=1 WHERE code=?', [motifLigne, code]));
      if (refuse) {
        final motifRelais = '${e.corps['motif'] ?? ''}';
        throw Err(503, 'relais_refuse_code', 'Le relais a refusé le code d’appairage (${e.code}${motifRelais.isEmpty ? '' : ' : $motifRelais'}).',
            {'geste': 'Vérifier le secret de la mère et l’adresse du relais (écran Relais), puis générer un nouveau code'});
      }
      throw Err(503, 'relais_injoignable', 'Le relais ne répond pas : le code n’a pas été émis, aucun téléphone ne pourrait l’utiliser.',
          {'geste': 'Vérifier l’adresse du relais et la connexion Internet de ce poste, puis générer un nouveau code'});
    }
    await verrou.executer(() => journalAppairage(appEvtCodeEmis, ref: ref, etiquette: b['etiquette'], role: 'mobile', utilisateur: att.utilisateur, utilisateurLibelle: att.libelle, profil: aff.profil, par: b['par']));
    // Comme pour un poste : la durée de validité est celle de la mère, rendue avec le code (l'écran ne l'écrit jamais).
    return {
      'code': code,
      'ref': ref,
      'cle': pont.cleBase64,
      'profil': aff.profil,
      'fonction': aff.fonction,
      'service': aff.service,
      'expire': expire,
      'validite_s': ttl ~/ 1000,
      if (att.utilisateur != null) 'utilisateur': att.utilisateur,
    };
  }

  Future<void> demarrer() async {
    _serveur = await HttpServer.bind(cfg.ecouteReseau ? InternetAddress.anyIPv4 : InternetAddress.loopbackIPv4, cfg.port);
    pont.demarrer();
    horsSite.demarrer();
    sms.demarrer();
    satisfaction.demarrer();
    // Sauvegarde quotidienne : toutes les 5 minutes on regarde si l'heure est venue et si la dernière a plus de 20 h.
    _sauvegardeur = Timer.periodic(const Duration(minutes: 5), (_) async {
      try {
        // Le délai minimal depuis la précédente est un RÉGLAGE daté (`mere.delaiSauvegardeQuotidienneHeures`, 20 h d'attente), jamais un littéral (règle de paramétrage de la Direction).
        final delaiMs = await seuilMere(base, mereCleDelaiSauvegardeQuotidienne, DateTime.fromMillisecondsSinceEpoch(maintenantMs())) * 3600 * 1000;
        final due = DateTime.now().hour >= cfg.heureSauvegarde && maintenantMs() - await base.metaInt('derniere_sauvegarde') > delaiMs;
        if (due) await verrou.executer(() => sauvegarderChiffre());
      } catch (e) {
        evenementAsync('erreur', 'sauvegarde', 'Sauvegarde quotidienne impossible : $e');
      }
    });
    _serveur!.listen((req) async {
      // Les routes de FICHIERS portent des octets, pas du JSON : elles ont leur propre lecture du corps (`fichiers_mere.dart`).
      if (req.uri.path.startsWith('/fichiers/')) {
        final fm = fichiersMere;
        if (fm == null) {
          try {
            await repondre(req, 503, {'code': 'FICHIERS_NON_ACTIVES', 'motif': 'cette mère ne tient pas de fichiers numérisés', 'geste': 'Activer le dossier des fichiers à la configuration de la mère.'});
          } catch (_) {}
        } else {
          await fm.traiter(req);
        }
        return;
      }
      // Un client qui part pendant la lecture du corps (arrêt de la mère, coupure) n'a plus personne à qui répondre : jamais une erreur détachée.
      final Map<String, Object?> b;
      try {
        b = await corpsJson(req);
      } on HttpException {
        return;
      }
      final q = req.uri.queryParameters;
      int statut = 200;
      Object? out;
      try {
        final cle = '${req.method} ${req.uri.path}';
        out = cle == 'POST /admin/code-mobile'
            ? await codeMobile(req, b)
            : cle == 'POST /admin/relais/changer'
                ? await changerRelais(req, b) // réseau (nouveau relais) : jamais sous le verrou de la base
            : cle == 'POST /sync/relais'
                ? await liaisonRelaisFileul(req) // réseau (relais) : jamais sous le verrou de la base
            : cle == 'POST /admin/code-relais'
                ? await codeRelaisPoste(req, b) // réseau (relais) : jamais sous le verrou de la base
            : req.uri.path == '/acces' || req.uri.path.startsWith('/acces/') || req.uri.path.startsWith('/admin/acces/')
                ? await acces.route(cle, req, b, q) // chiffrement hors verrou ; la base sous le verrou, dans la route
            : req.uri.path.startsWith('/admin/synchro/')
                ? await routeSynchroBarre(cle, req) // réseau (relais) : jamais sous le verrou de la base
            : req.uri.path.startsWith('/admin/horssite/')
                ? await routeHorsSite(cle, req, b, q) // réseau et disque : jamais sous le verrou de la base
                : req.uri.path.startsWith('/admin/sms/')
                    ? await routeSms(cle, req, b, q) // réseau : jamais sous le verrou de la base
                    : await verrou.executer(() => route(cle, req, b, q));
      } on Err catch (e) {
        statut = e.statut;
        out = e.corps;
      } catch (e, s) {
        statut = 500;
        out = {'code': 'erreur_interne', 'motif': '$e', 'pile': '$s'.split('\n').take(3).join(' | ')};
        evenementAsync('erreur', 'requete', '${req.method} ${req.uri.path} : $e');
      }
      try {
        await repondre(req, statut, out);
      } catch (_) {/* le client est parti */}
    });
    annoncerPret(_serveur!.port);
  }

  /// Désactivation de la mère : l'adresse et le secret du relais gardés à l'activation (R91) sont effacés de la base ; un arrêt simple les garde.
  Future<void> oublierRelais() async {
    await verrou.executer(() async {
      await base.poserMeta('relais_adresse', '');
      await base.poserMeta('relais_secret', '');
    });
  }

  Future<void> arreter() async {
    horsSite.arreter();
    sms.arreter();
    satisfaction.arreter();
    _sauvegardeur?.cancel();
    // Un arrêt FORCÉ coupe les requêtes en cours : l'exception de la coupure est attendue, elle ne doit pas empêcher de fermer la base.
    try {
      await _serveur?.close(force: true);
    } on HttpException {
      // requête interrompue par l'arrêt
    }
    await base.fermer();
  }
}
