import 'dart:io';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:sigh_domaine/sigh_domaine.dart' show DroitsSensibles, docPeutLire, ListesReference, ElementsReference, colElementsReference, gesInstaller, DroitsGestes, daEtatEnAttente, formatDonneesCourant, parCollectionParametres, parametreDateIso, reglagesMajDe, CpcPosteAppaire, cfbEssentielles, droitsDepuisMatrice, smsGesteRegler, tarCollectionsReferentiel, tarGesteDecider, tarInstallerDroitDecider, valCollectionValidations;
import 'core/secret_admin.dart';
import 'core/service_parametres.dart';
import 'core/numerotation_poste.dart';
import 'core/profil_poste.dart';
import 'sync/liaison_sync.dart';
import 'sync/source_sync.dart' show SourceSyncPeriodique;
import 'sync/synchro_fileul.dart';
import 'package:sigh_sync/sigh_sync.dart';
import 'package:window_manager/window_manager.dart';


import 'donnees/circuit_cloture_poste.dart';
import 'donnees/cle_clinique_poste.dart';
import 'donnees/fichiers_poste.dart';
import 'donnees/identite_migration_poste.dart';
import 'donnees/ocr_poste.dart';
import 'donnees/horssite_poste.dart';
import 'donnees/sms_poste.dart';
import 'donnees/sauvegarde_fichiers_poste.dart';
import 'donnees/organigramme_poste.dart';
import 'sync/service_demandes_import.dart';
import 'sync/service_propositions_tarif.dart';
import 'sync/service_demandes_validation.dart';
import 'sync/service_demandes_identite.dart';
import 'sync/service_demandes_mecef.dart';
import 'sync/service_mon_service_mere.dart';
import 'sync/service_instantanes_stock.dart';
import 'sync/service_fichiers.dart';
import 'sync/service_verdicts_import.dart';
import 'donnees/tarifs_poste.dart';
import 'donnees/magasin.dart';
import 'modules/m2/sp_natures_travail.dart' show assurerPrestationsMedecineTravail;
import 'modules/m2/cs_tarifs_consultation.dart' show assurerConsultationsSpecialites;
import 'donnees/demarrage_maj.dart';
import 'donnees/liaison_maj.dart';
import 'donnees/persistance.dart';
import 'modules/cfg/cfb_systeme.dart' show CfbPersistance;
import 'core/config_clinique.dart';
import 'core/lancement_poste.dart';
import 'core/port_mere.dart';
import 'core/config_poste.dart';
import 'core/demande_acces_poste.dart';
import 'core/dossier_donnees.dart';
import 'core/controleur_poste.dart';
import 'core/donnees_navigation.dart';
import 'core/identifiants.dart';
import 'core/service_installation.dart';
import 'core/parametres_poste.dart';
import 'core/theme.dart';
import 'donnees/parametres_clinique_poste.dart' show delaiReponseRelaisPoste, delaiReponseRelaisPairPoste;
import 'mere/activation.dart';
import 'mere/client_mere.dart';
import 'mere/notifications_appairage.dart';
import 'mere/suivi_demandes_acces.dart';
import 'modules/auth/acc_session.dart';
import 'modules/registre.dart';
import 'shell/coque.dart';
import 'shell/fenetre_poste.dart';
import 'sync/etat_sync.dart';
import 'sync/configuration_sync.dart';
import 'core/plages_codes.dart';
import 'sync/pont_activite.dart';
import 'sync/config_pair.dart';
import 'sync/config_smtp.dart';
import 'sync/etat_pair.dart';
import 'sync/moteur_pair.dart';
import 'sync/modale_trancher.dart';
import 'sync/reservation_stock.dart';
import 'sync/moteur_fileul.dart';
import 'sync/transcription_mobile.dart';

/// Le MODE du poste n'est plus une option de compilation : il vit dans les réglages du poste (`poste.json`) et se décide à
/// l'exécution, sur le serveur local, par « Ce poste → Activer le mode mère ». `SIGH_MODE` ne sert plus qu'à l'amorçage
/// de développement d'un poste NEUF (aucun réglage encore écrit).
const String modeAmorcage =
    String.fromEnvironment('SIGH_MODE', defaultValue: 'fileul');
/// `SIGH_MERE` : DÉVELOPPEMENT. L'adresse de la mère d'un poste jamais rattaché et de la console locale ; absente, celle du service de CETTE machine sur le port
/// en service (`config-clinique.json`, clé `port`, sinon le défaut 9000 : `PortMerePoste`).
const String adresseMereSurcharge = String.fromEnvironment('SIGH_MERE');
String get adresseMere => adresseMereSurcharge.isNotEmpty ? adresseMereSurcharge : PortMerePoste.adresseLocale;
const String secretAdmin =
    String.fromEnvironment('SIGH_ADMIN', defaultValue: '');
/// UNE SEULE lecture du secret d'administration (repli de développement compris) ; la garde de production est dans `core/secret_admin.dart` : un poste de production ne démarre pas en mère sur un secret absent ou faible.
final String secretAdminMere = secretAdminEffectif(secretAdmin);
const String roleDev =
    String.fromEnvironment('SIGH_ROLE', defaultValue: 'admin');

/// LA CONNEXION EST ACTIVÉE PAR DÉFAUT (Direction, 01/11/2026) : le poste démarre sur l'écran de connexion de la maquette (`index`), puis ouvre le tableau
/// de bord du rôle et le modal de notifications d'ouverture ; le verrou d'inactivité (quinze minutes) joue. `SIGH_CONNEXION=non` rétablit l'ancien mode
/// sans connexion (le poste s'ouvre sous `SIGH_ROLE`) : il ne sert plus qu'aux tests et au développement.
const String connexionExigee =
    String.fromEnvironment('SIGH_CONNEXION', defaultValue: 'oui');

/// `SIGH_PLEIN_ECRAN=oui` : démarrer en vrai plein écran (la barre des tâches disparaît). Par défaut (Direction, 02/11/2026) le poste démarre MAXIMISÉ, barre
/// des tâches visible, comme les logiciels de bureautique ; F11 et la barre supérieure basculent en plein écran à la demande.
const String pleinEcranAuDemarrage =
    String.fromEnvironment('SIGH_PLEIN_ECRAN', defaultValue: 'non');

