import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/donnees/prix_depart_poste.dart';
import 'package:sigh_poste/donnees/tarifs_poste.dart';

import 'aide_prix.dart';

/// Les prix de départ posés et validés par la Direction le 03/12/2026 (décision du décideur) : le jeu livré n'a plus ni prix provisoire, ni proposition en attente, ni prestation sans prix
/// (la pharmacie, qui se tarife par le prix d'achat, n'est pas comptée) ; un poste déjà amorcé est aligné par une migration idempotente qui ne réécrit aucune version.
Magasin neuf() => Magasin.depuisDossier(Magasin.collectionsDuJeu, 'assets/donnees/jeu');

const jour = '2026-12-03';

({int provisoires, int sansPrix, int enAttente}) compter(Magasin m) {
  final h = TarifsPoste.lire(m);
  var prov = 0, sans = 0, att = 0;
  for (final p in h.tarifs) {
    if (p['statut'] == 'archive') continue;
    if (tarCauseSansPrix(h, p, jour) != null) sans++;
    final s = h.instantane(p, jour);
    if (s != null && s.provisoire) prov++;
    if (h.versionsDe('${p['code']}').any((v) => v['statut'] == 'propose')) att++;
  }
  return (provisoires: prov, sansPrix: sans, enAttente: att);
}

void main() {
  test('le jeu livré : aucun prix provisoire, aucune proposition en attente, aucune prestation sans prix', () {
    final m = neuf();
    final c = compter(m);
    expect(c.provisoires, 0);
    expect(c.sansPrix, 0);
    expect(c.enAttente, 0);
    // La projection de lecture (actes, analyses, catalogue tarifaire) dit la même chose que le référentiel : aucun écart de parité.
    expect(TarifsPoste.parites(m, DateTime(2026, 12, 3, 12)), isEmpty);
  });

  test('les 48 analyses et les 16 examens d’imagerie portent un prix validé par la Direction, imagerie assurée = non assurée', () {
    final h = TarifsPoste.lire(neuf());
    for (var i = 1; i <= 48; i++) {
      final code = 'L${i < 10 ? '0' : ''}$i';
      final s = h.instantane(h.parCode[code]!, jour)!;
      expect(s.na, greaterThanOrEqualTo(1000), reason: code);
      expect(s.na, lessThanOrEqualTo(12000), reason: code);
      expect(s.provisoire, isFalse, reason: code);
    }
    const imagerie = [
      'IMG-RX-THO', 'IMG-RX-BAS', 'IMG-RX-RAC', 'IMG-RX-MEM', 'IMG-RX-CRA', 'IMG-RX-ASP', 'IMG-MAM-DEP', 'IMG-MAM-DIA', //
      'IMG-TDM-CER', 'IMG-TDM-THO', 'IMG-TDM-ABP', 'IMG-TDM-RAC', 'IMG-IRM-CER', 'IMG-IRM-RAC', 'IMG-IRM-GEN', 'IMG-IRM-PEL'
    ];
    for (final code in imagerie) {
      final s = h.instantane(h.parCode[code]!, jour)!;
      expect(s.na, isNotNull, reason: code);
      expect(s.pa, s.na, reason: code);
      expect(s.provisoire, isFalse, reason: code);
      expect(s.vrs['decidePar'], 'Direction', reason: code);
      expect(s.vrs['motif'], contains('Prix de départ posé et validé par la Direction le 03/12/2026, modifiable'), reason: code);
    }
  });

  test('migration d’un poste déjà amorcé : décisions, marquages levés, versions ajoutées ; rejouée, elle ne fait rien ; une version retouchée n’est pas touchée', () {
    final m = neuf();
    final versions = m.collection(tarCollectionVersions);
    final jeu = m.jeuDOrigine(tarCollectionVersions);
    // L'état d'AVANT : v2 des analyses « propose », v1 « provisoire », pas de v2 d'imagerie.
    final avant = versionsAvantPrixDepart(jeu);
    // Une proposition que la clinique a déjà REFUSÉE (L02) reste refusée.
    for (final x in avant) {
      if (x['id'] == 'L02@a-dater@2') {
        x
          ..['statut'] = 'refuse'
          ..['decidePar'] = 'Autre';
      }
    }
    versions.remplacerContenu(avant);
    expect(compter(m).provisoires, greaterThan(0));
    final n = PrixDepartPoste.aligner(m, horloge: () => DateTime(2026, 12, 3, 12));
    expect(n, greaterThan(100));
    final c = compter(m);
    expect(c.provisoires, 0);
    expect(c.enAttente, 0); // L02 : refusée par la clinique, elle reste refusée et n'est pas « en attente »
    final l02 = versions.parId('L02@a-dater@2')!;
    expect(l02['statut'], 'refuse');
    expect(l02['decidePar'], 'Autre');
    expect(versions.parId('L01@a-dater@2')!['statut'], 'valide');
    expect(versions.parId('L01@a-dater@2')!['dateEffet'], jour);
    expect(versions.parId('IMG-RX-THO@$jour@2'), isNotNull);
    // Idempotence.
    expect(PrixDepartPoste.aligner(m, horloge: () => DateTime(2026, 12, 3, 12)), 0);
  });
}
