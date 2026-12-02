part of 'pont.dart';

/// Une charge COMPRESSÉE avant chiffrement (ADR-0010 : tranches du journal publiées à un fileul) : JSON, gzip, base64. La taille reste visible du relais, le contenu jamais.
String compresserCharge(Map<String, Object?> m) => base64.encode(gzip.encode(utf8.encode(enJson(m))));

Map<String, Object?> decompresserCharge(String z) => (jsonDecode(utf8.decode(gzip.decode(base64.decode(z)))) as Map).cast<String, Object?>();

/// LES POSTES FILEULS PAR LE RELAIS, CÔTÉ PONT DE LA MÈRE (ADR-0010, portage du 29/11/2026) : clés par appareil, `hello` d'un poste, messages du fileul (`abonner`, `plage`, `recu`,
/// `ack_resync`, `push`), tranches du journal publiées au fileul abonné, rotation de la clé, accusés d'envoi au relais pour son nettoyage.
extension PontFileuls on Pont {
  static final Random _hasardPont = Random.secure();

  // --- CLÉS PAR APPAREIL ----------------------------------------------------------------------------------------------
  // Un poste fileul relié au relais a SA clé (meta `cle_relais:<uuid>`), jamais transmise au relais ; à une rotation, l'ancienne (`cle_relais_prec`) chiffre encore les enveloppes de rang
  // inférieur ou égal au rang de bascule (`cle_bascule_n`, celui du message `cle`). Un appareil sans clé propre (téléphone) garde la clé de clinique.

  Future<Enveloppes?> _cleMeta(String k) async {
    final c = await base.meta(k) ?? '';
    return c.isEmpty ? null : Enveloppes(base64.decode(c));
  }

  /// La clé qui chiffre l'enveloppe de rang [n] de la boîte de [uuid]. Sous le verrou.
  Future<Enveloppes> envSortie(String uuid, int n) async {
    final cur = await _cleMeta('cle_relais:$uuid');
    if (cur == null) return env;
    if (n <= await base.metaInt('cle_bascule_n:$uuid')) return await _cleMeta('cle_relais_prec:$uuid') ?? cur;
    return cur;
  }

  /// Les clés d'entrée et leur ORIGINE : `null` pour la clé de l'appareil ou de la clinique, `cle_code:<ref>` pour la clé d'appairage d'un code de poste (la mère vérifie que le code
  /// présenté dans le `hello` est bien celui dont la clé a ouvert l'enveloppe). Un appareil inconnu (premier `hello`) : la clé de clinique (téléphone) puis les clés d'appairage des codes
  /// de poste en attente. Sous le verrou.
  Future<List<(Enveloppes, String?)>> _envEntreeOrigine(String uuid) async {
    final cur = await _cleMeta('cle_relais:$uuid');
    if (cur != null) return [(cur, null), if (await _cleMeta('cle_relais_prec:$uuid') case final p?) (p, null)];
    return [
      (env, null),
      for (final r in await base.select("SELECT k, v FROM meta WHERE k LIKE 'cle_code:%'"))
        if ('${r['v'] ?? ''}'.isNotEmpty) (Enveloppes(base64.decode('${r['v']}')), '${r['k']}'),
    ];
  }

  Future<(Map<String, Object?>, String?)> dechiffrerDe(String uuid, Map enveloppe) async {
    final cles = await _sous(() => _envEntreeOrigine(uuid));
    Object? derniere;
    for (final (c, origine) in cles) {
      try {
        return (await c.dechiffrer(enveloppe), origine);
      } catch (e) {
        derniere = e;
      }
    }
    throw derniere ?? StateError('aucune clé');
  }