/// `SIGH_MDP_DEMO=<mot de passe>` : DÉVELOPPEMENT SEULEMENT. Définit ce mot de passe pour tous les comptes actifs du jeu, avec changement obligatoire à la
/// première connexion. Vide (défaut) : seul l'administrateur reçoit un mot de passe provisoire aléatoire, affiché sur l'écran de connexion.
const String motDePasseDemo =
    String.fromEnvironment('SIGH_MDP_DEMO', defaultValue: '');

/// `SIGH_REPARTIR_A_ZERO=oui` : DÉVELOPPEMENT. Met de côté le magasin enregistré du poste (comptes, saisies) et repart du jeu d'origine. Le dossier n'est
/// pas supprimé : il est renommé `magasin.ancien-<date>`.
const String repartirAZero =
    String.fromEnvironment('SIGH_REPARTIR_A_ZERO', defaultValue: 'non');

/// `SIGH_ASSISTANT=non` : DÉVELOPPEMENT. Pas d'assistant de première installation : le poste garde l'ancien chemin (administrateur `admin.systeme` avec un mot
/// de passe provisoire affiché sur l'écran de connexion). Par défaut, un poste sans compte connectable démarre sur l'assistant.
const String assistantInstallation =
    String.fromEnvironment('SIGH_ASSISTANT', defaultValue: 'oui');

/// `SIGH_CHIFFREMENT=non` : DÉVELOPPEMENT. Garde le magasin du poste en JSON clair. Par défaut, les fichiers sont chiffrés.
const String chiffrementActif =
    String.fromEnvironment('SIGH_CHIFFREMENT', defaultValue: 'oui');

/// `SIGH_DONNEES` : DÉVELOPPEMENT et tests. Fixe le dossier des données tel quel. Absent, le dossier est celui du système (`%LOCALAPPDATA%\SIGHCNT\donnees`).
const String donneesSurcharge = String.fromEnvironment('SIGH_DONNEES');

/// Dossier des données du poste, résolu AU DÉMARRAGE par [preparerDossierDonnees] (jamais dans le dossier d'installation).
String dossierDonnees = 'donnees-poste';

/// La session du démarrage : la connexion est EXIGÉE sauf `SIGH_CONNEXION=non` (tests et développement). [connexion] surcharge la constante de compilation
/// pour les tests.
SessionPoste? sessionDemarrage({String connexion = connexionExigee, DateTime Function()? horloge}) =>
    connexion != 'non' ? SessionPoste(exigeConnexion: true, horloge: horloge) : null;

