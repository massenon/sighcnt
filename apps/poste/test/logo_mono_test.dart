import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/shell/logo_clinique.dart';

/// L'emplacement « Logo monochrome » de l'identité visuelle (ressource `logo_mono`) est UTILISÉ par les impressions quand il est renseigné en base ;
/// sans lui (ou illisible, ou archivé), le repli est l'asset noir. Un logo de couleur déposé sous un autre emploi ne sert jamais à l'impression.
String _uri(List<int> o, [String type = 'png']) => 'data:image/$type;base64,${base64Encode(o)}';

void main() {
  final asset = File(LogoClinique.assetImpression).readAsBytesSync();

  test('aucune ressource : rien en base, le repli (asset noir) est celui du PDF', () {
    final m = Magasin({'ressources': <Map<String, Object?>>[]}, 'POSTE');
    expect(LogoClinique.lireMono(m), isNull);
    LogoClinique.actualiserMono(m);
    expect(LogoClinique.monoDeBase, isNull);
    expect(asset.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
  });

  test('un logo monochrome actif en base est lu, le dernier déposé l\'emporte, un archivé ou un autre emploi sont ignorés', () {
    final m = Magasin({
      'ressources': [
        {'id': 'RES-1', 'type': 'logo_mono', 'statut': 'actif', 'donnees': _uri([1, 2, 3])},
        {'id': 'RES-2', 'type': 'logo', 'statut': 'actif', 'donnees': _uri([9, 9, 9])},
        {'id': 'RES-3', 'type': 'logo_mono', 'statut': 'actif', 'donnees': _uri([4, 5, 6], 'jpeg')},
        {'id': 'RES-4', 'type': 'logo_mono', 'statut': 'archive', 'donnees': _uri([7, 7, 7])},
      ],
    }, 'POSTE');
    expect(LogoClinique.lireMono(m), [4, 5, 6]);
    LogoClinique.actualiserMono(m);
    expect(LogoClinique.monoDeBase, [4, 5, 6]);
    LogoClinique.actualiserMono(null);
    expect(LogoClinique.monoDeBase, isNull, reason: 'sans magasin le repli joue');
  });

  test('un fichier illisible (SVG, base64 corrompu) ne remplace jamais l\'en-tête : repli', () {
    final m = Magasin({
      'ressources': [
        {'id': 'RES-1', 'type': 'logo_mono', 'statut': 'actif', 'donnees': 'data:image/svg+xml;base64,PHN2Zy8+'},
        {'id': 'RES-2', 'type': 'logo_mono', 'statut': 'actif', 'donnees': 'data:image/png;base64,@@@'},
      ],
    }, 'POSTE');
    expect(LogoClinique.lireMono(m), isNull);
  });
}
