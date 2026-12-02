// AIDES DES ESSAIS DE BOUT EN BOUT CONTRE LE VRAI RELAIS (portage du 29/11/2026) : le relais Laravel de `apps/web` servi par le serveur intégré de PHP (base SQLite jetable) et un
// mandataire HTTP qu'on peut couper ou ralentir. Ignorés, avec leur raison, quand PHP ou `apps/web/vendor` manquent.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

const secretMere = 'secret-essai-appairage';

Future<Map<String, Object?>> appeler(String methode, String url, {Map<String, String> entetes = const {}, Object? corps}) async {
  final c = HttpClient()..connectionTimeout = const Duration(seconds: 3);
  try {
    final req = await c.openUrl(methode, Uri.parse(url));
    req.headers.contentType = ContentType.json;
    entetes.forEach(req.headers.set);
    if (corps != null) req.add(utf8.encode(jsonEncode(corps)));
    final rep = await req.close();
    final t = await utf8.decoder.bind(rep).join();
    final j = t.isEmpty || !t.trimLeft().startsWith('{') ? <String, Object?>{} : (jsonDecode(t) as Map).cast<String, Object?>();
    return {'statut': rep.statusCode, ...j};
  } finally {
    c.close(force: true);
  }
}

/// Le VRAI relais : migré, servi par le serveur intégré de PHP depuis `public/` (comme `php artisan serve`, mais en lisant les variables d'environnement).
class RelaisPhp {
  RelaisPhp(this.port, this._proc, this.dossier, [this._env = const {}, this._web = '']);
  final int port;
  final Process _proc;
  final Directory dossier;
  final Map<String, String> _env;
  final String _web;
  String get url => 'http://127.0.0.1:$port';

  /// Une commande artisan de CE relais (même base, mêmes variables) : la tâche planifiée du cron, jouée à la main par l'essai.
  Future<ProcessResult> artisan(List<String> args) => Process.run('php', ['artisan', ...args], workingDirectory: _web, environment: _env, runInShell: true);

  static String? indisponible() {
    final web = Directory('../../apps/web');
    if (!File('${web.path}/vendor/autoload.php').existsSync()) return 'apps/web/vendor absent (composer install)';
    final r = Process.runSync('php', ['-v'], runInShell: true);
    return r.exitCode == 0 ? null : 'php introuvable';
  }

  /// OPcache chargé pour le serveur de PHP s'il est livré (une requête passe de ~250 ms à ~30 ms sous Windows) ; sinon rien.
  static List<String>? _opcache;
  static List<String> opcache() => _opcache ??= Process.runSync(
              'php', ['-d', 'zend_extension=opcache', '-d', 'opcache.enable_cli=1', '-r', 'exit(function_exists("opcache_get_status") ? 0 : 1);'],
              runInShell: true)
          .exitCode ==
      0
      ? const ['-d', 'zend_extension=opcache', '-d', 'opcache.enable_cli=1']
      : const [];

  /// Chemin d'un cache PROPRE à l'instance, relatif à `apps/web` (Laravel ne tient pour absolu qu'un chemin commençant par « / »).
  static String _cache(Directory web, Directory dossier, String nom) {
    final abs = '${dossier.path}${Platform.pathSeparator}caches${Platform.pathSeparator}$nom'.replaceAll('\\', '/');
    final w = web.resolveSymbolicLinksSync().replaceAll('\\', '/').replaceAll(RegExp(r'/+$'), '');
    final a = abs.split('/'), b = w.split('/');
    if (a.isEmpty || b.isEmpty || a.first.toLowerCase() != b.first.toLowerCase()) return abs; // autre lecteur : absolu
    var i = 0;
    while (i < a.length && i < b.length && a[i].toLowerCase() == b[i].toLowerCase()) {
      i++;
    }
    return [for (var k = i; k < b.length; k++) '..', ...a.sublist(i)].join('/');
  }