Future<void> main(List<String> arguments) async {
  WidgetsFlutterBinding.ensureInitialized();
  // `--reduit` (tâche planifiée « SIGH-CNT, poste mère », à l'ouverture de session) : la fenêtre démarre réduite ; ni les droits ni la session ne changent.
  LancementPoste.reduit = demarrageReduit(arguments);
  try {
    dossierDonnees = await preparerDossierDonnees(
        resoudreDossierDonnees(surcharge: donneesSurcharge, env: Platform.environment, windows: Platform.isWindows));
  } on DossierDonneesInutilisable catch (e) {
    // Un refus NOMMÉ à l'écran : le poste ne démarre pas sur une base qu'il ne saura pas ouvrir.
    runApp(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeSigh.clair(),
        themeMode: ThemeMode.light,
        home: Scaffold(body: Center(child: Padding(padding: const EdgeInsets.all(24), child: SelectableText('SIGH-CNT ne peut pas démarrer.\n\n${e.motif}'))))));
    return;
  }
  // LA CONFIGURATION DE LA CLINIQUE posée à l'installation (adresse du relais, facultativement de la mère et empreinte) : le dossier des données, puis celui de l'exécutable.
  ConfigCliniquePoste.charger(dossierDonnees: dossierDonnees, dossierExecutable: File(Platform.resolvedExecutable).parent.path);
  // La fenêtre pilotable : un poste sans fenêtre native n'empêche pas le démarrage. Le poste se lance MAXIMISÉ (Direction, 02/11/2026 ; le plein écran du 01/11 reste à la demande) ; si la
  // plateforme refuse, le repli est nommé et la coque le dit au premier affichage. F11 et la barre supérieure basculent ensuite.
  FenetreSysteme? fenetre;
  try {
    await windowManager.ensureInitialized();
    fenetre = FenetreSysteme();
    if (pleinEcranAuDemarrage != 'non' && !LancementPoste.reduit) {
      await fenetre.demarrerPleinEcran();
    } else {
      await windowManager.waitUntilReadyToShow(const WindowOptions(title: 'SIGH-CNT'), () async {
        await windowManager.maximize();
        await windowManager.show();
        // RÉDUITE dans la barre des tâches (`--reduit`) : la mère démarre sans prendre l'écran ; restaurée, la fenêtre revient maximisée.
        if (LancementPoste.reduit) {
          await windowManager.minimize();
        } else {
          await windowManager.focus();
        }
      });
    }
  } catch (_) {}
  // LA CLÉ DU POSTE, d'abord : elle chiffre les fichiers du magasin ET les bases SQLite de la synchronisation (la mère et le journal de ce poste), qui portent
  // tout autant les dossiers des patients. Sans chiffrement (`SIGH_CHIFFREMENT=non`), tout reste en clair, pour le développement seulement.
  // PLUS AUCUN ÉCRAN DE CLÉ AU DÉMARRAGE (Direction, 30/11/2026) : un poste sans fichier de clé la crée ici, en silence (`CleLocale.obtenir`, fichier `cle-poste.bin`, jamais envoyée au relais). La restauration d'une clé
  // (poste remplacé) se fait depuis l'administration (écran « Restaurer la clé de la clinique »), et l'administration rappelle de sauvegarder la clé hors de la machine.
  final cle = chiffrementActif != 'non' ? await CleLocale('$dossierDonnees/cle-poste.bin').obtenir() : null;
  final cleSqlite = cle == null ? '' : cle.map((o) => o.toRadixString(16).padLeft(2, '0')).join();
  // LA MISE À JOUR SANS PERTE (lot MAJ) : AVANT d'ouvrir le magasin, `demarrerMiseAJour` ramène une migration ou un import interrompu aux données d'AVANT (jamais un état mixte), marque un dossier neuf, et refuse des données
  // PLUS RÉCENTES que ce logiciel (refus nommé). Le format STOCKÉ est tenu par la mère et dit par chaque fileul : 426 hors tolérance ; une mère non migrée a son écran « Mettre à jour le logiciel » pour migrer.
  var formatMaj = formatDonneesCourant;
  if (cle != null) {
    final demarrage = await demarrerMiseAJour(dossierDonnees: dossierDonnees, cle: cle);
    final maj = demarrage.service;
    final plan = demarrage.plan;
    if (plan.refus != null) {
      runApp(MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeSigh.clair(),
          themeMode: ThemeMode.light,
          home: Scaffold(body: Center(child: Padding(padding: const EdgeInsets.all(24), child: SelectableText('SIGH-CNT ne peut pas démarrer.\n\n${plan.refus!.code} : ${plan.refus!.motif}\n\n${plan.refus!.geste}'))))));
      return;
    }
    // Le format STOCKÉ est celui que la mère tient et que le fileul dit à chaque requête : 426 hors tolérance (une mère non migrée a son écran « Mettre à jour le logiciel » pour migrer).
    formatMaj = demarrage.format;
    LiaisonMaj.service = maj;
  }
  // Lot R80 : le magasin est ouvert AVANT la mère et le moteur, pour que le délai de réponse du relais (paramètre de clinique `relais.delaiReponseMs`) se relise
  // à leur création (au démarrage du poste, jamais à chaud).
  final magasin = await Magasin.depuisAssets(Magasin.collectionsDuJeu);
  // Le magasin se range sur disque : comptes, mots de passe (hachés), saisies et journal survivent à la fermeture du poste. Sans cela, tout repartait du
  // jeu d'origine à chaque lancement. Les fichiers sont en clair (le chiffrement SQLCipher est l'étape suivante du plan).
  // Les fichiers sont CHIFFRÉS (AES-256-GCM, clé liée à la session Windows par DPAPI) ; `SIGH_CHIFFREMENT=non` les garde en clair (développement).
  if (chiffrementActif != 'non') {
    CleLocale.courante = CleLocale('$dossierDonnees/cle-poste.bin');
    // La même clé locale protège la clé de la clinique dans `pair.json` (jamais en clair sur le disque).
    ConfigPairPoste.cleLocale = await CleLocale.courante!.obtenir();
  }
  final persistance = PersistanceFichiers('$dossierDonnees/magasin', cle: cle);
  if (repartirAZero == 'oui') await persistance.mettreDeCote();
  // Un jeu d'origine qui change (nouvelle version) n'écrase rien : ses fiches de référentiel manquantes sont ajoutées au magasin enregistré.
  await magasin.brancherPersistance(persistance, fusionnables: {...cfbEssentielles, valCollectionValidations, ...tarCollectionsReferentiel}.difference({'utilisateurs', 'identifiants'}));
  CfbPersistance.disponible = () => true;
  final delaiReponseMs = delaiReponseRelaisPoste(magasin, DateTime.now());
  final stockage = StockageFichier('$dossierDonnees/poste.json', cle: cle);
  // Les adresses des interfaces réseau de CETTE machine : l'adresse du relais ne peut pas être l'une d'elles sur le port de la mère (lot PETITES-CORR, étape 4).
  final adressesDeCePoste = <String>{};
  try {
    for (final i in await NetworkInterface.list()) {
      for (final a in i.addresses) {
        adressesDeCePoste.add(a.address.toLowerCase());
      }
    }
  } catch (_) {/* liste indisponible : seules les adresses de boucle locale sont refusées */}
  final activation = ActivationMere(
    stockage: stockage,
    portMere: PortMerePoste.port,
    adressesLocales: () => adressesDeCePoste,
    service: ServiceMereLocal(garde: () => verifierSecretAdmin(secretAdmin), ConfigMere(
        // LE PORT DU SERVICE (25/11/2026) : lu de config-clinique.json (clé `port`, posée par l'installateur), sinon le défaut 9000 ; jamais écrit en dur.
        port: PortMerePoste.port,
        // L'ÉCOUTE : le poste mère répond sur le réseau local, pour que les fileuls des AUTRES machines le joignent (`SIGH_ECOUTE=local` la restreint à cette machine).
        ecouteReseau: const String.fromEnvironment('SIGH_ECOUTE', defaultValue: 'reseau') != 'local',
        dbChemin: '$dossierDonnees/mere.db',
        admin: secretAdminMere,
        cleStockage: cleSqlite,
        // Lot D5 : les fichiers numérisés de la mère vivent dans le MÊME dossier que ceux de ce poste (adressés par empreinte, même clé) : un scan déposé ici est aussitôt chez la mère.
        dossierFichiers: '$dossierDonnees/fichiers',
        dossierSauvegardes: '$dossierDonnees/sauvegardes',
        formatDonnees: formatMaj,
        delaiReponseMs: delaiReponseMs)),
    relaisPour: (relais, secret) => RelaisMereHttp(
        base: Uri.parse(relais), secretMere: secret, client: http.Client()),
  );
  var params = await activation.parametres();
  if (params.mode == ModePoste.fileul &&
      modeAmorcage == 'mere' &&
      params.activeDepuis == null) {
    params = params.avec(mode: ModePoste.mere);
  }
  final controleur = ControleurPoste(
      activation: activation,
      config: ConfigPoste(
          mode: params.mode, role: roleDev, nomPoste: params.nomPoste));
  if (params.mode == ModePoste.mere) {
    // Redémarrage d'une mère : le service repart (la place au relais est déjà la sienne). Un port invalide ou déjà pris est un refus NOMMÉ (`PORT_INVALIDE`, `PORT_OCCUPE`) dit à
    // l'écran « Réseau local » et au journal technique, jamais un échec muet : le poste reste utilisable en autonome et le service est RELANCÉ chaque minute.
    final refusPort = await demarrerServiceMereNomme(activation.service);
    if (refusPort != null) {
      debugPrint(refusPort.texte);
      relancerServiceMere(() => activation.service.demarrer(), surSucces: PortMerePoste.serviceDemarre);
    }
  }
  // Un poste RATTACHÉ à une clinique parle à SA mère (adresse enregistrée), pas à l'adresse de compilation.
  final moteur = MoteurFileul.creer(
      dbChemin: '$dossierDonnees/poste.db',
      cleStockage: cleSqlite,
      formatDonnees: formatMaj,
      delaiReponseMs: delaiReponseMs,
      mere: params.rejoint && params.adresseMere.isNotEmpty ? params.adresseMere : adresseMere)
    ..demarrer();
  // L'écran « Synchronisation » d'un FILEUL (décision U 12) lit les compteurs du moteur ; la mère et le poste autonome n'ont pas de moteur à lire.
  lireSynchroFileul = params.rejoint && params.mode != ModePoste.mere ? moteur.synchro : null;
  // LA MISE À JOUR : les réglages se LISENT en base à chaque garde (paramètres de clinique `maj.*`, datés), les gestes du système se branchent ici, et le journal de la mise à jour est VERSÉ au journal d'audit
  // (RG-12) au démarrage : le magasin en mémoire n'est jamais réécrit par-dessus une base qu'une opération vient de remplacer, d'où ce versement différé (un repère évite tout doublon).
  LiaisonMaj.figerMagasin = magasin.ecrireMaintenant;
  LiaisonMaj.fileulRattache = () => params.rejoint && params.mode != ModePoste.mere;
  LiaisonMaj.derniereSynchro = () => moteur.derniereSynchro;
  LiaisonMaj.rejouerJournal = moteur.rejouerDepuisLeDebut;
  final majSvc = LiaisonMaj.service;
  if (majSvc != null) {
    majSvc.reglages = () => reglagesMajDe(magasin.collection(parCollectionParametres).toutes, parametreDateIso(DateTime.now()));
    // UN IMPORT SUR UN FILEUL : si sa resynchronisation n'a pas fini (coupure), le journal de la mère est rejoué depuis le début ; elle est déclarée finie quand un tour complet a réussi APRÈS
    // l'import et que le magasin est écrit (rien n'est supposé : tant que ce n'est pas vu, le marqueur reste).
    if (await majSvc.resyncEnCours()) {
      moteur.rejouerDepuisLeDebut();
      Timer.periodic(const Duration(seconds: 8), (t) async {
        final depuis = await majSvc.resyncDepuis();
        if (depuis == null) {
          t.cancel();
          return;
        }
        final d = moteur.derniereSynchro;
        if (d != null && d.isAfter(depuis.add(const Duration(seconds: 20)))) {
          await magasin.ecrireMaintenant();
          await majSvc.resyncTerminee();
          t.cancel();
        }
      });
    }
    final aVerser = await majSvc.journalNonVerse();
    for (final e in aVerser) {
      magasin.journaliser('Mise à jour du logiciel : ${e['action']}', 'M14', 'miseAJour', '${e['copie'] ?? e['fichier'] ?? e['quand']}', null, e);
    }
    if (aVerser.isNotEmpty) {
      await majSvc.marquerVerses(aVerser.length);
      unawaited(magasin.ecrireMaintenant());
    }
  }
  // LA REPRISE DE L'ORGANIGRAMME (lot ORG2, VERSION 78 de la maquette) : un poste enregistré avant la photo est remplacé par la semence de la photo s'il est INTACT
  // (aucune trace d'écran, identique à l'ancienne semence) ; un poste que la clinique a modifié n'est jamais réécrit. Journalisée une fois, idempotente.
  OrganigrammePoste.reprendre(magasin);
  // LA REPRISE DES PRIX (lot T6) : un poste qui avait enregistré ses actes avant le référentiel de prix le garde, le prix facturé hier devient la version 1. Seule la MÈRE
  // (ou un poste autonome) reconstruit les collections de lecture ; un fileul les reçoit avec la configuration.
  TarifsPoste.reprendre(magasin, fileul: params.rejoint && params.mode != ModePoste.mere);
  // LES LISTES DE RÉFÉRENCE : les listes de libellés métier (avis d'aptitude de la médecine du travail) se lisent au registre des paramètres (versions datées), jamais d'une constante ;
  // sans fiche (poste jamais semé), la liste d'attente de la définition.
  ListesReference.brancher(() => magasin.collection(parCollectionParametres).toutes, horloge: () => magasin.horloge());
  // LE RÉFÉRENTIEL DE NUMÉROTATION : les fabriques de numéros lisent les versions datées de `seriesNumerotation` (semences sans fiche : les formats d'avant).
  brancherNumerotation(magasin);
  // Les éléments de référence enrichissables (allergies, antécédents) : la collection complète la liste d'attente des paramètres.
  ElementsReference.brancher(() => magasin.collection(colElementsReference).toutes);
  // Une spécialité sans prestation de consultation obtient la sienne, « sans prix, à valider » (la mère seule écrit les prix).
  if (!(params.rejoint && params.mode != ModePoste.mere)) {
    assurerConsultationsSpecialites(magasin);
    assurerPrestationsMedecineTravail(magasin);
  }
  // L'OUVERTURE DES EXERCICES (lot CLO C4, EF-CLO-1) : au démarrage puis toutes les six heures, l'année en cours et, à partir du mois réglé du circuit de clôture (défaut : décembre),
  // l'année suivante. Tracée au journal d'audit, aucune pièce écrite ; deux postes qui ouvrent la même année produisent la même fiche (identifiant déterministe).
  demarrerOuvertureDesExercices(magasin);
  // LES FICHIERS NUMÉRISÉS (lot D5) : rangés hors du magasin, par empreinte SHA-256, chiffrés au repos par la clé du poste (en clair sous `SIGH_CHIFFREMENT=non`). Installés pour les écrans
  // des courriers (M13) et des documents du patient (M1) ; un fileul rattaché leur ajoute le transfert du binaire à part (`ServiceFichiers`, ci-dessous).
  final fichiersPoste = FichiersPoste(magasin, StockageFichiers('$dossierDonnees/fichiers', cle: cle))..installer();
  // Lot D5, étape 7 : la sauvegarde des fichiers numérisés, à part de celle du magasin (destination réglée par l'administrateur ou la DAF, propre à ce poste : un fichier local).
  SauvegardeFichiersPoste(magasin, fichiersPoste, fichierReglage: '$dossierDonnees/sauvegarde-fichiers.json', dossierDonnees: dossierDonnees, cle: cle)
    ..installer()
    ..demarrer();
  // Lot 5 (ADR-0007) : la copie chiffrée hors site (relais web ou dossier distant). Le réglage est un paramètre de clinique en base (désactivée par défaut) ; l'état et les gestes passent par le
  // service de la mère de cette machine (un fileul n'en a pas : il lit le réglage, sans commande).
  HorsSitePoste(magasin,
      estFileul: () => params.rejoint && params.mode != ModePoste.mere,
      estMere: () => controleur.config.mode == ModePoste.mere,
      source: SourceHorsSiteHttp(base: Uri.parse(PortMerePoste.adresseLocale), admin: secretAdminMere))
    .installer();
  final navigation = await DonneesNavigation.chargerAssets();
  // Lot SMS-R (ADR-0008) : la passerelle SMS. Le réglage est un paramètre de clinique en base ; l'état, le calcul et le test passent par le service de la mère de cette machine ; le geste réservé
  // `regler_passerelle_sms` est lu À CHAUD de la fiche RBAC.
  SmsPoste(magasin,
      estFileul: () => params.rejoint && params.mode != ModePoste.mere,
      estMere: () => controleur.config.mode == ModePoste.mere,
      source: SourceSmsHttp(base: Uri.parse(PortMerePoste.adresseLocale), admin: secretAdminMere),
      gesteDe: (role) => navigation.aChaud(magasin).matrice.droitGeste(role, smsGesteRegler))
    .installer();
  // Les écrans SMS (MODP02 et MODP04) étaient fermés tant que le poste ne les portait pas : un poste déjà installé les rouvre une fois, sans toucher à une fermeture que l'agent a refaite depuis.
  reouvrirFermeturesLevees(magasin);
  // Lot IDENT-MIG (Direction, 16/11/2026) : un poste déjà installé qui n'a que la version 1 de l'identité reçoit la version 2 (RCCM à jour, effet le 16/11/2026), la version 1 close au 15/11/2026 ; signé, journalisé, idempotent.
  migrerIdentiteVersion2(magasin, fileul: params.rejoint && params.mode != ModePoste.mere);
  // LOT TARIF-FIX-2 (Direction, 16/11/2026) : DÉCIDER un prix est le geste réservé `decider_prix` de la fiche RBAC, lu À CHAUD (une fiche modifiée vaut aussitôt).
  tarInstallerDroitDecider((role) => navigation.aChaud(magasin).matrice.droitGeste(role, tarGesteDecider));
  // LOT VAL : validations, barème AIB, retransmission MECeF, étapes RH, pont : des gestes réservés lus À CHAUD par les moteurs du domaine (`gesDroit`), plus de liste de rôles.
  gesInstaller(lecteur: (role, geste) => navigation.aChaud(magasin).matrice.droitGeste(role, geste), roles: () => navigation.aChaud(magasin).matrice.matriceGestes.roles);
  // PARITÉ CBG (29/11/2026) : qui lit un document du dossier patient dépend des CATÉGORIES SENSIBLES de son type et de la fiche RBAC du rôle, jamais d'une liste de rôles.
  fichiersPoste.lecteurType = (role, type) {
    final d = DroitsSensibles(fiches: magasin.collection('rbac').actives, peutVoirEcran: navigation.aChaud(magasin).matrice.peutVoir);
    return docPeutLire((cat) => d.peut(role, cat), type);
  };
  SessionPoste? session;
  // LA RESTAURATION DE LA CLÉ DE LA CLINIQUE sur un poste neuf (écran « Restaurer la clé de la clinique ») : geste réservé « administrer le système », lu À CHAUD ; la clé en service est celle de pair.json.
  ServiceCleClinique(magasin: magasin, dossierDonnees: dossierDonnees, peut: (geste) => navigation.aChaud(magasin).matrice.droitGeste(session?.role ?? '', geste)).installer();
  ServiceFichiers? serviceFichiers;
  // LA LECTURE OCR DES SCANS : sans moteur, l'état de chaque scan dit « aucun moteur d'OCR installé sur ce poste » et rien ne se met en file ; avec Tesseract (détecté plus bas) et le réglage de la
  // clinique, les scans sans couche texte sont lus un à la fois, hors du fil de l'interface, sous le rôle de l'agent connecté.
  final ocrPoste = OcrPoste(fichiersPoste,
      roleCourant: () => session?.role,
      droitDe: (role, ecran) => navigation.aChaud(magasin).matrice.droit(role, ecran),
      gesteDe: (role, geste) => navigation.aChaud(magasin).matrice.droitGeste(role, geste),
      estFileul: () => params.rejoint && params.mode != ModePoste.mere)
    ..installer()
    ..demarrer();
  // Moteur LOCAL : TESSERACT, embarqué par l'installateur sous `{app}\ocr\` ; détecté sans bloquer le démarrage. Absent, rien n'est inventé : la raison est dite à l'écran et la lecture reste désactivée.
  unawaited(ocrPoste.detecterTesseract());
  for (final probleme in persistance.problemes) {
    debugPrint(probleme);
  }
  AppLifecycleListener(onStateChange: (e) {
    if (e != AppLifecycleState.resumed) magasin.ecrireMaintenant();
  });
  // E1559 : les prescriptions que les téléphones des soignants envoient par la mère sont TRANSCRITES ici (ordonnance, facture de la caisse, files
  // d'aval) par le moteur de la fiche de consultation ; une pièce non transcriptible est refusée en le disant.
  if (connexionExigee != 'non' && assistantInstallation != 'non' && motDePasseDemo.isEmpty) {
    // Poste neuf : l'assistant propose « Première installation » ou « Rejoindre une clinique ». L'état d'installation vit dans les paramètres du poste.
    final installation = ServiceInstallation.de(magasin);
    await installation.attacher(stockage, await activation.parametres());
    // MÈRE : ses configurations et ses comptes partent vers le relais et les fileuls par le journal. FILEUL RATTACHÉ : il les reprend.
    PublicateurConfiguration? publicateur;
    void demarrerPublication() {
      // Lot L0 : la MÈRE sème le défaut (version 0) de chaque paramètre déclaré, une seule fois ; les fileuls reçoivent ces fiches par le journal. Le semis part
      // ensuite avec le reste de la configuration, chiffré vers le relais.
      serviceParametres(magasin, auteur: () => 'Poste mère').semerDefauts();
      publicateur ??= PublicateurConfiguration(
          magasin, publierVersMereLocale(port: PortMerePoste.port, admin: secretAdminMere))
        ..demarrer();
    }
    // L'ACTIVITÉ et les mots de passe voyagent dans les deux sens (pont magasin / journal, E2130 à E2134).
    PontActivite? pontMere, pontFileul;
    ServiceDemandesImport? demandesImport;
    ServicePropositionsTarif? propositionsTarif;
    ServiceDemandesValidation? demandesValidation;
    ServiceDemandesIdentite? demandesIdentite;
    ServiceDemandesMecef? demandesMecef;
    ServiceMonServiceMere? monService;
    void demarrerPontMere() {
      final transport = TransportMereLocale(port: PortMerePoste.port, admin: secretAdminMere);
      // La mère prend ses numéros de dossier dans le même carnet que les fileuls (RG-01).
      PlagesCodes.de(magasin).obtenir = transport.plage;
      ReservationStock.de(magasin)
        ..actif = true
        ..installer(magasin);
      unawaited(PlagesCodes.de(magasin).recharger());
      pontMere ??= PontActivite(magasin, transport, etiquette: 'M', surveillerLesAutres: true)..demarrer();
      // Lot IMP-C : la mère traite les DEMANDES D'IMPORT que les fileuls lui déposent (elle rejoue l'analyse sous le rôle de l'auteur, applique ou refuse en nommant).
      demandesImport ??= ServiceDemandesImport(magasin)..demarrer();
      // Lot TFIN : la mère applique les DEMANDES DE PRIX (proposition, Oui ou Non, retrait) que les fileuls lui déposent, sous le rôle et le nom de leur auteur, et nomme ses refus.
      propositionsTarif ??= ServicePropositionsTarif(magasin)..demarrer();
      // Lot CONT : la mère applique MÉCANIQUEMENT les DÉCISIONS de validation signées par les profils des fileuls (elle ne décide jamais, personne n'a à se tenir à son poste).
      demandesValidation ??= ServiceDemandesValidation(magasin)..demarrer();
      // Lot IDENT : la mère applique les DEMANDES D'IDENTITÉ des fileuls habilités (droit de la fiche RBAC revérifié sous le rôle de l'auteur, version datée ajoutée puis propagée).
      demandesIdentite ??= ServiceDemandesIdentite(magasin)..demarrer();
      // Lot MECEF-CAISSE : la mère applique les DEMANDES DE RÉGLAGE MECeF (mode, imprimante) des caisses (geste réservé revérifié sous le rôle de l'auteur, réglage posé puis propagé).
      demandesMecef ??= ServiceDemandesMecef(magasin)..demarrer();
      // « MON SERVICE » SUR LES TÉLÉPHONES DES SOIGNANTS (parité CBG, 29/11/2026) : la vue de chaque service est établie ici et remise au service de la mère, qui la livre au seul téléphone de ce
      // service (RG-13), sous le geste réservé, en suivant l'interrupteur de publication.
      monService ??= ServiceMonServiceMere(magasin: magasin, envoyer: envoyerVersMereLocale(port: PortMerePoste.port, admin: secretAdminMere))..demarrer();
      // Instantane date du stock (parite CBG, decision AC du 23/11/2026) : le lot du soir de la mere fige le stock par article et par lot ; les fileuls le recoivent, aucun ne le lance.
      ServiceInstantanesStock.de(magasin).demarrer();
    }
    PontActivite creerPontFileul() => PontActivite(
        magasin,
        TransportFileul(
            lire: moteur.liste,
            ecrireFiche: (c, f, {required existe, required champs}) => moteur.ecrire(c, f, existe: existe, champs: champs)),
        enLectureSeule: collectionsDeLaMereSeule,
        liaison: () async {
          final i = await moteur.instantane();
          return !i.horsLigne && !i.suspendu;
        },
        etiquette: moteur.uuid.replaceAll('-', '').substring(0, 6))
      ..demarrer();
    void demarrerPontFileul() {
      PlagesCodes.de(magasin).obtenir = (taille, minimum) => moteur.demanderPlage(taille: taille, minimum: minimum);
      ReservationStock.de(magasin)
        ..actif = true
        ..installer(magasin);
      unawaited(PlagesCodes.de(magasin).recharger());
      pontFileul ??= creerPontFileul();
    }
    ApplicateurConfiguration? applicateur;
    ServiceVerdictsImport? verdictsImport;
    void demarrerApplication() {
      // Lot D5 : le BINAIRE des fichiers numérisés voyage à part, par morceaux vérifiés, vers et depuis la mère (jamais par le relais, jamais vers un téléphone).
      serviceFichiers ??= ServiceFichiers(
          magasin: magasin,
          fichiers: fichiersPoste,
          appel: (methode, chemin, {corps, entetes = const {}, typeContenu = 'application/octet-stream'}) async {
            final r = await moteur.requeteBinaire(methode, chemin, corps: corps, entetes: entetes, typeContenu: typeContenu);
            return ReponseFichiers(r.statut, r.corps, r.entetes);
          },
          roleCourant: () => session?.role,
          droitDe: (role, ecran) => navigation.aChaud(magasin).matrice.droit(role, ecran))
        ..demarrer();
      applicateur ??= ApplicateurConfiguration(magasin, moteur.liste)..demarrer();
      // Lot IMP-D : un fileul importe directement chez lui ; il suit ensuite le verdict de la mère (restitue sur refus, lève le marquage sur confirmation).
      verdictsImport ??= ServiceVerdictsImport(magasin, role: 'fileul', auteur: () => 'Poste fileul', etiquette: moteur.uuid.replaceAll('-', '').substring(0, 6))..demarrer();
    }
    void demarrerApplicationEtPont() {
      demarrerApplication();
      demarrerPontFileul();
    }
    final consoleMere = ClientMere(base: Uri.parse(PortMerePoste.adresseLocale), secretAdmin: secretAdminMere);
    // DEMANDES D'ACCÈS EN ATTENTE : leur nombre nourrit le bouton de la barre et l'alerte de rappel (réservés au droit « Gérer l'appairage »).
    NotificationsAppairage? notificationsAppairage;
    void demarrerSuiviAcces() {
      // APPAIRAGE : chaque événement du journal d'appairage de la mère devient une entrée d'audit et une notification à la cloche des rôles qui gèrent l'appairage.
      notificationsAppairage ??= NotificationsAppairage(
          magasin: magasin,
          droits: () => DroitsGestes(fiches: magasin.collection('rbac').actives),
          lireJournal: (depuis) async => [
                for (final e in ((await consoleMere.brut('GET', '/admin/appairage/journal?depuis=$depuis'))['evenements'] as List? ?? const [])) (e as Map).cast<String, Object?>()
              ])
        ..demarrer();
      SuiviDemandesAcces.de(magasin)
        ..compter = (() async => [
              for (final d in ((await consoleMere.brut('GET', '/admin/acces/demandes'))['demandes'] as List? ?? const []))
                if ((d as Map)['etat'] == daEtatEnAttente) d
            ].length)
        ..demarrer();
    }
    installation.activerMere = ({required relais, required secretMere, required cleClinique, nomPoste, remplacer = false, confirmation}) async {
      await controleur.activer(relais: relais, secretMere: secretMere, cleClinique: cleClinique, nomPoste: nomPoste, remplacer: remplacer, confirmation: confirmation);
      demarrerPublication();
      demarrerPontMere();
      demarrerSuiviAcces();
      // L'adresse du relais saisie à l'activation de la mère devient celle de la configuration de la clinique : la mère la publie aux postes qu'elle appaire.
      await ConfigCliniquePoste.completer(ConfigClinique.depuisJson({'relais': relais}));
    };
    // La détection de l'étape « appairages » : combien d'appareils la mère connaît (sa console, sur le port local de son service).
    installation.compterAppareils = () async => (await consoleMere.etat()).appareils.length;
    // LOT CLO-2 (C5) : avant « Démarrer la clôture », la MÈRE connaît l'état de ses fileuls (dernier contact, retard du journal) : un avertissement non bloquant, jamais une porte fermée.
    if (params.mode == ModePoste.mere) {
      PostesAppaires.fournisseur = () async {
        final e = await consoleMere.etat();
        return [
          for (final a in e.appareils)
            if (a.role == 'fileul' && !a.revoque)
              CpcPosteAppaire(nom: a.etiquette.isEmpty ? a.uuid : a.etiquette, dernierContact: a.dernierContact, retardJournal: a.dernierContact == null ? null : e.seqMax - a.derniereSeq)
        ];
      };
    }
    installation.lireProfilPoste = () => moteur.profilPoste;
    installation.lireUtilisateurPoste = () => moteur.utilisateurPoste;
    // Le profil du poste (rôle fixé par le code d'appairage de la mère) borne les écrans ouverts ; l'utilisateur attribué est le seul à ouvrir une session : relus à chaque démarrage.
    ProfilPosteCourant.valeur.value = params.rejoint && params.profilPoste.isNotEmpty ? params.profilPoste : null;
    UtilisateurPosteCourant.valeur.value = params.rejoint && params.utilisateurPoste.isNotEmpty ? params.utilisateurPoste : null;
    // Un poste ATTRIBUÉ ne garde que le compte de son utilisateur (Direction, 24/11/2026) : un poste mis à jour retire, dès le démarrage, les comptes d'autres utilisateurs qu'il détenait.
    ServiceIdentifiants.de(magasin).retirerComptesEtrangers(UtilisateurPosteCourant.valeur.value);
    // L'ATTRIBUTION modifiée à la console de la mère (profil daté, utilisateur) arrive par la synchronisation : relue toutes les 10 secondes dans le moteur, appliquée si elle change.
    if (params.mode != ModePoste.mere) {
      Timer.periodic(const Duration(seconds: 10), (_) {
        if (!installation.rattache || !moteur.appaire) return;
        unawaited(installation.appliquerAttribution(profil: moteur.profilPoste ?? '', utilisateur: moteur.utilisateurPoste ?? ''));
        ServiceIdentifiants.de(magasin).retirerComptesEtrangers(UtilisateurPosteCourant.valeur.value);
      });
    }
    installation.rattacherMoteur = ({required adresse, required code}) => moteur.rattacher(adresse, code);
    installation.rattacherParRelaisMoteur = ({required adresse, required code, required cle}) => moteur.rattacherParRelais(adresse, code, cle);
    // LA DEMANDE D'ACCÈS : un poste non rattaché peut demander l'accès ; sa demande (jamais un mot de passe) vit dans son dossier de données jusqu'au rattachement.
    ServiceDemandeAcces.de(magasin)
      ..stockage = StockageDemandeFichier('$dossierDonnees/demande-acces.json')
      ..uuidPoste = (() => moteur.uuid)
      ..nomPoste = Platform.localHostname;
    await ServiceDemandeAcces.de(magasin).charger();
    // À la mère : les rôles proposés aux demandes sont ceux de la matrice EN FORCE (archivages compris), jamais une liste écrite.
    DemandesAccesMere.rolesDuPoste = () => [
          for (final r in navigation.aChaud(magasin).matrice.rolesBruts) {...r, if (navigation.aChaud(magasin).matrice.estArchive('${r['id']}')) 'archive': true}
        ];
    installation.surRattache = (adresse) {
      demarrerApplicationEtPont();
      // La mère publie l'adresse de son relais et son empreinte : le poste rattaché les range dans sa configuration de clinique.
      unawaited(ConfigCliniquePoste.apprendreDe(adresse, parRelais: installation.parametres?.adresseMere != adresse));
    };
    if (params.mode == ModePoste.mere) {
      demarrerPublication();
      demarrerPontMere();
      demarrerSuiviAcces();
    }
    if (installation.rattache) demarrerApplicationEtPont();
  } else if (connexionExigee != 'non') {
    final ident = ServiceIdentifiants.de(magasin);
    final maintenant = DateTime.now();
    if (motDePasseDemo.isEmpty) {
      ServiceIdentifiants.provisoireAffiche =
          await ident.amorcerAdministrateur(maintenant: maintenant);
    } else {
      for (final u in magasin.collection('utilisateurs').toutes) {
        if ('${u['statut'] ?? 'actif'}' != 'actif') continue;
        await ident.definir('${u['id'] ?? u['identifiant']}', motDePasseDemo,
            par: 'Mise en service (démonstration)',
            doitChanger: true,
            maintenant: maintenant);
      }
    }
  }
  ServiceTranscriptionMobile(magasin: magasin, source: moteur.pieces).demarrer();
  session = sessionDemarrage();
  // MODE PAIR (ADR-0006) : seulement si `pair.json` l'active. Les écritures du poste passent par le moteur pair, le relais ne voit que des enveloppes chiffrées.
  MoteurPair? moteurPair;
  EtatPairPoste.dossier = dossierDonnees;
  EtatSmtpPoste.dossier = dossierDonnees;
  EtatSmtpPoste.file?.demarrer(); // file d'envoi des courriels : reprise des messages interrompus, puis un essai toutes les 30 s
  try {
    final cp = ConfigPairPoste.lire(dossierDonnees);
    if (cp != null) {
      // Les droits de l'échange viennent de la MATRICE RBAC engendrée (la même que celle de la navigation), plus de la table du banc.
      final navigationPair = await DonneesNavigation.chargerAssets();
      final matrice = navigationPair.matrice;
      moteurPair = MoteurPair.creer(
          magasin: magasin,
          dbChemin: '$dossierDonnees/pair.db',
          relais: cp.relais,
          cleHex: cp.cleHex,
          nom: cp.nom,
          // Lot R80-PAIR : le délai de réponse du relais du mode pair, relu ICI au démarrage (réglage de clinique `relais.delaiReponsePairMs`, défaut 3000).
          delaiReponseMs: delaiReponseRelaisPairPoste(magasin, DateTime.now()),
          droits: droitsDepuisMatrice(
              peutEditer: matrice.peutEditer,
              peutAnnuler: matrice.peutAnnuler,
              // LOT VAL : trancher et valider sont des gestes réservés de la fiche RBAC, lus À CHAUD (une fiche modifiée vaut aussitôt).
              peutGeste: (role, geste) => navigationPair.aChaud(magasin).matrice.droitGeste(role, geste)));
      if (!moteurPair.appaire && cp.code != null) {
        try {
          await moteurPair.appairer(cp.code!);
          // Le code est à usage unique : consommé, il ne reste pas sur le disque.
          ConfigPairPoste.ecrire(dossierDonnees, code: '');
        } catch (e) {
          debugPrint('mode pair : $e');
        }
      }
      moteurPair
        ..demarrer()
        ..pont(role: () => session?.role ?? roleDev).demarrer();
      final etatPair = ValueNotifier<InstantanePair>(InstantanePair.depuis(moteurPair.etat()));
      EtatPairPoste.source = etatPair;
      EtatPairPoste.jeton = () => moteurPair?.jeton;
      final suivi = moteurPair;
      Timer.periodic(const Duration(seconds: 2), (_) => etatPair.value = InstantanePair.depuis(suivi.etat()));
    }
  } on FormatException catch (e) {
    debugPrint('mode pair non démarré : ${e.message}');
  }
  runApp(SighPoste(
      controleur: controleur,
      donnees: navigation,
      magasin: magasin,
      session: session,
      ouvrirTrancher: moteurPair == null
          ? null
          : (context) => ouvrirModaleTrancher(context, magasin: magasin, moteur: moteurPair!, role: session?.role ?? roleDev),
      fenetre: fenetre,
      liaisonSync: liaisonSyncDuPoste(moteur)));
}

