import 'dart:async';
import 'dart:typed_data';

import 'package:sigh_domaine/sigh_domaine.dart' show formatDonneesCourant;
import 'package:sigh_sync/sigh_sync.dart';

import 'source_pieces_fileul.dart';
import 'synchro_fileul.dart';
import 'etat_sync.dart';
import 'liaison_sync.dart';
import 'source_sync.dart';
import 'transcription_mobile.dart';

/// Le moteur de synchronisation d'un poste FILEUL embarqué dans l'application (même code que le banc d'essai :
/// `packages/sync_dart`). Il lit/écrit sa base locale, parle à la mère en HTTP et rattrape seul après une coupure.
/// L'interface n'en connaît que ces trois gestes : appairer, lire l'état, s'arrêter.
class MoteurFileul {
  MoteurFileul._(this._fileul);
  final Fileul _fileul;

  /// `dbChemin` = fichier SQLite du poste (`:memory:` en test). `mere` = adresse de la mère, ex. `http://192.168.1.10:9000`.
  static MoteurFileul creer(
      {required String dbChemin, required String mere, String nom = 'poste', String cleStockage = '', int? formatDonnees, int delaiReponseMs = delaiReponseDefautMs}) {
    final f = Fileul(ConfigFileul(
        port: 0, mere: mere, dbChemin: dbChemin, nom: nom, cleStockage: cleStockage, formatDonnees: formatDonnees ?? formatDonneesCourant, delaiReponseMs: delaiReponseMs));
    return MoteurFileul._(f);
  }

  /// Lot R80 : le délai de réponse de la mère avec lequel ce moteur a été créé (relu du réglage de clinique au démarrage du poste).
  int get delaiReponseMs => _fileul.cfg.delaiReponseMs;

  /// Lance la boucle de synchronisation (sans serveur de commande : l'application n'expose aucun port).
  void demarrer() => unawaited(_fileul.boucle());

  /// Lot MAJ : le format des données de ce poste (dit à la mère), le refus 426 de la mère s'il y en a un, et le rejeu du journal après un import de base.
  void poserFormatDonnees(int format) => _fileul.poserFormatDonnees(format);
  Map<String, Object?>? get refusFormat => _fileul.etat.refusFormat;
  void rejouerDepuisLeDebut() => _fileul.rejouerDepuisLeDebut();
  DateTime? get derniereSynchro => _fileul.derniereSynchro;

  /// Un tour de synchronisation à la demande (les tests et l'écran de mise à jour ; la boucle de [demarrer] fait la même chose).
  Future<void> cycle() => _fileul.cycle();

  /// Le nombre de saisies de ce poste qui attendent d'être envoyées (jamais perdues, même sous un refus 426).
  int get enAttente => _fileul.base.select("SELECT COUNT(*) AS n FROM file WHERE etat='en_attente'").first['n'] as int;

  String get uuid => _fileul.uuid;

  /// Le profil du poste que la mère a fixé par le code d'appairage (identifiant d'un rôle de la matrice) ; `null` : aucun.
  String? get profilPoste => _fileul.profilPoste;

  /// L'utilisateur système que la mère a attribué à ce poste (identifiant de compte), relu à chaque tirage ; `null` : poste partagé.
  String? get utilisateurPoste => _fileul.utilisateurPoste;

  /// Ce que l'écran « Synchronisation » d'un fileul lit (décision U 12) : les compteurs du moteur, rien de calculé.
  Future<InstantaneSynchroFileul> synchro() async {
    final (_, corps) = await _fileul.commande('GET /etat', const {}, const {});
    final j = (corps! as Map).cast<String, Object?>();
    return InstantaneSynchroFileul(
      horsLigne: j['hors_ligne'] == true,
      suspendu: j['suspendu'] == true,
      enAttente: ((j['en_attente'] ?? 0) as num).toInt(),
      refus: [for (final r in (j['a_traiter'] as List? ?? const [])) RefusDeLaMere.depuis((r as Map).cast<String, Object?>())],
      dernierEchange: derniereSynchro,
      tentatives: ((j['tentatives'] ?? 0) as num).toInt(),
      derniereErreur: j['derniere_erreur'] as String?,
      curseur: (j['curseur'] as num?)?.toInt(),
    );
  }

  /// Ce poste a-t-il déjà été appairé à une mère ? (Un jeton existe, même révoqué depuis : la liaison existe donc, elle est seulement coupée.)
  bool get appaire => (_fileul.base.meta('jeton') ?? '').isNotEmpty;

  /// Le jeton d'appareil auprès de la mère (`null` tant que le poste n'est pas appairé) : pour les tests qui parlent à la mère sans passer par le moteur.
  String? get jeton => _fileul.base.meta('jeton');

  /// La base de synchronisation du poste, vue par la transcription des prescriptions du mobile (E1559).
  SourcePiecesMobile get pieces => SourcePiecesFileul(_fileul);

