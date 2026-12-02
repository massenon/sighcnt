/// LE POSTE FILEUL — client de synchronisation (spec §3-§7). Port Dart du banc `packages/sync/banc/fileul.js` :
/// base locale, file d'envoi persistée, curseur, « on reçoit toujours avant d'envoyer », reprise après coupure,
/// suspension à la révocation, export avant purge d'époque. Une petite API de COMMANDE (HTTP local) permet au banc
/// de piloter le poste comme le ferait un utilisateur ; l'interface Flutter appellera les mêmes méthodes.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:sigh_domaine/sigh_domaine.dart' show anneeCreationDossier, codePatient, uaCollectionsComptes, uaFicheEtrangere, formatDonneesCourant, cleCheminFileul, cheminFileulDe, cheminFileulLesDeux, cheminFileulLocal, cheminFileulRelais, reglageTexteA;

import 'commun.dart';
import 'depot.dart' show Verrou;
import 'pont.dart' show Enveloppes, decompresserCharge;

part 'fileul_relais.dart';

class ConfigFileul {
  ConfigFileul({required this.port, required this.mere, required this.dbChemin, this.nom = 'poste', this.decalageMs = 0, this.intervalleMs = 150, this.cleStockage = '', this.formatDonnees = formatDonneesCourant, this.delaiReponseMs = delaiReponseDefautMs, this.chemin, this.sondageMereMs = 60000});

  /// Cadence (ms) à laquelle un poste qui passe par le relais demande à la mère, en réseau local, si le relais a changé (ADR-0010). Cadence interne du moteur.
  final int sondageMereMs;

  /// Surcharge de LANCEMENT du chemin vers la mère (`relais`, `local`, `les_deux`) ; `null` : le réglage daté `sync.cheminFileul` de la clinique (défaut `les_deux`). Pour les essais.
  final String? chemin;

  /// Lot R80 : le délai de réponse de la mère, en millisecondes (réglage de clinique relu au démarrage du moteur).
  final int delaiReponseMs;

  /// Le format des données de CE poste (lot MAJ), dit à la mère à chaque requête (`x-sigh-format`) : hors tolérance, la mère répond `426 schema_incompatible` et le poste GARDE sa file.
  final int formatDonnees;

  /// La clé (hexadécimale, 256 bits) qui chiffre la base du poste au repos ; `''` : base en clair.
  final String cleStockage;
  final int port;
  final String mere;
  final String dbChemin;
  final String nom;
  final int decalageMs;
  final int intervalleMs;
}

class _Suspendu implements Exception {}

class _Epoque implements Exception {}

class _ErrHttp implements Exception {
  _ErrHttp(this.statut, this.code, this.corps);
  final int statut;
  final String? code;
  final Map<String, Object?> corps;
  @override
  String toString() => '${code ?? 'http_$statut'}';
}

class Etat {
  bool horsLigne = false;
  int tentatives = 0;
  bool suspendu = false;
  int cycles = 0;
  String? derniereErreur;

  /// Le chemin du dernier échange réussi (ADR-0010) : `local` (réseau local) ou `relais`. Affiché à la fenêtre « Synchronisation » du poste.
  String chemin = cheminFileulLocal;

  /// La dernière erreur du relais, code nommé (`null` : aucune) : le relais en panne ne rend pas le poste « hors ligne » tant que le réseau local passe.
  String? relaisErreur;

  /// Le refus de format de la mère (`426 schema_incompatible`) : code, motif et geste, tels qu'elle les a dits. Le poste n'envoie rien tant qu'il dure et garde ses saisies.
  Map<String, Object?>? refusFormat;
  final List<String> exports = [];
}

class _S {
  _S(this.data, this.fieldseq, this.archive, this.existe);
  Map<String, Object?> data;
  Map<String, Object?> fieldseq;
  bool archive;
  bool existe;
  Map<String, Object?> json() => {'data': data, 'fieldseq': fieldseq, 'archive': archive, 'existe': existe};
}

class Fileul {
  Fileul(this.cfg) : base = Base(cfg.dbChemin, cfg.cleStockage) {
    base.exec('''
      CREATE TABLE IF NOT EXISTS confirme (collection TEXT, id TEXT, data TEXT, fieldseq TEXT, archive INTEGER, PRIMARY KEY (collection, id));
      CREATE TABLE IF NOT EXISTS file (ordre INTEGER PRIMARY KEY AUTOINCREMENT, id TEXT UNIQUE, op TEXT, etat TEXT, resultat TEXT);
      CREATE TABLE IF NOT EXISTS plage (nom TEXT PRIMARY KEY, prochain INTEGER, fin INTEGER);
      CREATE TABLE IF NOT EXISTS baux (article TEXT PRIMARY KEY, reste INTEGER);
      CREATE TABLE IF NOT EXISTS relais_envois (n INTEGER PRIMARY KEY, enveloppe TEXT, depose INTEGER DEFAULT 0);
      CREATE TABLE IF NOT EXISTS relais_ops (id TEXT PRIMARY KEY, n INTEGER);
    ''');
    // Séries annuelles (E3830) : la plage de dossiers porte son année. Une plage d'avant n'en a pas : elle n'est plus utilisée (code provisoire, que la mère remplace en lisant la date de
    // création) plutôt que de deviner son année.
    try {
      base.exec('ALTER TABLE plage ADD COLUMN annee INTEGER');
    } catch (_) {/* déjà présente */}
    if (base.meta('uuid') == null) base.poserMeta('uuid', uuid7());
    if (base.meta('curseur') == null) base.poserMeta('curseur', 0);
    if (base.meta('epoch') == null) base.poserMeta('epoch', 1);
    etat.suspendu = base.meta('suspendu') == '1';
    _client.connectionTimeout = _delai;
    _client.idleTimeout = const Duration(seconds: 3);
  }

