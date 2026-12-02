import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:sigh_domaine/sigh_domaine.dart' show refusAdresseRelaisLocale;
import 'package:sigh_sync/sigh_sync.dart';

import '../core/config_poste.dart';
import '../core/parametres_poste.dart';
import '../core/port_mere.dart';

export '../core/port_mere.dart' show portMereParDefaut;

/// Refus nommé de l'activation : le message dit POURQUOI et ce qui reste possible. Jamais une exception muette.
class ActivationRefusee implements Exception {
  ActivationRefusee(this.code, this.motif, {this.geste = '', this.etiquetteActuelle, this.silencieuse});
  final String code;
  final String motif;

  /// Le geste de correction que le relais nomme (vide : aucun).
  final String geste;

  /// `mere_deja_active` / `mere_vivante` : le NOM de la mère déjà déclarée au relais et si elle ne bat plus (`true` : elle peut être remplacée, avec la saisie de ce nom).
  final String? etiquetteActuelle;
  final bool? silencieuse;

  /// Le relais propose le REMPLACEMENT : une mère est déclarée, elle ne bat plus, et son nom est connu (il sera exigé en confirmation).
  bool get remplacementPossible => code == 'mere_deja_active' && silencieuse == true && (etiquetteActuelle ?? '').isNotEmpty;
  @override
  String toString() => motif;
}

/// Ce que l'activation demande au RELAIS (apps/web : `POST /mere/activer`, `/mere/desactiver`).
abstract class RelaisMere {
  Future<void> activer(
      {required String uuid,
      required String etiquette,
      required bool remplacer,
      String? confirmation});
  Future<void> desactiver(String uuid);
}

class RelaisMereHttp implements RelaisMere {
  RelaisMereHttp(
      {required this.base, required this.secretMere, http.Client? client})
      : _http = client ?? http.Client();
  final Uri base;
  final String secretMere;
  final http.Client _http;

  Future<void> _post(String chemin, Map<String, Object?> corps) async {
    final http.Response r;
    try {
      r = await _http
          .post(base.resolve(chemin),
              headers: {
                'content-type': 'application/json',
                'x-mere': secretMere
              },
              body: jsonEncode(corps))
          .timeout(const Duration(seconds: 8));
    } catch (_) {
      throw ActivationRefusee('relais_injoignable',
          'Le relais n’a pas répondu : l’activation exige de le joindre (une seule mère par clinique). Vérifiez l’adresse du relais (sans « https:// ») et la connexion Internet de ce poste.');
    }
    if (r.statusCode == 200) return;
    // La réponse d'un site qui n'est pas le relais (page HTML, texte, adresse d'un autre service) ne se lit pas comme du JSON : on le dit en français courant, sans le texte de l'exception.
    Map<Object?, Object?> j = const {};
    try {
      final lu = r.body.isEmpty ? null : jsonDecode(r.body);
      if (lu is Map) j = lu;
    } catch (_) {
      j = const {};
    }
    if (r.statusCode == 403) {
      throw ActivationRefusee(
          'secret_invalide', 'Le secret de la mère est refusé par le relais.');
    }
    final motifRelais = '${j['motif'] ?? ''}'.trim();
    if (j['code'] == null && motifRelais.isEmpty) {
      throw ActivationRefusee('relais_refuse',
          'Le site joint n’a pas accepté la demande : ce n’est probablement pas le relais web. Vérifiez l’adresse du relais (le site hébergé sur Internet), puis recommencez.');
    }
    throw ActivationRefusee('${j['code'] ?? 'http_${r.statusCode}'}',
        '${j['motif'] ?? 'Refus du relais (${r.statusCode}).'}',
        geste: '${j['geste'] ?? ''}'.trim(),
        etiquetteActuelle: j['etiquette_actuelle'] == null ? null : '${j['etiquette_actuelle']}',
        silencieuse: j['silencieuse'] is bool ? j['silencieuse'] as bool : null);
  }

  @override
  Future<void> activer(
          {required String uuid,
          required String etiquette,
          required bool remplacer,
          String? confirmation}) =>
      _post('/mere/activer', {'uuid': uuid, 'etiquette': etiquette, 'remplacer': remplacer, if (remplacer) 'confirmation': confirmation ?? ''});

  @override
  Future<void> desactiver(String uuid) =>
      _post('/mere/desactiver', {'uuid': uuid});
}

/// Le service de la mère tel que l'application le pilote (HTTP de synchronisation, base, planificateur).
abstract class ServiceMere {
  bool get enMarche;

