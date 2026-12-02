// LE PLAN DE NUMÉRISATION EST CALCULÉ (portage de SIGH-CBG, 29/11/2026, lot « valeurs en dur », famille B) : plus aucun chiffre de démonstration (18 000 dossiers, 4 230 numérisés, six lots chiffrés,
// cadence mensuelle). On prouve : (1) les valeurs d'attente sont celles de l'écran d'avant ; (2) un changement de RÉGLAGE ou de DONNÉE change le résultat ; (3) ce qui ne se calcule pas se DIT.
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

void main() {
  tearDown(ListesReference.debrancher);

  const lots = [
    EntreeReference('hospitalises', 'Hospitalisés', ''),
    EntreeReference('chroniques', 'Chroniques', ''),
    EntreeReference('maternite', 'Maternité', ''),
    EntreeReference('assures', 'Assurés', ''),
    EntreeReference('recents', 'Récents', ''),
    EntreeReference('inactifs', 'Inactifs', ''),
  ];
  final auj = DateTime(2026, 11, 18);
  Map<String, Object?> doc(String patient, {bool fichier = true, String le = '2026-11-10T09:00:00'}) =>
      {'id': 'D$patient$le', 'patientId': patient, if (fichier) 'fichier': {'sha256': 'a' * 64, 'deposeLe': le}};
  PlanNumerisation plan({int fonds = 100, int fenetre = 24, List<EntreeReference> l = lots, List<Map<String, Object?>>? documents}) => docPlanNumerisation(
        patients: [
          {'id': 'P1'},
          {'id': 'P2', 'assureur': 'NSIA'},
          {'id': 'P3'},
          {'id': 'P4'},
          {'id': 'P5'},
        ],
        documents: documents ?? [doc('P1'), doc('P2'), doc('P2', le: '2026-10-05T09:00:00'), doc('P5', fichier: false)],
        consultations: [
          {'patientId': 'P3', 'date': '2026-09-01'},
          {'patientId': 'P4', 'date': '2020-01-01'}
        ],
        admissions: [
          {'patientId': 'P1', 'statut': 'en_cours', 'dateEntree': '2026-11-01'}
        ],
        analyses: const [],
        grossesses: [
          {'patientId': 'P4'}
        ],
        aujourdhui: auj,
        fondsDeclare: fonds,
        fenetreMois: fenetre,
        lots: l,
      );
  LotNumerisation lot(PlanNumerisation p, String c) => p.lots.firstWhere((x) => x.critere == c);

  test('numérisés = patients portant un fichier DÉPOSÉ (un document sans fichier ne compte pas, deux fichiers comptent un patient)', () {
    final p = plan();
    expect(p.numerises, 2);
    expect(p.repertoire, 5);
  });
  test('actifs = activité dans la fenêtre réglée ; la fenêtre se règle', () {
    expect(plan().prioritaires, 2, reason: 'P1 (admission) et P3 (consultation de septembre) ; P4 a été vu en 2020');
    expect(plan(fenetre: 120).prioritaires, 3, reason: 'dix ans : la consultation de 2020 de P4 entre dans la fenêtre');
    expect(plan(fenetre: 1).prioritaires, 1, reason: 'une fenêtre d\'un mois ne garde que l\'admission de novembre');
    expect(plan().prioritairesNumerises, 1);
    expect(plan().prioritairesRestants, 1);
  });
  test('un patient appartient au PREMIER lot dont il remplit le critère ; le total est ce que la donnée porte', () {
    final p = plan();
    expect([lot(p, 'hospitalises').total, lot(p, 'hospitalises').fait], [1, 1]);
    expect([lot(p, 'maternite').total, lot(p, 'maternite').fait], [1, 0]);
    expect([lot(p, 'assures').total, lot(p, 'assures').fait], [1, 1]);
    expect(lot(p, 'recents').total, 1, reason: 'P3 ; P1 est déjà au lot des hospitalisés');
  });
  test('l\'ORDRE des lots est un réglage : inverser change l\'affectation', () {
    final p = plan(l: [lots[4], lots[0], lots[5]]);
    expect([lot(p, 'recents').total, lot(p, 'hospitalises').total], [2, 0]);
  });
  test('un lot sans donnée pour le calculer SE DIT : non calculable, avec la raison, jamais un zéro', () {
    final p = plan();
    final c = lot(p, 'chroniques');
    expect([c.total, c.fait, c.calculable], [null, null, false]);
    expect(c.raison, contains('chronique'));
    final inconnu = plan(l: [const EntreeReference('mystere', 'Lot ?', '')]).lots.single;
    expect(inconnu.calculable, isFalse);
    expect(inconnu.raison, contains('mystere'));
  });
  test('le fonds papier est DÉCLARÉ : il porte le lot inactif ; plus petit que le répertoire, le répertoire est retenu et on le dit', () {
    final p = plan(fonds: 1000);
    expect(p.fonds, 1000);
    expect(lot(p, 'inactifs').total, 1000 - (1 + 1 + 1 + 1), reason: 'le fonds moins les quatre lots calculés');
    expect(p.fondsInferieurAuRepertoire, isFalse);
    final petit = plan(fonds: 2);
    expect(petit.fonds, 5);
    expect(petit.fondsInferieurAuRepertoire, isTrue);
  });
  test('la cadence compte les fichiers déposés par mois, sur douze mois', () {
    final p = plan();
    expect(p.cadence, hasLength(12));
    expect(p.cadence.last, 2, reason: 'novembre : P1 et P2');
    expect(p.cadence[10], 1, reason: 'octobre : le second fichier de P2');
    expect(p.cadence.fold<num>(0, (a, b) => a + b), 3);
  });
  test('aucun dossier : tout vaut zéro, rien n\'est inventé', () {
    final p = docPlanNumerisation(
        patients: const [], documents: const [], consultations: const [], admissions: const [], analyses: const [], grossesses: const [], aujourdhui: auj, fondsDeclare: 0, fenetreMois: 24, lots: lots);
    expect([p.numerises, p.prioritaires, p.fonds, p.fondsInactif], [0, 0, 0, 0]);
  });
  test('les réglages du plan existent, bornés, et leurs valeurs d\'attente sont celles de l\'écran d\'avant', () {
    expect(seuilSeme(cleFondsPapier), 18000);
    expect(seuilSeme(cleFenetreDossiersActifs), 24);
    expect(ListesReference.entrees('listes.m1.lotsNumerisation').map((e) => e.code), ['hospitalises', 'chroniques', 'maternite', 'assures', 'recents', 'inactifs']);
    expect(seuilEntierDe(cleFondsPapier, -5), 18000, reason: 'hors bornes : la valeur d\'attente');
    expect(seuilEntierDe(cleFenetreDossiersActifs, 0), 24);
    expect(seuilEntierDe(cleFondsPapier, 25000), 25000);
  });
}
