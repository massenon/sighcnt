import 'dart:convert';
import 'dart:io';

import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/impression/piece.dart';

/// Le personnel du jeu de la clinique (`test/fixtures/jeu_demo/personnel.json`) : la source des NOMS de signataires. Une pièce n'écrit plus aucun nom dans le code, elle porte
/// une QUALITÉ (`Signature.qualite`) que l'aperçu résout au dossier du personnel ; un test qui compare une pièce à celle de la maquette (qui écrit ces noms) la RÉSOUT d'abord.
List<Map<String, Object?>> personnelDuJeu() => [
      for (final x in (jsonDecode(File('test/fixtures/jeu_demo/personnel.json').readAsStringSync()) as List)) (x as Map).cast<String, Object?>()
    ];

/// La pièce avec ses signatures lues au personnel du jeu (ce que l'aperçu et le PDF impriment).
PieceA4 pieceResolue(PieceA4 p, {Iterable<Map<String, Object?>>? personnel}) => p.avecSignatures(personnel ?? personnelDuJeu());

/// Le nom du titulaire de la qualité [q] au personnel du jeu.
String? titulaire(PaiQualite q, {Iterable<Map<String, Object?>>? personnel}) => paiSignataire(personnel ?? personnelDuJeu(), q);

/// L'INTITULÉ qu'imprime une signature à qualité : celui du poste de l'organigramme (collection `postes`) du magasin, à défaut le repli écrit à l'appelant. La direction
/// administrative (`PaiQualite.daf`) s'imprime toujours « La Directrice Administrative » (Direction, 30/11/2026) : son intitulé n'est pas remplacé.
String intituleSigne(Magasin m, PaiQualite q, String repli) =>
    q == PaiQualite.daf ? repli : paiIntituleSignataire(m.collection('postes').actives, q) ?? repli;
