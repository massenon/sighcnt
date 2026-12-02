// LA PASSERELLE SMS MANUELLE DE LA MÈRE (port de CBG, coexiste avec les envois automatiques de CNT) contre un relais de test qui applique le contrat du relais Laravel (`/sms/*`).
// La mère RECONTRÔLE tout : interrupteur FERMÉ par défaut, consentement du patient relu au dossier (jamais présumé), numéro du dossier, mots interdits. Le journal de la mère ne garde jamais le
// texte ni le numéro en clair ; le relais ne reçoit que le message composé, sous un identifiant opaque.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_sync/sigh_sync.dart';
import 'package:sigh_sync/src/mere.dart' hide refusDe;
import 'package:test/test.dart';

import 'aide_sauvegarde.dart';

class RelaisSmsManuel {
  RelaisSmsManuel._(this.serveur);
  final HttpServer serveur;
  final Map<String, Map<String, Object?>> lignes = {};
  final List<String> recus = [];
  String get base => 'http://127.0.0.1:${serveur.port}';

  static Future<RelaisSmsManuel> lancer() async {
    final r = RelaisSmsManuel._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));
    r.serveur.listen(r._traiter);
    return r;
  }

  Future<void> _traiter(HttpRequest req) async {
    final brut = await utf8.decodeStream(req);
    recus.add('${req.method} ${req.uri.path} $brut');
    Future<void> rendre(int statut, Object corps) async {
      req.response.statusCode = statut;
      req.response.headers.contentType = ContentType.json;
      req.response.write(jsonEncode(corps));
      await req.response.close();
    }

    if (req.headers.value('x-mere') != secret) return rendre(403, {'code': 'mere_requise'});
    final b = brut.isEmpty ? <String, Object?>{} : (jsonDecode(brut) as Map).cast<String, Object?>();
    switch ('${req.method} ${req.uri.path}') {
      case 'POST /sms/deposer':
        final rep = <Map<String, Object?>>[];
        for (final m in (b['messages'] as List).cast<Map>()) {
          final id = '${m['id']}';
          if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(id)) {
            rep.add({'id': id, 'etat': 'refuse', 'code': 'IDENTIFIANT_NON_OPAQUE'});
          } else if (!['rappel_rdv', 'anniversaire_patient', 'anniversaire_personnel', 'manuel', 'test'].contains(m['type'])) {
            rep.add({'id': id, 'etat': 'refuse', 'code': 'TYPE_INCONNU', 'motif': 'type inconnu'});
          } else {
            lignes[id] = {'etat': 'planifie', 'type': m['type'], 'tentatives': 0};
            rep.add({'id': id, 'etat': 'planifie'});
          }
        }
        return rendre(200, {'messages': rep});
      case 'GET /sms/etat':
        return rendre(200, {'fournisseur': 'twilio', 'identifiantsDefinis': true, 'configuree': true});
      case 'GET /sms/journal':
        return rendre(200, {
          'messages': [
            for (final e in lignes.entries) {'id': e.key, 'type': e.value['type'], 'etat': e.value['etat'], 'code': e.value['code'], 'tentatives': e.value['tentatives']}
          ]
        });
    }
    return rendre(404, {'code': 'route_inconnue'});
  }

  Future<void> arreter() => serveur.close(force: true);
}

Future<void> fiche(Mere m, String c, String id, Map<String, Object?> data) => m.ecrire(c, id, Fiche(data, {}, false));

