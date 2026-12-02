import 'dart:convert';

import 'package:sigh_domaine/sigh_domaine.dart' show Numerotation, numeroProvisoirePoste, serieControler;
import 'package:sigh_sync/src/fileul.dart';
import 'package:sigh_sync/src/mere.dart';
import 'package:test/test.dart';

/// LE RÉFÉRENTIEL DE NUMÉROTATION À DEUX POSTES, HUB COUPÉ (parité SIGH-CBG, 29/11/2026). VRAIE mère (`Mere.traiter`), deux fileuls : la mère écrit UNE version datée de la série `caisse.sessions`
/// (famille R : un fileul ne l'écrit pas), les deux fileuls, coupés d'elle, prennent chacun des numéros PROVISOIRES sous ce nouveau format, et la mère attribue des rangs DÉFINITIFS consécutifs,
/// dans le format de la version, sans doublon ; un numéro définitif ne se réécrit jamais.
void main() {
  var n = 0;
  final mereApp = Appareil('mere', 'mere');
  final f1 = Appareil('F1', 'fileul');
  final f2 = Appareil('F2', 'fileul');
  Map<String, Object?> op(String collection, String fiche, Map<String, Object?> champs) =>
      {'id': 'op-${n++}', 'collection': collection, 'fiche': fiche, 'type': 'creer', 'hlc': DateTime(2026, 11, 29, 9, n).millisecondsSinceEpoch, 'champs': champs};

  late Mere m;
  setUp(() async => m = await Mere.creer(ConfigMere(port: 0, dbChemin: ':memory:')));
  tearDown(Numerotation.reinitialiser);

  Future<List<String>> numeros() async =>
      [for (final r in await m.base.select("SELECT data FROM fiches WHERE collection='sessionsCaisse'")) '${(jsonDecode(r['data'] as String) as Map)['numero']}']..sort();

  test('seriesNumerotation est de la famille R : la mère l’écrit, un fileul est refusé', () async {
    expect(familles['seriesNumerotation'], 'R');
    final version = serieControler(
        code: 'caisse.sessions', valeurs: const {'prefixe': 'VAC'}, dateEffet: '2026-11-29', role: 'admin', acteur: 'Admin', fiches: const [], maintenant: DateTime(2026, 11, 29, 9), motif: 'Vacations')
        .version!;
    final refus = await m.traiter(op('seriesNumerotation', 'SN-F', {...version}), f1);
    expect(refus['statut'], isNot('acceptee'));
    expect(refus['code'], 'droit_refuse');
    final ok = await m.traiter(op('seriesNumerotation', 'SN-M', {...version}), mereApp);
    expect(ok['statut'], 'acceptee', reason: '$ok');
  });

  test('deux fileuls coupés prennent des numéros sous la version de la mère : rangs définitifs consécutifs, sans doublon, format de la version', () async {
    final version = serieControler(
        code: 'caisse.sessions', valeurs: const {'prefixe': 'VAC'}, dateEffet: '2026-11-29', role: 'admin', acteur: 'Admin', fiches: const [], maintenant: DateTime(2026, 11, 29, 9), motif: 'Vacations')
        .version!;
    expect((await m.traiter(op('seriesNumerotation', 'SN-M', {...version}), mereApp))['statut'], 'acceptee');
    // Les deux fileuls ont reçu la version (synchronisation) : leur fabrique produit le nouveau format. Mère coupée : ils tirent chacun leurs provisoires.
    Numerotation.appliquer([version]);
    final a = <Map<String, Object?>>[], b = <Map<String, Object?>>[];
    for (var i = 0; i < 3; i++) {
      a.add({'numero': numeroProvisoirePoste('caisse.sessions', date: '2026-11-30', poste: 'A', existants: a, champ: 'numero')});
      b.add({'numero': numeroProvisoirePoste('caisse.sessions', date: '2026-11-30', poste: 'B', existants: b, champ: 'numero')});
    }
    expect([for (final x in a) x['numero']], ['VAC-2026-PA-0001', 'VAC-2026-PA-0002', 'VAC-2026-PA-0003']);
    expect([for (final x in b) x['numero']], ['VAC-2026-PB-0001', 'VAC-2026-PB-0002', 'VAC-2026-PB-0003']);
    // Reconnexion dans le désordre : la mère rejoue, chaque création voit les définitives déjà attribuées. Les registres du domaine de la mère sont relus de SA base.
    Numerotation.reinitialiser();
    final repondues = <String>[];
    var k = 0;
    for (final (app, ligne) in [(f2, b[0]), (f1, a[0]), (f1, a[1]), (f2, b[1]), (f2, b[2]), (f1, a[2])]) {
      final r = await m.traiter(
          op('sessionsCaisse', 'S${k++}', {'numero': ligne['numero'], 'utilisateur': 'u${identical(app, f1) ? 'F1' : 'F2'}$k', 'poste': identical(app, f1) ? 'F1' : 'F2', 'ouvreLe': '2026-11-30T0$k:00:00', 'statut': 'OUVERTE'}), app);
      expect(r['statut'], 'acceptee', reason: '$r');
      repondues.add('${r['numero']}');
    }
    expect(repondues, ['VAC-2026-0001', 'VAC-2026-0002', 'VAC-2026-0003', 'VAC-2026-0004', 'VAC-2026-0005', 'VAC-2026-0006'], reason: 'un rang définitif par session, dans le format de la version');
    expect(repondues.toSet().length, 6, reason: 'aucun doublon');
    expect(await numeros(), repondues, reason: 'aucun provisoire ne reste à la mère');
  });

  test('sans version de la mère, les semences font foi : SC-AAAA-nnnn comme avant', () async {
    final r = await m.traiter(op('sessionsCaisse', 'S0', {'numero': 'SC-2026-PA-0001', 'utilisateur': 'u', 'poste': 'A', 'ouvreLe': '2026-11-30T08:00:00', 'statut': 'OUVERTE'}), f1);
    expect(r['numero'], 'SC-2026-0001');
  });
}
