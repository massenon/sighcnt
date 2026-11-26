import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_poste/kit/kit.dart';
import 'package:sigh_poste/modules/mere/mra_commun.dart';
import 'package:sigh_poste/modules/mere/mrb_commun.dart';

/// R99 : dans une rangée de compteurs, toutes les cartes ont la MEME hauteur, quel que soit le contenu.
List<KpiSigh> _inegaux() => const [
      KpiSigh(libelle: 'Court', valeur: '1'),
      KpiSigh(libelle: 'Un libellé beaucoup plus long qui passe sur plusieurs lignes dans la carte', valeur: '2', indice: 'avec un indice qui ajoute une ligne'),
      KpiSigh(libelle: 'Moyen', valeur: '3'),
      KpiSigh(libelle: 'Autre', valeur: '4'),
      KpiSigh(libelle: 'Cinquième carte seule sur sa rangée', valeur: '5'),
    ];

Future<void> _monter(WidgetTester t, double largeur, Widget grille) async {
  t.view.physicalSize = Size(largeur, 1200);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: Padding(padding: const EdgeInsets.all(16), child: grille)))));
}

/// Hauteurs des cartes regroupées par rangée (même ordonnée haute).
Map<int, List<double>> _rangees(WidgetTester t) {
  final m = <int, List<double>>{};
  for (final e in t.elementList(find.byKey(const Key('kit:kpi')))) {
    final b = e.renderObject! as RenderBox;
    final y = b.localToGlobal(Offset.zero).dy.round();
    (m[y] ??= []).add(b.size.height);
  }
  return m;
}

void _egales(WidgetTester t) {
  final r = _rangees(t);
  expect(r.length, greaterThan(0));
  for (final h in r.values) {
    expect(h.reduce((a, b) => a > b ? a : b) - h.reduce((a, b) => a < b ? a : b), lessThan(0.5), reason: 'hauteurs $h');
  }
}

void main() {
  for (final w in [1280.0, 1536.0, 1920.0, 800.0]) {
    testWidgets('KpiGrilleSigh : hauteurs égales par rangée à $w px', (t) async {
      await _monter(t, w, KpiGrilleSigh(kpis: _inegaux()));
      _egales(t);
    });
    testWidgets('console, grilleKpi : hauteurs égales à $w px', (t) async {
      await _monter(t, w, grilleKpi(_inegaux()));
      _egales(t);
    });
    testWidgets('console, mrbGrilleKpi : hauteurs égales à $w px', (t) async {
      await _monter(t, w, mrbGrilleKpi(_inegaux()));
      _egales(t);
    });
  }
}
