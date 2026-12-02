// « MON SERVICE » côté poste mère (parité CBG, 29/11/2026) : la vue est établie PAR SERVICE (chaque service ne contient que ses patients, RG-13), le délai de péremption d'une constante est le
// réglage de clinique, et la remise à la mère se fait par `passer`. Les gestes « Fait » et « Administrer » appliqués par la mère ne sont PAS portés (voir `ExtensionsService.peutDeposerService`).
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart' as d;
import 'package:sigh_poste/core/service_parametres.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/sync/service_mon_service_mere.dart';

final aujourdhui = DateTime(2026, 11, 23, 10);
final svcA = d.hosServicesDeSoins().first;
final svcB = d.hosServicesDeSoins().firstWhere((s) => s != svcA);
final chA = d.hosChambres.firstWhere((c) => c.aile == svcA);
final chB = d.hosChambres.firstWhere((c) => c.aile == svcB);

Magasin magasin([Map<String, List<Fiche>> plus = const {}]) {
  final m = Magasin({
    'audit': const <Fiche>[],
    for (final e in plus.entries) e.key: [for (final f in e.value) {...f}],
  }, 'POSTE');
  m.horloge = () => aujourdhui;
  return m;
}

void main() {
  group('« Mon service » côté mère', () {
    Magasin hopital() => magasin({
          'admissions': [
            {'id': 'ADM1', 'statut': 'en_cours', 'lit': '${chA.code} LIT1', 'chambre': chA.code, 'patientId': 'P1', 'patient': 'Patient A', 'patientCode': 'CNT/1/26'},
            {'id': 'ADM2', 'statut': 'en_cours', 'lit': '${chB.code} LIT1', 'chambre': chB.code, 'patientId': 'P2', 'patient': 'Patient B', 'patientCode': 'CNT/2/26'},
          ],
          'constantes': [
            {'id': 'K1', 'statut': 'actif', 'patientId': 'P1', 'dateHeure': '2026-11-23T04:00', 'temperature': 37.5},
          ],
          'taches': [
            {'id': 'T1', 'statut': 'en_attente', 'type': 'acte', 'patientId': 'P1', 'libelle': 'Perfusion', 'detail': 'Perfusion de 500 ml', 'date': '2026-11-23', 'ordonnanceId': 'O1'},
            {'id': 'T2', 'statut': 'en_attente', 'type': 'acte', 'patientId': 'P2', 'libelle': 'Pansement', 'detail': 'Pansement', 'date': '2026-11-23'},
          ],
          'ordonnances': [
            {'id': 'O1', 'statut': 'actif'}
          ],
          'prescriptions': [
            {
              'id': 'PR1',
              'reference': 'PRS-1',
              'statut': 'en_cours',
              'patientId': 'P1',
              'modalite': 'hospitalier',
              'statutPaiement': 'payee',
              'lignes': [
                {'libelle': 'Paracétamol', 'nbAdministrations': 3}
              ]
            },
          ],
          'administrations': [
            {'id': 'AD0', 'statut': 'actif', 'prescriptionId': 'PR1', 'ligneIndex': 0, 'secteur': 'salle_soins'}
          ],
          'soignants': [
            {'id': 'S1', 'statut': 'actif', 'nomComplet': 'Awa K.', 'poste': 'Infirmier', 'execute': true, 'secteurs': ['hospitalisation']}
          ],
        });

    test('la vue est établie PAR SERVICE : chaque service ne contient que ses patients ; le délai de péremption est le réglage (défaut 4 h)', () {
      final m = hopital();
      final s = ServiceMonServiceMere(magasin: m, envoyer: (_) async {}, maintenant: () => aujourdhui).composer();
      expect(d.mobValiderMonService(s[svcA]), isEmpty);
      expect(d.mobValiderMonService(s[svcB]), isEmpty);
      final a = jsonEncode(s[svcA]), b = jsonEncode(s[svcB]);
      expect(a, contains('Patient A'));
      expect(a, isNot(contains('Patient B')));
      expect(b, contains('Patient B'));
      expect(b, isNot(contains('Patient A')));
      expect((s[svcA] as Map)['perimee_heures'], 4);
      expect(a, contains('CONSTANTE_PERIMEE'), reason: 'relevée à 04:00, il est 10:00 : plus de 4 h');
    });

    test('un réglage de clinique daté change le délai : 24 h, la constante n\'est plus périmée', () {
      final m = hopital();
      final p = serviceParametres(m, auteur: () => 'Poste mère', horloge: () => aujourdhui)..semerDefauts();
      final r = p.regler(d.cleConstantePerimeeHeures, 24, '2026-11-01', motif: 'Décision de la Direction');
      expect(r.ok, isTrue, reason: '${r.refus}');
      final s = ServiceMonServiceMere(magasin: m, envoyer: (_) async {}, maintenant: () => aujourdhui).composer();
      expect(d.mobValiderMonService(s[svcA]), isEmpty);
      expect((s[svcA] as Map)['perimee_heures'], 24);
      expect(jsonEncode(s[svcA]), isNot(contains('CONSTANTE_PERIMEE')), reason: 'relevée il y a 6 h, délai réglé à 24 h');
    });

    test('passer remet les vues à la mère', () async {
      final recues = <Map<String, Object?>>[];
      await ServiceMonServiceMere(magasin: hopital(), envoyer: (x) async => recues.add(x), maintenant: () => aujourdhui).passer();
      expect(recues.single.keys, containsAll([svcA, svcB]));
    });
  });
}
