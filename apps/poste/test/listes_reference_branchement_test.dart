// LES LISTES DE RÉFÉRENCE AU POSTE (portage de SIGH-CBG, 29/11/2026) : une liste de choix d'un écran n'est plus un tableau écrit dans le code, c'est un réglage daté. On prouve : (1) aucune
// définition n'est un faux : chaque liste lue par le poste est appelée PAR le code d'un écran (le test lit les sources) ; (2) les listes publiques du poste suivent une version datée, sans
// toucher à la décision ; (3) la valeur semée est celle d'avant le portage.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/modules/cfg/cfa_commun.dart';
import 'package:sigh_poste/modules/m8/avoirs.dart';
import 'package:sigh_poste/modules/m8/commun.dart';

Map<String, Object?> version(String cle, String valeur, {String effet = '2026-12-01'}) {
  final d = definitionDeParametre(cle)!;
  return Parametre(cle: cle, famille: d.famille, type: d.type, valeur: valeur, defaut: d.defaut, dateEffet: effet, version: 1, auteur: 'Test', motif: 'essai', creeLe: '2026-11-29T08:00:00.000').toJson();
}

void brancher(List<Map<String, Object?>> fiches) => ListesReference.brancher(() => fiches, horloge: () => DateTime(2026, 12, 2));

/// Les listes que seul le poste lit (formulaires et filtres) : chacune est appelée par un écran, par sa clé.
const listesDuPoste = [
  'listes.m2.conditionsExamen',
  'listes.m2.statutsVaccinaux',
  'listes.m4.lieuxDeSurvenue',
  'listes.m4.complicationsAccouchement',
  'listes.m4.etiologiesHemorragieAntePartum',
  'listes.m4.resultatsPcrNaissance',
  'listes.m5.delaisRendu',
  'listes.m6.typesInventaire',
  'listes.m8.motifsAvoir',
  'listes.m8.naturesFacture',
  'listes.m9.motifsChangementCouverture',
  'listes.m11.motifsHeuresSup',
  'listes.m11.motifsAvance',
  'listes.m12.motifsSortieImmobilisation',
  'listes.m12.devisesBancaires',
  'listes.mecef.modesTransmission',
  'listes.cfg.secteursActivite',
  'listes.m1.allergies',
  'listes.m1.antecedents',
];

List<File> sources() => [
      for (final e in Directory('lib').listSync(recursive: true))
        if (e is File && e.path.endsWith('.dart')) e
    ];

void main() {
  tearDown(ListesReference.debrancher);

  test('chaque liste lue par le poste est appelée par le code d\'un écran (jamais une définition sans lecteur)', () {
    final texte = [for (final f in sources()) f.readAsStringSync()].join('\n');
    final manquantes = [for (final k in listesDuPoste) if (!texte.contains("'$k'")) k];
    expect(manquantes, isEmpty);
  });

  test('aucun écran du poste ne garde la liste en dur : les anciens tableaux sont retirés', () {
    final interdits = {
      "OptionChamp('Hebdomadaire'), OptionChamp('Mensuel')": 'types d\'inventaire',
      "OptionChamp('FCFA'), OptionChamp('EUR')": 'devises bancaires',
      "OptionChamp('Manuelle groupée')": 'modes de transmission MECeF',
      "OptionChamp('Souffrance fœtale')": 'complications d\'accouchement',
      "'Placenta praevia', 'Hématome": 'étiologies de l\'hémorragie ante-partum',
      "OptionChamp('Non vacciné')": 'statuts vaccinaux',
      "OptionChamp('Difficile')": 'conditions de l\'examen',
    };
    final texte = [for (final f in sources()) f.readAsStringSync()].join('\n');
    for (final e in interdits.entries) {
      expect(texte.contains(e.key), isFalse, reason: 'liste en dur : ${e.value}');
    }
  });

  test('les natures de facture sont UNE liste pour la caisse, les reliquats et le registre MECeF', () {
    expect(naturesFactureListe, ['Consultation', 'Hospitalisation', 'Laboratoire', 'Pharmacie', 'Soins à domicile']);
    brancher([version('listes.m8.naturesFacture', 'Consultation; Imagerie')]);
    expect(naturesFactureListe, ['Consultation', 'Imagerie']);
  });

  test('les motifs d\'une facture d\'avoir suivent le réglage daté', () {
    expect(motifsAvoir.first, 'Erreur de facturation');
    expect(motifsAvoir.length, 5);
    brancher([version('listes.m8.motifsAvoir', 'Double saisie; Autre')]);
    expect(motifsAvoir, ['Double saisie', 'Autre']);
  });

  test('les secteurs d\'activité des natures de facture lisent le réglage (plus de référentiel statique du jeu)', () {
    expect(cfaSecteursActivite(), ['Médecine générale', 'Chirurgie', 'Maternité', 'Imagerie médicale', 'Laboratoire', 'Accueil', 'Soins et observation', 'Pharmacie']);
    brancher([version('listes.cfg.secteursActivite', 'Chirurgie; Imagerie médicale')]);
    expect(cfaSecteursActivite(), ['Chirurgie', 'Imagerie médicale']);
  });
}
