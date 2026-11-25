import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:sigh_sync/src/fileul.dart';
import 'package:sigh_sync/src/mere.dart';
import 'package:sigh_sync/src/mobile.dart';
import 'package:sigh_sync/src/pair.dart';
import 'package:test/test.dart';

/// LOT R80 (25/11/2026) : le délai de réponse du relais est un réglage de clinique relu au démarrage du moteur. La valeur de la configuration est bien celle
/// qui part au `timeout` (un serveur local LENT le prouve) ; le mobile garde sa constante, jamais le réglage.
void main() {
  late HttpServer lent;
  const retardMs = 1200;

  setUp(() async {
    lent = await HttpServer.bind('127.0.0.1', 0);
    lent.listen((req) async {
      await Future<void>.delayed(const Duration(milliseconds: retardMs));
      try {
        req.response
          ..statusCode = 200
          ..headers.contentType = ContentType.json
          ..write(jsonEncode({'ok': true}));
        await req.response.close();
      } catch (_) {}
    });
  });
  tearDown(() => lent.close(force: true));

  String adresse() => 'http://127.0.0.1:${lent.port}';

  test('défauts : 1500 ms au fileul et à la mère, 3000 ms à l\'échange entre pairs (valeur d\'avant), le mobile sa constante', () {
    expect(ConfigFileul(port: 0, mere: 'http://x', dbChemin: ':memory:').delaiReponseMs, 1500);
    expect(ConfigMere(port: 0, dbChemin: ':memory:').delaiReponseMs, 1500);
    expect(ConfigPair(port: 0, relais: 'http://x', dbChemin: ':memory:', cleHex: '00').delaiReponseMs, 3000);
    expect(delaiReponseMobileMs, 1500);
  });

  test('fileul : un délai de 400 ms coupe un serveur qui met 1200 ms ; un délai de 3000 ms attend la réponse', () async {
    final court = Fileul(ConfigFileul(port: 0, mere: adresse(), dbChemin: ':memory:', delaiReponseMs: 400));
    final t0 = DateTime.now();
    await expectLater(court.http1('GET', '/x'), throwsA(isA<TimeoutException>()));
    expect(DateTime.now().difference(t0).inMilliseconds, lessThan(retardMs), reason: 'coupé avant la réponse');

    final large = Fileul(ConfigFileul(port: 0, mere: adresse(), dbChemin: ':memory:', delaiReponseMs: 3000));
    expect((await large.http1('GET', '/x'))['ok'], isTrue);
  });

  test('fileul : le délai survit à une redirection et à la pose du format des données', () async {
    final f = Fileul(ConfigFileul(port: 0, mere: 'http://x', dbChemin: ':memory:', delaiReponseMs: 777));
    f.rediriger(adresse());
    expect(f.cfg.delaiReponseMs, 777);
    f.poserFormatDonnees(1);
    expect(f.cfg.delaiReponseMs, 777);
  });

  test('pont de la mère : le délai de la configuration est celui du relais (400 ms coupe, 3000 ms attend)', () async {
    final court = await Mere.creer(ConfigMere(port: 0, dbChemin: ':memory:', relais: adresse(), delaiReponseMs: 400));
    final t0 = DateTime.now();
    await expectLater(court.pont.rel('GET', '/x'), throwsA(isA<TimeoutException>()));
    expect(DateTime.now().difference(t0).inMilliseconds, lessThan(retardMs));

    final large = await Mere.creer(ConfigMere(port: 0, dbChemin: ':memory:', relais: adresse(), delaiReponseMs: 3000));
    expect((await large.pont.rel('GET', '/x'))['ok'], isTrue);
  });

  test('échange entre pairs : le délai de la configuration est celui du relais', () async {
    final court = FileulPair(ConfigPair(port: 0, relais: adresse(), dbChemin: ':memory:', cleHex: '00' * 32, delaiReponseMs: 400));
    final t0 = DateTime.now();
    await expectLater(court.commande('POST /appairer', {'code': 'x'}), throwsA(isA<TimeoutException>()));
    expect(DateTime.now().difference(t0).inMilliseconds, lessThan(retardMs));
  });
}
