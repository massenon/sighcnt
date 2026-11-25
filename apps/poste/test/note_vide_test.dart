import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_poste/kit/kit.dart';

/// Lot R10 (reprise sighcbg, Direction du 23/11/2026) : une `NoteSigh` sans texte ne s'affiche pas (un cadre bleu vide ne dit rien) ; avec un texte, elle
/// s'affiche comme avant. La maquette fait de même (`K.note` rend un nœud masqué).
void main() {
  Future<void> poser(WidgetTester t, String texte) =>
      t.pumpWidget(MaterialApp(home: Scaffold(body: NoteSigh(texte))));

  testWidgets('texte vide ou fait d\'espaces : aucun cadre', (t) async {
    await poser(t, '');
    expect(find.byKey(const Key('kit:note')), findsNothing);
    await poser(t, '   ');
    expect(find.byKey(const Key('kit:note')), findsNothing);
  });

  testWidgets('texte présent : le cadre et son texte s\'affichent', (t) async {
    await poser(t, 'Un texte.');
    expect(find.byKey(const Key('kit:note')), findsOneWidget);
    expect(find.text('Un texte.'), findsOneWidget);
  });
}