/// LA LIAISON QUE LA BARRE SUPÉRIEURE JUGE (parité CBG, 24/11/2026), choisie selon ce que le poste EST :
///  - la MÈRE : sa liaison au relais, lue à son propre service local (pas de moteur de fileul : elle n'est appairée à personne, il disait « Hors ligne » à tort) ;
///  - un FILEUL appairé : sa liaison à la mère ; un poste jamais appairé : « Autonome ».
/// Chaque liaison naît à la demande (une seule fois) : un poste mère ne sonde pas un moteur de fileul, et inversement.
LiaisonSynchro Function(bool estMere) liaisonSyncDuPoste(MoteurFileul moteur) {
  LiaisonSynchro? fileul, mere;
  return (estMere) {
    if (estMere) {
      if (mere != null) return mere!;
      final client = ClientMere(base: Uri.parse(adresseMere), secretAdmin: secretAdmin);
      final source = SourceSyncPeriodique(lire: () => lireLiaisonMere(client), intervalle: const Duration(seconds: 3));
      return mere = LiaisonSynchro(etat: source, actions: ActionsSynchroMere(client, source));
    }
    if (fileul != null) return fileul!;
    final source = moteur.source();
    return fileul = LiaisonSynchro(etat: source, actions: moteur.actions(source));
  };
}

