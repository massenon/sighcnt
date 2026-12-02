// TYPES DE PIÈCE SANS LISTE DANS LE CODE ET TRAMES (parité CBG, 29/11/2026) : les types viennent de la collection `typesPiece` et d'elle seule ; la trame d'un type est le champ `trame` de sa
// fiche, jamais une table du code.
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

import 'aide_types_piece.dart';

void main() {
  test('les types sont ceux de la collection : aucun sans fiche, un archivé n\'est plus proposé, les champs optionnels restent nuls', () {
    expect(patTypesPieceDe(const []), isEmpty, reason: 'un poste dont la collection est vide n\'a aucun type : aucune liste dans le code');
    final fiches = fichesTypesPieceDeLaMaquette();
    expect(patTypesPieceDe(fiches).length, 14);
    final archive = [for (final f in fiches) f['id'] == 'TPC02' ? {...f, 'statut': 'archive'} : f];
    expect(patTypesPieceDe(archive).map((t) => t.id), isNot(contains('TPC02')));
    final atg = patTypesPieceDe(fiches).firstWhere((t) => t.id == 'TPC01');
    expect([atg.sigle, atg.tarifCode, atg.collision, atg.examens], ['ATG', 'CERT-ATG', null, null]);
    final cmp = patTypesPieceDe(fiches).firstWhere((t) => t.id == 'TPC08');
    expect(cmp.examens, hasLength(6));
    final sansTarif = patTypesPieceDe([{'id': 'X', 'sigle': 'X', 'libelle': 'X', 'direction': 'DG', 'tarifCode': ' '}]).single;
    expect(sansTarif.tarifCode, isNull);
  });

  test('la trame d\'un type est le champ `trame` de sa fiche ; une trame inconnue ou vide est ignorée (corps libre)', () {
    final gabarit = cfaTypesCertificat.first.id;
    expect(patTrameDuType('TPC01', {'trame': gabarit}), gabarit);
    expect(patTrameDuType('TPC01', {'trame': ''}), isNull);
    expect(patTrameDuType('TPC01', {'trame': 'inventee'}), isNull);
    expect(patTrameDuType('TPC01'), isNull, reason: 'aucune trame par défaut écrite dans le code');
    expect(patTrameDuType('TPC01', {'id': 'TPC01'}), isNull);
  });

  test('les trames proposées et leurs champs viennent des gabarits', () {
    final p = patTramesProposees();
    expect(p.length, cfaTypesCertificat.length);
    for (final (id, libelle) in p) {
      expect(libelle, isNotEmpty);
      expect(patChampsTrame(id), cfaTypeCertificat(id)!.champs);
    }
    expect(patChampsTrame('inconnue'), isEmpty);
  });
}
