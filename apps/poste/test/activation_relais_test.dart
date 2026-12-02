import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_poste/core/parametres_poste.dart';
import 'package:sigh_poste/mere/activation.dart';
import 'package:sigh_sync/sigh_sync.dart';

class _RelaisActivation implements RelaisMere {
  @override
  Future<void> activer({required String uuid, required String etiquette, required bool remplacer, String? confirmation}) async {}
  @override
  Future<void> desactiver(String uuid) async {}
}

/// Un faux relais local qui note chaque requête reçue (chemin et secret de la mère).
class _FauxRelais {
  _FauxRelais._(this.serveur);
  final HttpServer serveur;
  final List<({String chemin, String? secret})> recus = [];
  int get port => serveur.port;

  static Future<_FauxRelais> demarrer() async {
    final f = _FauxRelais._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));
    f.serveur.listen((req) async {
      await utf8.decoder.bind(req).join();
      f.recus.add((chemin: req.uri.path, secret: req.headers.value('x-mere')));
      req.response
        ..statusCode = 200
        ..headers.contentType = ContentType.json
        ..write('{}');
      await req.response.close();
    });
    return f;
  }
}

Future<int> _portLibre() async {
  final s = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final p = s.port;
  await s.close();
  return p;
}

/// Émet un code de téléphone à la mère : la mère le déclare au relais, ce qui prouve qu'elle parle au relais saisi.
Future<({int statut, String corps})> _codeMobile(int portMere) async {
  final c = HttpClient();
  try {
    final req = await c.postUrl(Uri.parse('http://127.0.0.1:$portMere/admin/code-mobile'));
    req.headers.set('x-admin', 'adm-test');
    req.headers.contentType = ContentType.json;
    req.write(jsonEncode({'etiquette': 'Téléphone d’essai', 'profil': 'reception'}));
    final rep = await req.close();
    return (statut: rep.statusCode, corps: await utf8.decoder.bind(rep).join());
  } finally {
    c.close();
  }
}