  // --- APPAIRAGE PAR LE RELAIS SEUL -------------------------------------------------------------------------------------
  /// APPAIRAGE D'UN POSTE PAR LE RELAIS SEUL (poste hors du bâtiment, qui ne joint jamais la mère en réseau local). La console a remis avec le code une CLÉ D'APPAIRAGE
  /// (`POST /admin/code-relais`, rangée sous `cle_code:<ref>`) ; le poste a échangé le code contre un jeton au relais puis déposé un `hello` chiffré par cette clé. La mère le VALIDE à
  /// sa relève : le code doit être celui dont la clé a ouvert l'enveloppe, un code de poste, ni annulé, ni utilisé, ni échu, et le format du poste accepté. Elle crée l'appareil comme
  /// l'appairage local (profil, utilisateur attribué, journal), puis publie la BIENVENUE chiffrée par la clé d'appairage : jetons de la mère, époque, profil, utilisateur et une CLÉ
  /// D'APPAREIL NEUVE qui chiffre tout ce qui suit (bascule au rang de la bienvenue). La clé d'appairage est oubliée. Un refus est publié NOMMÉ (le poste le lit et l'affiche) et
  /// journalisé. Sous le verrou ET dans la transaction de `relever`.
  Future<void> helloPoste(String uuid, Map<String, Object?> p, Map<String, Object?>? c, String? cleCode) async {
    final cleAppairage = cleCode == null ? '' : (await base.meta(cleCode) ?? '');
    Future<void> refuser(String code, String motif) async {
      alerter({'type': 'appairage_relais_refuse', 'appareil': uuid, 'code': code});
      await mere.journalAppairage(appEvtEchec, ref: c?['ref'] as String?, etiquette: c?['etiquette'], role: 'fileul', utilisateurLibelle: c?['utilisateur_libelle'], motifCode: code);
      if (cleAppairage.isNotEmpty) {
        await base.poserMeta('cle_relais:$uuid', cleAppairage);
        await publier(uuid, {'type': 'bienvenue', 'erreur': code, 'motif': motif});
      }
      await base.poserMeta('bloque:$uuid', 'refuse');
    }

    if (c == null || cleCode == null || cleCode != 'cle_code:${c['ref']}' || c['role'] != 'fileul') {
      return refuser('code_invalide', 'Ce code d’appairage ne correspond pas à la clé saisie, ou n’est pas un code de poste.');
    }
    if (((c['annule'] ?? 0) as int) != 0) return refuser('code_annule', 'Ce code a été annulé sur la mère.');
    if ((c['utilise'] as int) != 0) return refuser('code_utilise', 'Ce code a déjà servi (usage unique).');
    if (maintenantMs() > (c['expire'] as int)) return refuser('code_expire', 'Ce code a expiré.');
    // Un code émis à l'APPROBATION d'une demande d'accès ne sert qu'au poste qui l'a déposée : présenté par un autre, il est inconnu.
    final pour = '${c['pour_appareil'] ?? ''}';
    if (pour.isNotEmpty && pour != uuid) return refuser('code_invalide', 'Code d’appairage inconnu.');
    // Le format des données du poste (lot MAJ) est jugé comme à l'appairage local : trop récent pour cette mère, ou non dit, le poste est refusé AVANT que le code ne se consume.
    final refusFormat = jugerEcartVersion(formatMere: mere.cfg.formatDonnees, formatFileul: p['format'] is num ? (p['format'] as num).toInt() : null, reglages: await mere.reglagesMaj());
    if (refusFormat != null) return refuser(CodeMaj.protocole426, refusFormat.motif);
    await base.exec('UPDATE codes SET utilise=1, appareil=? WHERE code=?', [uuid, c['code']]);
    await base.exec('INSERT INTO appareils(uuid,etiquette,role,etat,appaire_le,profil,fonction,utilisateur,utilisateur_libelle,code_ref) VALUES(?,?,?,?,?,?,?,?,?,?)',
        [uuid, c['etiquette'], 'fileul', 'actif', maintenantMs(), c['profil'], c['fonction'], c['utilisateur'], c['utilisateur_libelle'], c['ref']]);
    await mere.journalAppairage(appEvtAppareilAppaire,
        ref: c['ref'] as String?, appareil: uuid, etiquette: c['etiquette'], role: 'fileul', utilisateur: c['utilisateur'], utilisateurLibelle: c['utilisateur_libelle'], profil: c['profil']);
    final jetons = await mere.emettreJetons(uuid);
    final cleNeuve = base64.encode(List<int>.generate(32, (_) => _hasardPont.nextInt(256)));
    // La bienvenue part chiffrée par la clé d'appairage (la seule que le poste connaisse) ; tout ce qui suit, par la clé neuve.
    await base.poserMeta('cle_relais_prec:$uuid', cleAppairage);
    await base.poserMeta('cle_relais:$uuid', cleNeuve);
    await publier(uuid, {
      'type': 'bienvenue', 'uuid': uuid, 'epoch': await base.metaInt('epoch'), ...jetons, 'cle': cleNeuve,
      if (c['profil'] != null) 'profil': c['profil'],
      if (c['utilisateur'] != null) 'utilisateur': c['utilisateur'],
    });
    await base.poserMeta('cle_bascule_n:$uuid', await base.metaInt('sortie_n:$uuid'));
    await base.exec('DELETE FROM meta WHERE k=?', [cleCode]);
  }