  ConfigFileul cfg;
  Duration get _delai => Duration(milliseconds: cfg.delaiReponseMs);
  final Base base;

  /// Redirige le fileul vers une autre mère (« rejoindre une clinique » : l'adresse n'est connue qu'à l'exécution). Les requêtes suivantes partent vers
  /// la nouvelle adresse ; l'état de synchronisation déjà tenu (jetons, curseur) n'est pas touché, l'appairage qui suit le renouvelle.
  void rediriger(String mere) => cfg = ConfigFileul(
      port: cfg.port, mere: mere, dbChemin: cfg.dbChemin, nom: cfg.nom, decalageMs: cfg.decalageMs, intervalleMs: cfg.intervalleMs, formatDonnees: cfg.formatDonnees, delaiReponseMs: cfg.delaiReponseMs, chemin: cfg.chemin, sondageMereMs: cfg.sondageMereMs);

  /// Le poste vient d'être mis à jour (nouveau logiciel, nouveau format des données) : il le dit à la mère aux requêtes suivantes ; sa file d'envoi, son curseur et ses jetons ne bougent pas.
  void poserFormatDonnees(int format) => cfg = ConfigFileul(
      port: cfg.port, mere: cfg.mere, dbChemin: cfg.dbChemin, nom: cfg.nom, decalageMs: cfg.decalageMs, intervalleMs: cfg.intervalleMs, cleStockage: cfg.cleStockage, formatDonnees: format, delaiReponseMs: cfg.delaiReponseMs, chemin: cfg.chemin, sondageMereMs: cfg.sondageMereMs);

  /// REJOUER LE JOURNAL DEPUIS LE DÉBUT (après un import de base sur ce poste) : le curseur repart de zéro et l'état confirmé est reconstruit depuis la mère. Idempotent (une opération
  /// rejouée donne le même état) ; la FILE D'ENVOI n'est jamais touchée : une saisie hors ligne en attente part une seule fois, rien n'est écrit à la place de la mère.
  void rejouerDepuisLeDebut() {
    base.exec('DELETE FROM confirme');
    base.poserMeta('curseur', 0);
    base.poserMeta('comptes_v', '');
  }

  /// Le profil du poste fixé par la mère à l'appairage (identifiant de rôle) ; `null` : aucun, le poste n'est pas borné.
  String? get profilPoste => (base.meta('profil') ?? '').isEmpty ? null : base.meta('profil');

  /// L'utilisateur système attribué à ce poste par la mère (identifiant de compte) ; `null` : poste partagé, toute session ouverte bornée au profil.
  String? get utilisateurPoste => (base.meta('utilisateur') ?? '').isEmpty ? null : base.meta('utilisateur');

  /// L'instant du dernier tour réussi avec la mère (persisté : un redémarrage ne l'oublie pas), `null` si le poste n'a jamais synchronisé.
  DateTime? get derniereSynchro {
    final v = int.tryParse(base.meta('derniere_synchro_ms') ?? '');
    return v == null ? null : DateTime.fromMillisecondsSinceEpoch(v);
  }

  final Etat etat = Etat();
  final HttpClient _client = HttpClient();
  HttpServer? _serveur;
  String get uuid => base.meta('uuid')!;
  int maintenant() => maintenantMs() + cfg.decalageMs;

  // --- application d'une opération sur un état ------------------------------------------------------
  void appliquer(_S s, Map op, int seq) {
    final type = op['type'];
    final champs = ((op['champs'] ?? {}) as Map).cast<String, Object?>();
    if (type == 'creer' || type == 'modifier') {
      s.data.addAll(champs);
      if (seq != 0) for (final k in champs.keys) s.fieldseq[k] = seq;
    } else if (type == 'archiver') {
      s.archive = true;
    } else if (type == 'restaurer') {
      s.archive = false;
    } else if (type == 'sortie') {
      s.data['qte'] = (nb(s.data['qte'])) - nb(champs['qte']);
      if (seq != 0) s.fieldseq['qte'] = seq;
    }
  }

  _S lireConfirme(String c, String id) {
    final r = base.select('SELECT * FROM confirme WHERE collection=? AND id=?', [c, id]);
    if (r.isEmpty) return _S({}, {}, false, false);
    final x = r.first;
    return _S((jsonDecode(x['data'] as String) as Map).cast<String, Object?>(), (jsonDecode(x['fieldseq'] as String) as Map).cast<String, Object?>(),
        (x['archive'] as int) != 0, true);
  }

  void ecrireConfirme(String c, String id, _S s) => base.exec('''
    INSERT INTO confirme(collection,id,data,fieldseq,archive) VALUES(?,?,?,?,?)
    ON CONFLICT(collection,id) DO UPDATE SET data=excluded.data, fieldseq=excluded.fieldseq, archive=excluded.archive''',
      [c, id, enJson(s.data), enJson(s.fieldseq), s.archive ? 1 : 0]);

