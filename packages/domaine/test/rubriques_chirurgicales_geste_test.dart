// LE GESTE RÉSERVÉ `rubriques_chirurgicales` (parité CBG, 29/11/2026) : écrire les rubriques chirurgicales du dossier de consultation est un droit de la fiche RBAC, jamais le nom du rôle.
// Le défaut semé est la liste d'hier (le chirurgien) ; une décision de la clinique accorde ou retire ; la fonction de l'agent (axe Fonction) ouvre aussi.
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

void main() {
  tearDown(() => gesInstaller(lecteur: null, roles: null));

  test('le geste existe, son défaut d\'origine est le chirurgien (la liste d\'avant), aucun autre rôle', () {
    expect(gesteRubriquesChirurgicales, 'rubriques_chirurgicales');
    expect(gestesBlocDefaut[gesteRubriquesChirurgicales], ['chirurgien']);
  });

  test('la porte du geste : accordé, les rubriques chirurgicales s\'écrivent quel que soit le rôle ; sinon seule la fonction de chirurgien les ouvre', () {
    final rub = csRubriquesChirurgicales.first;
    expect(csPeutEcrireRubrique(rub, 'medecin').ok, isFalse);
    expect(csPeutEcrireRubrique(rub, 'medecin', parGeste: true).ok, isTrue);
    expect(csPeutEcrireRubrique(rub, 'chirurgien').ok, isTrue, reason: 'axe Fonction');
    expect(csPeutEcrireRubrique('histoire', 'medecin').ok, isTrue, reason: 'une rubrique ordinaire n\'est jamais réservée');
    expect(const SessionCs(role: 'n_importe_quel_role').rubriquesChirurgicales, isFalse);
  });

  test('le moteur ne regarde plus le nom du rôle : un rôle nommé « chirurgien » SANS le geste ni la fonction n\'écrit pas la rubrique', () {
    final defaut = DroitsGestes();
    expect(defaut.peut('chirurgien', gesteRubriquesChirurgicales), isTrue);
    expect(defaut.peut('medecin', gesteRubriquesChirurgicales), isFalse);
    final retire = DroitsGestes(lecteur: (role, geste) => role == 'medecin' && geste == gesteRubriquesChirurgicales);
    expect(retire.peut('chirurgien', gesteRubriquesChirurgicales), isFalse, reason: 'la matrice en force décide, pas le nom');
    expect(retire.peut('medecin', gesteRubriquesChirurgicales), isTrue);
  });
}
