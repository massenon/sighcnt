// LA RÉINITIALISATION DE PRODUCTION DE LA MÈRE (manuel « Configuration du poste mère et des postes fileuls », 3.12 et 3.17 ; décision D6, RG-14). Essais sur la VRAIE mère (service HTTP,
// base en mémoire) : le défaut ARCHIVE (rien n'est supprimé, l'époque ne bouge pas, motif obligatoire), la suppression physique a sa propre porte, la fenêtre se règle en base.
import 'dart:convert';
import 'dart:io';

import 'package:sigh_sync/src/commun.dart';
import 'package:sigh_sync/src/mere.dart';
import 'package:test/test.dart';

void main() {
  late Mere m;
  late Directory dossier;
  const admin = 'secret-admin-reinit';
  final client = HttpClient();

  setUp(() async {
    dossier = await Directory.systemTemp.createTemp('sigh-reinit-');
    m = await Mere.creer(ConfigMere(port: 0, dbChemin: ':memory:', admin: admin, dossierSauvegardes: '${dossier.path}/sauvegardes'));
    await m.demarrer();
  });
  tearDown(() async {
    await m.arreter();
    try {
      await dossier.delete(recursive: true);
    } catch (_) {}
  });

  Future<(int, Map<String, Object?>)> appel(String methode, String chemin, {Map<String, Object?>? corps}) async {
    final req = await client.openUrl(methode, Uri.parse('http://127.0.0.1:${m.portEcoute}$chemin'));
    req.headers.set('x-admin', admin);
    req.headers.contentType = ContentType.json;
    if (corps != null) req.write(jsonEncode(corps));
    final rep = await req.close().timeout(const Duration(seconds: 30));
    final texte = await rep.transform(utf8.decoder).join();
    return (rep.statusCode, texte.isEmpty ? <String, Object?>{} : (jsonDecode(texte) as Map).cast<String, Object?>());
  }

  Future<void> ouvrir() => appel('POST', '/admin/reinit-fenetre', corps: {'ouvrir': true});

  Map<String, Object?> corpsValide({String? motif = 'Mise en production de la clinique', String second = 'direction.x'}) =>
      {'confirmation': 'NASSIERA TOO', 'second': second, if (motif != null) 'motif': motif};

  test('la fenêtre est fermée : refus nommé reinit_fermee, rien n’est touché', () async {
    final (s, r) = await appel('POST', '/admin/reinitialiser', corps: corpsValide());
    expect(s, 403);
    expect(r['code'], 'reinit_fermee');
  });

  test('la durée de la fenêtre est le RÉGLAGE en base (30 par défaut), jamais une constante', () async {
    final (s, r) = await appel('POST', '/admin/reinit-fenetre', corps: {'ouvrir': true});
    expect(s, 200);
    expect(r['duree_minutes'], 30);
    expect(await m.fenetreReinit(), const Duration(minutes: 30));
  });

  test('ARCHIVER sans motif : refus nommé motif_requis ; avec un faux nom de clinique : confirmation_invalide ; sans second profil : second_profil_requis', () async {
    await ouvrir();
    await m.verrou.executer(() => m.ecrire('patients', 'p1', Fiche({'code': 'CNT/1/26'}, {}, false)));
    final (s1, r1) = await appel('POST', '/admin/reinitialiser', corps: corpsValide(motif: ''));
    expect((s1, r1['code']), (422, 'motif_requis'));
    final (s2, r2) = await appel('POST', '/admin/reinitialiser', corps: {...corpsValide(), 'confirmation': 'autre'});
    expect((s2, r2['code']), (422, 'confirmation_invalide'));
    final (s3, r3) = await appel('POST', '/admin/reinitialiser', corps: corpsValide(second: ''));
    expect((s3, r3['code']), (422, 'second_profil_requis'));
    expect((await m.lire('patients', 'p1'))!.archive, isFalse, reason: 'aucun refus n’a touché une fiche');
  });

  test('ARCHIVER (défaut) : les fiches d’activité passent à l’état archivé, rien n’est supprimé, l’époque ne bouge pas, une opération `archiver` est journalisée pour les fileuls', () async {
    await ouvrir();
    await m.verrou.executer(() => m.ecrire('patients', 'p1', Fiche({'code': 'CNT/1/26'}, {}, false)));
    await m.verrou.executer(() => m.ecrire('patients', 'p2', Fiche({'code': 'CNT/2/26', 'statut': 'brouillon'}, {}, false)));
    final epoque = await m.base.metaInt('epoch');
    final avant = (await m.base.select('SELECT COUNT(*) AS n FROM fiches')).first['n'] as int;
    final (s, r) = await appel('POST', '/admin/reinitialiser', corps: corpsValide());
    expect(s, 200, reason: '$r');
    expect(r['mode'], 'archiver');
    expect(r['total'], greaterThanOrEqualTo(2));
    expect((r['archivees'] as Map)['patients'], 2);
    expect((r['brouillons'] as Map)['patients'], 1, reason: 'les brouillons sont comptés à part, jamais validés au passage');
    expect(r['epoch'], epoque, reason: 'l’archivage ne change pas l’époque : aucune purge chez les fileuls');
    expect((await m.lire('patients', 'p1'))!.archive, isTrue);
    expect((await m.lire('patients', 'p2'))!.archive, isTrue);
    expect((await m.base.select('SELECT COUNT(*) AS n FROM fiches')).first['n'], avant, reason: 'RG-14 : aucune fiche n’est supprimée');
    final ops = await m.base.select("SELECT type FROM operations WHERE collection='patients' AND type='archiver'");
    expect(ops, hasLength(2), reason: 'les fileuls reçoivent l’archivage par le journal');
    expect((await appel('GET', '/admin/etat')).$2['reinit_ouverte'], isFalse, reason: 'la fenêtre se referme après le geste');
  });

  test('la SUPPRESSION PHYSIQUE a sa propre porte : sans confirmation explicite, refus nommé ; avec elle, l’époque change', () async {
    await ouvrir();
    await m.verrou.executer(() => m.ecrire('patients', 'p1', Fiche({'code': 'CNT/1/26'}, {}, false)));
    final (s, r) = await appel('POST', '/admin/reinitialiser', corps: {...corpsValide(motif: null), 'mode': 'supprimer'});
    expect((s, r['code']), (422, 'suppression_physique_non_confirmee'));
    expect(await m.lire('patients', 'p1'), isNotNull);
    final epoque = await m.base.metaInt('epoch');
    final (s2, r2) = await appel('POST', '/admin/reinitialiser', corps: {...corpsValide(motif: null), 'mode': 'supprimer', 'suppression_physique': true});
    expect(s2, 200, reason: '$r2');
    expect(await m.lire('patients', 'p1'), isNull);
    expect(await m.base.metaInt('epoch'), epoque + 1);
  });

  test('un mode inconnu est refusé en le nommant', () async {
    await ouvrir();
    final (s, r) = await appel('POST', '/admin/reinitialiser', corps: {...corpsValide(), 'mode': 'effacer'});
    expect((s, r['code']), (422, 'mode_invalide'));
  });

  test('une fenêtre échue est refermée par la mère (réglage lu en base)', () async {
    await m.base.poserMeta('reinit_ouverte', 1);
    await m.base.poserMeta('reinit_ouverte_ms', maintenantMs() - 31 * 60 * 1000);
    expect(await m.reinitOuverte(), isFalse);
  });
}