  /// Les opérations « en l'air » : en attente d'envoi, OU acceptées par la mère mais pas encore revenues dans le flux
  /// (seq > curseur). Sans ce second cas, un dossier qu'on vient de créer DISPARAÎT de l'écran entre l'accusé et le tirage.
  List<Map<String, Object?>> enVol() {
    final lignes = base.select('''
      SELECT op, resultat, etat FROM file
      WHERE etat='en_attente' OR (etat='acceptee' AND CAST(json_extract(resultat,'\$.seq') AS INTEGER) > ?) ORDER BY ordre''', [base.metaInt('curseur')]);
    return lignes.map((r) {
      final op = (jsonDecode(r['op'] as String) as Map).cast<String, Object?>();
      if (r['etat'] == 'acceptee') {
        final res = jsonDecode(r['resultat'] as String) as Map;
        if (res['numero'] != null) (op['champs'] as Map)['${res['champNumero'] ?? 'code'}'] = res['numero'];
      }
      return op;
    }).toList();
  }

  _S vue(String c, String id) {
    final s = lireConfirme(c, id);
    for (final op in enVol()) {
      if (op['collection'] == c && op['fiche'] == id) {
        appliquer(s, op, 0);
        s.existe = true;
      }
    }
    return s;
  }

  List<Map<String, Object?>> liste(String c) {
    final ids = <String>{...base.select('SELECT id FROM confirme WHERE collection=?', [c]).map((r) => r['id'] as String)};
    for (final op in enVol()) {
      if (op['collection'] == c) ids.add(op['fiche'] as String);
    }
    return ids.map((id) => {'id': id, ...vue(c, id).json()}).where((x) => x['existe'] == true).toList();
  }

  /// Le code d'un dossier créé en [annee] (RG-01) : le rang suivant de la plage SI elle est de cette année (l'année du code est celle de la CRÉATION du dossier, jamais une année écrite en dur ni
  /// celle du jour où la synchronisation l'attribue), sinon un code provisoire que la mère remplacera par un code de la série de l'année de création (E3830).
  String prochainNumero(int annee) {
    final p = base.select("SELECT * FROM plage WHERE nom='patients'");
    if (p.isNotEmpty && p.first['annee'] == annee && (p.first['prochain'] as int) <= (p.first['fin'] as int)) {
      final n = p.first['prochain'] as int;
      base.exec("UPDATE plage SET prochain=prochain+1 WHERE nom='patients'");
      return codePatient(n, annee);
    }
    return 'PROV-${hexAlea(4)}';
  }

  /// Un geste d'écriture : visible tout de suite, file persistée. Rend `{id, fiche, champs}` ou `{refus, motif}`.
  Map<String, Object?> ecrire(Map<String, Object?> cmd) {
    final champs = {...((cmd['champs'] ?? {}) as Map).cast<String, Object?>()};
    final op = <String, Object?>{
      'id': uuid7(), 'appareil': uuid, 'epoch': base.metaInt('epoch'), 'hlc': maintenant(),
      'collection': cmd['collection'], 'fiche': cmd['fiche'] ?? uuid7(), 'type': cmd['type'], 'champs': champs, 'vu': <String, Object?>{},
    };
    if (cmd['bail'] == true) op['bail'] = true;
    if (op['type'] == 'modifier') {
      final b = lireConfirme(op['collection'] as String, op['fiche'] as String);
      op['vu'] = <String, Object?>{for (final k in champs.keys) k: b.fieldseq[k] ?? 0};
    }
    if (op['type'] == 'creer' && op['collection'] == 'patients' && (champs['code'] == null || '${champs['code']}'.isEmpty)) {
      champs['code'] = prochainNumero(anneeCreationDossier(champs['dateCreation'], op['hlc'] as int));
    }
    if (op['type'] == 'sortie' && op['bail'] == true) {
      final b = base.select('SELECT reste FROM baux WHERE article=?', [op['fiche']]);
      final qte = nb(champs['qte']);
      if (b.isEmpty || (b.first['reste'] as num) < qte) {
        return {'refus': 'bail_insuffisant', 'motif': 'Quota local insuffisant pour ${op['fiche']} (reste ${b.isEmpty ? 0 : b.first['reste']}).'};
      }
      base.exec('UPDATE baux SET reste=reste-? WHERE article=?', [qte, op['fiche']]);
    }
    base.exec("INSERT INTO file(id,op,etat) VALUES(?,?,'en_attente')", [op['id'], enJson(op)]);
    return {'id': op['id'], 'fiche': op['fiche'], 'champs': champs};
  }

  // --- réseau ---------------------------------------------------------------------------------------------
  Future<Map<String, Object?>> http1(String methode, String chemin, [Map<String, Object?>? corps, bool essai = false]) async {
    final jeton = base.meta('jeton');
    final req = await _client.openUrl(methode, Uri.parse('${cfg.mere}$chemin')).timeout(_delai);
    req.headers.contentType = ContentType.json;
    req.headers.set('x-sigh-format', '${cfg.formatDonnees}');
    if (jeton != null && jeton.isNotEmpty) req.headers.set('Authorization', 'Bearer $jeton');
    if (corps != null) req.add(utf8.encode(enJson(corps)));
    final rep = await req.close().timeout(_delai);
    final texte = await utf8.decoder.bind(rep).join().timeout(_delai);
    final j = (jsonDecode(texte) as Map).cast<String, Object?>();
    final code = j['code'] as String?;
    if (rep.statusCode == 401 && code == 'jeton_expire' && !essai) {
      await _renouveler();
      return http1(methode, chemin, corps, true);
    }
    if (rep.statusCode == 401 && code == 'appareil_revoque') {
      base.poserMeta('suspendu', 1);
      etat.suspendu = true;
      throw _Suspendu();
    }
    if (rep.statusCode == 409 && code == 'epoch_inconnue') {
      traiterEpoque(nb(j['epoch_mere']).toInt());
      throw _Epoque();
    }
    if (rep.statusCode == 426) etat.refusFormat = j;
    if (rep.statusCode >= 400) throw _ErrHttp(rep.statusCode, code, j);
    if (etat.refusFormat != null && (chemin.startsWith('/sync/'))) etat.refusFormat = null;
    return j;
  }