  /// STABILITÉ EN PARALLÈLE (24/11/2026) : aucun état partagé entre deux relais d'essai (caches de Laravel, vues
  /// compilées, fichier de secours TOTP dans le dossier jetable de l'instance : jamais `apps/web/bootstrap/cache`, dont
  /// les `rename()` simultanés échouaient sous Windows) ; port tiré du système au dernier moment, et un autre si PHP
  /// meurt (port pris entre-temps) ; le port rendu est celui où CE serveur, toujours vivant, répond.
  static Future<RelaisPhp> lancer({Map<String, String> plus = const {}}) async {
    final web = Directory('../../apps/web').absolute;
    final dossier = Directory.systemTemp.createTempSync('relais-appairage-');
    final base = '${dossier.path}${Platform.pathSeparator}relais.sqlite';
    File(base).createSync();
    Directory('${dossier.path}${Platform.pathSeparator}caches${Platform.pathSeparator}vues').createSync(recursive: true);
    final env = <String, String>{
      ...Platform.environment,
      'APP_KEY': 'base64:${base64.encode(List.generate(32, (i) => i + 1))}',
      'APP_ENV': 'local',
      'APP_DEBUG': 'false',
      'DB_CONNECTION': 'sqlite',
      'DB_DATABASE': base,
      'SESSION_DRIVER': 'array',
      'CACHE_STORE': 'array',
      'QUEUE_CONNECTION': 'sync',
      'LOG_CHANNEL': 'stderr',
      'RELAIS_SECRET_MERE': secretMere,
      'RELAIS_SAUVEGARDES_DIR': '${dossier.path}${Platform.pathSeparator}sauvegardes',
      'RELAIS_TOTP_FICHIER_SECOURS': '${dossier.path}${Platform.pathSeparator}totp-reinitialiser.txt',
      'APP_PACKAGES_CACHE': _cache(web, dossier, 'packages.php'),
      'APP_SERVICES_CACHE': _cache(web, dossier, 'services.php'),
      'APP_CONFIG_CACHE': _cache(web, dossier, 'config.php'),
      'APP_ROUTES_CACHE': _cache(web, dossier, 'routes.php'),
      'APP_EVENTS_CACHE': _cache(web, dossier, 'events.php'),
      'VIEW_COMPILED_PATH': '${dossier.path}${Platform.pathSeparator}caches${Platform.pathSeparator}vues',
      ...plus,
    };
    final m = await Process.run('php', ['artisan', 'migrate', '--force', '--no-interaction'], workingDirectory: web.path, environment: env, runInShell: true);
    if (m.exitCode != 0) throw StateError('migration du relais impossible : ${m.stderr}${m.stdout}');
    final journal = StringBuffer();
    for (var tentative = 0; tentative < 8; tentative++) {
      final s = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = s.port;
      await s.close();
      final proc = await Process.start(
          'php', [...opcache(), '-S', '127.0.0.1:$port', '-t', '.', '${web.path}/vendor/laravel/framework/src/Illuminate/Foundation/resources/server.php'],
          workingDirectory: '${web.path}/public', environment: env, runInShell: false);
      var mort = false;
      unawaited(proc.exitCode.then((_) => mort = true));
      proc.stdout.transform(utf8.decoder).listen(journal.write);
      proc.stderr.transform(utf8.decoder).listen(journal.write);
      final r = RelaisPhp(port, proc, dossier, env, web.path);
      for (var i = 0; i < 100 && !mort; i++) {
        try {
          if ((await appeler('GET', '${r.url}/up'))['statut'] == 200) {
            await Future<void>.delayed(const Duration(milliseconds: 100));
            if (!mort) return r; // répondu ET vivant : c'est bien CE serveur qui tient le port
            break;
          }
        } catch (_) {/* pas encore */}
        await Future<void>.delayed(const Duration(milliseconds: 150));
      }
      if (!mort) {
        proc.kill();
        break; // vivant mais muet : inutile d'essayer un autre port
      }
      // PHP est sorti (port pris entre le tirage et le lancement) : on tire un autre port.
    }
    throw StateError('le relais PHP ne démarre pas : $journal');
  }

  Future<void> arreter() async {
    _proc.kill();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    try {
      dossier.deleteSync(recursive: true);
    } catch (_) {/* fichier tenu par Windows */}
  }
}

/// Un mandataire HTTP qu'on peut COUPER (la connexion est fermée net, comme un câble débranché) ou RALENTIR (chaque requête attend [delaiMs] avant de partir).
class Mandataire {
  Mandataire._(this._serveur, this.cible);
  final HttpServer _serveur;
  final String cible;
  bool coupe = false;
  int delaiMs = 0;
  int requetes = 0;
  final HttpClient _c = HttpClient();
  String get url => 'http://127.0.0.1:${_serveur.port}';

  static Future<Mandataire> lancer(String cible) async {
    final s = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final m = Mandataire._(s, cible);
    s.listen(m._servir);
    return m;
  }

  Future<void> _servir(HttpRequest req) async {
    requetes++;
    if (coupe) {
      try {
        (await req.response.detachSocket()).destroy();
      } catch (_) {}
      return;
    }
    if (delaiMs > 0) await Future<void>.delayed(Duration(milliseconds: delaiMs));
    try {
      final corps = await req.fold<List<int>>(<int>[], (a, b) => a..addAll(b));
      final r = await _c.openUrl(req.method, Uri.parse('$cible${req.uri}'));
      for (final h in ['content-type', 'authorization', 'x-mere', 'x-signature', 'x-sigh-schema', 'x-sigh-format', 'x-admin']) {
        final v = req.headers.value(h);
        if (v != null) r.headers.set(h, v);
      }
      r.add(corps);
      final rep = await r.close();
      req.response.statusCode = rep.statusCode;
      req.response.headers.contentType = ContentType.json;
      await req.response.addStream(rep);
      await req.response.close();
    } catch (_) {
      try {
        (await req.response.detachSocket()).destroy();
      } catch (_) {}
    }
  }

  Future<void> arreter() async {
    await _serveur.close(force: true);
    _c.close(force: true);
  }
}

