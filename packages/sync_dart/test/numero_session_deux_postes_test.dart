// BANC DE L'INVARIANT À DEUX POSTES, HUB COUPÉ (lot SESS-CAISSE, PRD EX-24, Direction, 23/11/2026, section BK point 18) : deux fileuls coupés de la mère ouvrent chacun une session ; la mère
// attribue les rangs DÉFINITIFS `SC-AAAA-nnnn` sans doublon, une référence définitive ne se réécrit jamais, le rejeu d'une création est sans effet. VRAIE mère, VRAIS fileuls.
import 'dart:convert';
import 'dart:io';

import 'package:sigh_sync/sigh_sync.dart';
import 'package:test/test.dart';

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('sigh-num-session-'));
  tearDown(() {
    try {
      tmp.deleteSync(recursive: true);
    } on FileSystemException {
      // Windows : un verrou de base résiduel ; le dossier est dans le répertoire temporaire.
    }
  });

  Future<Map<String, Object?>> http(String base, String m, String p, [Object? corps]) async {
    final c = HttpClient();
    final r = await c.openUrl(m, Uri.parse('$base$p'));
    r.headers.contentType = ContentType.json;
    r.headers.set('x-admin', 'adm');
    if (corps != null) r.add(utf8.encode(jsonEncode(corps)));
    final rep = await r.close();
    final txt = await utf8.decoder.bind(rep).join();
    c.close();
    final j = txt.isEmpty ? <String, Object?>{} : jsonDecode(txt);
    return {'statut': rep.statusCode, if (j is Map) ...j.cast<String, Object?>()};
  }

  Future<Fileul> appairer(String base, String etiquette) async {
    final code = (await http(base, 'POST', '/admin/code', {'role': 'fileul', 'etiquette': etiquette}))['code'];
    final f = Fileul(ConfigFileul(port: 0, mere: base, dbChemin: ':memory:'));
    expect((await f.commande('POST /appairer', {'code': code}, const {})).$1, 200);
    await f.commande('POST /plage', {'taille': 20}, const {});
    return f;
  }

  Map<String, Object?> creer(String id, Map<String, Object?> champs) => {'type': 'creer', 'collection': 'sessionsCaisse', 'fiche': id, 'champs': champs};

  Map<String, Object?> session(String numero, String agent, String poste, String ouvreLe) =>
      {'numero': numero, 'utilisateur': agent, 'poste': poste, 'ouvreLe': ouvreLe, 'statut': 'OUVERTE', 'montantOuverture': 10000};

  test('deux fileuls coupés ouvrent chacun une session : la mère attribue deux rangs définitifs distincts, sans doublon ni réécriture', () async {
    final mere = await Mere.creer(ConfigMere(port: 0, dbChemin: '${tmp.path}/m.db', admin: 'adm', dossierSauvegardes: '${tmp.path}/sauv'));
    await mere.demarrer();
    addTearDown(mere.arreter);
    final base = 'http://127.0.0.1:${mere.portEcoute}';
    final a = await appairer(base, 'A');
    final b = await appairer(base, 'B');

    // Hub coupé : chacun écrit chez soi, deux postes de MÊME rang provisoire dans leur étiquette respective.
    a.ecrire(creer('SA1', session('SC-2026-PA-0001', 'awa', 'A', '2026-11-23T08:00:00')));
    a.ecrire(creer('SA2', session('SC-2026-PA-0002', 'awa', 'A', '2026-11-24T08:00:00')));
    b.ecrire(creer('SB1', session('SC-2026-PB-0001', 'bio', 'B', '2026-11-23T08:05:00')));
    expect(a.liste('sessionsCaisse').map((s) => (s['data'] as Map)['numero']), ['SC-2026-PA-0001', 'SC-2026-PA-0002'], reason: 'avant la mère : provisoires par poste');

    await a.cycle();
    await b.cycle();

    Future<List<String>> numerosMere() async =>
        [for (final r in await mere.base.select("SELECT data FROM fiches WHERE collection='sessionsCaisse'")) '${(jsonDecode(r['data'] as String) as Map)['numero']}']..sort();

    final nums = await numerosMere();
    expect(nums, ['SC-2026-0001', 'SC-2026-0002', 'SC-2026-0003'], reason: 'trois sessions, trois rangs définitifs uniques, aucun provisoire à la mère');
    expect(nums.toSet().length, nums.length, reason: 'aucun doublon');

    // Le rejeu de la même création (même identité par le contenu) ne crée ni nouveau rang ni doublon.
    // (l'identité commune par le contenu donne le même identifiant : ici SA1, vu par un second poste).
    b.ecrire(creer('SA1', session('SC-2026-PB-0009', 'awa', 'A', '2026-11-23T08:00:00')));
    await b.cycle();
    expect(await numerosMere(), nums, reason: 'même agent, même poste, même date d’ouverture : la même session');

    // Un fileul ne réécrit pas un numéro définitif.
    final defA1 = (await mere.base.select("SELECT id, data FROM fiches WHERE collection='sessionsCaisse'"))
        .map((r) => (r['id'] as String, (jsonDecode(r['data'] as String) as Map).cast<String, Object?>()))
        .firstWhere((x) => x.$2['utilisateur'] == 'bio');
    b.ecrire({'type': 'modifier', 'collection': 'sessionsCaisse', 'fiche': defA1.$1, 'champs': {'numero': 'SC-2026-9999'}, 'vu': const <String, Object?>{}});
    await b.cycle();
    expect(await numerosMere(), nums, reason: 'SESSION_NUMERO_FIGE : une référence définitive ne se réécrit jamais');

    // Les fileuls reçoivent le rang définitif de la mère.
    await a.cycle();
    await b.cycle();
    expect(a.liste('sessionsCaisse').map((s) => (s['data'] as Map)['numero']).toSet(), everyElement(matches(RegExp(r'^SC-2026-\d{4}$'))));
  });
}