  /// Une requête à la mère qui porte ou rend des OCTETS (les fichiers numérisés, lot D5) : même authentification que le journal (jeton d'appareil, renouvelé s'il a expiré,
  /// suspension à la révocation), délai plus large (un morceau de 256 Kio). Rend le statut, le corps brut et les en-têtes ; un statut d'erreur n'est PAS une exception (le corps
  /// porte le refus nommé), une mère injoignable l'est.
  Future<({int statut, Uint8List corps, Map<String, String> entetes})> requeteBinaire(String methode, String chemin,
      {List<int>? corps, Map<String, String> entetes = const {}, String typeContenu = 'application/octet-stream', Duration delai = const Duration(seconds: 15), bool essai = false}) async {
    final jeton = base.meta('jeton');
    final req = await _client.openUrl(methode, Uri.parse('${cfg.mere}$chemin')).timeout(_delai);
    req.headers.set('content-type', typeContenu);
    if (jeton != null && jeton.isNotEmpty) req.headers.set('Authorization', 'Bearer $jeton');
    entetes.forEach(req.headers.set);
    if (corps != null) {
      req.headers.contentLength = corps.length;
      req.add(corps);
    }
    final rep = await req.close().timeout(delai);
    final octets = BytesBuilder(copy: false);
    await for (final c in rep.timeout(delai)) {
      octets.add(c);
    }
    final brut = octets.takeBytes();
    if (rep.statusCode == 401) {
      Map<String, Object?> j = const {};
      try {
        j = (jsonDecode(utf8.decode(brut)) as Map).cast<String, Object?>();
      } catch (_) {}
      final code = j['code'] as String?;
      if (code == 'jeton_expire' && !essai) {
        await _renouveler();
        return requeteBinaire(methode, chemin, corps: corps, entetes: entetes, typeContenu: typeContenu, delai: delai, essai: true);
      }
      if (code == 'appareil_revoque') {
        base.poserMeta('suspendu', 1);
        etat.suspendu = true;
        throw _Suspendu();
      }
    }
    final h = <String, String>{};
    rep.headers.forEach((k, v) => h[k.toLowerCase()] = v.join(','));
    return (statut: rep.statusCode, corps: brut, entetes: h);
  }

  Future<void> _renouveler() async {
    final req = await _client.postUrl(Uri.parse('${cfg.mere}/renouveler')).timeout(_delai);
    req.headers.contentType = ContentType.json;
    req.add(utf8.encode(enJson({'renouvellement': base.meta('renouvellement')})));
    final rep = await req.close().timeout(_delai);
    final j = (jsonDecode(await utf8.decoder.bind(rep).join()) as Map).cast<String, Object?>();
    if (rep.statusCode >= 400) {
      if (j['code'] == 'appareil_revoque') {
        base.poserMeta('suspendu', 1);
        etat.suspendu = true;
      }
      throw _ErrHttp(rep.statusCode, j['code'] as String?, j);
    }
    base.poserMeta('jeton', j['jeton']);
    base.poserMeta('renouvellement', j['renouvellement']);
  }

  /// Époque inconnue : on N'EFFACE RIEN avant d'avoir exporté ce qui n'est pas parti.
  void traiterEpoque(int epochMere) {
    final nonEnvoyees = base.select("SELECT op FROM file WHERE etat='en_attente' ORDER BY ordre").map((r) => jsonDecode(r['op'] as String)).toList();
    if (nonEnvoyees.isNotEmpty) {
      final f = '${cfg.dbChemin == ':memory:' ? cfg.nom : cfg.dbChemin}.export-${maintenantMs()}.json';
      File(f).writeAsStringSync(const JsonEncoder.withIndent(' ').convert({'epoch_locale': base.metaInt('epoch'), 'operations': nonEnvoyees}));
      etat.exports.add(f);
    }
    base.tx(() {
      for (final t in ['confirme', 'file', 'plage', 'baux']) {
        base.exec('DELETE FROM $t');
      }
      base.poserMeta('curseur', 0);
      base.poserMeta('comptes_v', '');
      base.poserMeta('epoch', epochMere);
      base.poserMeta('resync_ack', '');
      // ADR-0010 : les dépôts NON DÉPOSÉS d'une époque révolue sont abandonnés (leurs rangs sont rendus : la boîte reste contiguë) ; l'abonnement repart du curseur neuf.
      base.exec('DELETE FROM relais_ops');
      base.exec('DELETE FROM relais_envois WHERE depose=0');
      base.poserMeta('relais_n', (base.select('SELECT MAX(n) AS n FROM relais_envois').first['n'] as int?) ?? 0);
      base.poserMeta('relais_abonne', '');
      base.poserMeta('relais_resync', '');
    });
  }

