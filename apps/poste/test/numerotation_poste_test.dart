import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/core/numerotation_poste.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/kit/kit.dart';

import 'aide_polices.dart';
import 'm14_aide.dart';

typedef M = Map<String, Object?>;

/// LE RÉFÉRENTIEL DE NUMÉROTATION au poste (parité SIGH-CBG, 29/11/2026) : la collection `seriesNumerotation` alimente la fabrique du domaine (au démarrage et à chaque
/// écriture) ; la mère écrit une version datée sous le geste réservé, un fileul ne l'écrit pas (refus nommé) ; les fabriques d'avant (celles des écrans) suivent la série ;
/// la carte « Numérotation des pièces » de « Fiscalité & identité légale » offre « Modifier » au seul profil qui détient le geste et le droit d'éditer.
void main() {
  setUpAll(chargerPolices);
  tearDown(() {
    Numerotation.reinitialiser();
    gesInstaller();
    ToastsSigh.viderPourTests();
  });

  Magasin vide(DateTime auj) => Magasin({colSeriesNumerotation: <M>[], 'audit': <M>[]}, 'POSTE', {})..horloge = () => auj;

  test('une version écrite à la mère s’applique aux pièces À VENIR dès l’écriture ; les numéros déjà émis ne bougent pas', () {
    final auj = DateTime(2026, 11, 29, 9);
    final m = vide(auj);
    brancherNumerotation(m);
    expect(numeroSuivant('achats.besoins', date: '2027-01-05', existants: ['BEB-2026-0040']), 'BEB-2027-0001', reason: 'semence : l’année de la pièce, remise annuelle');
    final r = modifierSerieNumerotation(m, 'achats.besoins', {'prefixe': 'EB'}, '2027-01-01', role: 'da', acteur: 'DAF', fileul: false, motif: 'Format arrêté');
    expect(r.refus, isNull, reason: '${r.refus?.motif}');
    expect(r.version!['aValider'], false);
    expect(m.collection(colSeriesNumerotation).toutes, hasLength(1));
    expect(numeroSuivant('achats.besoins', date: '2027-01-05', existants: ['BEB-2026-0040']), 'EB-2027-0001', reason: 'la fabrique a suivi l’écriture, sans redémarrage');
    expect(numeroSuivant('achats.besoins', date: '2026-12-31', existants: ['BEB-2026-0040']), 'BEB-2026-0041', reason: 'avant la date d’effet, rien ne change');
    expect(m.collection('audit').toutes.any((a) => '${a['action']}'.contains('série de numérotation')), isTrue, reason: 'RG-12');
    // Le caissier n'a pas le geste : refus nommé, rien d'écrit.
    final refus = modifierSerieNumerotation(m, 'achats.besoins', {'prefixe': 'XX'}, '2027-02-01', role: 'caissier', acteur: 'Caisse', fileul: false, motif: 'essai');
    expect(refus.refus!.code, 'NUMEROTATION_RESERVEE');
    expect(m.collection(colSeriesNumerotation).toutes, hasLength(1));
  });

  test('un poste RATTACHÉ n’écrit pas le référentiel : refus nommé, rien d’écrit (famille R)', () {
    final auj = DateTime(2026, 11, 29, 9);
    final m = vide(auj);
    final r = modifierSerieNumerotation(m, 'achats.commandes', {'prefixe': 'CMD'}, '2026-12-01', role: 'da', acteur: 'DAF', fileul: true, motif: 'Lettres de la Direction');
    expect(r.refus!.code, 'NUMEROTATION_DE_LA_MERE');
    expect(r.version, isNull);
    expect(m.collection(colSeriesNumerotation).toutes, isEmpty);
  });

  test('une version reçue de la mère (synchronisation) s’applique chez le fileul ; les fabriques d’avant des écrans la suivent', () {
    final auj = DateTime(2026, 11, 29, 9);
    final mere = vide(auj), fileul = vide(auj);
    final v = modifierSerieNumerotation(mere, 'maternite.comptes-rendus', {'prefixe': 'CRX'}, '2026-11-29', role: 'admin', acteur: 'Admin', fileul: false, motif: 'Nouveau registre').version!;
    brancherNumerotation(fileul);
    expect(matReferenceSuivante('CRM-', [{'reference': 'CRM-0002'}]), 'CRM-0003');
    fileul.collection(colSeriesNumerotation).appliquerDistante(v);
    expect(matReferenceSuivante('CRM-', [{'reference': 'CRM-0002'}]), 'CRX-0001', reason: 'l’écran nomme encore CRM- ; la série fait foi');
  });

  casM14('la carte « Numérotation des pièces » : formats lus du référentiel, commande « Modifier » présente pour l’administrateur', (t) async {
    final m = magasinM14();
    await ouvrirM14(t, m, 'cfg-fiscalite');
    expect(find.text('Numérotation des pièces'), findsOneWidget);
    expect(find.text('FN-AAAA-NNNNN'), findsWidgets, reason: 'la facture normalisée est en tête de la carte');
    expect(find.text('CNT/[n°]/[AA]'), findsWidgets, reason: 'Le code patient se lit, il ne se règle pas ici');
    expect(find.widgetWithText(BoutonSigh, 'Modifier'), findsWidgets);
  });

  casM14('la commande « Modifier » est ABSENTE sans le droit d’éditer l’écran', (t) async {
    final m = magasinM14();
    await ouvrirM14(t, m, 'cfg-fiscalite', donnees: donneesLectureSeule('admin', 'cfg-fiscalite'));
    expect(find.text('Numérotation des pièces'), findsOneWidget);
    expect(find.widgetWithText(BoutonSigh, 'Modifier'), findsNothing);
  });
}
