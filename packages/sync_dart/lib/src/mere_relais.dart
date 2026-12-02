part of 'mere.dart';

/// LES POSTES FILEULS PAR LE RELAIS, CÔTÉ MÈRE (ADR-0010, portage du 29/11/2026). Un seul tirage du journal pour les deux chemins ([tirerPour]), les lettres de créance d'un fileul
/// appairé en réseau local ([liaisonRelaisFileul]) et le code de poste à clé d'appairage pour l'appairage par le relais seul ([codeRelaisPoste]).
extension RelaisFileulsMere on Mere {
  static final Random _hasardRelais = Random.secure();

  /// UNE PAGE DU JOURNAL pour un appareil : exactement ce que `GET /sync/pull` rend, pour le réseau local comme pour les tranches publiées au relais (le filtrage par appareil ne se
  /// recopie jamais). Sous le verrou.
  Future<Map<String, Object?>> tirerPour(Appareil app, int depuis, int limite, {Map<String, String> q = const {}, bool viaRelais = false}) async {
    // Un mobile ne reçoit pas la configuration de la clinique (comptes, hachés, droits…) : le filtre est dans la requête, de sorte que chaque page soit pleine
    // d'opérations visibles et que le curseur du téléphone avance toujours.
    // L0 : les paramètres ne passent JAMAIS par ce chemin pour un mobile ; la liste blanche lui est publiée par le pont (`Pont.diffuser`), qui la contrôle fiche par fiche.
    final exclues = app.role == 'mobile'
        ? [
            ...collectionsPosteSeulement, ...collectionsPrixJamaisMobile, ...collectionsBlocJamaisMobile, ...collectionsImportJamaisMobile, ...collectionsValidationJamaisMobile, ...collectionsInstantanesJamaisMobile, ...collectionsFichiersJamaisMobile, ...collectionsHospitalisationJamaisMobile,
            ...collectionsGestionJamaisMobile, ...collectionsFiscalesJamaisMobile, ...collectionsAchatsJamaisMobile, ...collectionsIdentiteJamaisMobile, ...qualCollectionsJamaisMobile,
            parCollectionParametres
          ]
        : const <String>[];
    final reserve = app.role == 'mobile' ? sqlPrescriptionsDesMobilesSeules : '';
    final filtre = exclues.isEmpty ? '' : ' AND collection NOT IN (${List.filled(exclues.length, '?').join(',')})';
    // L'UTILISATEUR ATTRIBUÉ (24/11/2026) : un poste fileul ne reçoit PLUS les comptes par le flux d'opérations. Un poste qui sait lire l'INSTANTANÉ DE COMPTES (il envoie
    // `comptes`) le reçoit filtré pour lui (`comptesDuPoste`) ; un poste attribué d'une version antérieure ne reçoit, par le flux, que les fiches de SON utilisateur. Le filtre est
    // dans la requête : jamais une empreinte d'un autre compte ne quitte la mère vers un poste attribué.
    final attribue = app.role == 'fileul' ? (app.utilisateur ?? '') : '';
    // Par le RELAIS, le poste est toujours d'une version qui lit l'instantané de comptes : la version déjà envoyée est tenue ici (pas de paramètre de requête).
    final instantane = app.role == 'fileul' && (viaRelais || q.containsKey('comptes'));
    final comptesSql = instantane
        ? " AND collection NOT IN ('$uaCollectionComptes','$uaCollectionEmpreintes')"
        : attribue.isNotEmpty
            ? " AND NOT (collection IN ('$uaCollectionComptes','$uaCollectionEmpreintes') AND fiche<>?)"
            : '';
    final ops = (await base.select('SELECT seq,id,appareil,collection,fiche,type,champs FROM operations WHERE seq>?$filtre$reserve$comptesSql ORDER BY seq LIMIT ?',
            [depuis, ...exclues, if (!instantane && attribue.isNotEmpty) attribue, limite]))
        .map((o) => {...o, 'champs': jsonDecode(o['champs'] as String)})
        .toList();
    final marque = await base.meta('resync');
    // L'ATTRIBUTION DU POSTE (24/11/2026) : à chaque tirage, un fileul reçoit son profil et son utilisateur système EN VIGUEUR (avec la version datée du profil) ; une modification
    // faite à la console de la mère lui parvient ainsi à son prochain échange, sans nouvel appairage.
    Map<String, Object?>? poste;
    if (app.role == 'fileul') {
      final p = (await base.select('SELECT profil,utilisateur,profil_version FROM appareils WHERE uuid=?', [app.uuid])).first;
      poste = {'profil': p['profil'], 'utilisateur': p['utilisateur'], 'profil_version': p['profil_version']};
      if (instantane) {
        final cp = await comptesDuPoste(app);
        final connue = viaRelais ? await base.meta('comptes_v:${app.uuid}') : q['comptes'];
        if (cp['v'] != connue) {
          poste['comptes'] = cp;
          if (viaRelais) await base.poserMeta('comptes_v:${app.uuid}', '${cp['v']}');
        }
      }
    }
    return {'ops': ops, 'fin': ops.length < limite, 'resync': (marque == null || marque.isEmpty) ? null : marque, if (poste != null) 'poste': poste};
  }