  /// Les fiches de compte ÉTRANGÈRES refusées à l'arrivée depuis le démarrage (une mère d'une version antérieure, ou une erreur) : jamais rangées, comptées pour l'essai et le diagnostic.
  int comptesRefuses = 0;

  /// L'INSTANTANÉ DE COMPTES de la mère (24/11/2026) : les fiches `utilisateurs` et `identifiants` que ce poste a le droit de détenir. Il REMPLACE l'état confirmé de ces deux
  /// collections (un compte retiré de l'instantané, changement d'attribution ou révocation, disparaît du poste) ; une fiche étrangère à l'utilisateur attribué est refusée même si la
  /// mère l'envoyait. La file des saisies (un mot de passe changé ici et pas encore parti) n'est pas touchée : elle se superpose à l'état confirmé.
  void appliquerComptes(Map<String, Object?> instantane) {
    final fiches = [for (final x in ((instantane['fiches'] ?? const []) as List)) (x as Map).cast<String, Object?>()];
    base.tx(() {
      final gardees = <String>{};
      for (final f in fiches) {
        final c = '${f['collection']}', id = '${f['id']}';
        if (!uaCollectionsComptes.contains(c) || uaFicheEtrangere(collection: c, ficheId: id, utilisateurAttribue: utilisateurPoste)) {
          comptesRefuses++;
          continue;
        }
        ecrireConfirme(c, id, _S(((f['data'] ?? {}) as Map).cast<String, Object?>(), ((f['fieldseq'] ?? {}) as Map).cast<String, Object?>(), f['archive'] == true, true));
        gardees.add('$c/$id');
      }
      for (final c in uaCollectionsComptes) {
        for (final r in base.select('SELECT id FROM confirme WHERE collection=?', [c])) {
          if (!gardees.contains('$c/${r['id']}')) base.exec('DELETE FROM confirme WHERE collection=? AND id=?', [c, r['id']]);
        }
      }
      base.poserMeta('comptes_v', '${instantane['v'] ?? ''}');
    });
  }

  /// L'ATTRIBUTION EN VIGUEUR (profil, utilisateur, version datée du profil) que la mère rend à chaque tirage (réseau local ou relais) : une modification faite à la console arrive sans
  /// nouvel appairage ; l'instantané de comptes qui l'accompagne, s'il y en a un, est appliqué APRÈS elle (le filtre de l'arrivée lit le nouvel utilisateur).
  void lirePoste(Object? poste) {
    if (poste is! Map) return;
    base.poserMeta('profil', '${poste['profil'] ?? ''}');
    base.poserMeta('utilisateur', '${poste['utilisateur'] ?? ''}');
    base.poserMeta('profil_version', '${poste['profil_version'] ?? ''}');
    if (poste['comptes'] is Map) appliquerComptes((poste['comptes'] as Map).cast<String, Object?>());
  }

  Future<void> tirer() async {
    var plein = false;
    for (;;) {
      // `comptes` : la version de l'instantané de comptes que ce poste détient (24/11/2026) ; la mère ne le renvoie que s'il a changé.
      final j = await http1('GET', '/sync/pull?depuis=${base.meta('curseur')}&limite=500&epoch=${base.meta('epoch')}&comptes=${Uri.encodeQueryComponent(base.meta('comptes_v') ?? '')}');
      lireAnnonceRelais(j['relais']);
      final resync = j['resync'] as String?;
      if (resync != null && resync != (base.meta('resync_ack') ?? '') && !plein) {
        plein = true;
        base.exec('DELETE FROM confirme');
        base.poserMeta('curseur', 0);
        base.poserMeta('comptes_v', '');
        continue;
      }
      lirePoste(j['poste']);
      base.tx(() {
        for (final o in (j['ops'] as List)) {
          final op = (o as Map);
          // REFUS À L'ARRIVÉE (24/11/2026) : une fiche de compte qui n'est pas celle de l'utilisateur attribué n'est jamais rangée (le curseur avance quand même).
          if (uaFicheEtrangere(collection: '${op['collection']}', ficheId: '${op['fiche']}', utilisateurAttribue: utilisateurPoste)) {
            comptesRefuses++;
            base.poserMeta('curseur', op['seq']);
            continue;
          }
          final s = lireConfirme(op['collection'] as String, op['fiche'] as String);
          appliquer(s, op, (op['seq'] as num).toInt());
          ecrireConfirme(op['collection'] as String, op['fiche'] as String, s);
          base.poserMeta('curseur', op['seq']);
        }
      });
      if (j['fin'] == true) {
        if (resync != null && resync != (base.meta('resync_ack') ?? '')) {
          await http1('POST', '/sync/ack-resync', {'marque': resync});
          base.poserMeta('resync_ack', resync);
        }
        return;
      }
    }
  }

  Future<void> envoyer() async {
    final lot = base.select("SELECT op FROM file WHERE etat='en_attente' ORDER BY ordre LIMIT 200").map((r) => jsonDecode(r['op'] as String)).toList();
    if (lot.isEmpty) return;
    final rep = await http1('POST', '/sync/push', {'epoch': base.metaInt('epoch'), 'horloge': maintenant(), 'ops': lot});
    base.tx(() {
      for (final r in (rep['resultats'] as List)) {
        final res = (r as Map);
        base.exec('UPDATE file SET etat=?, resultat=? WHERE id=?', [res['statut'], enJson(res), res['id']]);
      }
    });
  }

