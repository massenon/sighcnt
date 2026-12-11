import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/impression/apercu.dart';
import 'package:sigh_poste/impression/fiche_organigramme.dart' show titrePorteDuPoste;
import 'package:sigh_poste/impression/identite_poste.dart';
import 'package:sigh_poste/impression/piece.dart';
import 'package:sigh_poste/impression/pdf.dart';
import 'package:sigh_poste/kit/kit.dart';
import 'package:sigh_poste/modules/cfg/cfa_commun.dart';

import 'aide_polices.dart';
import 'm14_aide.dart';

/// L'organigramme IMPRIMÉ de cfg-organisation sur le jeu LIVRÉ (les seize postes de l'organigramme papier de la Clinique Nassiera Too, 02/12/2026) : le bouton produit la feuille A4
/// PAYSAGE d'une page (boîtes et connecteurs, comme SIGH-CNT), titrée « ORGANIGRAMME DE LA CLINIQUE NASSIERA TOO », avec la légende « Effectif entre parenthèses. C/S : chef de service. ».
/// Le contenu vient des postes de la base : un poste ajouté ou archivé se retrouve sur la feuille. (Les anciens essais de la fiche à cartouche FCH_GRH_006, document d'une autre clinique,
/// portaient sur dix-neuf postes à abréviations : ils sont remplacés ici, la fiche reste au domaine mais l'écran ne l'imprime plus.)
Magasin livre() => Magasin.depuisDossier(Magasin.collectionsDuJeu, 'assets/donnees/jeu');

int pagesPdf(List<int> octets) => RegExp(r'/Type\s*/Page(?![s\w])').allMatches(latin1.decode(octets)).length;

List<List<double>> boitesPdf(List<int> octets) => [
      for (final m in RegExp(r'/MediaBox\s*\[\s*([\d.\-]+)\s+([\d.\-]+)\s+([\d.\-]+)\s+([\d.\-]+)\s*\]').allMatches(latin1.decode(octets)))
        [for (var i = 1; i <= 4; i++) double.parse(m.group(i)!)]
    ];

List<OrgNoeud> arbre(Magasin m) {
  OrgNoeud noeud(CfaNoeud n) {
    final t = titrePorteDuPoste(m, n.fiche);
    final o = OrgNoeud(n.fiche, t.isEmpty ? null : t);
    o.enfants.addAll(n.enfants.map(noeud));
    return o;
  }

  return [for (final r in cfaArbre(m.collection('postes').actives)) noeud(r)];
}