  /// [relais] et [secretRelais] : ceux saisis à l'activation (reprise sighcbg R91) ; vides au redémarrage d'une mère déjà activée, qui les relit de sa base.
  Future<void> demarrer({String relais = '', String secretRelais = ''});
  /// [oublierRelais] : la désactivation efface l'adresse et le secret du relais gardés par la mère ; un arrêt simple (console de la mère) les garde.
  Future<void> arreter({bool oublierRelais = false});
}

/// Service réel : `packages/sync_dart` dans le processus de l'application.
class ServiceMereLocal implements ServiceMere {
  ServiceMereLocal(this.config, {this.garde});
  final ConfigMere config;

  /// Une garde posée AVANT le démarrage (secret d'administration de production, E4701) : elle lève un refus nommé, la mère ne démarre pas.
  final void Function()? garde;
  Mere? _mere;

  @override
  bool get enMarche => _mere != null;

  @override
  Future<void> demarrer({String relais = '', String secretRelais = ''}) async {
    if (_mere != null) return;
    garde?.call();
    final m = await Mere.creer(config, relaisActive: relais, secretActive: secretRelais);
    try {
      await m.demarrer();
    } catch (e) {
      // UN PORT PRIS (ou réservé) N'EST PAS UN ÉCHEC MUET (25/11/2026) : refus nommé `PORT_OCCUPE`, écrit au journal technique de la mère, base refermée proprement.
      final refus = refusDemarrageDe(e, config.port);
      if (refus == null) {
        await _fermerSansServeur(m);
        rethrow;
      }
      try {
        await m.evenement('erreur', 'reseau', refus.texte);
      } catch (_) {/* journal illisible : le refus reste dit à l'écran */}
      await _fermerSansServeur(m);
      throw refus;
    }
    _mere = m;
  }

  /// Referme une mère dont le serveur n'a pas démarré (base comprise) ; un échec de fermeture ne masque pas le refus.
  static Future<void> _fermerSansServeur(Mere m) async {
    try {
      await m.arreter();
    } catch (_) {}
  }

  /// La mère démarrée (tests et lecture seule).
  Mere? get mere => _mere;

  @override
  Future<void> arreter({bool oublierRelais = false}) async {
    final m = _mere;
    _mere = null;
    if (oublierRelais) await m?.oublierRelais();
    await m?.arreter();
  }
}

/// LE DÉMARRAGE DU SERVICE D'UNE MÈRE DÉJÀ ACTIVÉE (lancement du logiciel, tâche « à l'ouverture de session ») : un refus du port est NOMMÉ et RENDU, jamais levé : le poste
/// reste utilisable en autonome et l'écran « Réseau local » le dit. Un `PORT_INVALIDE` (valeur ignorée, défaut appliqué) est écrit au journal technique une fois le service en
/// marche. Les autres refus (secret d'administration faible, base d'une version plus récente) remontent tels quels : ils empêchent la mère de démarrer.
Future<RefusPortMere?> demarrerServiceMereNomme(ServiceMere service) async {
  try {
    await service.demarrer();
  } on RefusPortMere catch (r) {
    PortMerePoste.signaler(r);
    return r;
  }
  PortMerePoste.serviceDemarre();
  final avertissement = PortMerePoste.valeur.value.refus;
  if (avertissement != null && service is ServiceMereLocal) {
    try {
      await service.mere?.evenement('avertissement', 'reseau', avertissement.texte);
    } catch (_) {/* le refus reste dit à l'écran */}
  }
  return null;
}

/// Un nom de site (`xxx.yyy`), `localhost` ou une adresse IP : « pas-une-adresse » n'en est pas une.
bool _hoteValide(String h) => h == 'localhost' || h.contains('.');

/// L'adresse du relais telle qu'on la tape : « sighcnt.nassieratoo.com » suffit, le poste ajoute `https://` (un relais en ligne est toujours servi en HTTPS).
/// Une adresse qui commence déjà par `http://` ou `https://` est gardée telle quelle (essai sur un réseau local).
String normaliserAdresseRelais(String saisie) {
  final s = saisie.trim().replaceAll(RegExp(r'/+$'), '');
  if (s.isEmpty) return '';
  return RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://').hasMatch(s) ? s : 'https://$s';
}

/// Activation et désactivation du MODE MÈRE sur ce poste. Atomique : si le service ne démarre pas, la déclaration au
/// relais est retirée et le poste reste fileul — jamais « mère déclarée » sans service pour la servir.
class ActivationMere {
  ActivationMere(
      {required this.stockage,
      required this.service,
      required this.relaisPour,
      this.portMere = portMereParDefaut,
      this.adressesLocales = _aucuneAdresse});

