import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart' show money;
import 'package:sigh_poste/kit/kit.dart';

import 'aide_polices.dart';
import 'm14_aide.dart';

/// cfg-fiscalite et cfg-comptabilite : les règles (prochaine échéance, report au jour ouvrable, indicateurs, textes des redevances) sont rejouées sur les
/// vecteurs de la maquette à neuf dates (packages/domaine/test/cfb_regles_test.dart) ; ici, l'ÉCRAN — ce qu'il montre à la date du poste, ce qu'il ne
/// permet pas (aucune saisie : c'est une RÉFÉRENCE, le suivi des paiements est à m12-echeances).
void main() {
  setUpAll(chargerPolices);
  tearDown(ToastsSigh.viderPourTests);

  casM14('fiscalité au 30/10/2026 : 19 échéances, 4 mensuelles, 4 dans les 30 jours (ITS, AIB, VPS, CNSS le 10/11/2026), CCIB 300 000 FCFA', (t) async {
    final m = magasinM14();
    await ouvrirM14(t, m, 'cfg-fiscalite');
    for (final k in ['Échéances suivies', 'Mensuelles', 'Dans les 30 jours', 'CCIB annuelle', '19']) {
      expect(find.text(k), findsWidgets, reason: k);
    }
    expect(find.textContaining('300 000'), findsWidgets);
    expect(find.textContaining('4 échéance(s) dans les 30 jours : ITS le 10/11/2026 · AIB le 10/11/2026 · VPS le 10/11/2026 · CNSS le 10/11/2026.'), findsOneWidget);
    expect(find.text('11 j'), findsNWidgets(4));
    expect(find.text('reportée : jour ouvrable'), findsNWidgets(2), reason: 'PATENTE-DECL (31/01/2027, un dimanche) et CCIB-DECL (28/02/2027, un dimanche)');
    expect(find.text('01/02/2027'), findsOneWidget);
    expect(find.text('01/03/2027'), findsOneWidget);
  });

  casM14('les délais d’alerte et la CCIB sont lus en BASE à la date du poste : une version à effet change l’écran (10 jours, 400 000 F en 4 tranches)', (t) async {
    final m = magasinM14();
    m.collection('parametresFiscaux').inserer({'statut': 'actif', 'type': 'parametre', 'code': 'DELAIS-ALERTE', 'libelle': 'Délais d’alerte du calendrier fiscal', 'delaiAPayer': 5, 'delaiDeclaration': 10, 'dateEffet': '2026-10-01', 'source': 'test'});
    m.collection('parametresFiscaux').inserer({'statut': 'actif', 'type': 'parametre', 'code': 'CCIB-MONTANT', 'libelle': 'Montant annuel de la CCIB', 'montantTotal': 400000, 'tranches': 4, 'dateEffet': '2026-10-01', 'source': 'test'});
    await ouvrirM14(t, m, 'cfg-fiscalite');
    expect(find.text('Dans les 10 jours'), findsOneWidget);
    expect(find.text('Dans les 30 jours'), findsNothing);
    expect(find.textContaining(money(400000)), findsWidgets);
    expect(find.text('4 tranches de 100 000 F'), findsOneWidget);
    expect(find.textContaining('échéance(s) dans les'), findsNothing, reason: 'le 10/11 est à 11 jours : hors du délai de 10 jours, plus de note (avec 30 jours il y en avait une)');
  });

  casM14('le 1er octobre, l’échéance du 10 (un samedi) est REPORTÉE au lundi 12, jamais avancée', (t) async {
    final m = magasinM14();
    await ouvrirM14(t, m, 'cfg-fiscalite', horloge: DateTime(2026, 10, 1, 10));
    expect(find.text('12/10/2026'), findsNWidgets(4));
    expect(find.text('reportée : jour ouvrable'), findsWidgets);
    expect(find.text('10/10/2026'), findsNothing);
  });

  casM14('le 11 novembre, l’échéance du 10 est passée : elle bascule au 10 décembre (comparaison au jour)', (t) async {
    final m = magasinM14();
    await ouvrirM14(t, m, 'cfg-fiscalite', horloge: DateTime(2026, 11, 11, 10));
    expect(find.text('10/12/2026'), findsWidgets);
    expect(find.text('10/11/2026'), findsNothing);
  });

  casM14('identification fiscale UNIQUE (arbitrage du 31/08/2026), numérotation, obligations déclaratives : aucune saisie, aucune commande d’écriture', (t) async {
    final m = magasinM14();
    await ouvrirM14(t, m, 'cfg-fiscalite');
    for (final k in ['3201642748214', 'RB/NAT/2016-B-268', 'FN-AAAA-NNNNN', 'CNT/[n°]/[AA]', 'Impôt sur les traitements salariaux (ITS)']) {
      expect(find.text(k), findsWidgets, reason: k);
    }
    // Le formulaire d'identité est l'écran (Direction, 06/11/2026) ; la table des obligations déclaratives est DÉRIVÉE des quatre mensuelles + deux fixes.
    expect(find.widgetWithText(BoutonSigh, 'Éditer'), findsNWidgets(6));
    expect(find.widgetWithText(BoutonSigh, 'Configuration MECeF'), findsOneWidget);
    expect(find.widgetWithText(BoutonSigh, 'Enregistrer'), findsOneWidget);
    expect(find.widgetWithText(BoutonSigh, 'Valider l’identité légale'), findsOneWidget);
    expect(find.widgetWithText(BoutonSigh, 'Nouveau'), findsNothing);
  });

  casM14('comptabilité : obligations, acomptes d’IS, tranches, redevances ORTB radio 1 000 + télé 3 000 = 4 000 au-dessus de 60 000 F', (t) async {
    final m = magasinM14();
    await ouvrirM14(t, m, 'cfg-comptabilite');
    for (final k in ['Obligations en vigueur', 'Mensuelles', 'Annuelles', 'Réglées en tranches']) {
      expect(find.text(k), findsWidgets, reason: k);
    }
    expect(find.textContaining('CNSS : part patronale 16.4 %, part ouvrière 3.6 %. VPS : 4 % du salaire brut.'), findsOneWidget);
    expect(find.text('le 10 septembre'), findsOneWidget);
    expect(find.textContaining('Un agent au-dessus du seuil acquitte donc'), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is Text && (w.data ?? '').replaceAll(RegExp(r'[\s\u202f\u00a0]'), '').contains('soit4000surl’année.')), findsOneWidget);
    expect(find.text('Redevance ORTB / Radio'), findsOneWidget);
    expect(find.text('Redevance ORTB / Télé'), findsOneWidget);
    expect(find.textContaining('par an, en deux tranches égales de'), findsOneWidget);
    expect(find.widgetWithText(BoutonSigh, 'Suivi nominatif'), findsOneWidget);
    expect(find.textContaining('obligations exigent une déclaration avant paiement : elle est signalée à l’échéance.'), findsOneWidget);
  });
}
