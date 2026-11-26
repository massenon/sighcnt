import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/core/config_poste.dart';
import 'package:sigh_poste/core/donnees_navigation.dart';
import 'package:sigh_poste/core/service_parametres.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/kit/kit.dart';
import 'package:sigh_poste/main.dart';

import 'aide_polices.dart';

/// LOT MECEF-CAISSE au poste : l'écran « Boîtier de ce poste » (`mecef-boitier`) est celui de la CAISSE : le mode, l'imprimante, le test du boîtier et l'état de la caisse, SANS la fiscalité de
/// la clinique. Le test du boîtier est un geste réservé distinct ; son résultat est NOMMÉ, jamais « relié ».
final donnees = DonneesNavigation.depuisDossier();
final auj = DateTime(2026, 11, 26);

Magasin magasinJeu() {
  final m = Magasin.depuisDossier(Magasin.collectionsDuJeu);
  serviceParametres(m, auteur: () => 'semis', horloge: () => auj).semerDefauts();
  return m;
}

Future<void> ouvrir(WidgetTester t, Magasin m, String ecran, {String role = 'caissier'}) async {
  t.view.physicalSize = const Size(1600, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  await t.pumpWidget(SighPoste(key: UniqueKey(), donnees: donnees, config: ConfigPoste(mode: ModePoste.mere, role: role), ecranInitial: ecran, magasin: m, horloge: () => auj));
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

bool carte(String titre) => find.byKey(const Key('kit:carte-titre')).evaluate().any((e) => (e.widget as Text).data == titre);

void main() {
  setUpAll(chargerPolices);
  tearDown(ToastsSigh.viderPourTests);

  testWidgets('le CAISSIER ouvre « Boîtier de ce poste » : mode, imprimante, test, état de la caisse, et AUCUNE fiscalité de la clinique', (t) async {
    await ouvrir(t, magasinJeu(), 'mecef-boitier');
    expect(carte('Mode de certification'), isTrue);
    expect(carte('Imprimante de caisse'), isTrue);
    expect(carte('Boîtier de facturation normalisée'), isTrue);
    expect(carte('État de la caisse'), isTrue);
    expect(find.widgetWithText(BoutonSigh, 'Régler le mode'), findsOneWidget);
    expect(find.widgetWithText(BoutonSigh, 'Régler l’imprimante'), findsOneWidget);
    expect(find.widgetWithText(BoutonSigh, 'Tester le boîtier'), findsOneWidget);
    expect(carte('Paramètres fiscaux'), isFalse, reason: 'la fiscalité de la clinique reste à « Configuration fiscale »');
    expect(carte('Mentions portées sur chaque facture'), isFalse);
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('« Tester le boîtier » nomme son résultat à l’écran (MECEF_NON_CONFIGURE) et ne dit jamais « relié »', (t) async {
    await ouvrir(t, magasinJeu(), 'mecef-boitier');
    final bouton = find.widgetWithText(BoutonSigh, 'Tester le boîtier');
    await t.ensureVisible(bouton);
    await t.tap(bouton);
    await t.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('MECEF_NON_CONFIGURE'), findsWidgets);
    expect(find.textContaining('Boîtier non configuré'), findsWidgets);
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('la DAF et l’administrateur ont aussi l’écran et le test ; l’écran complet « Configuration fiscale » offre le même bouton', (t) async {
    for (final role in ['da', 'admin']) {
      await ouvrir(t, magasinJeu(), 'mecef-boitier', role: role);
      expect(find.widgetWithText(BoutonSigh, 'Tester le boîtier'), findsOneWidget, reason: role);
    }
    await ouvrir(t, magasinJeu(), 'mecef-config', role: 'admin');
    expect(find.widgetWithText(BoutonSigh, 'Tester le boîtier'), findsOneWidget);
    expect(find.widgetWithText(BoutonSigh, 'Tester la connexion au dispositif'), findsNothing, reason: 'l’ancien bouton non gardé par un geste n’existe plus');
    await t.pump(const Duration(seconds: 10));
  });

  test('le test est un geste réservé distinct : le médecin ne le détient pas, la caisse oui', () {
    expect(donnees.matrice.matriceGestes.droit('caissier', mecefGesteTester), isTrue);
    expect(donnees.matrice.matriceGestes.droit('medecin', mecefGesteTester), isFalse);
    expect(donnees.matrice.droit('caissier', 'mecef-boitier').voir, isTrue);
    expect(donnees.matrice.droit('caissier', 'mecef-config').voir, isFalse, reason: 'la caisse n’a pas la configuration fiscale de la clinique');
  });
}
