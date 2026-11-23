import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_poste/kit/kit.dart';

/// Le composant seul : un champ masqué par défaut, un œil qui bascule, une valeur jamais touchée.
Widget _champ(TextEditingController c, {String nom = 'essai'}) => MaterialApp(
    home: Scaffold(
        body: OeilMotDePasse(
            nomCle: nom,
            construire: (_, masque, oeil) => TextField(
                key: Key(nom),
                controller: c,
                obscureText: masque,
                decoration: InputDecoration(suffixIcon: oeil)))));

bool _masque(WidgetTester t, String nom) => t.widget<TextField>(find.byKey(Key(nom))).obscureText;
String? _infobulle(WidgetTester t, String nom) => t.widget<IconButton>(find.byKey(Key('$nom:oeil'))).tooltip;

void main() {
  testWidgets('masqué par défaut, avec un œil à la clé « <champ>:oeil » et l\'infobulle « Afficher »', (t) async {
    await t.pumpWidget(_champ(TextEditingController()));
    expect(_masque(t, 'essai'), isTrue);
    expect(find.byKey(const Key('essai:oeil')), findsOneWidget);
    expect(_infobulle(t, 'essai'), 'Afficher le mot de passe');
  });

  testWidgets('un appui montre le mot de passe, un second le masque de nouveau', (t) async {
    await t.pumpWidget(_champ(TextEditingController()));
    await t.tap(find.byKey(const Key('essai:oeil')));
    await t.pump();
    expect(_masque(t, 'essai'), isFalse);
    expect(_infobulle(t, 'essai'), 'Masquer le mot de passe');
    await t.tap(find.byKey(const Key('essai:oeil')));
    await t.pump();
    expect(_masque(t, 'essai'), isTrue);
    expect(_infobulle(t, 'essai'), 'Afficher le mot de passe');
  });

  testWidgets('la valeur saisie ne change pas et n\'apparaît dans aucune infobulle', (t) async {
    final c = TextEditingController();
    await t.pumpWidget(_champ(c));
    await t.enterText(find.byKey(const Key('essai')), 'Secret-12345');
    await t.tap(find.byKey(const Key('essai:oeil')));
    await t.pump();
    expect(c.text, 'Secret-12345');
    expect(_infobulle(t, 'essai')!.contains('Secret'), isFalse);
    await t.tap(find.byKey(const Key('essai:oeil')));
    await t.pump();
    expect(c.text, 'Secret-12345');
  });

  testWidgets('l\'œil est un IconButton focalisable au clavier', (t) async {
    await t.pumpWidget(_champ(TextEditingController()));
    final b = t.widget<IconButton>(find.byKey(const Key('essai:oeil')));
    expect(b.focusNode, isNull, reason: 'focus natif de IconButton, aucun focus à gérer à la main');
    expect(b.onPressed, isNotNull);
  });

  testWidgets('l\'état n\'est pas gardé : un écran rouvert est masqué', (t) async {
    final c = TextEditingController();
    await t.pumpWidget(_champ(c));
    await t.tap(find.byKey(const Key('essai:oeil')));
    await t.pump();
    expect(_masque(t, 'essai'), isFalse);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(_champ(c));
    expect(_masque(t, 'essai'), isTrue);
  });

  testWidgets('deux champs ont chacun leur œil et leur état', (t) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Column(children: [
      OeilMotDePasse(
          nomCle: 'a',
          construire: (_, m, o) => TextField(key: const Key('a'), obscureText: m, decoration: InputDecoration(suffixIcon: o))),
      OeilMotDePasse(
          nomCle: 'b',
          construire: (_, m, o) => TextField(key: const Key('b'), obscureText: m, decoration: InputDecoration(suffixIcon: o))),
    ]))));
    await t.tap(find.byKey(const Key('a:oeil')));
    await t.pump();
    expect(_masque(t, 'a'), isFalse);
    expect(_masque(t, 'b'), isTrue);
  });

  testWidgets('un champ TypeChamp.motDePasse du formulaire a son œil, un champ texte n\'en a pas', (t) async {
    final ctl = ControleurFormulaire(const [
      ChampDef(nom: 'identifiant', libelle: 'Identifiant'),
      ChampDef(nom: 'motDePasse', libelle: 'Mot de passe', type: TypeChamp.motDePasse),
    ]);
    await t.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: FormulaireSigh(controleur: ctl)))));
    TextField champ(String nom) =>
        t.widget<TextField>(find.descendant(of: find.byKey(Key('kit:champ:$nom')), matching: find.byType(TextField)));
    expect(champ('motDePasse').obscureText, isTrue);
    expect(find.byKey(const Key('kit:champ:motDePasse:oeil')), findsOneWidget);
    expect(find.byKey(const Key('kit:champ:identifiant:oeil')), findsNothing);
    await t.enterText(find.descendant(of: find.byKey(const Key('kit:champ:motDePasse')), matching: find.byType(TextField)), 'abc123');
    await t.tap(find.byKey(const Key('kit:champ:motDePasse:oeil')));
    await t.pump();
    expect(champ('motDePasse').obscureText, isFalse);
    expect(ctl['motDePasse'], 'abc123', reason: 'la bascule ne change pas la valeur du formulaire');
  });

  test('nomCleChamp lit une clé texte, sinon le repli', () {
    expect(nomCleChamp(const Key('acces:motdepasse'), 'x'), 'acces:motdepasse');
    expect(nomCleChamp(null, 'x'), 'x');
  });
}
