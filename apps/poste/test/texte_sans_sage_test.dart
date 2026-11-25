import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Reprise sighcbg (R86) et règle 7 de CLAUDE.md : aucun « SAGE » dans un TEXTE VISIBLE (la reprise s'appelle « Inventaire initial (reprise) »).
/// La garde lit le SOURCE du poste et du domaine : elle retire les commentaires, extrait chaque littéral de chaîne et refuse le mot SAGE entier
/// (insensible à la casse ; « sage-femme » est un mot français et reste permis). Les identifiants de données sont de la syntaxe, pas un texte
/// affiché : ils sont listés ci-dessous, un par un, avec la raison. Les noms de fichiers (`donnees_sage.dart`) ne sont pas des littéraux.
const _identifiantsDeDonnees = <String>{
  // Préfixe de l'ancien identifiant de lot écrit en base ; `mrcLibelleLot` le remplace avant tout affichage.
  'IMPORT-SAGE-',
  // Nom de fichier d'export et code de profil d'import : jamais montrés comme libellé.
  'reprise-sage',
  'sage-inventaire',
};

final _motSage = RegExp(r'(?<![A-Za-z0-9_])sage(?![A-Za-z0-9_]|-f)', caseSensitive: false);
final _litteral = RegExp(r"""'(?:[^'\\\n]|\\.)*'|"(?:[^"\\\n]|\\.)*" """.trim());

String _sansCommentaires(String source) {
  final sansBloc = source.replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
  return sansBloc.split('\n').map((l) {
    final t = l.trimLeft();
    return t.startsWith('//') ? '' : l;
  }).join('\n');
}

List<String> _fautes(String racine) {
  final fautes = <String>[];
  final dossier = Directory(racine);
  expect(dossier.existsSync(), isTrue, reason: 'dossier introuvable : $racine');
  for (final f in dossier.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
    final chemin = f.path.replaceAll('\\', '/');
    if (chemin.endsWith('/donnees_sage.dart')) continue; // jeu de données embarqué (JSON), non affiché tel quel
    final texte = _sansCommentaires(f.readAsStringSync());
    for (final m in _litteral.allMatches(texte)) {
      final lit = m.group(0)!;
      if (!_motSage.hasMatch(lit)) continue;
      final nu = lit.substring(1, lit.length - 1);
      if (_identifiantsDeDonnees.contains(nu)) continue;
      fautes.add('$chemin : $lit');
    }
  }
  return fautes;
}

void main() {
  test('aucun littéral du poste ne contient le mot SAGE', () {
    expect(_fautes('lib'), isEmpty);
  });

  test('aucun littéral du domaine ne contient le mot SAGE', () {
    expect(_fautes('../../packages/domaine/lib'), isEmpty);
  });

  test('la garde voit un littéral fautif (sonde)', () {
    expect(_motSage.hasMatch("'le document SAGE ne renseigne pas'"), isTrue);
    expect(_motSage.hasMatch("'Sage-femme'"), isFalse);
    expect(_motSage.hasMatch("'valorisation_sage'"), isFalse);
  });
}