  /// Le port du service de la mère de ce poste (celui de la configuration) et les adresses des interfaces réseau de la machine : l'adresse du relais
  /// ne peut pas être celle de ce poste sur ce port (refus nommé `relais_adresse_de_la_mere`, avant toute requête).
  final int portMere;
  final Set<String> Function() adressesLocales;
  static Set<String> _aucuneAdresse() => const {};
  final StockageParametres stockage;
  final ServiceMere service;

  /// Fabrique du client relais à partir de l'URL et du secret saisis (le secret n'est jamais conservé ici).
  final RelaisMere Function(String relais, String secretMere) relaisPour;

  Future<ParametresPoste> parametres() async {
    final p = await stockage.lire();
    if (p != null) return p;
    final neuf = ParametresPoste(uuidPoste: uuid7());
    await stockage.ecrire(neuf);
    return neuf;
  }

  Future<ParametresPoste> activer(
      {required String relais,
      required String secretMere,
      required String cleClinique,
      String? nomPoste,
      bool remplacer = false,
      String? confirmation}) async {
    final p = await parametres();
    if (p.mode == ModePoste.mere && service.enMarche) return p;
    relais = normaliserAdresseRelais(relais);
    if (relais.isEmpty || Uri.tryParse(relais)?.hasScheme != true || !_hoteValide(Uri.tryParse(relais)?.host ?? '')) {
      throw ActivationRefusee('relais_invalide',
          'Adresse du relais invalide (ex. sighcnt.nassieratoo.com).');
    }
    final soi = refusAdresseRelaisLocale(adresse: relais, portMere: portMere, adressesLocales: adressesLocales());
    if (soi != null) throw ActivationRefusee(soi.code, '${soi.motif} ${soi.geste}');
    if (secretMere.trim().isEmpty) {
      throw ActivationRefusee(
          'secret_requis', 'Le secret de la mère est obligatoire.');
    }
    if (cleClinique.trim().length < 16) {
      throw ActivationRefusee('cle_invalide',
          'La clé de clinique est obligatoire (16 caractères au moins) : sans elle, rien de ce qui quitte le serveur ne pourrait être restauré.');
    }
    final etiquette = (nomPoste == null || nomPoste.trim().isEmpty)
        ? p.nomPoste
        : nomPoste.trim();
    final r = relaisPour(relais.trim(), secretMere.trim());
    await r.activer(uuid: p.uuidPoste, etiquette: etiquette, remplacer: remplacer, confirmation: confirmation);
    try {
      await service.demarrer(relais: relais.trim(), secretRelais: secretMere.trim());
    } catch (e) {
      try {
        await r.desactiver(p.uuidPoste);
      } catch (_) {
        /* le relais est peut-être injoignable : la déclaration expirera avec le silence de la mère */
      }
      if (e is RefusPortMere) {
        throw ActivationRefusee('service_non_demarre', 'Le service de synchronisation n’a pas pu démarrer sur ce poste (${e.code} : ${e.motif}) Le poste reste fileul.', geste: e.geste);
      }
      throw ActivationRefusee('service_non_demarre',
          'Le service de synchronisation n’a pas pu démarrer : $e. Le poste reste fileul.');
    }
    final apres = p.avec(
        mode: ModePoste.mere,
        nomPoste: etiquette,
        relais: relais.trim(),
        activeDepuis: DateTime.now());
    await stockage.ecrire(apres);
    return apres;
  }

  /// Le poste redevient fileul QUOI QU'IL ARRIVE (service arrêté, réglage écrit) : on ne laisse jamais un poste « mère »
  /// sans service. Si le relais n'a pas pu libérer la place, un AVERTISSEMENT le dit — elle se libère d'elle-même quand la
  /// mère reste silencieuse (reprise explicite possible depuis un autre poste).
  Future<({ParametresPoste parametres, String? avertissement})> desactiver(
      {required String secretMere}) async {
    final p = await parametres();
    if (p.mode != ModePoste.mere) return (parametres: p, avertissement: null);
    await service.arreter(oublierRelais: true);
    String? avertissement;
    try {
      await relaisPour(p.relais, secretMere.trim()).desactiver(p.uuidPoste);
    } on ActivationRefusee catch (e) {
      avertissement =
          'Service arrêté, mais la place de mère n’a pas été libérée au relais (${e.motif}).';
    }
    final apres = p.avec(mode: ModePoste.fileul, effacerActivation: true);
    await stockage.ecrire(apres);
    return (parametres: apres, avertissement: avertissement);
  }
}
