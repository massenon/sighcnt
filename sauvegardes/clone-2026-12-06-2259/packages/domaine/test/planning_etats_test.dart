import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

Map<String, Object?> v(String jour, String type, String id, String nom, {String? etat, String fonction = 'medecin'}) =>
    {'date': jour, 'type': type, 'employeId': id, 'employe': nom, 'fonction': fonction, 'service': 'Hospitalisation', if (etat != null) 'validationEtat': etat};

void main() {
  group('planningMensuelGarde', () {
    test('une ligne par jour du mois, garde et repos lus des vacations, colonne permanence absente sans permanence', () {
      final e = planningMensuelGarde([
        v('2024-09-01', 'garde', 'A', 'Dr A'),
        v('2024-09-01', 'repos48', 'B', 'Dr B'),
        v('2024-09-02', 'garde', 'B', 'Dr B'),
        v('2024-09-02', 'repos48', 'A', 'Dr A'),
      ], 2024, 9);
      expect(e.lignes.length, 30);
      expect(e.colonnes, ['DATE', 'GARDE 8H-8H', 'REPOS 48H']);
      expect(e.lignes.first, ['D/01/09/2024', 'Dr A', 'Dr B']);
      expect(e.lignes[1], ['L/02/09/2024', 'Dr B', 'Dr A']);
      expect(e.lignes[2], ['M/03/09/2024', '', '']);
    });

    test('la colonne permanence apparaît quand le mois en contient, avec son horaire', () {
      final e = planningMensuelGarde([v('2024-09-03', 'permanence', 'A', 'Dr A'), v('2024-09-03', 'garde', 'B', 'Dr B')], 2024, 9);
      expect(e.colonnes, ['DATE', 'GARDE 8H-8H', 'PERMANENCE 8H-18H']);
      expect(e.lignes[2], ['M/03/09/2024', 'Dr B', 'Dr A']);
    });

    test('un mois sans aucune vacation reste une liste de dates aux cases vides (rien d\'inventé)', () {
      final e = planningMensuelGarde(const [], 2026, 2);
      expect(e.lignes.length, 28);
      expect(e.colonnes, ['DATE', 'GARDE']);
      expect(e.lignes.every((l) => l[1].isEmpty), isTrue);
    });
  });

  group('vacationsImprimablesDuMois', () {
    test('seules les vacations validées du mois sont imprimées, les autres sont dénombrées', () {
      final r = vacationsImprimablesDuMois([
        v('2024-09-01', 'garde', 'A', 'A'),
        v('2024-09-02', 'garde', 'A', 'A', etat: vacationEtatAValider),
        v('2024-09-03', 'garde', 'A', 'A', etat: vacationEtatValidee),
        v('2024-10-01', 'garde', 'A', 'A'),
      ], 2024, 9);
      expect(r.retenues.length, 2);
      expect(r.exclues, 1);
    });
  });

  group('grilleAgentsJours', () {
    final agents = [
      {'id': 'P', 'nomComplet': 'Petronie'},
      {'id': 'Y', 'nomComplet': 'Yerima'}
    ];
    test('cases P / EGJ / vide, en-têtes lettre et numéro du jour, légende des seuls codes employés', () {
      final g = grilleAgentsJours(agents, [
        v('2026-05-01', 'permanence', 'P', 'Petronie', fonction: 'securite'),
        v('2026-05-02', 'entretien_general', 'P', 'Petronie', fonction: 'entretien'),
        v('2026-05-02', 'permanence', 'Y', 'Yerima', fonction: 'securite'),
      ], 2026, 5);
      expect(g.colonnes.length, 32);
      expect(g.colonnes[1], 'V\n1');
      expect(g.colonnes[2], 'S\n2');
      expect(g.lignes[0].sublist(0, 4), ['PETRONIE', 'P', 'EGJ', '']);
      expect(g.lignes[1].sublist(0, 4), ['YERIMA', '', 'P', '']);
      expect(g.legende, 'P = PERMANENCE ; EGJ = ENTRETIEN GÉNÉRAL DE LA JOURNÉE');
      expect(g.vacations, 3);
    });

    test('sans vacation : grille vide, pas de légende', () {
      final g = grilleAgentsJours(agents, const [], 2026, 5);
      expect(g.legende, '');
      expect(g.lignes.every((l) => l.skip(1).every((c) => c.isEmpty)), isTrue);
    });
  });

  group('planningAgents', () {
    test('période bornée, tri par agent puis date, horaires du type vides pour un repos', () {
      final e = planningAgents([
        v('2026-05-10', 'garde', 'B', 'Bea'),
        v('2026-05-03', 'permanence', 'A', 'Ali'),
        v('2026-05-02', 'repos24', 'A', 'Ali'),
        v('2026-06-01', 'garde', 'A', 'Ali'),
      ], du: '2026-05-01', au: '2026-05-31', libelleFonction: (f) => 'F:$f');
      expect(e.lignes.length, 3);
      expect(e.lignes[0].sublist(0, 2), ['S/02/05/2026', 'Ali']);
      expect(e.lignes[0][5], '');
      expect(e.lignes[1][4], 'Permanence');
      expect(e.lignes[1][5], '8h-18h');
      expect(e.lignes[2][1], 'Bea');
      expect(e.lignes[0][2], 'F:medecin');
    });
  });

  group('horairesVacation', () {
    test('sans horaire propre : celui du type, non marqué ; repos : vide', () {
      expect(horairesVacation(v('2026-05-03', 'permanence', 'A', 'A')), (texte: '8h-18h', individuel: false));
      expect(horairesVacation(v('2026-05-03', 'repos24', 'A', 'A')), (texte: '', individuel: false));
    });
    test('horaire propre à la vacation : imprimé à la place, marqué', () {
      final x = {...v('2026-05-03', 'permanence', 'A', 'A'), 'heureDebut': '09:00', 'heureFin': '17:30'};
      expect(horairesVacation(x), (texte: '9h-17h30 *', individuel: true));
    });
    test('horaire du régime individuel lu par le rappel, début seul : la fin reste celle du type', () {
      final r = horairesVacation(v('2026-05-03', 'permanence', 'A', 'A'), individuel: (_) => ('07:00', null));
      expect(r, (texte: '7h-18h *', individuel: true));
    });
    test('l’état des agents porte la légende quand une ligne est marquée, et pas sinon', () {
      final avec = planningAgents([{...v('2026-05-03', 'garde', 'A', 'A'), 'heureDebut': '10:00', 'heureFin': '18:00'}]);
      expect(avec.lignes.single[5], '10h-18h *');
      expect(avec.legende, legendeHoraireIndividuel);
      expect(planningAgents([v('2026-05-03', 'garde', 'A', 'A')]).legende, '');
    });
  });

  group('signatairePersonnel', () {
    final postes = [
      {'id': 'P1', 'statut': 'actif', 'poste': 'Surveillant des soins', 'titulaire': 'Nom Fictif'},
      {'id': 'P2', 'statut': 'actif', 'poste': 'Chef de service', 'titulaire': 'Autre Fictif', 'code': 'CS'},
    ];
    test('réglage : le poste désigné et son titulaire', () {
      final s = signatairePersonnel(postes: postes, reglage: 'cs', qualite: PaiQualite.surveillant, clef: 'k');
      expect((s.intitule, s.titulaire, s.qualite), ('Chef de service', 'Autre Fictif', null));
    });
    test('sans réglage : le poste qui porte la qualité', () {
      final s = signatairePersonnel(postes: postes, reglage: '', qualite: PaiQualite.surveillant, clef: 'k');
      expect((s.intitule, s.qualite, s.aRenseigner), ('Surveillant des soins', PaiQualite.surveillant, false));
    });
    test('ni réglage ni poste : libellé « à renseigner », jamais un titre inventé', () {
      final s = signatairePersonnel(postes: const [], reglage: null, qualite: PaiQualite.gestionnaireStock, clef: rhCleSignatairePlanning);
      expect(s.aRenseigner, isTrue);
      expect(s.intitule, signataireARenseigner(rhCleSignatairePlanning));
      expect(s.intitule, contains('à renseigner'));
    });
  });
}