class SighPoste extends StatelessWidget {
  const SighPoste(
      {super.key,
      required this.donnees,
      this.config,
      this.controleur,
      this.client,
      this.etatSync,
      this.liaisonSync,
      this.ouvrirTrancher,
      this.magasin,
      this.horloge,
      this.ecranInitial,
      this.session,
      this.fenetre,
      this.parametres = const {}});

  /// La fenêtre du poste (plein écran) ; absente = la fenêtre réelle.
  final FenetrePoste? fenetre;

  /// Session du poste (connexion, verrou d'inactivité) ; absente = l'agent est réputé connecté sous le rôle de la configuration.
  final SessionPoste? session;

  /// Paramètres de l'adresse d'un écran autonome (`jeton` de la page publique d'enquête).
  final Map<String, String> parametres;

  /// Données de navigation engendrées (manifeste, droits, parité).
  final DonneesNavigation donnees;

  /// Injectables pour les tests. `controleur` : mode vivant (production). `config` : mode figé (tests de la coque).
  final ConfigPoste? config;
  final ControleurPoste? controleur;
  final ClientMere? client;
  final SourceEtatSync? etatSync;

  /// La liaison choisie selon le rôle du poste (mère : relais ; fileul : mère ; sinon autonome) ; ignorée si [etatSync] est donné (essais).
  final LiaisonSynchro Function(bool estMere)? liaisonSync;

