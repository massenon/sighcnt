// LES ENVOIS AUTOMATIQUES DE SMS (lot SMS-R, ADR-0008) : les règles pures rejouées sur les vecteurs tirés de la maquette (`build/vecteurs-sms-auto.js`), plus ce que les vecteurs ne disent pas :
// les défauts semés, la famille réservée à la mère, les bornes du réglage, le numéro E.164, les heures calmes.
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

import 'aide_vecteurs.dart';

ReglageSmsAuto _reglage(Map<String, Object?> j) => ReglageSmsAuto(
      rappelHeure: j['rappelHeure'] as int?,
      rappelHeureMatin: j['rappelHeureMatin'] as int?,
      rappelJoursAvant: j['rappelJoursAvant'] as int,
      anniversaireHeure: j['anniversaireHeure'] as int,
      calmeDebut: j['calmeDebut'] as int?,
      calmeFin: j['calmeFin'] as int?,
      horizonJours: j['horizonJours'] as int,
      toleranceMinutes: j['toleranceMinutes'] as int,
      modeleRappel: j['modeleRappel'] as String,
      modeleRappelMatin: j['modeleRappelMatin'] as String,
      modeleAnniversairePatient: j['modeleAnniversairePatient'] as String,
      modeleAnniversairePersonnel: j['modeleAnniversairePersonnel'] as String,
    );

List<Map<String, Object?>> _fiches(Object? l) => [for (final x in liste(l)) (x as Map).cast<String, Object?>()];

/// ÉCART DÉCLARÉ (E5201, parité CBG, 29/11/2026) : la maquette présume qu'un dossier SANS le champ a consenti ; le domaine ne le présume plus (« non renseigné » = aucun SMS automatique). Les vecteurs
/// de la maquette rejouent donc les dossiers sans champ comme CONSENTANTS explicites : la règle de calcul (heures, plafonds, textes) est celle de la maquette, le consentement est posé à part
/// (voir le groupe « consentement à TROIS états »).
List<Map<String, Object?>> _patientsConsentants(Object? l) => [for (final p in _fiches(l)) p.containsKey('consentementSms') ? p : {...p, 'consentementSms': true}];