  /// LES LETTRES DE CRÉANCE DU RELAIS D'UN FILEUL. Un fileul appairé (jeton de la mère) les demande en réseau local : la mère tire une CLÉ D'APPAREIL (256 bits, jamais transmise au
  /// relais) et un code relais à usage unique dont elle déclare l'EMPREINTE au relais ; le fileul échange ce code contre un jeton d'appareil au relais, puis chiffre ses dépôts avec sa
  /// clé. La base d'abord (sous verrou), le relais ensuite (hors verrou). Refus nommés : relais non configuré, relais injoignable, appareil qui n'est pas un poste.
  Future<Object?> liaisonRelaisFileul(HttpRequest req) async {
    if (!pont.actif) throw Err(409, 'relais_non_configure', 'La mère n’a pas de relais configuré : ce poste reste sur le réseau local.', {'geste': 'Renseigner l’adresse du relais web à l’activation de la mère'});
    final code = codeAppairage();
    final cle = base64.encode(List<int>.generate(32, (_) => _hasardRelais.nextInt(256)));
    final validite = await verrou.executer(() async {
      final app = await auth(req);
      if (app.role != 'fileul') throw Err(403, 'poste_requis', 'Seul un poste fileul reçoit des lettres de créance du relais.', {'geste': 'Appairer ce poste comme poste fileul'});
      await base.poserMeta('cle_relais:${app.uuid}', cle);
      await base.poserMeta('cle_relais_prec:${app.uuid}', '');
      await base.poserMeta('cle_bascule_n:${app.uuid}', 0);
      await base.poserMeta('a_reappairer:${app.uuid}', 0);
      return validiteChoisieMs(const {});
    });
    try {
      await pont.declarerCode(sha256hex(code), profil: 'poste', expireLe: maintenantMs() + validite);
    } on Err catch (e) {
      throw Err(503, 'relais_refuse_code', 'Le relais a refusé le code de liaison (${e.code}).', {'geste': 'Vérifier le secret de la mère et l’adresse du relais'});
    } catch (_) {
      throw Err(503, 'relais_injoignable', 'Le relais ne répond pas : ce poste reste sur le réseau local pour l’instant.', {'geste': 'Vérifier la connexion Internet de la mère ; le poste réessaiera seul'});
    }
    return {'adresse': cfg.relais, 'code': code, 'cle': cle};
  }

  /// APPAIRAGE D'UN POSTE PAR LE RELAIS SEUL. Pour un code de POSTE déjà émis (`ref`), la mère tire une CLÉ D'APPAIRAGE (256 bits, rangée sous `cle_code:<ref>`, jamais transmise au
  /// relais) et déclare au relais l'EMPREINTE du code (profil « poste », même échéance). La console montre la clé UNE fois, avec le code et l'adresse du relais : le poste hors du bâtiment
  /// les saisit à l'écran « Rejoindre une clinique ». La mère validera l'appairage à sa relève (`Pont.helloPoste`). Refus nommés : relais non configuré, code inconnu, déjà utilisé,
  /// annulé ou échu, code qui n'est pas celui d'un poste, relais injoignable ou qui refuse. La base d'abord (sous verrou), le relais ensuite.
  Future<Object?> codeRelaisPoste(HttpRequest req, Map<String, Object?> b) async {
    adminOk(req);
    if (!pont.actif) throw Err(409, 'relais_non_configure', 'La mère n’a pas de relais configuré : ce poste ne peut s’appairer qu’en réseau local.', {'geste': 'Renseigner l’adresse du relais web à l’activation de la mère, ou appairer le poste dans le bâtiment'});
    final ref = '${b['ref'] ?? ''}';
    final cle = base64.encode(List<int>.generate(32, (_) => _hasardRelais.nextInt(256)));
    final c = await verrou.executer(() async {
      final r = await base.select('SELECT * FROM codes WHERE ref=?', [ref]);
      if (r.isEmpty) throw Err(404, 'code_inconnu', 'Aucun code d’appairage ne porte cette référence.', {'geste': 'Générer un nouveau code de poste'});
      final c = r.first;
      if (c['role'] != 'fileul') throw Err(409, 'code_pas_poste', 'Ce code est celui d’un téléphone : il s’appaire déjà par le relais.', {'geste': 'Générer un code de poste'});
      if (((c['annule'] ?? 0) as int) != 0) throw Err(409, 'code_annule', 'Ce code a été annulé.', {'geste': 'Générer un nouveau code de poste'});
      if ((c['utilise'] as int) != 0) throw Err(409, 'code_utilise', 'Ce code a déjà servi.', {'geste': 'Générer un nouveau code de poste'});
      if (maintenantMs() > (c['expire'] as int)) throw Err(409, 'code_expire', 'Ce code a expiré.', {'geste': 'Générer un nouveau code de poste'});
      await base.poserMeta('cle_code:$ref', cle);
      return c;
    });
    try {
      await pont.declarerCode(sha256hex('${c['code']}'), profil: 'poste', expireLe: c['expire'] as int);
    } on Err catch (e) {
      await verrou.executer(() => base.exec('DELETE FROM meta WHERE k=?', ['cle_code:$ref']));
      throw Err(503, 'relais_refuse_code', 'Le relais a refusé le code (${e.code}) : ce poste ne peut pas encore s’appairer par le relais.', {'geste': 'Vérifier le secret de la mère et l’adresse du relais'});
    } catch (_) {
      await verrou.executer(() => base.exec('DELETE FROM meta WHERE k=?', ['cle_code:$ref']));
      throw Err(503, 'relais_injoignable', 'Le relais ne répond pas : la clé d’appairage n’a pas été émise.', {'geste': 'Vérifier la connexion Internet de la mère, puis recommencer'});
    }
    return {'ref': ref, 'cle': cle, 'adresse': cfg.relais, 'expire': c['expire']};
  }
}
