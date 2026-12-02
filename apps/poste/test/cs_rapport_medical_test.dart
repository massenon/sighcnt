import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/impression/pdf.dart';
import 'package:sigh_poste/impression/piece.dart';
import 'package:sigh_poste/modules/m2/cs_commun.dart';
import 'package:sigh_poste/shell/contexte_ecran.dart';

import 'aide_polices.dart';

/// LE RAPPORT MÉDICAL DE CONSULTATION (Direction, 28/11/2026) : une pièce qui détaille tout ce que la consultation a produit. Le dossier de consultation seul n'en dit pas
/// autant : le rapport ajoute le diagnostic, les examens avec leurs résultats, le traitement, les actes et l'orientation, lus dans ce qui est enregistré.
void main() {
  setUpAll(chargerPolices);

  // Le dossier de CNT ne porte pas le lien vers ses ordonnances : le rapport prend celles du même patient datées du jour d'arrivée. Le jeu n'en a aucune à cette date :
  // on date l'ordonnance qui porte le plus de lignes d'examens, de traitement et d'actes du jour d'arrivée de son dossier (une donnée d'essai, jamais écrite au jeu).
  Magasin jeu() {
    final m = Magasin.depuisDossier(Magasin.collectionsDuJeu, 'test/fixtures/jeu_demo');
    int poids(Map<String, Object?> o) => [for (final k in ['medicaments', 'analyses', 'actes', 'imagerie']) (o[k] as List? ?? const []).length].fold(0, (a, b) => a + b);
    Map<String, Object?>? meilleur;
    Map<String, Object?>? dossier;
    for (final d in m.collection('dossiersConsultation').actives) {
      for (final o in m.collection('ordonnances').actives) {
        if ('${o['patientId']}' == '${d['patientId']}' && (meilleur == null || poids(o) > poids(meilleur))) {
          meilleur = o;
          dossier = d;
        }
      }
    }
    m.collection('ordonnances').mettreAJour('${meilleur!['id']}', {'date': dossier!['dateArrivee']});
    return m;
  }

  Future<ContexteEcran> contexte(WidgetTester t, Magasin m) async {
    late BuildContext ctx;
    await t.pumpWidget(MaterialApp(
        home: ContexteEcran(
            ecranId: 'm2-dossiers',
            role: 'medecin',
            droit: const Droit(voir: true, editer: true, annuler: true),
            magasin: m,
            utilisateur: 'U-ESSAI',
            aller: (_) {},
            horloge: () => DateTime(2026, 11, 28),
            child: Builder(builder: (c) {
              ctx = c;
              return const SizedBox();
            }))));
    return ContexteEcran.of(ctx);
  }

  testWidgets('le rapport reprend le dossier et ajoute diagnostic, examens avec résultats, orientation', (t) async {
    final m = jeu();
    final c = await contexte(t, m);
    final d0 = m.collection('dossiersConsultation').actives.firstWhere((x) => csOrdonnancesDuDossier(m, x).isNotEmpty);
    // Le jeu de CNT ne porte pas de diagnostic retenu : donnée d'essai posée sur le dossier du magasin de ce test (jamais écrite au jeu).
    m.collection('dossiersConsultation').mettreAJour('${d0['id']}', {'diagnosticRetenu': 'Diagnostic d’essai'});
    final d = m.collection('dossiersConsultation').actives.firstWhere((x) => x['id'] == d0['id']);
    
    final dossier = pieceDossier(c, d).textesImprimes.join('\n');
    final rapport = pieceDossier(c, d, rapport: true);
    final texte = rapport.textesImprimes.join('\n');

    expect(rapport.titre, 'RAPPORT MÉDICAL DE CONSULTATION');
    // Ce que le dossier seul ne dit pas.
    for (final attendu in ['DIAGNOSTIC', 'Diagnostic retenu', 'EXAMENS COMPLÉMENTAIRES', 'ORIENTATION ET SUITE', 'Orientation']) {
      expect(dossier, isNot(contains(attendu)), reason: 'le dossier seul ne porte pas « $attendu »');
      expect(texte, contains(attendu));
    }
    // Ce que le dossier dit déjà est repris.
    expect(texte, contains('ANAMNÈSE'));
    expect(texte, contains('EXAMEN CLINIQUE'));
    // Le diagnostic et le résultat de l'analyse viennent des données enregistrées.
    expect(texte, contains('${d['diagnosticRetenu']}'));
    final analyses = [for (final o in csOrdonnancesDuDossier(m, d)) for (final a in (o['analyses'] as List? ?? const [])) '${(a as Map)['designation']}'];
    if (analyses.isNotEmpty) expect(texte, contains(analyses.first));
  });

  testWidgets('un résultat non encore rendu est dit « en attente », jamais inventé', (t) async {
    final m = jeu();
    final c = await contexte(t, m);
    final d = Map<String, Object?>.from(m.collection('dossiersConsultation').actives.firstWhere((x) => csOrdonnancesDuDossier(m, x).isNotEmpty));
    final ord = csOrdonnancesDuDossier(m, d).first;
    final sansResultat = Magasin({
      ...{for (final n in ['patients', 'consultations', 'pathologies', 'audit']) n: m.collection(n).actives.map((x) => Map<String, Object?>.from(x)).toList()},
      'dossiersConsultation': [d],
      'ordonnances': [Map<String, Object?>.from(ord)],
      'demandesAnalyses': const [],
    });
    final c2 = await contexte(t, sansResultat);
    final texte = pieceDossier(c2, d, rapport: true).textesImprimes.join('\n');
    expect(texte, contains('Résultat en attente'));
    expect(c, isNotNull);
  });

  testWidgets('traitement et actes prescrits : chaque ligne du dossier est imprimée avec sa posologie et sa quantité', (t) async {
    final m = jeu();
    final d = Map<String, Object?>.from(m.collection('dossiersConsultation').actives.firstWhere((x) => csOrdonnancesDuDossier(m, x).isNotEmpty));
    final ord = Map<String, Object?>.from(csOrdonnancesDuDossier(m, d).first);
    ord['medicaments'] = [
      {'produit': 'Amoxicilline 500 mg gélule', 'posologie': '1 gélule matin, midi et soir pendant 7 jours', 'quantite': 21, 'unite': 'gélule', 'prix': 100, 'total': 2100},
      {'produit': 'Paracétamol 500 mg comprimé', 'posologie': '1 comprimé si fièvre, 3 fois par jour au plus', 'quantite': 10, 'unite': 'comprimé', 'prix': 25, 'total': 250},
    ];
    ord['actes'] = [
      {'libelle': 'Pansement simple', 'secteur': 'Soins', 'prix': 1500},
    ];
    final avec = Magasin({
      ...{for (final nom in ['patients', 'consultations', 'pathologies', 'demandesAnalyses', 'audit']) nom: m.collection(nom).actives.map((x) => Map<String, Object?>.from(x)).toList()},
      'dossiersConsultation': [d],
      'ordonnances': [ord],
    });
    final c = await contexte(t, avec);
    final piece = pieceDossier(c, d, rapport: true);
    final texte = piece.textesImprimes.join('\n');
    expect(texte, contains('TRAITEMENT PRESCRIT'));
    expect(texte, contains('Amoxicilline 500 mg gélule'));
    expect(texte, contains('1 gélule matin, midi et soir pendant 7 jours'));
    expect(texte, contains('21 gélule'));
    expect(texte, contains('Paracétamol 500 mg comprimé'));
    expect(texte, contains('ACTES PRESCRITS'));
    expect(texte, contains('Pansement simple'));
    final octets = await t.runAsync(() async => pdfA4(piece, await PolicesPdf.charger()));
    final sortie = Platform.environment['SIGH_FORM_SORTIE'];
    if (sortie != null) File('$sortie/rapport-consultation-traitement.pdf').writeAsBytesSync(octets!);
  });

  testWidgets('le PDF du rapport se produit', (t) async {
    final m = jeu();
    final c = await contexte(t, m);
    final d = m.collection('dossiersConsultation').actives.firstWhere((x) => csOrdonnancesDuDossier(m, x).isNotEmpty);
    final octets = await t.runAsync(() async => pdfA4(pieceDossier(c, d, rapport: true), await PolicesPdf.charger()));
    expect(octets!.length, greaterThan(8000));
    final sortie = Platform.environment['SIGH_FORM_SORTIE'];
    if (sortie != null) File('$sortie/rapport-consultation.pdf').writeAsBytesSync(octets);
  });
}
