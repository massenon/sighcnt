import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

/// LE NUMÉRO D'UNE SESSION `SC-AAAA-nnnn` (PRD EX-24) : rang provisoire par poste sur un fileul, rang définitif de la mère, référence définitive jamais réécrite, doublon provisoire marqué.
void main() {
  final gestes = DroitsGestes(fiches: const []);
  final coupures = coupuresEnService(const []);
  final billetage = {for (final c in coupures) if (c.valeur == 10000) c.id: 1};
  final maintenant = DateTime(2026, 11, 23, 8);

  ResultatSession ouvrir({required bool fileul, String poste = 'P1', List<Map<String, Object?>> sessions = const [], String jour = '2026-11-23T08:00:00.000'}) => ouvrirSession(
      sessions: sessions, id: 'S${sessions.length + 1}', utilisateur: 'u${sessions.length + 1}', role: 'caissier', gestes: gestes, poste: poste, billetage: billetage, coupures: coupures, maintenant: jour, fileul: fileul);

  test('sur un fileul le numéro est provisoire par poste ; sur la mère il est définitif d’emblée', () {
    expect(ouvrir(fileul: true, poste: 'Poste-1').fiche!['numero'], 'SC-2026-PPOSTE1-0001');
    expect(ouvrir(fileul: false).fiche!['numero'], 'SC-2026-0001');
  });

  test('le rang provisoire suit CE poste et cette année ; l’année est celle de la date de la pièce', () {
    final s = [
      {'numero': 'SC-2026-PP1-0001', 'statut': 'CLOTUREE'},
      {'numero': 'SC-2026-PP1-0002', 'statut': 'archive'},
      {'numero': 'SC-2026-PP2-0007'},
      {'numero': 'SC-2025-PP1-0040'},
    ];
    expect(numeroSessionProvisoire(date: '2026-11-23', poste: 'P1', sessions: s, maintenant: maintenant), 'SC-2026-PP1-0003');
    expect(numeroSessionProvisoire(date: '2027-01-02', poste: 'P1', sessions: s, maintenant: maintenant), 'SC-2027-PP1-0001');
    expect(numeroSessionProvisoire(date: '2026-11-23', poste: '', sessions: const [], maintenant: maintenant), 'SC-2026-PX-0001');
  });

  test('la mère attribue le plus grand rang définitif de l’année plus un ; un numéro définitif n’est jamais réécrit', () {
    final existants = ['SC-2026-0001', 'SC-2026-0004', 'SC-2026-PA-0009', 'SC-2025-0100'];
    expect(numeroSessionDefinitif('SC-2026-PB-0001', existants), 'SC-2026-0005');
    expect(numeroSessionDefinitif('SC-2025-PB-0001', existants), 'SC-2025-0101');
    expect(numeroSessionDefinitif('SC-2026-0004', existants), isNull, reason: 'déjà définitif');
    final r = refusRejeuNumeroSession({'numero': 'SC-2026-0004'}, {'numero': 'SC-2026-9999'});
    expect(r?.code, 'SESSION_NUMERO_FIGE');
    expect(refusRejeuNumeroSession({'numero': 'SC-2026-PA-0001'}, {'numero': 'SC-2026-0001'}), isNull, reason: 'le provisoire devient définitif une fois');
    expect(refusRejeuNumeroSession({'numero': 'SC-2026-0004'}, {'numero': 'SC-2026-0004', 'statut': 'CLOTUREE'}), isNull);
  });

  test('deux fileuls de même étiquette coupés de la mère : le doublon provisoire est MARQUÉ, jamais corrigé en silence', () {
    final s = [
      {'id': 'A', 'numero': 'SC-2026-PP1-0001'},
      {'id': 'B', 'numero': 'SC-2026-PP1-0001'},
      {'id': 'C', 'numero': 'SC-2026-PP2-0001'},
      {'id': 'D', 'numero': 'SC-2026-0001'},
    ];
    expect(sessionsEnDoublonProvisoire(s), {'SC-2026-PP1-0001': ['A', 'B']});
  });
}
