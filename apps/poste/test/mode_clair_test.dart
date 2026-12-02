import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_poste/core/theme.dart';
import 'package:sigh_poste/kit/kit.dart';

import 'aide_polices.dart';

/// Direction, 30/11/2026 : « les arrière-plans des modales, des tables et des KPI ne sont pas en mode clair ». Le poste est en mode clair, même quand Windows est en mode sombre : fonds blancs ou
/// neutres des jetons, aucune teinte de surface de Material 3.
void main() {
  Future<void> monter(WidgetTester t, Widget corps) async {
    t.view.physicalSize = const Size(1400, 900);
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
    await t.pumpWidget(MaterialApp(theme: ThemeSigh.clair(), darkTheme: ThemeSigh.clair(), themeMode: ThemeMode.light, home: Scaffold(body: SingleChildScrollView(child: corps))));
    await t.pump();
  }

  bool fondBlanc(WidgetTester t, Finder depuis) => find
      .ancestor(of: depuis, matching: find.byType(Container))
      .evaluate()
      .any((e) => ((e.widget as Container).decoration as BoxDecoration?)?.color == Colors.white);

  testWidgets('thème : clair même si le système est en mode sombre, sans teinte de surface', (t) async {
    await monter(t, const SizedBox());
    final th = Theme.of(t.element(find.byType(Scaffold)));
    expect(th.brightness, Brightness.light);
    expect(th.colorScheme.surfaceTint, Colors.transparent);
    expect(th.colorScheme.surface, Colors.white);
    expect(th.scaffoldBackgroundColor.computeLuminance(), greaterThan(0.9));
  });

  testWidgets('carte KPI : fond blanc, texte sombre', (t) async {
    await monter(t, const KpiSigh(libelle: 'Comptes actifs', valeur: '12'));
    expect(fondBlanc(t, find.text('Comptes actifs')), isTrue, reason: 'le KPI est une carte blanche');
  });

  testWidgets('table : carte blanche, en-tête navy-50, lignes sur fond blanc ou gris très clair', (t) async {
    await monter(
        t,
        TableauSigh(
            colonnes: const [ColonneTableau(cle: 'nom', libelle: 'Nom')],
            lignes: [for (var i = 0; i < 3; i++) {'id': 'L$i', 'nom': 'Ligne $i'}],
            selectionnable: false,
            recherche: false));
    expect(fondBlanc(t, find.text('Ligne 0')), isTrue, reason: 'la table est posée sur une carte blanche');
    final lignes = t.widgetList<Table>(find.byType(Table)).expand((x) => x.children).where((r) => r.key == const ValueKey('kit:tableau-entete'));
    expect(lignes, isNotEmpty);
    expect((lignes.first.decoration as BoxDecoration).color, const Color(0xFFF8FAFC), reason: 'l’en-tête est le fond clair slate-50 des jetons');
  });

  testWidgets('modale : panneau blanc sans teinte, sous un système en mode sombre', (t) async {
    await monter(t, Builder(builder: (c) => ElevatedButton(onPressed: () => afficherModale<void>(c, titre: 'Titre de test', corps: const Text('Corps')), child: const Text('Ouvrir'))));
    await t.tap(find.text('Ouvrir'));
    await t.pump(const Duration(milliseconds: 400));
    final panneau = t.widget<Material>(find.byKey(const Key('kit:modale-panneau')));
    expect(panneau.color, Colors.white);
    expect(panneau.surfaceTintColor, isNull);
  });
}
