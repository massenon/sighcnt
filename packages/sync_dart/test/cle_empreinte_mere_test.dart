// L'EMPREINTE DE LA CLÉ DE CLINIQUE (manuel « Configuration du poste mère et des postes fileuls », 3.12, écran « Clé de clinique ») : `GET /admin/cle/empreinte` rend le SHA-256 des octets de
// la clé (jamais la clé), réservé au secret d'administration ; c'est ce que l'écran montre pour être noté sur le scellé et ce que le poste neuf contrôle.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart' as c;
import 'package:sigh_sync/src/mere.dart';
import 'package:test/test.dart';

void main() {
  late Mere m;
  final client = HttpClient();
  final cle = List<int>.generate(32, (i) => i + 3);

  setUp(() async {
    m = await Mere.creer(ConfigMere(port: 0, dbChemin: ':memory:', admin: 'adm-cle', cleBase64: base64.encode(cle)));
    await m.demarrer();
  });
  tearDown(() => m.arreter());

  Future<(int, String)> lire({String? secret = 'adm-cle'}) async {
    final req = await client.getUrl(Uri.parse('http://127.0.0.1:${m.portEcoute}/admin/cle/empreinte'));
    if (secret != null) req.headers.set('x-admin', secret);
    final rep = await req.close();
    return (rep.statusCode, await rep.transform(utf8.decoder).join());
  }

  test('rend l’empreinte SHA-256 de la clé, jamais la clé', () async {
    final (s, corps) = await lire();
    expect(s, 200);
    expect((jsonDecode(corps) as Map)['empreinte'], c.sha256.convert(cle).toString());
    expect(corps, isNot(contains(base64.encode(cle))), reason: 'la clé elle-même ne sort jamais');
  });

  test('sans le secret d’administration : refus nommé admin_requis', () async {
    final (s, corps) = await lire(secret: null);
    expect(s, 403);
    expect((jsonDecode(corps) as Map)['code'], 'admin_requis');
  });
}
