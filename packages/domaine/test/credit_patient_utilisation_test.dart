import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

/// L'UTILISATION D'UN CRÉDIT PATIENT POUR SOLDER UNE PIÈCE (PRD EX-28, Direction, 23/11/2026, réponses Q5b et Q8) : un geste explicite, tracé, sans mouvement d'espèces ; le crédit d'un autre patient et
/// le dépassement du crédit sont refusés, nommés ; le crédit disponible baisse, le théorique des espèces ne bouge pas.
void main() {
  final gestes = DroitsGestes(fiches: const []);
  Map<String, Object?> piece({String patient = 'P1', num part = 5000}) => {
        'id': 'F1',
        'numero': 'FN-2026-00001',
        'patientId': patient,
        'patient': 'Awa',
        'statutPaiement': 'impayee',
        'montantPaye': 0.0,
        'partPatient': part,
        'lignes': [
          {'id': 'L1', 'partPatient': part, 'montant': part, 'statutPaiement': 'impaye', 'nature': 'acte'}
        ],
      };

  group('refus nommés', () {
    RefusSession? refus({String role = 'caissier', Map<String, Object?>? facture, String patientId = 'P1', num montant = 1000, num credit = 3000}) => refusUtilisationCredit(
        role: role, gestes: gestes, facture: facture ?? piece(), patientId: patientId, montant: montant, creditDisponible: credit);

    test('crédit suffisant, pièce du même patient : aucun refus', () => expect(refus(), isNull));
    test('crédit insuffisant', () => expect(refus(montant: 3001)?.code, 'CREDIT_PATIENT_INSUFFISANT'));
    test('pièce d’un autre patient', () => expect(refus(facture: piece(patient: 'P2'))?.code, 'CREDIT_PATIENT_AUTRE_PATIENT'));
    test('sans dossier', () => expect(refus(patientId: '')?.code, 'CREDIT_PATIENT_DOSSIER_REQUIS'));
    test('montant nul, négatif ou décimal', () {
      expect(refus(montant: 0)?.code, 'CREDIT_PATIENT_MONTANT_INVALIDE');
      expect(refus(montant: -5)?.code, 'CREDIT_PATIENT_MONTANT_INVALIDE');
      expect(refus(montant: 10.5)?.code, 'CREDIT_PATIENT_MONTANT_INVALIDE');
    });
    test('pièce introuvable', () => expect(refusUtilisationCredit(role: 'caissier', gestes: gestes, facture: null, patientId: 'P1', montant: 100, creditDisponible: 500)?.code, 'CREDIT_PATIENT_PIECE_INTROUVABLE'));
    test('un rôle sans le geste de la caisse est refusé', () => expect(refus(role: 'laborantin')?.code, 'SESSION_GESTE_RESERVE'));
  });

  test('la modalité intégrée est toujours reconnue, jamais proposée à la saisie, au compte du crédit patient', () {
    final m = modaliteVersementALaDate(const [], 'modalite', codeModaliteCreditPatient, '2026-11-23')!;
    expect(m['compte'], '419100');
    expect([for (final x in modalitesVersementActives(const [], 'modalite', '2026-11-23')) x['code']], isNot(contains('credit_patient')));
  });

  test('l’utilisation passe par le moteur d’encaissement : écriture équilibrée débit 4191 / crédit 706, aucun mouvement d’espèces, versement lié au dossier', () {
    final r = encaisser(piece(),
        versements: [
          {'type': 'solde', 'modalite': codeModaliteCreditPatient, 'montant': 3000}
        ],
        aujourdhui: '2026-11-23',
        maintenant: '2026-11-23T10:00:00',
        utilisateur: 'caissier');
    expect(r.refus, isNull, reason: '${r.refus}');
    expect(r.versements.single['modalite'], codeModaliteCreditPatient);
    expect(r.versements.single['compte'], '419100');
    expect(r.versements.single['patientId'], 'P1');
    final e = r.ecritures;
    expect(e.fold<num>(0, (a, x) => a + (x['debit'] as num)), e.fold<num>(0, (a, x) => a + (x['credit'] as num)), reason: 'RG-10');
    expect(e.firstWhere((x) => (x['debit'] as num) > 0)['compte'], '419100');
    expect(e.firstWhere((x) => (x['credit'] as num) > 0)['compte'], '706000');
    // Aucun mouvement d'espèces : le théorique d'une session qui porte ce versement n'augmente pas.
    final v = {...r.versements.single, 'sessionId': 'S1'};
    final t = totauxSession({'id': 'S1', 'montantOuverture': 10000}, versements: [v]);
    expect(t.theorique, 10000);
    expect(t.encaissementsEspeces, 0);
  });

  test('le crédit disponible baisse de l’imputation (contre-passation déduite) ; la pièce ne se solde jamais sans le geste', () {
    final avoirs = [
      {'id': 'A1', 'patientId': 'P1', 'montant': 4000, 'remboursement': 'credit'}
    ];
    num credit(List<Map<String, Object?>> vs) => creditPatientDisponible('P1', avoirs, const [], versements: vs);
    expect(credit(const []), 4000);
    final imput = {'id': 'V1', 'patientId': 'P1', 'modalite': codeModaliteCreditPatient, 'montant': 1500};
    expect(credit([imput]), 2500);
    expect(credit([imput, {'id': 'V2', 'sens': 'contrepassation', 'annule': 'V1', 'patientId': 'P1', 'modalite': codeModaliteCreditPatient, 'montant': 1500}]), 4000, reason: 'annulée : le crédit est rendu');
    // Sans geste d'utilisation, la pièce reste impayée : le solde se calcule de façon autonome.
    expect(resteDuPiece(piece()), 5000);
  });

  test('historique du crédit : avoir, imputation, solde lisible', () {
    final h = historiqueCredit('P1', avoirs: [
      {'id': 'A1', 'patientId': 'P1', 'montant': 4000, 'remboursement': 'credit', 'date': '2026-11-01', 'reference': 'AV-1', 'factureNumero': 'FN-1'}
    ], versements: [
      {'id': 'V1', 'patientId': 'P1', 'modalite': codeModaliteCreditPatient, 'montant': 1500, 'date': '2026-11-05', 'factureNumero': 'FN-2'}
    ]);
    expect([for (final l in h) (l.nature, l.montant)], [('avoir', 4000), ('imputation', -1500)]);
    expect(patientsAvecCredit([
      {'id': 'A1', 'patientId': 'P1', 'montant': 4000, 'remboursement': 'credit'}
    ]), {'P1'});
  });
}
