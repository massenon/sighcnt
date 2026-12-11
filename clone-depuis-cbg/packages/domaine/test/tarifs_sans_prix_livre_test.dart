// CONTRÔLE : le jeu livré ne porte aucun prix MUET (voir le groupe ci-dessous, adapté le 02/12/2026 au jeu de la Clinique Nassiera Too), et la validation en lot des prix provisoires.
import 'dart:convert';
import 'dart:io';

import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

List<Map<String, Object?>> lire(String nom) {
  final f = File('../../apps/poste/assets/donnees/jeu/$nom.json');
  return [for (final x in jsonDecode(f.readAsStringSync()) as List) (x as Map).cast<String, Object?>()];
}

void main() {
  // 02/12/2026 (clone CNT) : la décision « le poste démarre SANS prix » (21/11/2026) est celle de la clinique d'origine de ce dépôt. Le jeu livré de la Clinique Nassiera Too
  // porte au contraire SA grille de prix (versions de prix migrées, prix de référentiel « à valider » ou marqués provisoires). Le contrôle garde son sens : aucun prix n'est
  // livré SANS le dire (prix d'attente marqués provisoires ou à valider, versions d'une origine nommée), et aucune valorisation de sage-femme n'est livrée.
  group('le jeu livré porte la grille de prix de la clinique, jamais un prix muet', () {
    test('prix de départ (03/12/2026) : aucune version provisoire ni en attente, chaque prix validé par la Direction porte son motif', () {
      final v = lire('versionsTarif');
      expect(v.where((x) => x['provisoire'] == true), isEmpty);
      expect(v.where((x) => x['statut'] == 'propose'), isEmpty);
      final departs = v.where((x) => x['decideLe'] == '2026-12-03');
      expect(departs.length, 39 + 16, reason: '39 versions de la grille des analyses validées, 16 examens d’imagerie posés');
      for (final x in departs) {
        expect(x['decidePar'], 'Direction', reason: '${x['id']}');
        expect('${x['motif']}', contains('Prix de départ posé et validé par la Direction le 03/12/2026, modifiable'), reason: '${x['id']}');
      }
    });

    test('versions de prix : une origine nommée, un statut, des montants entiers ; aucune valorisation', () {
      final v = lire('versionsTarif');
      expect(v, isNotEmpty, reason: 'la grille de la clinique est livrée sous forme de versions de prix');
      for (final x in v) {
        expect(x['code'], isNotNull, reason: '${x['id']}');
        expect(x['origine'], isIn(['migration', 'semence-grille', 'proposition']), reason: '${x['id']} : origine nommée');
        expect(x['statut'], isIn(['valide', 'propose']), reason: '${x['id']}');
        expect(x['prixNonAssure'], isA<num>(), reason: '${x['id']}');
      }
      expect(lire('valorisationsSage'), isEmpty);
    });

    for (final nom in ['actes', 'analyses', 'catalogueTarifs', 'tarifs']) {
      test('$nom : le référentiel est livré, un prix de référentiel est toujours marqué (provisoire, à valider ou version nommée)', () {
        final fiches = lire(nom);
        expect(fiches, isNotEmpty, reason: 'les codes, libellés, familles et secteurs sont livrés');
        for (final f in fiches) {
          expect(f['code'], isNotNull, reason: '$nom ${f['id']}');
          expect('${f['source'] ?? ''}'.toLowerCase().contains('hérité'), isFalse, reason: '$nom ${f['code']} : source héritée');
          if (nom == 'analyses') {
            // 03/12/2026 : la grille des analyses est VALIDÉE par la Direction (prix de départ posé et validé, modifiable) : plus de valeur d'attente.
            expect(f['tarifProvisoire'], false, reason: '$nom ${f['code']} : le prix d’analyse livré est validé par la Direction (03/12/2026)');
          }
          if (nom == 'catalogueTarifs') {
            expect(f.containsKey('prixAValider'), isTrue, reason: '$nom ${f['code']} : un prix de catalogue livré est dit à valider');
          }
        }
      });
    }

    test('les analyses du référentiel statique portent un prix validé (03/12/2026) ; les types de chambre un tarif', () {
      final ref = jsonDecode(File('../../apps/poste/assets/donnees/jeu/referentiels.json').readAsStringSync()) as Map;
      for (final f in (ref['analyses'] as List).cast<Map>()) {
        expect(f['tarifProvisoire'], false, reason: 'referentiels.analyses ${f['id']} : prix validé par la Direction le 03/12/2026');
      }
      expect((ref['typesChambre'] as List).cast<Map>().every((f) => f.containsKey('tarif')), isTrue);
    });

    test('les prestations gardent leur référentiel (codes, familles, couverture)', () {
      final t = lire('tarifs');
      expect(t.every((x) => x['code'] != null && x['libelle'] != null && x['famille'] != null), isTrue);
      expect(t.any((x) => x.containsKey('assurable')), isTrue);
    });
  });

  group('« Valider les prix provisoires » (lot)', () {
    FicheTarif prest(String code, {String? secteur}) => {'id': code, 'code': code, 'libelle': 'Prestation $code', 'famille': 'ACTE', 'statut': 'actif', if (secteur != null) 'secteur': secteur};
    FicheTarif ver(String code, {bool provisoire = true, String statut = 'valide'}) =>
        {'id': '$code@1', 'code': code, 'version': 1, 'prixNonAssure': 5000, 'prixAssure': 3000, 'etatAssure': 'montant', 'origine': 'import', 'statut': statut, 'provisoire': provisoire};

    test('tarPrixProvisoires : seuls les prix en vigueur marqués provisoires, jamais une prestation sans prix', () {
      final h = ReferentielTarifs([prest('A', secteur: 'Médecine générale'), prest('B'), prest('C'), prest('D')], [ver('A'), ver('B', provisoire: false), ver('D', statut: 'propose')]);
      final l = tarPrixProvisoires(h, '2026-11-21');
      expect([for (final p in l) p.code], ['A']);
      expect(l.single.prixNonAssure, 5000);
      expect(l.single.secteur, 'Médecine générale');
    });

    test('le geste « décider un prix » est exigé, puis le motif, puis une sélection', () {
      RefusTarif? jamais(String c, String s, String m) => fail('rien ne doit s\'écrire');
      var r = tarValiderProvisoiresEnLot(peutDecider: false, codes: ['A'], motif: 'm', secteurDe: (_) => 'S', valider: jamais);
      expect(r.refus!.code, 'VALIDATION_RESERVEE');
      r = tarValiderProvisoiresEnLot(peutDecider: true, codes: ['A'], motif: '  ', secteurDe: (_) => 'S', valider: jamais);
      expect(r.refus!.code, 'MOTIF_REQUIS');
      r = tarValiderProvisoiresEnLot(peutDecider: true, codes: [], motif: 'm', secteurDe: (_) => 'S', valider: jamais);
      expect(r.refus!.code, 'LOT_VIDE');
    });

    test('un refus par ligne, nommé, sans arrêter les autres ; le secteur manquant est exigé', () {
      final vues = <String>[];
      final r = tarValiderProvisoiresEnLot(
        peutDecider: true,
        codes: ['A', 'B', 'C', 'D'],
        motif: 'Grille reçue',
        secteurSaisi: '',
        secteurDe: (c) => c == 'C' ? '' : 'Médecine générale',
        valider: (c, s, m) {
          vues.add('$c/$s/$m');
          return c == 'B' ? const RefusTarif('USAGE', 'Une pièce utilise ce prix.', 'Proposer un changement.') : null;
        },
      );
      final b = r.valeur!;
      expect([for (final x in b.valides) x['code']], ['A', 'D']);
      expect([for (final x in b.refuses) '${x['code']}:${x['refus']}'], ['B:USAGE', 'C:SECTEUR_REQUIS']);
      expect(vues, ['A/Médecine générale/Grille reçue', 'B/Médecine générale/Grille reçue', 'D/Médecine générale/Grille reçue'], reason: 'C n\'atteint jamais le moteur sans secteur');
    });

    test('le secteur saisi vaut pour les lignes qui n\'en ont pas', () {
      final vues = <String>[];
      final r = tarValiderProvisoiresEnLot(peutDecider: true, codes: ['C'], motif: 'm', secteurSaisi: 'Laboratoire', secteurDe: (_) => '', valider: (c, s, m) {
        vues.add(s);
        return null;
      });
      expect(r.valeur!.valides.length, 1);
      expect(vues, ['Laboratoire']);
    });
  });
}