void main() {
  setUpAll(() async {
    await chargerPolices();
    cfaPoserNavigation(donneesNav);
  });
  tearDown(() {
    ToastsSigh.viderPourTests();
    IdentiteClinique.reinitialiser();
  });

  // ADAPTÉ (décisions de l'utilisateur du 10/12/2026) : le poste « Médecin Généraliste » (PST017) ajouté le matin faisait doublon : retiré de la graine ; l'effectif des
  // « Médecins Généralistes » (PST011) passe de 2 à 3. On revient aux seize postes de l'organigramme papier.
  test('le jeu livré : seize postes, un seul sommet (le Directeur Médical), les titulaires de l’organigramme papier', () {
    final m = livre();
    expect(m.collection('postes').actives.length, 16);
    final mise = orgMiseEnPage(arbre(m))!;
    expect(mise.boites.length, 16);
    expect(mise.boites.where((b) => b.racine).map((b) => b.poste).toList(), ['Directeur Médical']);
    final lignes = {for (final b in mise.boites) b.poste: b.lignes};
    expect(lignes['Directeur Médical'], ['Directeur Médical (01)', 'BASSONGUI Chabi Séko']);
    expect(lignes['Directrice Administrative (DA)']!.first, 'Directrice Administrative (DA) (01)');
    expect(lignes['Infirmiers']!.first, 'Infirmiers (08)');
    expect(lignes['Dispensatrices']!.last, endsWith('C/S'), reason: 'chef de service');
    expect(lignes['Sages-Femmes'], ['Sages-Femmes (03)'], reason: 'poste sans titulaire : une seule ligne');
    expect(lignes['Médecin Généraliste'], isNull, reason: 'doublon retiré le 10/12/2026');
    expect(lignes['Médecins Généralistes']!.first, 'Médecins Généralistes (03)', reason: 'effectif passé de 2 à 3 le 10/12/2026');
    final p = m.collection('postes').actives.firstWhere((x) => x['poste'] == 'Médecins Généralistes');
    expect(p['role'], 'medecin', reason: 'mêmes droits que le médecin, aucun droit propre');
    expect(p['parentId'], 'PST001');
    expect(mise.largeur, 273);
  });

  test('un poste ajouté apparaît sur la feuille, un poste archivé disparaît', () {
    final m = livre();
    final avant = orgMiseEnPage(arbre(m))!.boites.length;
    m.collection('postes').ajouterSansJournal({'id': 'PST900', 'statut': 'actif', 'poste': 'Responsable Qualité', 'effectif': 1, 'parentId': 'PST001', 'titulaire': '', 'chef': false, 'role': 'infirmier'});
    expect(orgMiseEnPage(arbre(m))!.boites.map((b) => b.poste), contains('Responsable Qualité'));
    expect(orgMiseEnPage(arbre(m))!.boites.length, avant + 1);
    m.collection('postes').archiver('PST900');
    expect(orgMiseEnPage(arbre(m))!.boites.length, avant);
  });

  test('le pied vient de l’IDENTITÉ de la clinique, jamais d’un texte recopié', () {
    final m = livre();
    final i = identiteImprimeeDe(m, DateTime(2026, 11, 10));
    expect(i.nom, contains('NASSIERA TOO'));
  });

  test('le PDF est PAYSAGE : une page A4, largeur supérieure à la hauteur', () async {
    final m = livre();
    final p = await PolicesPdf.charger();
    final piece = PieceA4(
        titre: 'ORGANIGRAMME DE LA CLINIQUE NASSIERA TOO',
        paysage: true,
        lieuDate: false,
        blocs: [BlocOrganigramme(orgMiseEnPage(arbre(m))!), const BlocTexte('Effectif entre parenthèses. C/S : chef de service.')],
        reference: 'CNT-20261110-0001',
        utilisateur: 'Sonde',
        edite: DateTime(2026, 11, 10, 9, 30));
    final octets = await pdfA4(piece, p, compresser: false);
    expect(pagesPdf(octets), 1);
    final boites = boitesPdf(octets);
    expect(boites.length, 1);
    final l = boites.first[2] - boites.first[0], h = boites.first[3] - boites.first[1];
    expect(l, closeTo(841.89, 0.5));
    expect(h, closeTo(595.28, 0.5));
  });

  casM14('le bouton « Imprimer l’organigramme » ouvre la feuille paysage titrée de la clinique et son PDF est écrit ; la liste des postes reste sous son propre bouton', (t) async {
    String? nom;
    List<int>? pdf;
    final avant = ImpressionPoste.telecharger;
    addTearDown(() => ImpressionPoste.telecharger = avant);
    ImpressionPoste.telecharger = (octets, n) async {
      pdf = octets;
      nom = n;
      return '/faux/$n.pdf';
    };
    final m = livre();
    await ouvrirM14(t, m, 'cfg-organisation');
    await toucherM14(t, find.text('Postes (organigramme)').first);
    expect(find.widgetWithText(BoutonSigh, 'Imprimer l’organigramme'), findsOneWidget);
    expect(find.widgetWithText(BoutonSigh, 'Imprimer la liste des postes'), findsOneWidget);
    await toucherM14(t, find.widgetWithText(BoutonSigh, 'Imprimer l’organigramme'));
    await t.pump(const Duration(milliseconds: 600));
    expect(find.byKey(const Key('impression:organigramme')), findsOneWidget);
    expect(find.text('ORGANIGRAMME DE LA CLINIQUE NASSIERA TOO'), findsWidgets);
    expect(find.text('Effectif entre parenthèses. C/S : chef de service.'), findsOneWidget);
    expect(find.byKey(const Key('organigramme:Directeur Médical')), findsOneWidget);
    expect(find.byKey(const Key('organigramme:Agents d’Entretiens')), findsOneWidget);
    await t.runAsync(() async {
      await t.tap(find.widgetWithText(BoutonSigh, 'Enregistrer en PDF'));
      await Future<void>.delayed(const Duration(milliseconds: 1500));
    });
    await t.pump(const Duration(milliseconds: 300));
    expect(nom, startsWith('CNT-'));
    expect(pagesPdf(pdf!), 1);
    expect(boitesPdf(pdf!).every((b) => b[2] - b[0] > b[3] - b[1]), isTrue);
    await t.pump(const Duration(seconds: 6));
  });
}
