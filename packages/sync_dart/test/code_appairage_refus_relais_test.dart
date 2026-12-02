// LES CODES D'APPAIRAGE : CE QUE LA MÈRE REFUSE ET COMMENT ELLE LE DIT (manuel « Configuration du poste mère et des postes fileuls », 3.8 et 3.9). Essais sur la VRAIE mère :
//  * un téléphone ne parle qu'au relais : sans relais, aucun code n'est créé (`relais_non_configure`) ; un relais muet ou qui refuse annule le code jamais émis (il reste au registre,
//    RG-14) avec le refus nommé (`relais_injoignable`, `relais_refuse_code`) ;
//  * le profil d'un poste partagé se fixe au code, se contrôle (`profil_invalide`) et change, daté, à la modification de l'appareil.
import 'dart:convert';
import 'dart:io';

import 'package:sigh_sync/src/mere.dart';
import 'package:test/test.dart';

void main() {
  late Directory tmp;
  final client = HttpClient();
  final meres = <Mere>[];
  final serveurs = <HttpServer>[];

  setUp(() => tmp = Directory.systemTemp.createTempSync('sigh-code-refus-'));
  tearDown(() async {
    for (final m in meres) {
      await m.arreter();
    }
    for (final s in serveurs) {
      await s.close(force: true);
    }
    meres.clear();
    serveurs.clear();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  Future<Mere> mere({String relais = ''}) async {
    final m = await Mere.creer(ConfigMere(port: 0, dbChemin: ':memory:', admin: 'adm', dossierSauvegardes: '${tmp.path}/sauv${meres.length}', relais: relais));
    await m.demarrer();
    meres.add(m);
    return m;
  }

  Future<(int, Map<String, Object?>)> appel(Mere m, String methode, String chemin, [Map<String, Object?>? corps]) async {
    final req = await client.openUrl(methode, Uri.parse('http://127.0.0.1:${m.portEcoute}$chemin'));
    req.headers.set('x-admin', 'adm');
    req.headers.contentType = ContentType.json;
    if (corps != null) req.write(jsonEncode(corps));
    final rep = await req.close().timeout(const Duration(seconds: 30));
    final t = await rep.transform(utf8.decoder).join();
    return (rep.statusCode, t.isEmpty ? <String, Object?>{} : (jsonDecode(t) as Map).cast<String, Object?>());
  }

  Future<List<Map<String, Object?>>> codes(Mere m) async => (await m.base.select('SELECT code, ref, annule, motif, profil FROM codes ORDER BY cree_le')).toList();

  test('SANS RELAIS : le code d’un téléphone est refusé en le nommant, AUCUN code n’est créé', () async {
    final m = await mere();
    final (s, r) = await appel(m, 'POST', '/admin/code-mobile', {'etiquette': 'Tel', 'profil': 'reception'});
    expect(s, 409);
    expect(r['code'], 'relais_non_configure');
    expect('${r['geste']}', contains('Changer de relais'));
    expect(await codes(m), isEmpty, reason: 'pas de ligne « Code annulé » fantôme');
  });

  test('RELAIS INJOIGNABLE : relais_injoignable, le code jamais émis est ANNULÉ avec son motif (RG-14), rien n’est effacé', () async {
    // Un port fermé : le relais « configuré » ne répond pas.
    final libre = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = libre.port;
    await libre.close();
    final m = await mere(relais: 'http://127.0.0.1:$port');
    final (s, r) = await appel(m, 'POST', '/admin/code-mobile', {'etiquette': 'Tel', 'profil': 'reception'});
    expect(s, 503);
    expect(r['code'], 'relais_injoignable');
    final l = await codes(m);
    expect(l, hasLength(1));
    expect(l.single['annule'], 1);
    expect('${l.single['motif']}', startsWith('relais_injoignable'));
  });

  test('RELAIS QUI REFUSE LE CODE : relais_refuse_code, code annulé avec le motif du refus', () async {
    final faux = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    serveurs.add(faux);
    faux.listen((req) async {
      await utf8.decoder.bind(req).join();
      req.response
        ..statusCode = 403
        ..headers.contentType = ContentType.json
        ..write('{"code":"secret_invalide","motif":"Secret refusé."}');
      await req.response.close();
    });
    final m = await mere(relais: 'http://127.0.0.1:${faux.port}');
    final (s, r) = await appel(m, 'POST', '/admin/code-mobile', {'etiquette': 'Tel', 'profil': 'reception'});
    expect(s, 503);
    expect(r['code'], 'relais_refuse_code');
    expect('${r['motif']}', contains('secret_invalide'));
    final l = await codes(m);
    expect(l.single['annule'], 1);
    expect('${l.single['motif']}', startsWith('relais_refuse_code'));
  });

  test('PROFIL D’UN POSTE PARTAGÉ : fixé au code (identifiant de rôle), refusé s’il n’en a pas la forme', () async {
    final m = await mere();
    final (s, r) = await appel(m, 'POST', '/admin/code', {'etiquette': 'Caisse', 'role': 'fileul', 'profil': 'caissier'});
    expect(s, 200, reason: '$r');
    expect((await codes(m)).single['profil'], 'caissier');
    final (s2, r2) = await appel(m, 'POST', '/admin/code', {'etiquette': 'Caisse 2', 'role': 'fileul', 'profil': 'Caissier Haut'});
    expect((s2, r2['code']), (422, 'profil_invalide'));
    final (s3, _) = await appel(m, 'POST', '/admin/code', {'etiquette': 'Poste libre', 'role': 'fileul'});
    expect(s3, 200);
    expect((await codes(m)).last['profil'], isNull, reason: 'sans profil, le poste n’est pas borné');
  });

  test('CHANGER LE PROFIL D’UN POSTE : le profil change et se DATE (version) ; le même profil ne change pas la version', () async {
    final m = await mere();
    await m.verrou.executer(() => m.base.exec("INSERT INTO appareils(uuid,etiquette,role,etat,profil) VALUES('p-1','Accueil','fileul','actif','caissier')"));
    final (s, r) = await appel(m, 'POST', '/admin/appareil/modifier', {'uuid': 'p-1', 'profil': 'caissier'});
    expect(s, 200, reason: '$r');
    expect(r['profil_version'], isNull, reason: 'même profil : rien n’est daté');
    final (s2, r2) = await appel(m, 'POST', '/admin/appareil/modifier', {'uuid': 'p-1', 'profil': 'reception'});
    expect(s2, 200);
    expect(r2['profil_version'], isA<int>());
    final a = (await m.base.select("SELECT profil, profil_version FROM appareils WHERE uuid='p-1'")).single;
    expect(a['profil'], 'reception');
    expect(a['profil_version'], r2['profil_version']);
  });
}