  // --- MESSAGES D'UN POSTE FILEUL ----------------------------------------------------------------------------------------
  /// LES MESSAGES D'UN POSTE FILEUL PAR LE RELAIS. Sous le verrou ET dans la transaction de `relever`. Rend `true` si le message est traité ici ; `push` suit le chemin commun
  /// (`Mere.pousser` : rejeu par id d'opération, refus nommés, règles de fusion inchangées).
  Future<bool> traiterEnveloppeFileul(Appareil app, Map<String, Object?> p) async {
    final uuid = app.uuid;
    // Chaque dépôt du fileul dit jusqu'où il a relevé sa boîte (`recu_n`) et où en est son curseur (`curseur`) : la fenêtre d'avance et la supervision le lisent.
    final recu = p['recu_n'];
    if (recu is int && recu > await base.metaInt('fr_ack:$uuid')) await base.poserMeta('fr_ack:$uuid', recu);
    // Un DÉPÔT de saisies ou un abonnement par le relais : le poste est passé par le relais (un simple accusé de relève ne compte pas : le réseau local peut porter le reste).
    if (p['type'] == 'push' || p['type'] == 'abonner') await base.poserMeta('chemin:$uuid', 'relais');
    final curseur = p['curseur'];
    if (curseur is int) await base.exec('UPDATE appareils SET dernier_seq = CASE WHEN dernier_seq > ? THEN dernier_seq ELSE ? END WHERE uuid=?', [curseur, curseur, uuid]);
    switch (p['type']) {
      case 'abonner':
        final epoch = await base.metaInt('epoch');
        if (p['epoch'] != epoch) {
          await publier(uuid, {'type': 'epoch', 'epoch_mere': epoch});
          return true;
        }
        final depuis = nb(p['depuis']).toInt();
        // Le point de départ est CELUI DU FILEUL (son curseur) : après une resynchronisation il repart de zéro, même si un tirage local l'avait mené plus loin.
        await base.exec('UPDATE appareils SET dernier_seq=? WHERE uuid=?', [depuis, uuid]);
        await base.poserMeta('fr_seq:$uuid', depuis);
        await base.poserMeta('fr_abo:$uuid', '${p['abo'] ?? ''}');
        await base.poserMeta('fr_resync:$uuid', '');
        return true;
      case 'plage':
        try {
          final taille = max(1, min(nb(p['taille']).toInt() == 0 ? 50 : nb(p['taille']).toInt(), 1000));
          final r = await mere.allouerPlage(uuid, p['nom'] ?? 'patients', taille, nb(p['minimum']).toInt());
          await publier(uuid, {'type': 'plage_rep', 'req': p['req'], 'nom': p['nom'] ?? 'patients', ...r});
        } on Err catch (e) {
          await publier(uuid, {'type': 'plage_rep', 'req': p['req'], 'erreur': e.code, 'motif': e.motif});
        }
        return true;
      case 'ack_resync':
        await base.exec('INSERT INTO acks(marque,appareil) VALUES(?,?) ON CONFLICT DO NOTHING', ['${p['marque']}', uuid]);
        return true;
      case 'recu':
        return true;
    }
    return false;
  }

  /// LE JOURNAL PUBLIÉ AUX FILEULS ABONNÉS PAR LE RELAIS. Pour chaque poste actif abonné : des tranches de `Mere.tirerPour` (le MÊME filtrage que `GET /sync/pull`), compressées, depuis le
  /// plus avancé de son curseur relais et de son dernier tirage en réseau local (ce qu'il a déjà reçu en local ne repart pas au relais), sans dépasser la fenêtre d'avance au-delà de son
  /// dernier accusé. La marque de resynchronisation part avec chaque tranche, et seule quand elle change. Sous le verrou.
  Future<void> diffuserFileuls() => _sous(() async {
        final postes = await base.select("SELECT uuid,profil,fonction,utilisateur FROM appareils WHERE role='fileul' AND etat='actif'");
        if (postes.isEmpty) return;
        final maintenant = DateTime.fromMillisecondsSinceEpoch(maintenantMs());
        final fenetre = await seuilMere(base, cleFenetreRelaisFileul, maintenant);
        final tranche = await seuilMere(base, cleTrancheRelaisFileul, maintenant);
        final epoch = await base.metaInt('epoch');
        for (final a in postes) {
          final uuid = a['uuid'] as String;
          final abo = await base.meta('fr_abo:$uuid') ?? '';
          if (abo.isEmpty) continue;
          final app = Appareil(uuid, 'fileul', a['profil'] as String?, a['fonction'] as String?, a['utilisateur'] as String?);
          for (var t = 0; t < 4; t++) {
            if (await base.metaInt('sortie_n:$uuid') - await base.metaInt('fr_ack:$uuid') >= fenetre) break;
            final local = ((await base.select('SELECT dernier_seq FROM appareils WHERE uuid=?', [uuid])).first['dernier_seq'] as num? ?? 0).toInt();
            final depuis = max(await base.metaInt('fr_seq:$uuid'), local);
            final page = await mere.tirerPour(app, depuis, tranche, viaRelais: true);
            final ops = page['ops'] as List;
            final poste = enJson(page['poste']);
            final resync = '${page['resync'] ?? ''}';
            if (ops.isEmpty && poste == (await base.meta('fr_poste:$uuid') ?? '') && resync == (await base.meta('fr_resync:$uuid') ?? '')) break;
            await publier(uuid, {
              'type': 'pull',
              'abo': abo,
              'z': compresserCharge({'depuis': depuis, 'ops': ops, 'fin': page['fin'], 'epoch': epoch, 'resync': page['resync'], 'poste': page['poste']}),
            });
            if (ops.isNotEmpty) await base.poserMeta('fr_seq:$uuid', (ops.last as Map)['seq']);
            await base.poserMeta('fr_poste:$uuid', poste);
            await base.poserMeta('fr_resync:$uuid', resync);
            if (page['fin'] == true) break;
          }
        }
      });

