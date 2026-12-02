import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

/// LE SUIVI DES REMBOURSEMENTS (PRD EX-30) : session, versement d'origine, statut (à valider, validé, payé), valideur, date de paiement ; un champ absent reste « non renseigné », jamais zéro.
void main() {
  final bons = [
    {'id': 'B1', 'numero': 'BR-2026-0001', 'statut': 'PROPOSE', 'montant': 1000, 'propositionLe': '2026-11-23T09:00:00', 'patient': 'Awa', 'factureNumero': 'FN-1', 'versementId': 'V1', 'versementModaliteLibelle': 'Espèces', 'versementMontant': 5000},
    {'id': 'B2', 'numero': 'BR-2026-0002', 'statut': 'VALIDE', 'montant': 2000, 'propositionLe': '2026-11-23T10:00:00', 'decisionPar': 'Karim', 'versementId': 'V2', 'versementModalite': 'tpe', 'versementMontant': 2000},
    {'id': 'B3', 'numero': 'BR-2026-0003', 'statut': 'VALIDE', 'montant': 3000, 'propositionLe': '2026-11-23T11:00:00', 'decisionPar': 'Karim'},
    {'id': 'B4', 'numero': 'BR-2026-0004', 'statut': 'REFUSE', 'montant': 500, 'propositionLe': '2026-11-22T11:00:00'},
    {'id': 'B5', 'numero': 'BR-2026-0005', 'statut': 'archive', 'montant': 500, 'propositionLe': '2026-11-22T12:00:00'},
  ];
  final mouvements = [
    {'id': 'M1', 'sens': 'remboursement', 'bonId': 'B2', 'montant': 2000, 'sessionId': 'S1', 'dateHeure': '2026-11-23T15:00:00'},
    {'id': 'M2', 'sens': 'remboursement', 'bonId': 'B3', 'montant': 1000, 'sessionId': 'S1', 'dateHeure': '2026-11-23T15:30:00'},
  ];
  final suivi = suiviRemboursements(bons, mouvements, sessions: [
    {'id': 'S1', 'numero': 'SC-2026-0001'}
  ]);
  LigneSuiviRemboursement de(String id) => suivi.firstWhere((l) => l.id == id);

  test('statuts : à valider, validé (reste à payer), payé (cumul couvre le bon), refusé ; l’archivé n’y est pas', () {
    expect([for (final l in suivi) l.id], ['B3', 'B2', 'B1', 'B4']);
    expect(de('B1').statut, suiviAValider);
    expect(de('B3').statut, suiviValide, reason: 'payé en partie seulement');
    expect(de('B2').statut, suiviPaye);
    expect(de('B4').statut, suiviRefuse);
  });

  test('session du paiement, valideur, date de paiement, versement d’origine ; absent : null', () {
    expect(de('B2').sessionPaiement, 'SC-2026-0001');
    expect(de('B2').valideur, 'Karim');
    expect(de('B2').payeLe, '2026-11-23T15:00:00');
    expect(de('B2').versementOrigine, startsWith('tpe'));
    expect(de('B1').versementOrigine, startsWith('Espèces'));
    expect(de('B1').valideur, isNull);
    expect(de('B1').payeLe, isNull);
    expect(de('B1').sessionPaiement, isNull);
    expect(de('B3').versementOrigine, isNull, reason: 'pièce d’avant le lot : non renseigné, jamais zéro');
    expect(de('B3').payeLe, isNull, reason: 'pas encore payé en totalité');
    expect(de('B3').paye, 1000);
  });
}