  /// Un seul échange avec la mère à la fois : la boucle permanente et les appairages par le relais passent par la même file, jamais deux lectures du journal entremêlées.
  final Verrou _verrouEchange = Verrou();

  Future<void> cycle() => _verrouEchange.executer(_cycleBrut);

  /// « Envoyer » et « Recevoir » de la barre supérieure : pousse la file et/ou tire le journal de la mère MAINTENANT, sans attendre la boucle. Un refus se nomme (`Err` : code, motif en
  /// français courant, geste) : poste suspendu, mère injoignable, mère qui refuse. Un échange réussi date la dernière synchronisation.
  Future<void> echangerMaintenant({bool pousser = false, bool tirerAussi = false}) => _verrouEchange.executer(() async {
        if (etat.suspendu) throw Err(423, 'poste_suspendu', 'Ce poste est suspendu par la mère : aucune saisie ne part.', {'geste': 'Demander à l’administrateur de réactiver ce poste'});
        try {
          // `les_deux` et `relais` : le même tour que la boucle ; un « Envoyer » réussit si l'un des chemins passe.
          if (chemin != cheminFileulLocal) {
            await _tourSelonChemin();
          } else {
            if (tirerAussi) await tirer();
            // Rien à pousser : on éprouve quand même la liaison (une lecture d'une opération, rien d'appliqué), pour qu'un « Envoyer » vers une mère éteinte ne réponde jamais « envoyé ».
            if (pousser && !tirerAussi) await http1('GET', '/sync/pull?depuis=${base.meta('curseur')}&limite=1&epoch=${base.meta('epoch')}');
            if (pousser) await envoyer();
          }
          etat.horsLigne = false;
          etat.tentatives = 0;
          etat.derniereErreur = null;
          base.poserMeta('derniere_synchro_ms', maintenantMs());
        } on _Suspendu {
          etat.derniereErreur = 'suspendu';
          throw Err(423, 'poste_suspendu', 'Ce poste vient d’être suspendu par la mère : aucune saisie ne part.', {'geste': 'Demander à l’administrateur de réactiver ce poste'});
        } on _Epoque {
          throw Err(409, 'epoque_inconnue', 'La mère a changé d’époque : ce poste doit reprendre son état depuis elle.', {'geste': 'Laisser le poste se resynchroniser, puis réessayer'});
        } on _ErrHttp catch (e) {
          throw Err(e.statut, e.code ?? 'http_${e.statut}', '${e.corps['motif'] ?? 'La mère a refusé la demande (${e.statut}).'}', {'geste': '${e.corps['geste'] ?? 'Lire le motif et corriger, puis réessayer'}'});
        } on Err {
          rethrow;
        } on TimeoutException {
          throw Err(503, 'mere_ne_repond_pas', 'La mère n’a pas répondu à temps.', {'geste': 'Vérifier que le poste mère est allumé et relié au réseau, puis réessayer'});
        } catch (_) {
          throw Err(503, 'mere_injoignable', 'La mère est injoignable depuis ce poste.', {'geste': 'Vérifier le réseau et l’adresse de la mère, puis réessayer'});
        }
      });

  /// Le chemin local : tirer, envoyer, tirer.
  Future<void> _tourLocal() async {
    await tirer();
    await envoyer();
    await tirer();
  }

  /// Un tour selon le chemin EN VIGUEUR (ADR-0010) : `local`, `relais`, ou `les_deux` (le réseau local d'abord ; s'il ne répond pas, le relais, dans le même tour ; le relais est
  /// toujours relevé pour ses accusés). Une même opération partie par les deux chemins n'est appliquée qu'une fois (rejeu par id à la mère, curseur au poste).
  Future<void> _tourSelonChemin() async {
    final c = chemin;
    if (c == cheminFileulRelais) {
      try {
        await cycleRelais();
        await _accuserResync();
      } on _Suspendu {
        rethrow;
      } catch (_) {
        // Le relais ne répond pas ou ne connaît plus ce poste (relais déplacé) : la mère, si elle est joignable en réseau local, dit où se relier.
        await _sonderMere(force: true);
        rethrow;
      }
      etat.chemin = cheminFileulRelais;
      await _sonderMere();
      return;
    }
    if (c == cheminFileulLesDeux) {
      // Décision de la Direction du 24/11/2026 : LE RÉSEAU LOCAL D'ABORD, LE RELAIS EN SECOURS. Local réussi : le relais n'est relevé que pour ses accusés (une saisie partie par
      // le relais avant le retour du réseau local), et sa panne ne rend PAS le poste « hors ligne ». Local en échec : le relais porte le tour, et sa panne aussi est une panne.
      var localOk = false;
      try {
        await _tourLocal();
        etat.chemin = cheminFileulLocal;
        localOk = true;
      } on _Suspendu {
        rethrow;
      } on _Epoque {
        rethrow;
      } catch (_) {
        etat.chemin = cheminFileulRelais;
      }
      if (localOk) {
        if (!relie) return;
        try {
          await cycleRelais();
          await _accuserResync();
          etat.relaisErreur = null;
        } on _Suspendu {
          rethrow;
        } catch (e) {
          etat.relaisErreur = e is _ErrHttp ? (e.code ?? 'http_${e.statut}') : 'relais_injoignable';
        }
        return;
      }
      try {
        await cycleRelais();
        await _accuserResync();
      } on _Suspendu {
        rethrow;
      } catch (_) {
        await _sonderMere(force: true);
        rethrow;
      }
      return;
    }
    await _tourLocal();
    etat.chemin = cheminFileulLocal;
    await _peutEtreLier();
  }