  /// Rattache ce poste à la mère d'une clinique : redirige le moteur vers [adresse], puis consomme le code d'appairage. Refus nommé (`StateError`) si la mère
  /// refuse (code expiré, déjà utilisé…) ou ne répond pas.
  /// Rend ce que la mère rapporte d'une REPRISE d'identité (`{de, plages, baux}` : le poste remplacé, ce qu'elle a passé au nouveau), ou `null` pour un appairage ordinaire.
  Future<Map<String, Object?>?> rattacher(String adresse, String code) async {
    _fileul.rediriger(adresse);
    return appairer(code);
  }

  /// ADR-0010 : rattache ce poste à une clinique PAR LE RELAIS SEUL (poste hors du bâtiment) : adresse du relais, code d'appairage et clé d'appairage montrés par la console de la mère.
  /// Rend `true` si la mère a validé l'appairage, `false` s'il est EN ATTENTE (mère éteinte : il se terminera seul ; un nouvel appel attend de nouveau). Refus nommé (`StateError`
  /// « code, séparateur, motif ») sinon.
  Future<bool> rattacherParRelais(String adresse, String code, String cle) async {
    final (statut, corps) = await _fileul.commande('POST /appairer-relais', {'adresse': adresse, 'code': code, 'cle': cle}, const {});
    if (statut == 202) return false;
    if (statut >= 400) {
      final c = corps is Map ? corps : const {};
      throw StateError('${c['code'] ?? 'appairage_refuse'}${c['motif'] != null ? ' — ${c['motif']}' : ''}');
    }
    return true;
  }

  /// « Envoyer » et « Recevoir » de la barre supérieure : pousse la file et/ou tire le journal MAINTENANT. Refus nommé (`Err` : code, motif, geste) si le poste est suspendu ou si la mère
  /// ne répond pas par aucun chemin ; jamais un « envoyé » sans échange réel.
  Future<void> echangerMaintenant({bool pousser = false, bool tirerAussi = false}) => _fileul.echangerMaintenant(pousser: pousser, tirerAussi: tirerAussi);

  /// Le chemin du dernier échange réussi (`local`, `relais`), et le poste a-t-il les lettres de créance du relais ? Lus par l'écran de synchronisation.
  String get chemin => _fileul.etat.chemin;
  bool get relie => _fileul.relie;

  /// Les fiches d'une collection telles que la mère les a diffusées (état confirmé du fileul).
  Future<List<PieceSync>> liste(String collection) => pieces.liste(collection);

  /// Écrit une fiche dans le journal du poste (`creer` si la fiche est nouvelle, `modifier` sinon) ; un refus nommé de la file locale lève `StateError`.
  Map<String, Object?> ecrire(String collection, String fiche, {required bool existe, required Map<String, Object?> champs}) {
    final r = _fileul.ecrire({'collection': collection, 'fiche': fiche, 'type': existe ? 'modifier' : 'creer', 'champs': champs});
    if (r['refus'] != null) throw StateError('${r['motif'] ?? r['refus']}');
    return r;
  }

  /// Demande à la mère une PLAGE de numéros de dossier (RG-01) ; rend `(début, fin)`. Refus nommé (`StateError`) si la mère ne répond pas ou refuse.
  Future<(int, int)> demanderPlage({int taille = 50, int minimum = 0}) async {
    final (statut, corps) = await _fileul.commande('POST /plage', {'taille': taille, 'minimum': minimum}, const {});
    if (statut >= 400 || corps is! Map) throw StateError('la mère n’a pas alloué de plage (réponse $statut)');
    return ((corps['debut'] as num).toInt(), (corps['fin'] as num).toInt());
  }

  Future<Map<String, Object?>?> appairer(String code) async {
    final (statut, corps) =
        await _fileul.commande('POST /appairer', {'code': code}, const {});
    if (statut >= 400) {
      final c = corps is Map ? corps : const {};
      throw StateError(
          '${c['code'] ?? 'appairage_refuse'}${c['motif'] != null ? ' — ${c['motif']}' : ''}');
    }
    // Un code de REPRISE est un code d'appairage comme un autre pour le poste : c'est la mère qui sait ce qu'il désigne, et qui le rapporte.
    final r = corps is Map ? corps['reprise'] : null;
    return r is Map ? r.cast<String, Object?>() : null;
  }

  /// Les opérations que la mère a REFUSÉES (code, motif, geste), pour les dire : un refus ne se perd pas en silence.
  Future<List<Map<String, Object?>>> refusees() async {
    final (_, corps) = await _fileul.commande('GET /etat', const {}, const {});
    return [for (final r in ((corps! as Map)['a_traiter'] as List? ?? const [])) (r as Map).cast<String, Object?>()];
  }

  /// Une requête de FICHIERS à la mère (octets, lot D5) avec l'authentification de ce poste. Une mère injoignable lève ; un refus nommé de la mère est rendu tel quel
  /// (statut et corps JSON), jamais avalé.
  Future<({int statut, Uint8List corps, Map<String, String> entetes})> requeteBinaire(String methode, String chemin,
          {List<int>? corps, Map<String, String> entetes = const {}, String typeContenu = 'application/octet-stream'}) =>
      _fileul.requeteBinaire(methode, chemin, corps: corps, entetes: entetes, typeContenu: typeContenu);