void main() {
  late Mere m;
  late RelaisSmsManuel relais;
  late Directory tmp;
  late SmsMere sms;

  setUp(() async {
    relais = await RelaisSmsManuel.lancer();
    tmp = Directory.systemTemp.createTempSync('sigh-sms-man-');
    m = await Mere.creer(ConfigMere(port: 0, dbChemin: '${tmp.path}/mere.sqlite', relais: relais.base, secretRelais: secret, dossierSauvegardes: '${tmp.path}/s', cleBase64: base64.encode(cleDeTest())));
    sms = SmsMere(
        base: m.base, verrou: m.verrou, cle: cleDeTest, relais: relais.base, secretRelais: secret, evenement: m.evenementAsync, delaiDemarrage: const Duration(days: 1), intervalle: const Duration(days: 1));
    await fiche(m, 'patients', 'P1', {'nom': 'DOSSOU', 'prenom': 'Awa', 'telephone': '0197000001', 'consentementSms': true});
    await fiche(m, 'patients', 'P2', {'nom': 'KOUDJO', 'prenom': 'Paul', 'telephone': '0197000002', 'consentementSms': false});
    await fiche(m, 'patients', 'P3', {'nom': 'ADJOVI', 'prenom': 'Rose', 'telephone': '0197000003'});
  });
  tearDown(() async {
    sms.arreter();
    m.sms.arreter();
    await m.arreter();
    await relais.arreter();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  Map<String, Object?> corps({String patient = 'P1', String numero = '+2290197000001', String texte = 'Votre rendez-vous est fixé à la clinique.'}) =>
      {'patient_id': patient, 'numero': numero, 'texte': texte, 'modele': 'Rappel', 'auteur': 'Dr X'};

  Future<void> refuse(Future<Object?> f, String code) => expectLater(f, throwsA(isA<ErreurSms>().having((e) => e.code, 'code', code)));

  test('l\'interrupteur est FERMÉ par défaut : rien ne part, pas même un essai', () async {
    expect((await sms.manuelEtat())['reglages'], containsPair('actif', false));
    await refuse(sms.manuelEnvoyer(corps()), 'SMS_PASSERELLE_FERMEE');
    await refuse(sms.manuelEnvoyer({'essai': true, 'numero': '+2290197000009', 'texte': 'Essai.'}), 'SMS_PASSERELLE_FERMEE');
    expect(relais.recus.where((x) => x.contains('/sms/deposer')), isEmpty);
  });

  test('ouvert : un patient consentant reçoit un SMS composé ; le relais reçoit le message sous un identifiant opaque, de type manuel', () async {
    await sms.manuelRegler({'actif': true});
    final r = await sms.manuelEnvoyer(corps());
    expect(r['depose'], true);
    final depot = relais.recus.firstWhere((x) => x.startsWith('POST /sms/deposer'));
    final j = jsonDecode(depot.substring('POST /sms/deposer '.length)) as Map;
    final msg = (j['messages'] as List).single as Map;
    expect(msg['type'], 'manuel');
    expect(msg['id'], matches(RegExp(r'^[0-9a-f]{64}$')));
    expect(depot, isNot(contains('DOSSOU')));
    expect(depot, isNot(contains('P1')), reason: 'aucun identifiant de patient au relais');
    // le journal de la mère : numéro masqué, jamais le texte ni le numéro en clair
    final etat = jsonEncode(await sms.manuelEtat());
    expect(etat, contains('"numero_masque":"+229 ••'));
    expect(etat, isNot(contains('0197000001')));
    expect(etat, isNot(contains('rendez-vous')));
  });

  test('consentement : refusé et non renseigné sont REFUSÉS en le nommant ; jamais présumé', () async {
    await sms.manuelRegler({'actif': true});
    await refuse(sms.manuelEnvoyer(corps(patient: 'P2', numero: '+2290197000002')), 'SMS_CONSENTEMENT_REFUSE');
    await refuse(sms.manuelEnvoyer(corps(patient: 'P3', numero: '+2290197000003')), 'SMS_CONSENTEMENT_ABSENT');
    await refuse(sms.manuelEnvoyer(corps(patient: 'P9')), 'SMS_PATIENT_INCONNU');
    await refuse(sms.manuelEnvoyer({'numero': '+2290197000001', 'texte': 'Bonjour.'}), 'SMS_PATIENT_REQUIS');
    expect(relais.recus.where((x) => x.contains('/sms/deposer')), isEmpty);
  });

  test('le numéro doit être celui du dossier ; le texte est recontrôlé (mot interdit, variable restée, numéro invalide)', () async {
    await sms.manuelRegler({'actif': true});
    await refuse(sms.manuelEnvoyer(corps(numero: '+2290100000099')), 'SMS_NUMERO_DIFFERENT');
    await refuse(sms.manuelEnvoyer(corps(texte: 'Votre dépistage est prêt.')), 'SMS_CONTENU_MEDICAL');
    await refuse(sms.manuelEnvoyer(corps(texte: 'Rendez-vous le {{date}}.')), 'SMS_VARIABLE_INCONNUE');
    await refuse(sms.manuelEnvoyer({'essai': true, 'numero': '123', 'texte': 'Essai.'}), 'SMS_NUMERO_INVALIDE');
    expect(relais.recus.where((x) => x.contains('/sms/deposer')), isEmpty);
  });

  test('relever les statuts : les SMS en attente suivent l\'état du relais (envoyé, échec) et le journal garde le refus nommé', () async {
    await sms.manuelRegler({'actif': true});
    final id = (await sms.manuelEnvoyer(corps()))['id'] as String;
    expect(await sms.manuelReleverStatuts(), 0, reason: 'rien n\'a changé au relais');
    relais.lignes[id]!['etat'] = 'envoye';
    expect(await sms.manuelReleverStatuts(), 1);
    expect(((await sms.manuelEtat())['journal'] as List).first, containsPair('statut', 'envoye'));
    final id2 = (await sms.manuelEnvoyer(corps()))['id'] as String;
    relais.lignes[id2]!
      ..['etat'] = 'refuse'
      ..['code'] = 'FOURNISSEUR_REFUSE';
    expect(await sms.manuelReleverStatuts(), 1);
    expect(((await sms.manuelEtat())['journal'] as List).first, allOf(containsPair('statut', 'echec'), containsPair('erreur', 'FOURNISSEUR_REFUSE')));
  });

  test('relais injoignable : refus nommé, SMS inscrit « non déposé », rien d\'inventé', () async {
    await sms.manuelRegler({'actif': true});
    final seul = SmsMere(base: m.base, verrou: m.verrou, cle: cleDeTest, relais: 'http://127.0.0.1:1', secretRelais: secret, evenement: m.evenementAsync, delaiDemarrage: const Duration(days: 1), intervalle: const Duration(days: 1));
    await refuse(seul.manuelEnvoyer(corps()), 'RELAIS_INJOIGNABLE');
    seul.arreter();
    expect(((await sms.manuelEtat())['journal'] as List).first, containsPair('statut', 'non_depose'));
  });

  test('les envois automatiques de CNT et la passerelle manuelle coexistent : le réglage automatique ne touche pas l\'interrupteur manuel', () async {
    expect((await sms.reglage()).actif, false);
    await sms.manuelRegler({'actif': true});
    expect((await sms.reglage()).actif, false, reason: 'deux interrupteurs, deux décisions');
    await refuse(sms.passe(manuel: true), 'SMS_AUTO_DESACTIVES');
  });
}
