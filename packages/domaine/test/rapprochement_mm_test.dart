// Rejoue `test/vecteurs/rapprochement_mm.json` (prototype_html/build/vecteurs-rapprochement-mm.js : le moteur RÉEL SIGH.rapprochementMM de la maquette piloté dans Chrome, horloge d'extraction au 30/10/2026
// midi) sur les règles du lot PAIE-V2 (point 12) : le contrôle d'un pointage (relevé saisi à la main, référence égale, écart nommé et motivé, jamais repointé), la séquence de versions signées,
// la lecture filtrée par opérateur, période, référence et état, les totaux par opérateur, et le rejeu de la mère.
//
// Mutations rouges (voir le compte rendu du lot) : écart sans motif accepté, référence différente acceptée, rapproché repointé, pointage réécrit, droit ignoré.
import 'dart:convert';
import 'dart:io';

import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

typedef M = Map<String, Object?>;
M obj(Object? o) => (o as Map).cast<String, Object?>();
List<M> liste(Object? o) => [for (final x in (o as List)) obj(x)];

void main() {
  final v = obj(jsonDecode(File('test/vecteurs/rapprochement_mm.json').readAsStringSync()));
  final versements = liste(v['versements']);
  final pointages = liste(v['pointages']);

  test('le geste est un droit de la fiche RBAC (jamais un nom de rôle) et la collection est celle du lot', () {
    expect(gesteRapprocherMobileMoney, v['geste']);
    expect(collectionPointagesMobileMoney, 'pointagesMobileMoney');
  });

  test('le pointage voyage (gestion synchronisée, famille A) et ne va JAMAIS vers un téléphone (RG-13) ; l’identité est celle du CONTENU (pièce, opérateur, référence, version)', () {
    expect(collectionsGestionSynchronisees, contains('pointagesMobileMoney'));
    expect(collectionsGestionJamaisMobile, contains('pointagesMobileMoney'));
    M p(Object? version, {String ref = 'MM-1'}) => {'factureNumero': 'F1', 'operateur': 'mtn', 'referenceTransaction': ref, 'version': version};
    expect(identiteSyncGestion('pointagesMobileMoney', p(1)), startsWith('PMM-'));
    expect(identiteSyncGestion('pointagesMobileMoney', p(1)), identiteSyncGestion('pointagesMobileMoney', p(1)));
    expect(identiteSyncGestion('pointagesMobileMoney', p(1)), isNot(identiteSyncGestion('pointagesMobileMoney', p(2))));
    expect(identiteSyncGestion('pointagesMobileMoney', p(1)), isNot(identiteSyncGestion('pointagesMobileMoney', p(1, ref: 'MM-2'))));
    expect(identiteSyncGestion('pointagesMobileMoney', {'operateur': 'mtn'}), isNull);
  });

  group('le contrôle d’un pointage : refus nommés (code, motif, geste)', () {
    for (final c in liste(v['controle'])) {
      test('${c['nom']}', () {
        final r = refusPointageMobileMoney(c['versement'] == null ? null : obj(c['versement']), liste(c['existants']), obj(c['saisie']), '${c['jour']}');
        final s = c['sortie'] == null ? null : obj(c['sortie']);
        expect(r?.code, s?['code']);
        expect(r?.motif, s?['motif']);
        expect(r?.geste, s?['geste']);
        if (s != null && s['ecart'] != null) expect(r!.reste, (s['ecart']! as num).toDouble());
      });
    }
  });

  group('la séquence de pointages : versions signées, état du versement', () {
    // On rejoue sur l'état d'avant chaque étape reconstitué des pointages posés (fiches versionnées de la maquette).
    final posees = <M>[];
    for (final e in liste(v['sequence'])) {
      test('${e['nom']}', () {
        final s = obj(e['sortie']);
        final vers = versements.firstWhere((x) => x['id'] == e['versementId']);
        final ex = pointagesDuVersement(posees, e['versementId']);
        final saisie = obj(e['saisie']);
        if (e['droit'] != true) {
          expect(s['code'], 'RAPPROCHEMENT_RESERVE', reason: 'le droit est celui de la fiche RBAC du rôle ${e['role']}');
          return;
        }
        final r = refusPointageMobileMoney(vers, ex, saisie, '${v['aujourdhui']}');
        if (s['ok'] != true) {
          expect(r?.code, s['code']);
        } else {
          expect(r, isNull);
          final f = fichePointage(vers, ex, saisie, signePar: 'Acteur', signeRole: '${e['role']}', signeLe: '2026-10-30T12:00:00.000Z');
          expect(f['etat'], s['etat']);
          expect(f['ecart'], (s['ecart']! as num).toDouble());
          expect(f['version'], s['version']);
          posees.add({...f, 'id': 'P${posees.length}', 'statut': 'actif'});
        }
        final etat = etatRapprochement(posees, e['versementId']);
        expect([etat['code'], etat['version']], [e['etatApres'], e['versionApres']]);
      });
    }
    test('les versions posées sont celles de la maquette (écart, état, version, motif, signature)', () {
      final mem = liste(v['versions']);
      expect(posees.length, mem.length);
      for (var i = 0; i < mem.length; i++) {
        for (final k in ['versementId', 'etat', 'version', 'releveMontant', 'ecart', 'releveReference', 'motif']) {
          expect(posees[i][k], mem[i][k] is num ? (mem[i][k]! as num).toDouble() : mem[i][k], reason: '$k de la version $i');
        }
        expect('${mem[i]['signePar']}', isNotEmpty);
        expect('${mem[i]['signeLe']}', isNotEmpty);
      }
    });
  });

  group('la lecture filtrée et les totaux par opérateur', () {
    for (final l in liste(v['lectures'])) {
      test('${jsonEncode(l['filtre'])}', () {
        final r = versementsMobileMoney(versements, pointages, obj(l['filtre']));
        final attendu = [for (final x in (l['lignes']! as List)) '${(x as List)[0]}:${x[1]}'];
        expect([for (final x in r) '${x.versement['referenceTransaction']}:${x.etat['code']}'].toSet(), attendu.toSet());
        expect(r.length, attendu.length);
      });
    }
    test('totaux par opérateur', () {
      final t = totauxMobileMoneyParOperateur(versementsMobileMoney(versements, pointages));
      final a = liste(v['totaux']);
      expect(t.length, a.length);
      for (var i = 0; i < a.length; i++) {
        for (final k in ['operateur', 'libelle', 'nb', 'rapproches', 'ecarts', 'aRapprocher']) {
          expect(t[i][k], a[i][k], reason: k);
        }
        expect(t[i]['montant'], (a[i]['montant']! as num).toDouble());
      }
    });
  });

  group('le rejeu de la mère : un pointage mal formé arrivé d’un autre poste est refusé, nommé', () {
    final vers = versements.firstWhere((x) => x['referenceTransaction'] == 'MTN-C1');
    M bon() => fichePointage(vers, const [], {'releveMontant': 4000, 'releveReference': 'MTN-C1', 'releveDate': '2026-10-30'}, signePar: 'X', signeRole: 'comptable', signeLe: '2026-10-30T10:00:00Z');
    test('un pointage bien formé se rejoue', () {
      expect(refusRejeuPointage(vers, const [], bon(), '2026-10-30'), isNull);
    });
    test('version non suivante, écart ou état incohérents, non signé', () {
      expect(refusRejeuPointage(vers, const [], {...bon(), 'version': 3}, '2026-10-30')?.code, 'POINTAGE_VERSION_INCOHERENTE');
      expect(refusRejeuPointage(vers, const [], {...bon(), 'ecart': 100}, '2026-10-30')?.code, 'POINTAGE_ECART_INCOHERENT');
      expect(refusRejeuPointage(vers, const [], {...bon(), 'etat': 'ecart'}, '2026-10-30')?.code, 'POINTAGE_ECART_INCOHERENT');
      expect(refusRejeuPointage(vers, const [], {...bon()}..remove('signePar'), '2026-10-30')?.code, 'POINTAGE_NON_SIGNE');
    });
    test('versement inconnu, déjà rapproché, écart sans motif', () {
      expect(refusRejeuPointage(null, const [], bon(), '2026-10-30')?.code, 'RAPPROCHEMENT_VERSEMENT_INCONNU');
      expect(refusRejeuPointage(vers, [bon()], {...bon(), 'version': 2}, '2026-10-30')?.code, 'RAPPROCHEMENT_DEJA_RAPPROCHE');
      expect(refusRejeuPointage(vers, const [], {...bon(), 'releveMontant': 3000, 'ecart': -1000, 'etat': 'ecart'}, '2026-10-30')?.code, 'RAPPROCHEMENT_ECART_SANS_MOTIF');
    });
  });
}