  /// ROTATION DE LA CLÉ D'UN POSTE : une clé neuve part dans sa boîte, chiffrée sous l'ancienne ; les enveloppes déjà en file gardent l'ancienne (rang <= bascule). Les dépôts du poste
  /// sous l'ancienne clé restent lisibles jusqu'à la rotation suivante. Sous le verrou.
  Future<Map<String, Object?>> tournerCle(String uuid) async {
    final r = await base.select('SELECT role,etat FROM appareils WHERE uuid=?', [uuid]);
    if (r.isEmpty) throw Err(404, 'appareil_inconnu', 'Appareil inconnu de la mère.', {'geste': 'Actualiser le tableau'});
    if (r.first['etat'] == 'revoque') throw Err(409, 'appareil_revoque', 'Un appareil révoqué ne reçoit plus de clé.', {'geste': 'Émettre un nouveau code'});
    var cur = await base.meta('cle_relais:$uuid') ?? '';
    // UN TÉLÉPHONE : il chiffre avec la clé de clinique reçue à l'appairage ; sa première rotation lui donne SA clé (la clé de clinique devient la précédente, lisible pour ce qui est
    // déjà en route).
    if (cur.isEmpty && r.first['role'] == 'mobile') cur = cleBase64;
    if (cur.isEmpty) throw Err(409, 'sans_cle_relais', 'Ce poste n’a pas de clé propre au relais (il n’est pas relié au relais).', {'geste': 'Laisser le poste se relier au relais, puis recommencer'});
    final neuve = base64.encode(List<int>.generate(32, (_) => _hasardPont.nextInt(256)));
    await publier(uuid, {'type': 'cle', 'cle': neuve});
    final n = await base.metaInt('sortie_n:$uuid');
    await base.poserMeta('cle_relais_prec:$uuid', cur);
    await base.poserMeta('cle_relais:$uuid', neuve);
    await base.poserMeta('cle_bascule_n:$uuid', n);
    await mere.evenement('info', 'relais', 'Clé du poste $uuid tournée (rang de bascule $n)');
    return {'ok': true, 'bascule_n': n};
  }

  /// Les rangs relevés et accusés des boîtes des fileuls, annoncés au relais (`/mere/accuse`) pour qu'il NETTOIE ce qui n'est plus attendu. Un relais plus ancien qui ne connaît pas la
  /// route répond 404 : rien n'est perdu, il garde tout.
  Future<void> accuserAuRelais() async {
    final aAnnoncer = await _sous(() async {
      final l = <Map<String, Object?>>[];
      for (final a in await base.select("SELECT uuid FROM appareils WHERE role='fileul'")) {
        final uuid = a['uuid'] as String;
        for (final (dir, k) in [('vers_mere', 'recu_n:$uuid'), ('vers_mobile', 'fr_ack:$uuid')]) {
          final n = await base.metaInt(k);
          if (n > await base.metaInt('accuse_$dir:$uuid')) l.add({'appareil': uuid, 'dir': dir, 'n': n});
        }
      }
      return l;
    });
    for (final x in aAnnoncer) {
      try {
        await rel('POST', '/mere/accuse', x);
        await _sous(() => base.poserMeta('accuse_${x['dir']}:${x['appareil']}', x['n']));
      } on Err catch (e) {
        if (e.statut == 404) return;
        rethrow;
      }
    }
  }
}