  Future<InstantaneSync> instantane() async {
    final (_, corps) = await _fileul.commande('GET /etat', const {}, const {});
    final j = (corps! as Map).cast<String, Object?>();
    final base = InstantaneSync.depuisEtat(j);
    // Un poste jamais appairé à une mère n'a aucune liaison à juger : « Autonome » (ce n'est pas une panne). La mère elle-même passe ici sans être appairée à quiconque : elle se juge
    // sur sa liaison au relais, par `lireLiaisonMere`, jamais par ce moteur de fileul.
    if (!appaire) return const InstantaneSync(autonome: true, liaison: LiaisonPoste.autonome, detail: 'Ce poste n’est rattaché à aucune mère : il travaille seul. Ce n’est pas une panne.');
    final refus = [for (final r in (j['a_traiter'] as List? ?? const [])) RefusDeLaMere.depuis((r as Map).cast<String, Object?>())];
    final erreur = base.derniereErreur;
    return InstantaneSync(
        horsLigne: base.horsLigne,
        suspendu: base.suspendu,
        enAttente: base.enAttente,
        aTraiter: base.aTraiter,
        tentatives: base.tentatives,
        derniereErreur: erreur,
        liaison: LiaisonPoste.fileul,
        dernierSucces: derniereSynchro,
        chemin: j['chemin'] as String?,
        echecs: [
          if (erreur != null && erreur.isNotEmpty) echecDepuisErreurFileul(erreur),
          // ADR-0010 : le relais de la clinique a changé ; les données de ce poste sont gardées.
          if (j['a_reappairer'] == true)
            const EchecSync(
                code: 'a_reappairer',
                motif: 'Ce poste doit être réappairé : le relais de la clinique a changé. Ses données sont gardées et ses saisies repartiront.',
                geste: 'Demandez un nouveau code à l’administrateur (il se relie aussi seul s’il joint la mère en réseau local)'),
          for (final r in refus) EchecSync(code: r.code, motif: r.motif.isEmpty ? 'La mère a refusé cette saisie.' : r.motif, geste: r.geste),
        ],
        detail: base.suspendu
            ? 'Ce poste est suspendu par la mère : aucune saisie ne part.'
            : base.horsLigne
                ? 'La liaison avec la mère est coupée ; les saisies restent ici et partiront au retour.'
                : derniereSynchro == null
                    // Décision du 24/11/2026 : tant qu'aucun échange n'a réussi, on le dit (jamais « fonctionne » sur une liaison jamais éprouvée).
                    ? 'Aucun échange réussi avec la mère depuis l’appairage : ce poste attend son premier échange. Les saisies restent ici et partiront à ce moment-là.'
                    : 'La liaison avec la mère fonctionne.');
  }

  SourceSyncPeriodique source({Duration intervalle = const Duration(seconds: 2)}) => SourceSyncPeriodique(lire: instantane, intervalle: intervalle);

  /// Les gestes de la fenêtre « Synchronisation » d'un fileul (aucun « envoi sur tous les postes » : c'est le geste de la mère). Un refus du moteur est rendu en refus nommé.
  ActionsSynchro actions(SourceSyncPeriodique source) => ActionsSynchroFileul(this, source);

  /// « Envoyer » et « Recevoir » de la fenêtre : un échange MAINTENANT. Refus nommé ([RefusSync]) : poste jamais appairé, suspendu, mère injoignable ou qui refuse.
  Future<void> echangerParGeste({bool pousser = false, bool tirer = false}) async {
    if (!appaire) {
      throw const RefusSync(code: 'poste_non_appaire', motif: 'Ce poste n’est rattaché à aucune mère : il n’a rien à envoyer ni à recevoir.', geste: 'Rejoindre une clinique avec l’assistant d’installation');
    }
    try {
      await echangerMaintenant(pousser: pousser, tirerAussi: tirer);
    } on Err catch (e) {
      throw RefusSync(code: e.code, motif: e.motif, geste: '${e.corps['geste'] ?? ''}');
    }
  }
}

class ActionsSynchroFileul implements ActionsSynchro {
  ActionsSynchroFileul(this._moteur, this._source);
  final MoteurFileul _moteur;
  final SourceSyncPeriodique _source;

  @override
  bool get peutDemanderAuxFileuls => false;

  @override
  Future<void> actualiser() => _source.actualiser();

  @override
  Future<void> envoyer() async {
    try {
      await _moteur.echangerParGeste(pousser: true);
    } finally {
      unawaited(_source.actualiser());
    }
  }

  @override
  Future<void> recevoir() async {
    try {
      await _moteur.echangerParGeste(tirer: true);
    } finally {
      unawaited(_source.actualiser());
    }
  }

  @override
  Future<List<ResultatPosteSync>> demanderAuxFileuls() async => throw const RefusSync(
      code: 'geste_de_la_mere', motif: 'Seule la mère peut demander l’envoi à tous les postes fileuls.', geste: 'Le demander depuis le poste mère');
}
