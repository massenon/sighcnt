import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/impression/feuilles.dart';
import 'package:sigh_poste/impression/piece.dart';
import 'package:sigh_poste/modules/m8/commun.dart';
import 'package:sigh_poste/modules/m9/facture_tiers_piece.dart';
import 'package:sigh_poste/modules/mecef/commun.dart';
import 'package:sigh_poste/donnees/magasin.dart';

import 'aide_polices.dart';
import 'facture_tiers_suite_poste_test.dart' as tiers;
import 'm8_mecef_bascule_test.dart' as bascule;

/// Le SLOGAN de la clinique (identité) est imprimé sur le ticket de caisse 80 mm et sur chaque facture A4 (patient, assurance, simple, reçu, relevé) :
/// ce test échoue si le slogan disparaît de ces pièces. Il est toujours LU de l'identité, jamais écrit en dur.
final auj = DateTime(2026, 11, 6, 14, 5);

Future<void> monter(WidgetTester t, Widget w) async {
  t.view.physicalSize = const Size(1400, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(theme: ThemeData(fontFamily: 'Inter'), home: Scaffold(body: SingleChildScrollView(child: Align(alignment: Alignment.topLeft, child: w)))));
  await t.pump();
}

void main() {
  setUpAll(chargerPolices);
  tearDown(IdentiteClinique.reinitialiser);

  final entree = EntreeTicket(
    operateur: 'A',
    numero: 'F-1',
    date: auj,
    dossier: 'CNT/12/26',
    lignes: const [LigneArticle(designation: 'Consultation', quantite: 1, prixUnitaire: 3000, montant: 3000)],
    total: 3000,
    partPatient: 3000,
    regle: 3000,
    mecef: const BlocMecef(nim: 'TC01000001', code: 'ABCD-1234-EFGH', compteurs: '12/34 FV', heure: '14:05:09'),
  );

  test('slogan de la clinique d’identité : « Votre santé, notre raison de vivre » (lu de IdentiteClinique)', () {
    expect(IdentiteClinique.slogan, 'Votre santé, notre raison de vivre');
  });

  test('ticket de caisse : le slogan est une ligne centrée du cadre d’identité, avant la formule de politesse du pied', () {
    IdentiteClinique.appliquer({'formulePolitesse': 'QUE DIEU VOUS GUÉRISSE ! AMINE !'});
    final l = lignesTicketCaisse(entree, identite: IdentiteImprimee.semence).map((x) => x.gauche).toList();
    final slogan = l.indexOf(IdentiteClinique.slogan);
    expect(slogan, greaterThan(0), reason: 'le slogan doit figurer sur le ticket');
    expect(l.indexOf('N° : F-1'), greaterThan(slogan), reason: 'sous l’identité, avant le corps du ticket');
    expect(l.indexOf('QUE DIEU VOUS GUÉRISSE ! AMINE !'), greaterThan(l.indexOf('ABCD-1234-EFGH')), reason: 'la formule reste en pied');
    // Un slogan vidé n’imprime aucune ligne vide.
    IdentiteClinique.appliquer({'slogan': ''});
    expect(lignesTicketCaisse(entree, identite: IdentiteImprimee.semence).map((x) => x.gauche), isNot(contains('Votre santé, notre raison de vivre')));
  });

  testWidgets('ticket de caisse (aperçu 80 mm) : slogan visible au-dessus de la formule de politesse', (t) async {
    IdentiteClinique.appliquer({'formulePolitesse': 'QUE DIEU VOUS GUÉRISSE ! AMINE !'});
    await monter(t, FeuilleTicket(entree: entree, reference: 'CNT-1'));
    expect(find.text(IdentiteClinique.slogan), findsOneWidget);
    expect(t.getTopLeft(find.text(IdentiteClinique.slogan)).dy, lessThan(t.getTopLeft(find.text('QUE DIEU VOUS GUÉRISSE ! AMINE !')).dy));
    expect(find.text('MECeF NIM : TC01000001'), findsOneWidget);
    expect(find.text('ABCD-1234-EFGH'), findsOneWidget);
  });

  Future<void> controle(WidgetTester t, PieceA4 p, String nom) async {
    await monter(t, FeuilleA4(piece: p.avecIdentite(IdentiteImprimee.semence)));
    expect(find.text(IdentiteClinique.slogan), findsOneWidget, reason: 'le slogan manque sur : $nom');
  }

  testWidgets('factures A4 (simple, normalisée patient, assurance), reçu et relevé : le slogan est sous l’identité de l’en-tête', (t) async {
    final m = tiers.monde();
    final f = bascule.factureNormalisee();
    await controle(t, pieceFacture(f, mecefActif: false, utilisateur: 'C', edite: auj, reference: 'R'), 'facture simple');
    await controle(t, pieceFacture(f, utilisateur: 'C', edite: auj, reference: 'R'), 'facture (caisse, MECeF actif)');
    await controle(t, pieceFactureNormalisee(f, paramFiscal(m), utilisateur: 'C', edite: auj, reference: 'R'), 'facture normalisée patient');
    await controle(t, pieceRecu(f, utilisateur: 'C', edite: auj, reference: 'R'), 'reçu');
    final fa = tiers.emise(m);
    await controle(t, pieceFactureTiers(fa, signatures: const [], utilisateur: 'C', edite: auj, reference: 'R'), 'facture assurance / entreprise');
    // Le relevé (m9/releve.dart) passe par pieceM9 : une PieceA4 sans identité fixée, résolue à l'aperçu.
    await monter(t, FeuilleA4(piece: PieceA4(titre: 'Relevé des prestations de la clinique', reference: 'R', utilisateur: 'C', edite: auj)));
    expect(find.text(IdentiteClinique.slogan), findsOneWidget, reason: 'le slogan manque sur le relevé');
  });
}
