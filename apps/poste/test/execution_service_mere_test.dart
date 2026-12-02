import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart' as d;
import 'package:sigh_poste/donnees/demandes_validation_poste.dart';
import 'package:sigh_poste/donnees/execution_service_poste.dart';
import 'package:sigh_poste/donnees/magasin.dart';

/// Parité CBG : « Fait » et « Administrer » déposés depuis le téléphone d'un soignant (collection `demandesValidation`, genres `service_*`). La mère les contrôle encore, les applique par les gestes
/// existants (feuille de soins, administrations), sous le nom de l'agent, dans le service fixé à l'appairage, et écrit le verdict sur la MÊME demande (qui revient au téléphone).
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
  group('« Fait » et « Administrer » côté mère', () {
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

    Fiche depot(String genre, String cible, {String role = 'infirmier', String service = '', String auteur = 'Awa K.'}) {
      final f = d.mobComposerDepotService(
              genre: genre, cible: cible, libelle: 'x', patientCode: 'CNT/1/26', auteur: auteur, role: role, maintenant: aujourdhui.toUtc(), peutExecuter: true, nouvelId: 'VDP-1')
          .fiche!;
      return d.mobDepotServiceNormaliser(f, fonctionAppairee: role, service: service.isEmpty ? svcA : service);
    }

    d.DroitsGestes gestes([List<Map<String, Object?>> fiches = const []]) => d.DroitsGestes(fiches: fiches);

    test('« Fait » : appliqué sous le nom de l\'agent ; rejoué, sans effet ; l\'ordre d\'un autre service : HORS_SERVICE', () {
      final m = hopital();
      final r = ExecutionServicePoste.appliquer(m, depot(d.mobGenreServiceFait, 'T1'), gestes: gestes(), maintenant: aujourdhui);
      expect(r.etat, d.valDepotAppliquee, reason: '${r.code} ${r.motif}');
      final t = m.collection('taches').parId('T1')!;
      expect((t['statut'], t['faitPar']), ('fait', 'Awa K.'));
      expect(m.collection('ordonnances').parId('O1')!['actesFaitsPar'], 'Awa K.');
      expect(ExecutionServicePoste.appliquer(m, depot(d.mobGenreServiceFait, 'T1'), gestes: gestes(), maintenant: aujourdhui).etat, d.valDepotSansEffet);
      final hors = ExecutionServicePoste.appliquer(m, depot(d.mobGenreServiceFait, 'T2'), gestes: gestes(), maintenant: aujourdhui);
      expect((hors.etat, hors.code), (d.valDepotRefusee, 'HORS_SERVICE'));
      expect(m.collection('taches').parId('T2')!['statut'], 'en_attente', reason: 'rien n\'est écrit');
      expect(ExecutionServicePoste.appliquer(m, depot(d.mobGenreServiceFait, 'T9'), gestes: gestes(), maintenant: aujourdhui).code, 'SOIN_INTROUVABLE');
    });

    test('« Administrer » : passage 2 dû à l\'hospitalisation, attribué à l\'infirmier nommé ; exécutant inconnu et geste retiré : refus nommés', () {
      final m = hopital();
      final inconnu = ExecutionServicePoste.appliquer(m, depot(d.mobGenreServiceAdministrer, 'PR1|0', auteur: 'Inconnu Z.'), gestes: gestes(), maintenant: aujourdhui);
      expect(inconnu.code, 'EXECUTANT_INCONNU');
      final retire = ExecutionServicePoste.appliquer(m, depot(d.mobGenreServiceAdministrer, 'PR1|0'),
          gestes: gestes([
            {'id': 'R', 'role': 'infirmier', 'statut': 'actif', 'droitsGestes': {d.gesteExecuterServiceMobile: false}}
          ]),
          maintenant: aujourdhui);
      expect(retire.code, 'EXECUTION_RESERVEE');
      expect(m.collection('administrations').actives, hasLength(1), reason: 'rien n\'est écrit sur un refus');
      final ok = ExecutionServicePoste.appliquer(m, depot(d.mobGenreServiceAdministrer, 'PR1|0'), gestes: gestes(), maintenant: aujourdhui);
      expect(ok.etat, d.valDepotAppliquee, reason: '${ok.code} ${ok.motif}');
      final adm = m.collection('administrations').actives;
      expect(adm, hasLength(2));
      final nouvelle = adm.firstWhere((a) => a['id'] != 'AD0');
      expect(nouvelle['prescriptionId'], 'PR1');
      expect(nouvelle['secteur'], 'hospitalisation');
    });

    test('téléphone ATTRIBUÉ (24/11/2026) : l\'exécutant est le soignant du compte attribué, le nom saisi ne compte plus ; sans rattachement : AGENT_NON_RATTACHE, jamais EXECUTANT_INCONNU', () {
      final m = hopital();
      m.collection('personnel').ajouterSansJournal({'id': 'PER-INF', 'statut': 'actif', 'nomComplet': 'Awa K.'});
      m.collection('soignants').mettreAJour('S1', {'personnelId': 'PER-INF'});
      m.collection('utilisateurs').ajouterSansJournal({'id': 'USR-INF', 'identifiant': 'awa.k', 'nomComplet': 'Awa K.', 'role': 'infirmier', 'statut': 'actif', 'employeId': 'PER-INF'});
      m.collection('utilisateurs').ajouterSansJournal({'id': 'USR-SANS', 'identifiant': 'sans', 'nomComplet': 'Sans Dossier', 'role': 'infirmier', 'statut': 'actif'});
      Fiche attribue(String compte) => {...depot(d.mobGenreServiceAdministrer, 'PR1|0', auteur: 'Nom saisi au hasard'), d.mobChampUtilisateurAppareil: compte};
      final sans = ExecutionServicePoste.appliquer(m, attribue('USR-SANS'), gestes: gestes(), maintenant: aujourdhui);
      expect(sans.code, 'AGENT_NON_RATTACHE');
      final ok = ExecutionServicePoste.appliquer(m, attribue('USR-INF'), gestes: gestes(), maintenant: aujourdhui);
      expect(ok.etat, d.valDepotAppliquee, reason: '${ok.code} ${ok.motif}');
      final nouvelle = m.collection('administrations').actives.firstWhere((a) => a['id'] != 'AD0');
      expect(nouvelle['executantId'], 'S1');
      final fait = ExecutionServicePoste.appliquer(m, {...depot(d.mobGenreServiceFait, 'T1', auteur: 'Nom saisi au hasard'), d.mobChampUtilisateurAppareil: 'USR-INF'}, gestes: gestes(), maintenant: aujourdhui);
      expect(fait.etat, d.valDepotAppliquee);
      expect(m.collection('taches').parId('T1')!['faitPar'], 'Awa K.', reason: 'le geste est fait au nom de l\'utilisateur attribué');
    });

    test('le dépôt d\'un téléphone d\'un autre service est refusé : HORS_SERVICE (cloisonnement RG-13)', () {
      final m = hopital();
      final r = ExecutionServicePoste.appliquer(m, depot(d.mobGenreServiceAdministrer, 'PR1|0', service: svcB), gestes: gestes(), maintenant: aujourdhui);
      expect((r.etat, r.code), (d.valDepotRefusee, 'HORS_SERVICE'));
    });

    test('la mère applique le dépôt et écrit le verdict sur la MÊME fiche (qui revient au téléphone)', () {
      final m = hopital();
      final f = depot(d.mobGenreServiceFait, 'T1');
      m.collection('demandesValidation').inserer({...f, 'statut': 'actif'}, prefixe: 'VDP');
      final n = DemandesValidationPoste(m, libelles: const {}).appliquer();
      expect(n, 1);
      final v = m.collection('demandesValidation').toutes.single;
      expect(v['etat'], d.valDepotAppliquee);
      expect(v['traitePar'], isNotEmpty);
      expect(m.collection('taches').parId('T1')!['statut'], 'fait');
      // Un refus s'écrit nommé sur la fiche.
      final g = depot(d.mobGenreServiceFait, 'T2');
      m.collection('demandesValidation').inserer({...g, 'id': 'VDP-2', 'statut': 'actif'}, prefixe: 'VDP');
      DemandesValidationPoste(m, libelles: const {}).appliquer();
      final refuse = m.collection('demandesValidation').toutes.firstWhere((x) => x['cible'] == 'T2');
      expect((refuse['etat'], refuse['resultatCode']), (d.valDepotRefusee, 'HORS_SERVICE'));
      expect(refuse['resultatGeste'], isNotEmpty);
    });
  });
}
