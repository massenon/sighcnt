import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/core/jetons_shell.dart';
import 'package:sigh_poste/impression/entete_papier.dart';
import 'package:sigh_poste/impression/feuilles.dart';
import 'package:sigh_poste/impression/pdf.dart';
import 'package:sigh_poste/impression/piece.dart';

import 'aide_polices.dart';

/// P0-13 : le papier à en-tête en TROIS ZONES, le même modèle à l'écran (A4, aperçu de cfg-branding) et sur le PDF.
IdentiteImprimee identite({Map<String, Object?> fiche = const {}}) => IdentiteImprimee.depuisFiche(fiche);

// Les polices se chargent UNE fois (setUpAll) : chargées dans le corps d'un testWidgets, leur avis « polices système changées » arrive après le démontage de l'arbre
// (« An animation is still running even after the widget tree was disposed »).
Future<void> monter(WidgetTester t, Widget w) async {
  t.view.physicalSize = const Size(1200, 1600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: w))));
  await t.pump();
}

void main() {
  setUpAll(chargerPolices);
  tearDown(IdentiteClinique.reinitialiser);

  // 02/12/2026 : l'en-tête papier reprend la mise en page de la clinique (logo à gauche, nom 22 px gras navy, coordonnées centrées, filet navy-900 de 3 px) ;
  // les anciennes attentes (trois zones, double filet, Montserrat et Dancing Script) décrivaient la charte de l'autre clinique. Le modèle EnteteTroisZones
  // ne garde que le pied légal et la mention « Édité depuis ».
  test('modèle : pied légal « dénomination — IFU — RCCM » et mention « Édité depuis le SIGH-<sigle> »', () {
    final e = EnteteTroisZones.depuis(identite());
    expect(e.piedLegal, '${IdentiteClinique.nom} — IFU ${IdentiteClinique.ifu} — RCCM ${IdentiteClinique.rccm}');
    expect(e.editeDepuis, 'Édité depuis le SIGH-CNT');
    final vide = EnteteTroisZones.depuis(identite(fiche: {'rccm': ''}));
    expect(vide.piedLegal, '${IdentiteClinique.nom} — IFU ${IdentiteClinique.ifu}');
  });

  testWidgets('feuille A4 : logo 64 px, nom 22 px gras navy, coordonnées centrées, filet navy-900 de 4 px, pied légal', (t) async {
    await monter(t, FeuilleA4(piece: PieceA4(titre: 'État', reference: 'CNT-20261030-0001', utilisateur: 'A', edite: DateTime(2026, 10, 30), identite: identite())));
    final entete = find.byKey(const Key('impression:entete'));
    // Deux logos, un de chaque côté du bloc centré (en-tête de la clinique d'origine, 02/12/2026).
    expect(find.byKey(const Key('logo-clinique')), findsNWidgets(2));
    final logo = t.getRect(find.byKey(const Key('logo-clinique')).first);
    expect(logo.width, 64);
    expect(logo.height, 64);
    final logoD = t.getRect(find.byKey(const Key('logo-clinique')).last);
    expect(logoD.width, 64);
    expect(logoD.left, greaterThan(t.getRect(find.byKey(const Key('impression:entete:nom'))).right));
    final nom = t.widget<Text>(find.byKey(const Key('impression:entete:nom')));
    expect(nom.data, IdentiteClinique.nomCourt);
    expect(nom.style!.fontFamily, 'Inter');
    expect(nom.style!.fontSize, 22);
    expect(nom.style!.fontWeight, FontWeight.w700);
    expect(nom.style!.color, JetonsShell.navy950);
    expect(find.textContaining('IFU : ${IdentiteClinique.ifu}'), findsOneWidget);
    expect(find.text('E-mail : ${IdentiteClinique.email}'), findsOneWidget);
    expect(find.text(IdentiteClinique.slogan), findsOneWidget);
    // Un seul filet, navy-900, 4 px, sous l'en-tête ; aucun filet rouge ni devise manuscrite.
    final deco = t.widget<Container>(entete).decoration as BoxDecoration;
    expect((deco.border as Border).bottom.color, JetonsShell.navy900);
    expect((deco.border as Border).bottom.width, 4);
    expect(find.byKey(const Key('entete:filet-coeur')), findsNothing);
    expect(find.byKey(const Key('entete:devise')), findsNothing);
    expect(find.text('${IdentiteClinique.nom} — IFU ${IdentiteClinique.ifu} — RCCM ${IdentiteClinique.rccm}'), findsOneWidget);
    expect(find.text('Réf. document : CNT-20261030-0001'), findsOneWidget);
    expect(find.text('Édité depuis le SIGH-CNT'), findsOneWidget);
  });

  testWidgets('aperçu à l’échelle : mêmes éléments, champs vides sans ligne (autorisation, devise)', (t) async {
    await monter(t, EnteteLegal(identite: identite(fiche: {'slogan': '', 'autorisation': ''}), echelle: 0.5));
    expect(find.textContaining('AUTORISATION'), findsNothing);
    expect(find.text(IdentiteClinique.slogan), findsNothing);
    expect(find.byKey(const Key('impression:entete:nom')), findsOneWidget);
    expect(t.getRect(find.byKey(const Key('logo-clinique')).first).width, 32);
  });

  testWidgets('PDF A4 : structurellement valide, en-tête sans police de titre ni de devise propres', (t) async {
    final p = (await t.runAsync(PolicesPdf.charger))!;
    final pieceA4 = PieceA4(titre: 'État', reference: 'CNT-20261030-0001', utilisateur: 'A', edite: DateTime(2026, 10, 30), identite: identite());
    final octets = (await t.runAsync(() => pdfA4(pieceA4, p, compresser: false)))!;
    final brut = latin1.decode(octets);
    expect(brut, isNot(contains('Montserrat')));
    expect(brut, isNot(contains('DancingScript')));
    expect(brut, startsWith('%PDF-'));
  });
}
