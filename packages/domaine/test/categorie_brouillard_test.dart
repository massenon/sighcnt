import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

/// LA CATÉGORIE DE LIGNE ET LE BROUILLARD (PRD EX-17 et EX-29, Direction, 23/11/2026) : médicament, analyse, imagerie, acte, consommable ; une ligne d'avant le lot est « catégorie non renseignée »,
/// jamais répartie au hasard dans les actes.
void main() {
  test('la ligne de nature « consommable » porte la catégorie de garantie « consommable » (taux réglé à part), le médicament garde la sienne', () {
    expect(categorieLigne('consommable', 'Gants stériles'), 'consommable');
    expect(categorieLigne('medicament', 'Paracétamol'), 'medicament');
    expect(ligneSaisie(nature: 'consommable', designation: 'Compresses', quantite: 2, prixUnitaire: 500)['categorie'], 'consommable');
    expect(produitEstConsommable({'categorie': 'conso_medical'}), isTrue);
    expect(produitEstConsommable({'categorie': 'petit_materiel'}), isTrue);
    expect(produitEstConsommable({'categorie': 'medicament'}), isFalse);
  });

  test('brouillard : cinq catégories de ligne, et « non renseignée » pour une ligne sans catégorie (jamais dans les actes)', () {
    final factures = [
      {
        'id': 'F1',
        'lignes': [
          {'id': 'L1', 'nature': 'medicament', 'partPatient': 1000},
          {'id': 'L2', 'nature': 'consommable', 'partPatient': 2000},
          {'id': 'L3', 'nature': 'analyse', 'partPatient': 3000},
          {'id': 'L4', 'categorie': 'imagerie', 'partPatient': 4000},
          {'id': 'L5', 'nature': 'acte', 'partPatient': 5000},
          {'id': 'L6', 'partPatient': 6000},
        ]
      }
    ];
    final vs = [
      {'sessionId': 'S1', 'montant': 21000, 'modalite': 'especes', 'modaliteLibelle': 'Espèces', 'factureId': 'F1', 'lignes': ['L1', 'L2', 'L3', 'L4', 'L5', 'L6']}
    ];
    final b = brouillardDeSession({'id': 'S1'}, versements: vs, factures: factures);
    final e = b.cellules['Espèces']!;
    expect([e['medicaments'], e['consommables'], e['analyses'], e['imagerie'], e['actes'], e['non_renseignee']], [1000, 2000, 3000, 4000, 5000, 6000]);
    expect(b.total, 21000, reason: 'le total est la somme exacte des cellules');
    expect(libellesCategoriesBrouillard['non_renseignee'], 'Catégorie non renseignée');
  });
}