  int _dernierEssaiLien = 0;
  int _dernierSondage = 0;

  /// Un poste qui passe par le relais demande à la mère, en réseau local et au plus une fois par minute (ou tout de suite si le relais échoue), si le relais a changé (ADR-0010,
  /// déplacement du relais). Rien n'est appliqué de ce sondage (une seule opération lue, curseur inchangé) ; une mère injoignable ne coûte qu'un délai court.
  Future<void> _sonderMere({bool force = false}) async {
    if (!force && maintenantMs() - _dernierSondage < cfg.sondageMereMs) return;
    _dernierSondage = maintenantMs();
    try {
      final j = await http1('GET', '/sync/pull?depuis=${base.meta('curseur')}&limite=1&epoch=${base.meta('epoch')}');
      lireAnnonceRelais(j['relais']);
    } on _Suspendu {
      rethrow;
    } catch (_) {/* la mère n'est pas joignable en réseau local : rien à apprendre */}
  }

  /// L'ANNONCE DU RELAIS par la mère : après un changement de relais, le poste OUBLIE ses lettres de créance de l'ancien relais (jamais ses données : la file, l'état confirmé, les
  /// plages restent) ; il se relie au nouveau dès qu'il joint la mère et redépose ce qui n'a pas été accusé (la mère reconnaît une opération déjà reçue).
  void lireAnnonceRelais(Object? annonce) {
    if (annonce is! Map || annonce['a_relier'] != true || !relie) return;
    oublierRelais();
    etat.relaisErreur = 'a_reappairer';
    _dernierEssaiLien = 0;
  }

  /// Oublie le relais (déplacé) : jeton, clés, rangs, enveloppes non accusées. Les opérations de la file restent `en_attente` et repartiront.
  void oublierRelais() => base.tx(() {
        for (final k in const ['relais_jeton', 'relais_cle', 'relais_cle_prec', 'relais_abonne', 'relais_resync']) {
          base.poserMeta(k, '');
        }
        for (final k in const ['relais_n', 'relais_recu_n', 'relais_recu_annonce']) {
          base.poserMeta(k, 0);
        }
        base.exec('DELETE FROM relais_envois');
        base.exec('DELETE FROM relais_ops');
        base.poserMeta('relais_a_reappairer', 1);
      });

  /// Un poste sur le réseau local qui n'a pas encore de lettres de créance du relais les demande (au plus une fois par minute) quand la clinique a réglé un chemin qui passe par le
  /// relais. Un échec ne coûte rien : le poste reste sur le réseau local.
  Future<void> _peutEtreLier() async {
    if (relie || cheminRegle == cheminFileulLocal || maintenantMs() - _dernierEssaiLien < 60000) return;
    _dernierEssaiLien = maintenantMs();
    try {
      await lierRelais();
      etat.relaisErreur = null;
    } catch (e) {
      etat.relaisErreur = e is _ErrHttp ? (e.code ?? 'http_${e.statut}') : 'relais_injoignable';
    }
  }

  Future<void> _cycleBrut() async {
    if (etat.suspendu) return;
    etat.cycles++;
    try {
      await _tourSelonChemin();
      etat.horsLigne = false;
      etat.tentatives = 0;
      etat.derniereErreur = null;
      base.poserMeta('derniere_synchro_ms', maintenantMs());
    } on _Suspendu {
      etat.derniereErreur = 'suspendu';
    } on _Epoque {
      etat.derniereErreur = 'epoque';
    } catch (e) {
      etat.derniereErreur = e is _ErrHttp ? (e.code ?? 'http_${e.statut}') : '$e';
      etat.horsLigne = true;
      etat.tentatives++;
    }
  }

  Future<void> boucle() async {
    for (;;) {
      await cycle();
      await Future<void>.delayed(Duration(milliseconds: min(cfg.intervalleMs * (1 << min(etat.tentatives, 3)), 1000)));
    }
  }