/// Reprise sighcbg R91 : après « activer la mère », la mère DÉMARRÉE parle au relais saisi (adresse et secret), jamais à `''` ; un redémarrage les retrouve.
void main() {
  late _FauxRelais faux;
  late Directory dossier;
  setUp(() async {
    faux = await _FauxRelais.demarrer();
    dossier = Directory.systemTemp.createTempSync('sigh-r91-');
  });
  tearDown(() async {
    await faux.serveur.close(force: true);
    try {
      dossier.deleteSync(recursive: true);
    } catch (_) {}
  });

  ConfigMere config(int port) =>
      ConfigMere(port: port, dbChemin: '${dossier.path}/mere.db', admin: 'adm-test', dossierSauvegardes: '${dossier.path}/sauvegardes');

  test('R91 : après l’activation, la mère émet un code de téléphone ET le déclare au relais saisi, avec le secret saisi', () async {
    final port = await _portLibre();
    final service = ServiceMereLocal(config(port));
    final activation = ActivationMere(stockage: StockageMemoire(), service: service, relaisPour: (_, __) => _RelaisActivation(), portMere: port);
    try {
      await activation.activer(relais: 'http://127.0.0.1:${faux.port}', secretMere: 'secret-saisi', cleClinique: 'CLE-DE-CLINIQUE-0123456789');
      final r = await _codeMobile(port);
      expect(r.statut, 200, reason: 'émettre un code de téléphone après l’activation doit réussir : ${r.corps}');
      expect(faux.recus.where((x) => x.chemin == '/mere/code' && x.secret == 'secret-saisi'), isNotEmpty,
          reason: 'le relais saisi n’a pas reçu la déclaration du code (reçu : ${faux.recus.map((x) => '${x.chemin}/${x.secret}').toList()})');
    } finally {
      await service.arreter();
    }
  });

  test('R91 : un REDÉMARRAGE de la mère déjà activée relit l’adresse et le secret de sa base (aucun argument)', () async {
    final port = await _portLibre();
    final premier = ServiceMereLocal(config(port));
    await premier.demarrer(relais: 'http://127.0.0.1:${faux.port}', secretRelais: 'secret-saisi');
    await premier.arreter();
    faux.recus.clear();
    final second = ServiceMereLocal(config(port));
    try {
      await second.demarrer();
      final r = await _codeMobile(port);
      expect(r.statut, 200, reason: 'après redémarrage : ${r.corps}');
      expect(faux.recus.where((x) => x.chemin == '/mere/code' && x.secret == 'secret-saisi'), isNotEmpty);
    } finally {
      await second.arreter();
    }
  });

  test('R91 : une mère jamais activée garde un relais VIDE (aucun appel réseau inventé)', () async {
    final port = await _portLibre();
    final service = ServiceMereLocal(config(port));
    try {
      await service.demarrer();
      final r = await _codeMobile(port);
      expect(r.statut, isNot(200), reason: 'sans relais, l’émission d’un code de téléphone ne peut pas réussir : ${r.corps}');
      expect(faux.recus, isEmpty);
    } finally {
      await service.arreter();
    }
  });

  Future<Map<String, Object?>> lire(int port, String chemin) async {
    final c = HttpClient();
    try {
      final req = await c.getUrl(Uri.parse('http://127.0.0.1:$port$chemin'));
      req.headers.set('x-admin', 'adm-test');
      final rep = await req.close();
      return (jsonDecode(await utf8.decoder.bind(rep).join()) as Map).cast<String, Object?>();
    } finally {
      c.close();
    }
  }

  test('R91 : après l’activation, les SMS, la copie hors site et la satisfaction voient le relais saisi', () async {
    final port = await _portLibre();
    final service = ServiceMereLocal(config(port));
    final activation = ActivationMere(stockage: StockageMemoire(), service: service, relaisPour: (_, __) => _RelaisActivation(), portMere: port);
    try {
      await activation.activer(relais: 'http://127.0.0.1:${faux.port}', secretMere: 'secret-saisi', cleClinique: 'CLE-DE-CLINIQUE-0123456789');
      final sms = await lire(port, '/admin/sms/etat');
      expect(sms['relaisRelie'], isTrue, reason: 'SMS : $sms');
      expect(faux.recus.where((x) => x.chemin == '/sms/etat' && x.secret == 'secret-saisi'), isNotEmpty,
          reason: 'la passerelle SMS n’a pas interrogé le relais saisi (reçu : ${faux.recus.map((x) => '${x.chemin}/${x.secret}').toList()})');
      final horssite = await lire(port, '/admin/horssite/etat');
      expect(horssite['relaisRelie'], isTrue, reason: 'copie hors site : $horssite');
      final satisfaction = await service.mere!.satisfaction.etat();
      expect(satisfaction['relaisRelie'], isTrue, reason: 'satisfaction : $satisfaction');
    } finally {
      await service.arreter();
    }
  });

  test('R91 : la DÉSACTIVATION efface l’adresse et le secret gardés ; un redémarrage ne rappelle plus le relais', () async {
    final port = await _portLibre();
    final service = ServiceMereLocal(config(port));
    final activation = ActivationMere(stockage: StockageMemoire(), service: service, relaisPour: (_, __) => _RelaisActivation(), portMere: port);
    await activation.activer(relais: 'http://127.0.0.1:${faux.port}', secretMere: 'secret-saisi', cleClinique: 'CLE-DE-CLINIQUE-0123456789');
    await activation.desactiver(secretMere: 'secret-saisi');
    faux.recus.clear();
    final apres = ServiceMereLocal(config(port));
    try {
      await apres.demarrer();
      final r = await _codeMobile(port);
      expect(r.statut, isNot(200), reason: 'après désactivation, aucun relais ne doit rester : ${r.corps}');
      expect((await lire(port, '/admin/sms/etat'))['relaisRelie'], isFalse);
      expect(faux.recus, isEmpty);
    } finally {
      await apres.arreter();
    }
  });

  test('R91 : un ARRÊT simple de la mère (console) garde le relais, seule la désactivation l’efface', () async {
    final port = await _portLibre();
    final premier = ServiceMereLocal(config(port));
    await premier.demarrer(relais: 'http://127.0.0.1:${faux.port}', secretRelais: 'secret-saisi');
    await premier.arreter();
    final second = ServiceMereLocal(config(port));
    try {
      await second.demarrer();
      expect((await lire(port, '/admin/sms/etat'))['relaisRelie'], isTrue);
    } finally {
      await second.arreter();
    }
  });
}
