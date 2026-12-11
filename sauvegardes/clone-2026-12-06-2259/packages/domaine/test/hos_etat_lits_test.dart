// L'ÉTAT D'UN LIT (Direction, 06/12/2026) : à nettoyer après une sortie, hors service, fin de bionettoyage ; une admission y est refusée en le nommant.
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

void main() {
  final maintenant = DateTime.utc(2026, 12, 6, 9);
  RefusLit refus(void Function() f) {
    try {
      f();
    } on RefusLit catch (e) {
      return e;
    }
    fail('aucun refus');
  }

  test('un lit sans état est disponible : aucune admission refusée', () {
    expect(hosEtatDuLit(null).code, hosLitDisponible);
    expect(hosEtatDuLit({'etat': 'inconnu'}).code, hosLitDisponible);
    expect(hosRefusLitNonDisponible('A1 LIT1', null), isNull);
  });

  test('la sortie rend le lit à nettoyer ; l\'admission y est refusée ; la fin du bionettoyage le rend, tracée', () {
    final p = hosPatchLitANettoyer(null, 'agent', maintenant, admissionId: 'ADM1');
    expect(p['etat'], hosLitANettoyer);
    expect(p['derniereAdmissionId'], 'ADM1');
    final r = hosRefusLitNonDisponible('A1 LIT1', p)!;
    expect(r.code, 'LIT_A_NETTOYER');
    expect(r.geste, contains('bionettoyage'));
    final q = hosPatchFinBionettoyage('A1 LIT1', p, 'ESSAI Agent', maintenant);
    expect(q['etat'], hosLitDisponible);
    expect(q['nettoyePar'], 'ESSAI Agent');
    expect(q['nettoyeLe'], '2026-12-06T09:00:00.000Z');
    expect(refus(() => hosPatchFinBionettoyage('A1 LIT1', {...p, ...q}, 'x', maintenant)).code, 'LIT_PAS_A_NETTOYER');
  });

  test('hors service : motif obligatoire, refusé sur un lit occupé ; la remise en service passe par le nettoyage', () {
    expect(refus(() => hosPatchLitHorsService('A1 LIT1', null, occupe: true, motif: 'panne', agent: 'x', maintenant: maintenant)).code, 'LIT_OCCUPE');
    expect(refus(() => hosPatchLitHorsService('A1 LIT1', null, occupe: false, motif: ' ', agent: 'x', maintenant: maintenant)).code, 'MOTIF_REQUIS');
    final p = hosPatchLitHorsService('A1 LIT1', null, occupe: false, motif: 'sommier cassé', agent: 'x', maintenant: maintenant);
    expect(p['etat'], hosLitHorsService);
    expect(hosRefusLitNonDisponible('A1 LIT1', p)!.code, 'LIT_HORS_SERVICE');
    expect(hosRefusLitNonDisponible('A1 LIT1', p)!.motif, contains('sommier cassé'));
    expect(refus(() => hosPatchLitHorsService('A1 LIT1', p, occupe: false, motif: 'x', agent: 'x', maintenant: maintenant)).code, 'LIT_DEJA_HORS_SERVICE');
    // Une sortie ne change pas un lit hors service.
    expect(hosPatchLitANettoyer(p, 'x', maintenant), isEmpty);
    expect(hosPatchLitRemisEnService('A1 LIT1', p, 'x', maintenant)['etat'], hosLitANettoyer);
    expect(refus(() => hosPatchLitRemisEnService('A1 LIT1', null, 'x', maintenant)).code, 'LIT_PAS_HORS_SERVICE');
  });
}