void main() {
  final cas = liste(lireVecteurs('sms_auto')['cas']);

  group('vecteurs de la maquette (${cas.length} cas)', () {
    for (final c in cas) {
      final e = (c['entree'] as Map).cast<String, Object?>();
      test('${c['op']} : ${c['nom']}', () {
        if (c['op'] == 'planifier') {
          final plan = smsPlanifier(
            maintenant: DateTime.parse('${e['maintenant']}:00'),
            reglage: _reglage((e['reglage'] as Map).cast<String, Object?>()),
            consultations: _fiches(e['consultations']),
            patients: _patientsConsentants(e['patients']),
            deces: _fiches(e['deces']),
            employes: _fiches(e['employes']),
            clinique: '${e['clinique']}',
            telephone: '${e['telephone']}',
            dejaDeposes: {for (final k in (e['dejaDeposes'] as List? ?? const [])) '$k'},
          );
          memes({'envois': [for (final x in plan.envois) x.toJson()], 'ecartes': [for (final x in plan.ecartes) x.toJson()]}, c['attendu'], 'plan');
        } else {
          final r = smsVerifierModele('${e['modele']}');
          final att = (c['attendu'] as Map?)?.cast<String, Object?>();
          expect(r?.code, att?['code'], reason: '${c['nom']}');
        }
      });
    }
  });

  group('défauts semés et réglage', () {
    test('les défauts : vœux à 9 h et rappel la veille validés (AQ 27 et 28), les HEURES du rappel et des heures calmes VIDES (lot R49, BL point 4 : 18 h, 7 h et 21 h à 7 h remplacés)', () {
      const r = ReglageSmsAuto();
      expect([r.rappelJoursAvant, r.anniversaireHeure], [1, 9]);
      expect([r.rappelHeure, r.rappelHeureMatin, r.calmeDebut, r.calmeFin], [null, null, null, null], reason: 'vide = aucune restriction d\'heure, jamais un faux 18 h');
      expect(r.actif, isFalse, reason: 'désactivés par défaut : proposition à valider');
      expect(smsVerifierReglage(r), isNull, reason: 'les modèles par défaut sont valides');
    });

    test('la famille sms est déclarée, réservée à la mère, jamais vers un téléphone', () {
      final defs = definitionsParametres.where((d) => d.famille == smsFamille).toList();
      expect(defs.length, 13, reason: 'les onze du lot, plus l\'heure et le modèle du rappel du matin (Direction, 16/11/2026)');
      for (final d in defs) {
        expect(d.mobile, isFalse);
        expect(definitionDeParametre(d.cle), isNotNull);
      }
      expect(parFamillesJamaisMobile, contains('sms'));
      expect(parFamillesReglageDedie, contains('sms'));
      for (final cle in [smsCleRappelHeure, smsCleRappelHeureMatin, smsCleCalmeDebut, smsCleCalmeFin]) {
        expect(definitionDeParametre(cle)!.defaut, smsHeureVide, reason: '$cle : semé VIDE');
        expect(definitionDeParametre(cle)!.defaut, '');
      }
      expect(definitionDeParametre(smsCleAnniversaireHeure)!.defaut, 9);
    });

    test('les bornes du réglage sont refusées en les nommant', () {
      expect(smsVerifierReglage(const ReglageSmsAuto(rappelHeure: 24))?.code, 'HEURE_HORS_BORNES');
      expect(smsVerifierReglage(const ReglageSmsAuto(rappelHeure: 0, rappelHeureMatin: 23, calmeDebut: 0, calmeFin: 23)), isNull, reason: 'les bornes 0 et 23 sont permises');
      expect(smsVerifierReglage(const ReglageSmsAuto(calmeDebut: 21))?.code, 'HEURES_CALMES_INCOMPLETES', reason: 'lot R49 : les heures calmes se règlent par paire');
      expect(smsVerifierReglage(const ReglageSmsAuto(calmeFin: 7))?.code, 'HEURES_CALMES_INCOMPLETES');
      expect(smsVerifierReglage(const ReglageSmsAuto(calmeDebut: 25, calmeFin: 7))?.code, 'HEURE_HORS_BORNES');
      expect(smsVerifierReglage(const ReglageSmsAuto(rappelJoursAvant: 8))?.code, 'JOURS_HORS_BORNES');
      expect(smsVerifierReglage(const ReglageSmsAuto(rappelHeureMatin: 24))?.code, 'HEURE_HORS_BORNES');
      expect(smsVerifierReglage(const ReglageSmsAuto(rappelHeureMatin: -1))?.code, 'HEURE_HORS_BORNES');
      expect(smsVerifierReglage(const ReglageSmsAuto(modeleRappelMatin: 'Rendez-vous avec {{medecin}}'))?.code, 'VARIABLE_INCONNUE');
      expect(smsVerifierReglage(const ReglageSmsAuto(modeleRappelMatin: 'Bonjour {{nom}}, votre test est positif'))?.code, 'MOT_MEDICAL');
      expect(smsVerifierReglage(const ReglageSmsAuto(horizonJours: 0))?.code, 'HORIZON_HORS_BORNES');
      expect(smsVerifierReglage(const ReglageSmsAuto(toleranceMinutes: 181))?.code, 'TOLERANCE_HORS_BORNES');
      expect(smsVerifierReglage(const ReglageSmsAuto(modeleRappel: 'Rendez-vous avec {{medecin}}'))?.code, 'VARIABLE_INCONNUE');
      expect(smsVerifierReglage(const ReglageSmsAuto(modeleAnniversairePersonnel: 'Votre résultat est positif'))?.code, 'MOT_MEDICAL');
    });
  });

  group('rappel du matin même (Direction, 16/11/2026) : ce que les vecteurs ne disent pas (réglage RENSEIGNÉ : 18 h, 7 h, heures calmes 21 h à 7 h)', () {
    // Lot R49 : ces heures ne sont plus des défauts, elles sont posées EXPLICITEMENT (renseigné = l'ancien comportement).
    const ancien = ReglageSmsAuto(rappelHeure: 18, rappelHeureMatin: 7, calmeDebut: 21, calmeFin: 7);
    const patient = {'id': 'P1', 'nom': 'DOSSOU', 'prenom': 'Awa', 'telephone': '01 97 00 00 01', 'consentementSms': true};
    Map<String, Object?> rdv(String date, {String id = 'C1', String statut = 'planifiee'}) =>
        {'id': id, 'patientId': 'P1', 'date': date, 'statut': statut, 'medecin': 'Dr SECRET', 'service': 'Maternité', 'motif': 'grossesse'};
    PlanSms plan(DateTime maintenant, List<Map<String, Object?>> rdvs, {ReglageSmsAuto reglage = ancien, Set<String> deposes = const {}}) => smsPlanifier(
        maintenant: maintenant, reglage: reglage, consultations: rdvs, patients: const [patient], deces: const [], employes: const [], clinique: 'Clinique', telephone: '+22901000000', dejaDeposes: deposes);

    test('la clé du paramètre est celle de la Direction ; son défaut est VIDE depuis le lot R49 (7 h remplacé), posé en base (jamais une constante du moteur)', () {
      expect(smsCleRappelHeureMatin, 'sms.rappelRdv.heureMatin');
      final d = definitionDeParametre(smsCleRappelHeureMatin)!;
      expect(d.defaut, '');
      expect(d.famille, smsFamille);
      expect(d.mobile, isFalse, reason: 'réglage de clinique : jamais vers un téléphone');
      expect(d.source, contains('BL point 4'));
    });

    test('JAMAIS APRÈS L\'HEURE DU RENDEZ-VOUS, quelle que soit l\'heure du matin réglée et l\'heure du rendez-vous', () {
      for (var h = 0; h < 24; h++) {
        for (final quand in ['2026-11-17T00:30', '2026-11-17T06:59', '2026-11-17T07:00', '2026-11-17T07:01', '2026-11-17T12:00', '2026-11-17T23:59']) {
          final p = plan(DateTime(2026, 11, 16, 19, 30), [rdv(quand)], reglage: ReglageSmsAuto(rappelHeure: 18, rappelHeureMatin: h, calmeDebut: 21, calmeFin: 7));
          for (final e in p.envois) {
            expect(e.heureEnvoi.isBefore(DateTime.parse(quand)), isTrue, reason: 'matin $h h, rendez-vous $quand : envoi à ${e.heureEnvoi}');
            expect(e.heureEnvoi.day, 17, reason: 'le matin du jour du rendez-vous');
          }
          if (p.envois.isEmpty) expect(p.ecartes.single.raison, 'MATIN_APRES_LE_RENDEZ_VOUS', reason: 'matin $h h, rendez-vous $quand');
        }
      }
    });

    test('le texte porte le prénom et ne nomme jamais le médecin, le service ni le motif', () {
      final e = plan(DateTime(2026, 11, 16, 19, 30), [rdv('2026-11-17T10:30')]).envois.single;
      expect(e.cle, 'rappel_rdv_matin:C1:2026-11-17');
      expect(e.type, 'rappel_rdv', reason: 'même type que le rappel de la veille : le relais, son plafond du jour (200) et son journal restent inchangés');
      expect(e.texte, contains('Awa'));
      for (final interdit in ['SECRET', 'Maternité', 'Maternite', 'grossesse', 'Dr ']) {
        expect(e.texte, isNot(contains(interdit)), reason: interdit);
      }
      expect(e.heureEnvoi, DateTime(2026, 11, 17, 7));
    });

    test('une veille déjà déposée n\'est jamais doublée, un rendez-vous plus lointain garde le rappel de la veille', () {
      final deja = plan(DateTime(2026, 11, 16, 19, 30), [rdv('2026-11-17T10:30')], deposes: {'rappel_rdv:C1:2026-11-17'});
      expect(deja.envois.map((e) => e.cle), ['rappel_rdv:C1:2026-11-17'], reason: 'ni matin ni doublon');
      final loin = plan(DateTime(2026, 11, 16, 19, 30), [rdv('2026-11-18T10:30')]);
      expect(loin.envois.map((e) => e.cle), ['rappel_rdv:C1:2026-11-18']);
      expect(loin.envois.single.heureEnvoi, DateTime(2026, 11, 17, 18));
      final avant = plan(DateTime(2026, 11, 16, 17, 0), [rdv('2026-11-17T10:30')]);
      expect(avant.envois.map((e) => e.cle), ['rappel_rdv:C1:2026-11-17'], reason: 'vu avant 18 h : la veille, comme avant');
    });

    test('un rendez-vous passé, annulé, ou dont l\'heure du matin est déjà passée : rien d\'envoyé, la raison est nommée', () {
      expect(plan(DateTime(2026, 11, 17, 11, 0), [rdv('2026-11-17T10:30')]).envois, isEmpty);
      expect(plan(DateTime(2026, 11, 16, 19, 30), [rdv('2026-11-17T10:30', statut: 'annulee')]).envois, isEmpty);
      final tard = plan(DateTime(2026, 11, 17, 9, 30), [rdv('2026-11-17T15:00')]);
      expect(tard.envois, isEmpty);
      expect(tard.ecartes.single.raison, 'HEURE_PASSEE');
    });
  });

  group('lot R49 : pas de restriction d\'heure (Direction, BL point 4), heures VIDES par défaut', () {
    const patient = {'id': 'P1', 'nom': 'DOSSOU', 'prenom': 'Awa', 'telephone': '01 97 00 00 01', 'consentementSms': true};
    Map<String, Object?> rdv(String date, {String id = 'C1', String statut = 'planifiee'}) => {'id': id, 'patientId': 'P1', 'date': date, 'statut': statut, 'medecin': 'Dr SECRET', 'service': 'Maternité', 'motif': 'grossesse'};
    PlanSms plan(DateTime maintenant, List<Map<String, Object?>> rdvs, {ReglageSmsAuto reglage = const ReglageSmsAuto()}) => smsPlanifier(
        maintenant: maintenant, reglage: reglage, consultations: rdvs, patients: const [patient], deces: const [], employes: const [], clinique: 'Clinique', telephone: '+22901000000');

    test('à TOUTE heure : un rendez-vous pris à 3 h, 12 h ou 23 h 59 pour les 24 prochaines heures est rappelé tout de suite, jamais reporté', () {
      for (final h in [0, 3, 6, 12, 18, 21, 23]) {
        final maintenant = DateTime(2026, 11, 16, h, 17);
        final quand = maintenant.add(const Duration(hours: 5));
        String deux(int n) => n.toString().padLeft(2, '0');
        final iso = '${quand.year}-${deux(quand.month)}-${deux(quand.day)}T${deux(quand.hour)}:${deux(quand.minute)}';
        final p = plan(maintenant, [rdv(iso)]);
        expect(p.envois.map((e) => e.cle), ['rappel_rdv:C1:${iso.substring(0, 10)}'], reason: 'à $h h 17, rendez-vous $iso');
        expect(p.envois.single.heureEnvoi, maintenant, reason: 'à $h h 17 : part dès le calcul, ni 18 h ni 7 h');
      }
    });

    test('JAMAIS pour un rendez-vous passé ou à l\'instant même, jamais au-delà de 24 h (pas encore calculé)', () {
      final maintenant = DateTime(2026, 11, 16, 17);
      expect(plan(maintenant, [rdv('2026-11-16T16:59')]).envois, isEmpty);
      expect(plan(maintenant, [rdv('2026-11-16T17:00')]).envois, isEmpty);
      expect(plan(maintenant, [rdv('2026-11-16T17:01')]).envois, hasLength(1));
      expect(plan(maintenant, [rdv('2026-11-17T17:00')]).envois, hasLength(1), reason: 'dans exactement 24 h');
      expect(plan(maintenant, [rdv('2026-11-17T17:01')]).envois, isEmpty, reason: 'au-delà de 24 h : le calcul de la mère le reprendra');
    });

    test('UNE fois par rendez-vous : la clé est celle du rendez-vous, la même à chaque calcul (le relais ne double rien)', () {
      final a = plan(DateTime(2026, 11, 16, 17), [rdv('2026-11-17T10:00')]).envois.single;
      final b = plan(DateTime(2026, 11, 16, 17, 50), [rdv('2026-11-17T10:00')]).envois.single;
      expect(a.cle, b.cle);
      expect(a.cle, 'rappel_rdv:C1:2026-11-17');
      expect(a.type, 'rappel_rdv', reason: 'même type : le plafond du relais (200) et son journal sont inchangés');
    });

    test('le contenu ne change pas : le prénom (rappel de la veille sans {{nom}}), jamais le médecin, le service ni le motif ; consentement et statut gardés', () {
      final p = plan(DateTime(2026, 11, 16, 22, 30), [rdv('2026-11-17T09:00')]);
      final e = p.envois.single;
      for (final interdit in ['SECRET', 'Maternité', 'Maternite', 'grossesse', 'Dr ']) {
        expect(e.texte, isNot(contains(interdit)), reason: interdit);
      }
      expect(e.texte, contains('09h00'));
      expect(plan(DateTime(2026, 11, 16, 22, 30), [rdv('2026-11-17T09:00', statut: 'annulee')]).envois, isEmpty);
      final sans = smsPlanifier(
          maintenant: DateTime(2026, 11, 16, 22, 30),
          reglage: const ReglageSmsAuto(),
          consultations: [rdv('2026-11-17T09:00')],
          patients: [{...patient, 'consentementSms': false}],
          deces: const [],
          employes: const [],
          clinique: 'Clinique',
          telephone: '+22901000000');
      expect(sans.envois, isEmpty);
      expect(sans.ecartes.single.raison, 'CONSENTEMENT_RETIRE');
    });

    test('RENSEIGNÉ : l\'ancien comportement à cette heure (la veille à 18 h, reportée par les heures calmes) ; le matin vide part tout de suite', () {
      final veille = plan(DateTime(2026, 11, 16, 17), [rdv('2026-11-17T10:30')], reglage: const ReglageSmsAuto(rappelHeure: 18));
      expect(veille.envois.single.heureEnvoi, DateTime(2026, 11, 16, 18), reason: 'heure renseignée : le rappel attend 18 h');
      final matinVide = plan(DateTime(2026, 11, 16, 19, 30), [rdv('2026-11-17T10:30')], reglage: const ReglageSmsAuto(rappelHeure: 18));
      expect(matinVide.envois.single.cle, 'rappel_rdv_matin:C1:2026-11-17');
      expect(matinVide.envois.single.heureEnvoi, DateTime(2026, 11, 16, 19, 30), reason: 'heure du matin vide : tout de suite, pas 7 h');
      final calmes = plan(DateTime(2026, 11, 16, 22, 30), [rdv('2026-11-17T10:30')], reglage: const ReglageSmsAuto(calmeDebut: 21, calmeFin: 7));
      expect(calmes.envois.single.heureEnvoi, DateTime(2026, 11, 17, 7), reason: 'heures calmes renseignées : reporté à leur fin');
    });

    test('la LECTURE d\'une heure du registre : vide, texte, entier, illisible ; la version SEMÉE est toujours vide (installation d\'avant : 18, 7, 21, 7 ne survivent pas)', () {
      expect(smsLireHeure(null), isNull);
      expect(smsLireHeure(''), isNull);
      expect(smsLireHeure('  '), isNull);
      expect(smsLireHeure('abc'), isNull);
      expect(smsLireHeure('18'), 18);
      expect(smsLireHeure(7), 7);
      expect(smsLireHeure(24), 24, reason: 'jamais ramené en silence : smsVerifierReglage le refuse nommément');
      expect(smsLireHeure(18, graine: true), isNull);
      expect(smsHeureResolue(const ResolutionParametre(18, 'version', 0, null)), isNull, reason: 'version 0 = la graine, même portant 18');
      expect(smsHeureResolue(const ResolutionParametre(18, 'defaut', 0, null)), isNull);
      expect(smsHeureResolue(const ResolutionParametre('18', 'version', 1, '2026-12-01')), 18, reason: 'une version DATÉE posée par la Direction est lue');
      expect(smsHeureResolue(const ResolutionParametre('', 'version', 2, '2027-01-01')), isNull, reason: 'revenir à vide par une version datée');
      expect(smsHeureResolue(null), isNull);
    });
  });

  group('numéro, masque, heures calmes', () {
    test('E.164', () {
      expect(smsNumeroE164('01 97 00 00 01'), '+2290197000001');
      expect(smsNumeroE164('00229 97000001'), '+22997000001');
      expect(smsNumeroE164('+229 97 00 00 01'), '+22997000001');
      expect(smsNumeroE164('97000001'), isNull, reason: 'sans indicatif ni préfixe 01 : refusé, jamais deviné');
      expect(smsNumeroE164(null), isNull);
      expect(smsMasquer('+22997000001'), '••••0001');
    });

    test('heures calmes à cheval sur minuit', () {
      expect(smsApresHeuresCalmes(DateTime(2026, 11, 16, 22), 21, 7), DateTime(2026, 11, 17, 7));
      expect(smsApresHeuresCalmes(DateTime(2026, 11, 16, 3), 21, 7), DateTime(2026, 11, 16, 7));
      expect(smsApresHeuresCalmes(DateTime(2026, 11, 16, 18), 21, 7), DateTime(2026, 11, 16, 18));
      expect(smsApresHeuresCalmes(DateTime(2026, 11, 16, 7), 21, 7), DateTime(2026, 11, 16, 7), reason: 'la fin est ouverte');
    });

    test('un rappel ne peut pas nommer le médecin : aucune variable pour lui', () {
      expect(smsVariables, ['nom', 'date', 'heure', 'clinique', 'telephone']);
      final t = smsComposer('Dr {{medecin}} vous attend', {'medecin': 'SECRET'});
      expect(t, 'Dr  vous attend');
    });
  });

  group('consentement SMS tracé à l\'enregistrement', () {
    final t0 = DateTime(2026, 11, 16, 10);
    final t1 = DateTime(2026, 11, 17, 11);

    test('patient : consentant PAR DÉFAUT, daté et signé à la création', () {
      final v = smsTracerConsentement({'nom': 'A'}, null, defautActif: true, maintenant: t0, par: 'Accueil');
      expect([v['consentementSms'], v['consentementSmsPar']], [true, 'Accueil']);
      expect(v['consentementSmsLe'], t0.toIso8601String());
    });

    test('personnel : DÉCOCHÉ par défaut (rien ne part sans un oui)', () {
      final v = smsTracerConsentement({'nom': 'A'}, null, defautActif: false, maintenant: t0, par: 'RH');
      expect(v['consentementSms'], false);
    });

    test('un retrait est un CHANGEMENT : nouvelle date et nouvel auteur ; sans changement, la date et l\'auteur d\'origine sont gardés', () {
      final cree = smsTracerConsentement({'consentementSms': true}, null, defautActif: true, maintenant: t0, par: 'Accueil');
      final inchange = smsTracerConsentement({'consentementSms': true}, cree, defautActif: true, maintenant: t1, par: 'Autre');
      expect([inchange['consentementSmsLe'], inchange['consentementSmsPar']], [t0.toIso8601String(), 'Accueil']);
      final retire = smsTracerConsentement({'consentementSms': false}, cree, defautActif: true, maintenant: t1, par: 'Autre');
      expect([retire['consentementSms'], retire['consentementSmsLe'], retire['consentementSmsPar']], [false, t1.toIso8601String(), 'Autre']);
    });

    test('une fiche d\'avant (sans consentement) est consentante pour un patient, non consentante pour le personnel', () {
      expect(smsTracerConsentement({}, {'nom': 'ancien'}, defautActif: true, maintenant: t0, par: 'x')['consentementSms'], true);
      expect(smsTracerConsentement({}, {'nom': 'ancien'}, defautActif: false, maintenant: t0, par: 'x')['consentementSms'], false);
    });
  });

  group('consentement à TROIS états pour tous les SMS (E5201, parité CBG, 29/11/2026)', () {
    final jour = DateTime(2026, 11, 16, 17);
    PlanSms plan(Map<String, Object?> patient, {List<Map<String, Object?>> consultations = const [], List<Map<String, Object?>> employes = const []}) => smsPlanifier(
        maintenant: jour,
        reglage: const ReglageSmsAuto(),
        consultations: consultations,
        patients: [patient],
        deces: const [],
        employes: employes,
        clinique: 'Clinique',
        telephone: '+22901000000');
    const rdv = {'id': 'C1', 'patientId': 'P1', 'date': '2026-11-17T10:30', 'statut': 'planifiee'};
    Map<String, Object?> pat([Map<String, Object?> plus = const {}]) => {'id': 'P1', 'nom': 'DOSSOU', 'prenom': 'Awa', 'telephone': '01 97 00 00 01', 'dateNaissance': '1990-11-16', ...plus};

    test('NON RENSEIGNÉ (champ absent, vide) : aucun SMS automatique, rendez-vous comme anniversaire, écarté et NOMMÉ ; jamais présumé consentant', () {
      for (final vide in [<String, Object?>{}, {'consentementSms': null}, {'consentementSms': ''}]) {
        final p = plan(pat(vide), consultations: [rdv]);
        expect(p.envois, isEmpty, reason: '$vide');
        expect(p.ecartes.map((e) => e.raison).toSet(), {'CONSENTEMENT_NON_RENSEIGNE'}, reason: '$vide');
      }
    });

    test('REFUSÉ : écarté sous son propre code (retiré), jamais confondu avec « non renseigné » ; ACCEPTÉ (booléen ou « oui ») : le SMS part', () {
      expect(plan(pat({'consentementSms': false}), consultations: [rdv]).ecartes.map((e) => e.raison).toSet(), {'CONSENTEMENT_RETIRE'});
      expect(plan(pat({'consentementSms': 'non'}), consultations: [rdv]).ecartes.map((e) => e.raison).toSet(), {'CONSENTEMENT_RETIRE'});
      for (final oui in [true, 'oui']) {
        final p = plan(pat({'consentementSms': oui}), consultations: [rdv]);
        expect(p.envois.map((e) => e.type), contains('rappel_rdv'), reason: '$oui');
        expect(p.ecartes.where((e) => e.raison.startsWith('CONSENTEMENT')), isEmpty, reason: '$oui');
      }
    });

    test('le personnel garde sa règle : consentement explicite exigé (CONSENTEMENT_ABSENT), inchangée', () {
      final p = plan(pat({'consentementSms': true}), employes: [{'id': 'E1', 'prenom': 'Koffi', 'telephone': '0197000003', 'dateNaissance': '1985-11-16'}]);
      expect(p.ecartes.map((e) => e.raison), contains('CONSENTEMENT_ABSENT'));
    });
  });
}
