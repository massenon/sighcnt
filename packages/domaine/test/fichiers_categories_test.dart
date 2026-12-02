// LES TYPES DE DOCUMENT PAR CATÉGORIES SENSIBLES, « Autres » et le titre (portage de SIGH-CBG, 29/11/2026) : aucune liste de rôles ne décide de ce qu'un profil lit ; la décision de la
// clinique sur la fiche d'un rôle l'emporte ; « Autres » est toujours le dernier type et exige un titre.
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

void main() {
  test('chaque type du référentiel de la maquette a ses catégories, toutes présentes dans la matrice, et sa zone est DÉRIVÉE (accord avec la zone de la maquette)', () {
    for (final t in docTypesPatient) {
      expect(docCategoriesDesTypes.containsKey(t.libelle), isTrue, reason: 'type « ${t.libelle} » sans catégorie');
      expect(docZoneDuType(t.libelle), t.zone, reason: t.libelle);
    }
    for (final c in docCategoriesDesTypes.values.expand((x) => x)) {
      expect(categorieSensible(c), isNotNull, reason: 'catégorie « $c » absente de la matrice');
    }
    expect(docZoneDuType('Type inconnu'), 2);
    expect(docCategoriesDuType(null), docCategoriesParDefaut);
  });

  test('un rôle lit un type selon ses catégories, sans qu\'un nom de rôle intervienne ; la décision de la fiche l\'emporte', () {
    // L'accueil : la matrice lui ouvre le répertoire (zone 1) mais pas le dossier de consultation (zone 2).
    final d = DroitsSensibles(fiches: const [], peutVoirEcran: (r, e) => e == 'm1-patients');
    bool peut(String c) => d.peut('un-role-quelconque', c);
    expect(docPeutLire(peut, 'Pièce d’identité'), isTrue);
    expect(docPeutLire(peut, 'Carte d’assurance'), isTrue);
    expect(docPeutLire(peut, 'Compte rendu médical'), isFalse);
    expect(docPeutLire(peut, 'Autres'), isFalse);
    // Un type à DEUX catégories n'est lu que si TOUTES le sont : `resultats_analyses` est ouverte par défaut, `notes_consultation` non.
    expect(peut('resultats_analyses'), isTrue);
    expect(docPeutLire(peut, 'Résultat de laboratoire'), isFalse);
    expect(docPeutLire(peut, 'Imagerie / Échographie'), isFalse);
    expect(docCategoriesManquantes(peut, 'Résultat de laboratoire'), contains('notes_consultation'));
    final d2 = DroitsSensibles(fiches: [
      {'id': 'x', 'role': 'un-role-quelconque', 'donneesSensibles': {'notes_consultation': true, 'diagnostic_pathologie': true}}
    ], peutVoirEcran: (r, e) => e == 'm1-patients');
    expect(docPeutLire((c) => d2.peut('un-role-quelconque', c), 'Compte rendu médical'), isTrue);
    expect(docPeutLire((c) => d2.peut('un-role-quelconque', c), 'Autres'), isTrue);
  });

  test('« Autres » est la dernière option du référentiel semé, et un type propre ne passe jamais après lui', () {
    expect(patTypesDocument.last, patTypeDocumentAutres);
    expect(patTypesDocument.where((t) => t == 'Autres'), hasLength(1));
    expect(patTypesDocumentOrdonnes(['Autres', 'Ordonnance', 'Facture']), ['Ordonnance', 'Facture', 'Autres']);
    expect(docTypesPatient.map((t) => t.libelle), containsAll(patTypesDocument), reason: 'la maquette porte les mêmes types');
  });

  test('titre obligatoire pour « Autres », facultatif sinon ; le refus est nommé ; le titre remplace le nom du fichier à l\'affichage', () {
    expect(patTitreDocumentRequis('Autres'), isTrue);
    expect(patTitreDocumentRequis('Ordonnance'), isFalse);
    final r = patRefusTitreDocument('Autres', '   ');
    expect(r?.code, 'TITRE_DOCUMENT_REQUIS');
    expect(r?.geste, isNotEmpty);
    expect(patRefusTitreDocument('Autres', 'Lettre du médecin référent'), isNull);
    expect(patRefusTitreDocument('Ordonnance', ''), isNull);
    expect(patTitreAffiche({'titre': ' Radio du genou ', 'fichier': {'nomOrigine': 'scan01.pdf'}, 'type': 'Autres'}), 'Radio du genou');
    expect(patTitreAffiche({'fichier': {'nomOrigine': 'scan01.pdf'}, 'type': 'Ordonnance'}), 'scan01.pdf');
    expect(patTitreAffiche({'type': 'Ordonnance'}), 'Ordonnance');
  });
}