  /// Ouvre la modale « Conflits à trancher » (présente seulement si le mode pair est actif).
  final Future<void> Function(BuildContext)? ouvrirTrancher;
  final String? ecranInitial;

  /// Données des écrans portés (jeu de démonstration ; la base locale viendra derrière la même interface).
  final Magasin? magasin;
  final DateTime Function()? horloge;

  @override
  Widget build(BuildContext context) {
    final ecoute = controleur;
    return MaterialApp(
      title: 'SIGH-CNT',
      debugShowCheckedModeBanner: false,
      theme: ThemeSigh.clair(),
      darkTheme: ThemeSigh.clair(),
      themeMode: ThemeMode.light,
      home: ecoute == null
          ? _coque(
              config ??
                  ConfigPoste(
                      mode: client != null
                          ? ModePoste.mere
                          : ConfigPoste.modeDepuis(modeAmorcage)),
              null)
          : ListenableBuilder(
              listenable: ecoute,
              builder: (_, __) => _coque(ecoute.config, ecoute)),
    );
  }

  Widget _coque(ConfigPoste cfg, ControleurPoste? ctl) {
    // La MÊME source alimente la pastille de la barre et le bloc « Santé de la synchronisation » de « Ce poste » (lot R45).
    final liaison = etatSync == null ? liaisonSync?.call(cfg.estMere) : null;
    final SourceEtatSync source = etatSync ?? liaison?.etat ?? ValueNotifier(const EtatSync(niveau: NiveauSync.horsLigne));
    final cl = cfg.estMere
        ? (client ??
            ClientMere(base: Uri.parse(adresseMere), secretAdmin: secretAdmin))
        : null;
    return CoquePoste(
      key: ValueKey(cfg.mode),
      config: cfg,
      donnees: donnees,
      ecranInitial: ecranInitial,
      session: session,
      fenetre: fenetre,
      parametres: parametres,
      ouvrirTrancher: ouvrirTrancher,
      ecrans: ecransPortes(controleur: ctl, client: cl, etatSync: source),
      magasin: magasin,
      horloge: horloge,
      etatSync: source,
      actionsSync: liaison?.actions,
    );
  }
}