  // --- commande (le « clavier » du banc) ---------------------------------------------------------------------
  Future<(int, Object?)> commande(String cle, Map<String, Object?> b, Map<String, String> q) async {
    switch (cle) {
      case 'POST /appairer':
        final req = await _client.postUrl(Uri.parse('${cfg.mere}/appairage'));
        req.headers.contentType = ContentType.json;
        req.add(utf8.encode(enJson({'code': b['code'], 'uuid': uuid, 'plateforme': 'banc'})));
        final rep = await req.close();
        final j = (jsonDecode(await utf8.decoder.bind(rep).join()) as Map).cast<String, Object?>();
        if (rep.statusCode >= 400) return (rep.statusCode, j);
        base.poserMeta('jeton', j['jeton']);
        base.poserMeta('renouvellement', j['renouvellement']);
        base.poserMeta('epoch', j['epoch']);
        base.poserMeta('profil', '${j['profil'] ?? ''}');
        // L'UTILISATEUR SYSTÈME attribué par le code (24/11/2026) : ce poste n'ouvre de session que pour lui (règle du domaine `appRefusSessionPoste`). Sans attribution : poste partagé.
        base.poserMeta('utilisateur', '${j['utilisateur'] ?? ''}');
        // Un nouvel appairage redemande l'instantané de comptes entier (l'attribution a pu changer).
        base.poserMeta('comptes_v', '');
        base.poserMeta('suspendu', 0);
        etat.suspendu = false;
        // ADR-0010 : le poste se relie au relais dans la foulée (lettres de créance de la mère, jeton du relais) ; un échec le laisse sur le réseau local, il réessaiera.
        if (cheminRegle != cheminFileulLocal) {
          _dernierEssaiLien = maintenantMs();
          try {
            await lierRelais();
          } catch (e) {
            etat.relaisErreur = e is _ErrHttp ? (e.code ?? 'http_${e.statut}') : 'relais_injoignable';
          }
        }
        return (200, {'uuid': uuid});
      case 'POST /appairer-relais':
        return appairerParRelais(b, tours: (b['tours'] as num?)?.toInt() ?? 40);
      case 'POST /plage' when chemin == cheminFileulRelais:
        return plageParRelais(b);
      case 'POST /plage':
        final nomPlage = '${b['nom'] ?? 'patients'}';
        // Une plage de dossiers est demandée POUR UNE ANNÉE (celle des dossiers à coder ; l'année en cours à défaut) et garde l'année que la mère a retenue.
        final j = await http1('POST', '/sync/plage', {
          'nom': nomPlage, 'taille': b['taille'] ?? 50, 'minimum': b['minimum'] ?? 0,
          if (nomPlage == 'patients') 'annee': b['annee'] ?? DateTime.fromMillisecondsSinceEpoch(maintenant()).year else if (b['annee'] != null) 'annee': b['annee'],
        });
        base.exec("INSERT INTO plage(nom,prochain,fin,annee) VALUES(?,?,?,?) ON CONFLICT(nom) DO UPDATE SET prochain=excluded.prochain, fin=excluded.fin, annee=excluded.annee",
            [nomPlage, j['debut'], j['fin'], j['annee']]);
        return (200, j);
      case 'POST /bail':
        final j2 = await http1('POST', '/sync/bail', {'article': b['article'], 'qte': b['qte']});
        base.exec('INSERT INTO baux(article,reste) VALUES(?,?) ON CONFLICT(article) DO UPDATE SET reste=reste+excluded.reste', [b['article'], j2['accorde']]);
        return (200, j2);
      case 'POST /ecrire':
        return (200, ecrire(b));
      case 'POST /renouveler-force':
        try {
          await _renouveler();
          return (200, {'ok': true});
        } on _ErrHttp catch (e) {
          return (401, {'code': e.code});
        }
      case 'POST /expirer-jeton':
        base.poserMeta('jeton', 'x.invalide');
        return (200, {});
      case 'GET /renouv':
        return (200, {'renouvellement': base.meta('renouvellement')});
      case 'GET /vue':
        return (200, vue(q['collection'] ?? '', q['id'] ?? '').json());
      case 'GET /liste':
        return (200, liste(q['collection'] ?? ''));
      case 'GET /etat':
        return (200, {
          'hors_ligne': etat.horsLigne, 'tentatives': etat.tentatives, 'suspendu': etat.suspendu, 'cycles': etat.cycles,
          'comptes_refuses': comptesRefuses, 'utilisateur': utilisateurPoste, 'derniere_erreur': etat.derniereErreur, 'exports': etat.exports,
          'derniere_synchro_ms': derniereSynchro?.millisecondsSinceEpoch,
          'chemin': etat.chemin, 'relie': relie, 'relais_erreur': etat.relaisErreur, 'a_reappairer': base.meta('relais_a_reappairer') == '1', 'attente_bienvenue': attenteBienvenue, 'relais_refus': base.meta('relais_refus') ?? '',
          'relais_recu_n': base.metaInt('relais_recu_n'), 'relais_a_deposer': base.select('SELECT COUNT(*) AS n FROM relais_envois WHERE depose=0').first['n'],
          'uuid': uuid, 'epoch': base.metaInt('epoch'), 'curseur': base.metaInt('curseur'),
          'en_attente': base.select("SELECT COUNT(*) AS n FROM file WHERE etat='en_attente'").first['n'],
          'a_traiter': base.select("SELECT resultat FROM file WHERE etat='refusee'").map((r) => jsonDecode(r['resultat'] as String)).toList(),
          'fusionnees': base.select("SELECT resultat FROM file WHERE etat='fusionnee'").map((r) => jsonDecode(r['resultat'] as String)).toList(),
          'acceptees': base.select("SELECT COUNT(*) AS n FROM file WHERE etat='acceptee'").first['n'],
          'resultats': base.select('SELECT id,etat,resultat FROM file ORDER BY ordre').map((r) => {
                'id': r['id'], 'etat': r['etat'], ...(r['resultat'] == null ? {} : (jsonDecode(r['resultat'] as String) as Map).cast<String, Object?>()),
              }).toList(),
        });
    }
    return (404, {'code': 'commande_inconnue'});
  }

  Future<void> demarrer() async {
    _serveur = await HttpServer.bind(InternetAddress.loopbackIPv4, cfg.port);
    unawaited(boucle());
    _serveur!.listen((req) async {
      final b = await corpsJson(req);
      int st;
      Object? out;
      try {
        (st, out) = await commande('${req.method} ${req.uri.path}', b, req.uri.queryParameters);
      } catch (e) {
        st = 500;
        out = {'code': e is _ErrHttp ? e.code : 'erreur', 'motif': '$e'};
      }
      try {
        await repondre(req, st, out);
      } catch (_) {/* le client est parti */}
    });
    annoncerPret(_serveur!.port);
  }
}
