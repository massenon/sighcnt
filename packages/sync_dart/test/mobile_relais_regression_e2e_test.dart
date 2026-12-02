// NON-RÉGRESSION DU TÉLÉPHONE (portage du 29/11/2026) : la relève de la mère déchiffre maintenant par appareil (clé d'appareil d'un poste, clé d'appairage d'un code de poste, clé de la
// clinique pour un téléphone). Un téléphone qui s'appaire par le relais doit continuer à apparaître au tableau de la mère, à recevoir sa bienvenue et à voir ses codes servir UNE fois.
// Chaîne RÉELLE : vraie mère, vrai relais Laravel (`php -S`), vrai moteur du téléphone. Ignoré, avec sa raison, quand PHP ou `apps/web/vendor` manquent.
@Timeout(Duration(minutes: 4))
library;

import 'dart:convert';

import 'package:sigh_sync/src/mere.dart';
import 'package:sigh_sync/src/mobile.dart';
import 'package:sigh_domaine/sigh_domaine.dart' show hosServicesDeSoins;
import 'package:test/test.dart';

import 'aide_relais_php.dart';

void main() {
  final raison = RelaisPhp.indisponible();
  RelaisPhp? relais;
  late Mere mere;
  final cle = base64.encode(List.filled(32, 9));

  Future<Map<String, Object?>> chez(String methode, String chemin, [Object? corps]) =>
      appeler(methode, 'http://127.0.0.1:${mere.portEcoute}$chemin', entetes: {'x-admin': 'adm-essai'}, corps: corps);

  setUpAll(() async {
    if (raison != null) return;
    relais = await RelaisPhp.lancer();
  });
  tearDownAll(() async => relais?.arreter());
  setUp(() async {
    if (raison != null) return;
    mere = await Mere.creer(ConfigMere(port: 0, dbChemin: ':memory:', admin: 'adm-essai', relais: relais!.url, secretRelais: secretMere, cleBase64: cle, delaiReponseMs: 15000));
    await mere.demarrer();
  });
  tearDown(() async {
    if (raison != null) return;
    await mere.arreter();
  });

  group('relais réel', skip: raison, () {
    test('UN TÉLÉPHONE : code émis à la mère, saisi sur le téléphone, la ligne apparaît au tableau de la mère avec son profil et le téléphone reçoit sa bienvenue ; le code sert UNE fois', () async {
      final code = await chez('POST', '/admin/code-mobile', {'etiquette': 'Tel Infirmier', 'profil': 'soignant', 'fonction': 'infirmier', 'service': hosServicesDeSoins().first});
      expect(code['code'], isA<String>(), reason: '$code');
      final m = Mobile(ConfigMobile(port: 0, relais: relais!.url, dbChemin: ':memory:'));
      final (st, j) = await m.commande('POST /appairer', {'code': code['code'], 'cle': code['cle']}, const {});
      expect(st, 200, reason: '$j');
      Map<String, Object?>? ligne;
      for (var i = 0; i < 40 && ligne == null; i++) {
        await m.cycle();
        final e = await chez('GET', '/admin/etat');
        for (final a in (e['appareils'] as List)) {
          if ((a as Map)['uuid'] == m.uuid) ligne = a.cast<String, Object?>();
        }
        if (ligne == null) await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      expect(ligne, isNotNull, reason: 'le téléphone doit figurer au tableau (alertes=${mere.pont.alertes})');
      expect(ligne!['role'], 'mobile');
      expect(ligne['profil'], 'soignant');
      expect(ligne['fonction'], 'infirmier');
      expect(ligne['etat'], 'actif');
      for (var i = 0; i < 40 && m.base.meta('profil') == null; i++) {
        await m.cycle();
        await Future<void>.delayed(const Duration(milliseconds: 150));
      }
      expect(m.base.meta('profil'), 'soignant', reason: 'la bienvenue arrive chiffrée par la clé de clinique (alertes=${mere.pont.alertes})');
      expect(m.base.meta('fonction'), 'infirmier');
      // Le code a servi : un second téléphone est refusé en le nommant.
      final autre = Mobile(ConfigMobile(port: 0, relais: relais!.url, dbChemin: ':memory:'));
      final (st2, j2) = await autre.commande('POST /appairer', {'code': code['code'], 'cle': cle}, const {});
      expect(st2, 403);
      expect((j2 as Map)['code'], 'code_utilise');
    });
  });
}
