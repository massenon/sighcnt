import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:sigh_domaine/sigh_domaine.dart' as d;

import '../core/service_parametres.dart';
import 'config_emecef_poste.dart';
import 'journal_fiscal_poste.dart';
import 'magasin.dart';
import 'mecef_poste.dart';

/// e-MECeF au poste (Direction de la Clinique Nassiera Too, 02/12/2026) : le circuit de la facture NORMALISÉE par l'API e-MECeF de la DGI.
///
/// Les réglages (IFU, adresse de l'API, groupe de taxe) se LISENT du registre des paramètres (jamais d'une constante) ; le JETON (JWT du compte) vient du fichier chiffré du poste
/// ([ConfigEmecefPoste]) et ne vit qu'en mémoire, le temps d'une requête. Il n'est jamais écrit dans le magasin, le journal, un message ou une exportation : tout texte d'erreur
/// qui sort d'ici est passé par [d.epurerJeton].
///
/// Création en DEUX TEMPS : `POST /api/invoice` (ouverture, rend l'uid) puis `PUT /api/invoice/{uid}/confirm` (confirmation, rend le code MECeF/DGI, le QR code, le NIM et les
/// compteurs) ; la pièce n'est « normalisée » (état `valide`, immuable) qu'à la confirmation, et porte alors ce que la DGI a rendu. En échec, la pièce reste « en attente »
/// (ou « rejetée » quand la DGI refuse) avec le motif, et se retransmet ; une demande déjà ouverte (`uidMecef`) n'est pas rouverte : on reprend à la confirmation.

/// La configuration e-MECeF en vigueur à [maintenant]. [dossier] : le dossier des données (par défaut celui du poste).
d.ConfigEmecef configEmecefDuPoste(Magasin m, DateTime maintenant, {String? dossier}) {
  final service = serviceParametres(m, auteur: () => m.utilisateur, horloge: () => maintenant);
  final jour = d.parametreDateIso(maintenant);
  String t(String cle) => '${service.valeur(cle, jour) ?? ''}'.trim();
  final dos = dossier ?? EtatEmecefPoste.dossier;
  return d.ConfigEmecef(
    ifu: t(d.mecefCleEmecefIfu),
    adresseApi: t(d.mecefCleEmecefAdresseApi),
    groupeTaxe: t(d.mecefCleEmecefGroupeTaxe),
    groupesTaxeParCategorie: d.mecefLireGroupesTaxeParCategorie(service.valeur(d.mecefCleEmecefGroupesTaxeParCategorie, jour)),
    jeton: dos == null ? '' : ConfigEmecefPoste.jeton(dos),
  );
}

/// Le transport HTTP de l'API : `Authorization: Bearer <jeton>` sur l'adresse réglée (https). Toute erreur du réseau remonte SANS le jeton.
d.TransportMecef transportHttpEmecef(d.ConfigEmecef config, {http.Client? client, Duration delai = const Duration(seconds: 30)}) {
  final base = config.adresseApi.trim().replaceAll(RegExp(r'/+$'), '');
  return (methode, chemin, corps) async {
    final c = client ?? http.Client();
    try {
      final req = http.Request(methode, Uri.parse('$base$chemin'))
        ..headers['Authorization'] = 'Bearer ${config.jeton}'
        ..headers['Accept'] = 'application/json';
      if (corps != null) {
        req.headers['Content-Type'] = 'application/json';
        req.body = jsonEncode(corps);
      }
      final r = await http.Response.fromStream(await c.send(req).timeout(delai));
      Object? j;
      try {
        j = r.body.trim().isEmpty ? null : jsonDecode(r.body);
      } catch (_) {
        j = null;
      }
      return d.ReponseHttpMecef(r.statusCode, j);
    } catch (e) {
      throw Exception(d.epurerJeton('$e', config.jeton));
    } finally {
      if (client == null) c.close();
    }
  };
}

/// L'adaptateur e-MCF du poste, ACTIVÉ (la configuration est complète). `null` : le référentiel e-MCF n'est pas lisible.
d.AdaptateurMecefDgi? adaptateurEmecefDuPoste(Magasin m, DateTime maintenant, d.ConfigEmecef config, {http.Client? client}) {
  final ref = d.ReferentielEmcf.enVigueur(m.collection('referentielsEmcf').actives, d.parametreDateIso(maintenant));
  if (ref == null) return null;
  return d.AdaptateurMecefEmcfRest(transport: transportHttpEmecef(config, client: client), referentiel: ref, actif: true);
}

const _refusReferentiel = d.RefusMecef('MECEF_REFERENTIEL_ABSENT', 'Le référentiel e-MCF (types, groupes de taxe, modes de paiement) n’est pas lisible en base.', 'Le rétablir dans « Configuration MECeF » (référentiel e-MCF).');

/// « Tester la configuration » : refus nommé si elle est incomplète, sinon l'état du compte rendu par `GET /api/info/status`. Le résultat (sans le jeton) est retenu au poste.
Future<d.ResultatTestEmecef> testerEmecefDuPoste(Magasin m, DateTime maintenant, {d.AdaptateurMecefDgi? adaptateur, http.Client? client}) async {
  final config = configEmecefDuPoste(m, maintenant);
  final ad = adaptateur ?? (config.complete ? adaptateurEmecefDuPoste(m, maintenant, config, client: client) : null);
  final d.ResultatTestEmecef r;
  if (config.refus != null) {
    r = d.ResultatTestEmecef.refus(config.refus!);
  } else if (ad == null) {
    r = const d.ResultatTestEmecef.refus(_refusReferentiel);
  } else {
    r = await d.mecefTesterConfiguration(config, ad);
  }
  final dos = EtatEmecefPoste.dossier;
  if (dos != null) ConfigEmecefPoste.noterTest(dos, ok: r.ok, echec: r.refus == null ? null : '${r.refus!.code} : ${d.epurerJeton(r.refus!.motif, config.jeton)}');
  return r;
}

/// Ce que la transmission a rendu : la pièce normalisée, ou un refus nommé (la pièce reste en attente ou rejetée, motif écrit dessus).
class ResultatTransmissionEmecef {
  const ResultatTransmissionEmecef.ok(this.nim, this.code)
      : refus = null,
        ignore = false;
  const ResultatTransmissionEmecef.refus(d.RefusMecef this.refus)
      : nim = null,
        code = null,
        ignore = false;
  const ResultatTransmissionEmecef.ignoree()
      : nim = null,
        code = null,
        refus = null,
        ignore = true;
  final String? nim;
  final String? code;
  final d.RefusMecef? refus;
  final bool ignore;
  bool get ok => nim != null;
}

List<Map<String, Object?>> _lignesDe(Map<String, Object?> piece) => [
      for (final l in (piece['lignes'] as List? ?? const []))
        if (l is Map) l.cast<String, Object?>()
    ];

/// La demande e-MCF d'une facture de patient (Direction, 06/12/2026 : LA FACTURE ENTIÈRE est normalisée). Une ligne e-MCF par ligne de la pièce, pour son montant net HORS part
/// du personnel (la part du personnel reste hors base : question ouverte à la Direction), avec SON groupe de taxe : celui figé sur la ligne à l'émission (`groupeTaxe`), sinon
/// celui de sa catégorie au réglage daté, sinon le groupe global. Quand le prix unitaire entier ne redonne pas le montant de la ligne (part du personnel, remise), la ligne part
/// en quantité 1 pour son montant : jamais un prix fabriqué. LES PAIEMENTS disent comment la base est réglée : la part du patient sous son mode, la part de l'assureur en créance
/// (type `CREDIT` du référentiel e-MCF, à défaut `AUTRE`). [partPatientFinale] : pour la facture n°1 d'une double assurance, ce que le patient règle au bout de la chaîne (la
/// part patient de la facture complémentaire) ; le reste de la base est à la charge des compagnies. Lève [d.ErreurMecef] quand le référentiel n'offre aucun type pour la créance.
d.DemandeFacture demandeEmecefDeFacture(Map<String, Object?> fac, d.MontantsMecef montants, d.ConfigEmecef config, d.ReferentielEmcf ref, String operateur,
    {num? partPatientFinale, num? regleFinal}) {
  final sources = _lignesDe(fac);
  final lignes = <d.LigneFacture>[];
  for (final (i, l) in montants.lignes.indexed) {
    if (l.base <= 0) continue;
    final src = i < sources.length ? sources[i] : const <String, Object?>{};
    final groupe = d.mecefGroupeTaxeDeLigne({...src, if (l.groupeTaxe != null) 'groupeTaxe': l.groupeTaxe}, config.groupesTaxeParCategorie, config.groupeTaxe);
    final nom = l.designation ?? 'Prestation';
    final entier = (l.prixUnitaireEnvoye * l.quantite).round() == l.base;
    lignes.add(entier
        ? d.LigneFacture(nom: nom, prix: l.prixUnitaireEnvoye, quantite: l.quantite.toDouble(), groupeTaxe: groupe)
        : d.LigneFacture(nom: l.quantite == 1 ? nom : '$nom (× ${l.quantite})', prix: l.base, quantite: 1, groupeTaxe: groupe));
  }
  final patient = (partPatientFinale ?? montants.partPatient).round().clamp(0, montants.base);
  // LA FACTURE À CRÉDIT PATIENT (Direction, 06/12/2026) : seule la part ENCAISSÉE part sous le mode du patient ; ce qui n'est pas encaissé (patient ou assureur) part en CREDIT.
  // [regleFinal] : ce que le patient a réglé au bout de la chaîne d'une double assurance (sur la facture complémentaire) ; hors chaîne, le réglé de la pièce.
  final regle = (regleFinal ?? d.nombreOuZero(fac['montantPaye'])).round().clamp(0, patient);
  return d.DemandeFacture(
    ifuEmetteur: config.ifu,
    type: 'FV',
    lignes: lignes,
    paiements: d.mecefPaiementsFactureEntiere(base: montants.base, partAssureur: montants.base - regle, modePatient: fac['modePaiement'], codesDuReferentiel: ref.codesModesPaiement),
    operateur: operateur,
  );
}

/// La facture COMPLÉMENTAIRE (rang 2) active d'une facture n°1 de double assurance, ou `null`.
Map<String, Object?>? _complementaireDe(Magasin m, Map<String, Object?> fac) => d.estFactureComplementaireRang2(fac) ? null : d.factureComplementaireDe(fac, m.collection('factures').toutes);

/// Ce que le patient règle au bout de la chaîne d'une double assurance (la part patient de la facture complémentaire) ; `null` hors chaîne.
num? partPatientFinaleDeChaine(Magasin m, Map<String, Object?> fac) {
  if (d.nombreOuZero(fac['rangAssurance']) != 1) return null;
  final c = _complementaireDe(m, fac);
  return c == null ? null : d.nombreOuZero(c['partPatient']);
}

/// Ce que le patient a RÉGLÉ au bout de la chaîne d'une double assurance (le réglé de la facture complémentaire) ; `null` hors chaîne.
num? regleFinalDeChaine(Magasin m, Map<String, Object?> fac) {
  if (d.nombreOuZero(fac['rangAssurance']) != 1) return null;
  final c = _complementaireDe(m, fac);
  return c == null ? null : d.nombreOuZero(c['montantPaye']);
}

/// LA FACTURE N°2 PORTE LE NUMÉRO ET LE CODE MECeF DE LA N°1 (proposition du 06/12/2026) : dès que la facture n°1 est normalisée, sa facture complémentaire (rang 2, jamais
/// normalisée) reçoit ce que l'appareil ou la DGI a rendu à la n°1. Rien n'est écrit tant que la n°1 n'est pas réellement normalisée.
void reporterMecefSurComplementaire(Magasin m, String factureId) {
  final col = m.collection('factures');
  final fac = col.parId(factureId);
  if (fac == null) return;
  final champs = d.champsMecefDeLaParente(fac);
  if (champs.isEmpty) return;
  for (final c in col.toutes.where((f) => d.estFactureComplementaireRang2(f) && f['statut'] != 'archive').toList()) {
    final liee = '${c['factureParenteId'] ?? ''}'.isNotEmpty ? c['factureParenteId'] == fac['id'] : ('${c['factureParenteNumero'] ?? ''}'.isNotEmpty && c['factureParenteNumero'] == fac['numero']);
    if (liee && c['numeroMecefParente'] != champs['numeroMecefParente']) col.mettreAJour(c['id'], champs);
  }
}

/// TRANSMET une facture à l'API e-MECeF (deux temps). Ne fait rien (`ignoree`) hors mode e-MECeF, pour une facture simple, pour un module fermé ou une pièce déjà normalisée (une facture
/// normalisée est IMMUABLE : elle ne se retransmet jamais, une erreur se corrige par un avoir). [adaptateur] : un appareil d'essai ; absent, celui du poste.
Future<ResultatTransmissionEmecef> transmettreEmecef(Magasin m, String factureId,
    {required DateTime maintenant, d.AdaptateurMecefDgi? adaptateur, http.Client? client, bool? retransmission}) async {
  final col = m.collection('factures');
  final fac = col.parId(factureId);
  if (fac == null) return const ResultatTransmissionEmecef.refus(d.RefusMecef('FACTURE_INTROUVABLE', 'La facture demandée n’existe pas.', 'Choisir une pièce du registre.'));
  if (fac['factureSimple'] == true || fac['statut'] == 'archive') return const ResultatTransmissionEmecef.ignoree();
  // La facture complémentaire d'une double assurance (rang 2) ne se transmet jamais : elle porte le numéro et le code MECeF de sa facture n°1.
  if (d.estFactureComplementaireRang2(fac)) return const ResultatTransmissionEmecef.ignoree();
  // LE BON DE PRISE EN CHARGE DU PERSONNEL n'est pas fiscalisé (06/12/2026) : aucun appel e-MCF, aucun code, NIM ni compteur consommé, rien n'est écrit.
  if (d.estBonPriseEnChargePersonnel(fac)) return const ResultatTransmissionEmecef.ignoree();
  if (!d.fermeturesEnVigueur(m.collection('modulesActifs').toutes).mecefEnService) return const ResultatTransmissionEmecef.ignoree();
  if (adaptateur == null && modeMecefDuPoste(m, maintenant) != 'emecef') return const ResultatTransmissionEmecef.ignoree();
  if (d.porteBlocFiscal(fac)) {
    return ResultatTransmissionEmecef.refus(d.RefusMecef('DEJA_NORMALISEE', 'La facture ${fac['numero']} est déjà normalisée (${fac['numeroMecef']}) : elle ne se retransmet jamais.', 'La corriger par un avoir.'));
  }
  final prep = d.preparerNormalisation(fac, facturePatient: true);
  if (prep.ignore) return const ResultatTransmissionEmecef.ignoree();
  final config = configEmecefDuPoste(m, maintenant);
  // LE JOURNAL FISCAL (inaltérable) : une ligne à la demande (ou à la retransmission : la pièce a déjà connu un refus ou une demande ouverte), une ligne à l'issue.
  final reprise = retransmission ?? ('${fac['uidMecef'] ?? ''}'.isNotEmpty || fac['statutMecef'] == 'rejete' || d.nombreOuZero(fac['retransmissions']) > 0);
  final typeDemande = reprise ? jfRetransmission : jfDemandeSignature;
  final numero = '${fac['numero'] ?? fac['id']}';
  void attente(d.RefusMecef r, {String statut = 'en_attente', Map<String, Object?> en = const {}}) {
    final motif = d.epurerJeton(r.motif, config.jeton);
    col.mettreAJour(factureId, {'statutMecef': statut, 'codeRetour': r.code, 'motifRefusMecef': motif, 'modeMecef': 'emecef', ...en});
    m.journaliser('Transmission e-MECeF non aboutie', 'MECEF', 'facture', '${fac['numero']}', {'statutMecef': fac['statutMecef']}, {'statutMecef': statut, 'code': r.code, 'motif': motif});
    journaliserEvenementFiscal(m,
        type: statut == 'rejete' ? jfRejet : typeDemande, facture: numero, resultat: statut == 'rejete' ? 'rejetée : ${r.code}' : 'non aboutie : ${r.code}', detail: motif, jeton: config.jeton, maintenant: maintenant);
  }

  if (!prep.ok) {
    attente(prep.refus!, statut: 'rejete');
    return ResultatTransmissionEmecef.refus(prep.refus!);
  }
  final jour = d.parametreDateIso(maintenant);
  final ref = d.ReferentielEmcf.enVigueur(m.collection('referentielsEmcf').actives, jour);
  final refConfig = config.refus;
  if (adaptateur == null && refConfig != null) {
    attente(refConfig);
    return ResultatTransmissionEmecef.refus(refConfig);
  }
  final ad = adaptateur ?? adaptateurEmecefDuPoste(m, maintenant, config, client: client);
  if (ad == null || ref == null) {
    attente(_refusReferentiel);
    return const ResultatTransmissionEmecef.refus(_refusReferentiel);
  }
  try {
    // Une demande déjà ouverte (échec à la confirmation) n'est pas rouverte : on reprend à la confirmation.
    var uid = '${fac['uidMecef'] ?? ''}';
    if (uid.isEmpty || fac['etapeMecef'] != 'ouverte') {
      final demande = demandeEmecefDeFacture(fac, prep.montants!, config, ref, m.utilisateur,
          partPatientFinale: partPatientFinaleDeChaine(m, fac), regleFinal: regleFinalDeChaine(m, fac));
      journaliserEvenementFiscal(m,
          type: typeDemande, facture: numero, resultat: 'demandée', detail: 'Facture entière : base ${prep.montants!.base} FCFA, ${demande.lignes.length} ligne(s)', jeton: config.jeton, maintenant: maintenant);
      uid = (await ad.ouvrirFacture(demande)).uid;
      col.mettreAJour(factureId, {'uidMecef': uid, 'etapeMecef': 'ouverte'}, journaliser: false);
    } else {
      journaliserEvenementFiscal(m, type: jfRetransmission, facture: numero, resultat: 'demandée', detail: 'Reprise à la confirmation de la demande déjà ouverte (aucune seconde ouverture)', jeton: config.jeton, maintenant: maintenant);
    }
    final e = await ad.finaliser(uid);
    final champs = d.mecefChampsApresConfirmation(e, uid: uid, maintenantIso: maintenant.toIso8601String());
    // Le groupe de taxe ENVOYÉ est figé sur chaque ligne qui n'en portait pas (pièce émise avant le réglage) : le ticket lit `ligne['groupeTaxe']`.
    final avant = _lignesDe(fac);
    final figees = d.mecefFigerGroupesTaxe(avant, config.groupesTaxeParCategorie, config.groupeTaxe);
    final aFiger = [for (final (i, l) in figees.indexed) l['groupeTaxe'] != avant[i]['groupeTaxe']].contains(true);
    jfNoterNimSiChange(m, e.nim, facture: numero, jeton: config.jeton, maintenant: maintenant);
    col.mettreAJour(factureId, {
      ...champs,
      'etapeMecef': null,
      'aibMontant': prep.montants!.aib,
      'baseMecef': prep.montants!.base,
      'normalisePar': m.utilisateur,
      'modeMecef': 'emecef',
      if (aFiger) 'lignes': figees,
    });
    journaliserEvenementFiscal(m, type: jfValidationDgi, facture: numero, codeMecef: e.codeMecefDgi, nim: e.nim, resultat: 'validée', detail: e.simulation ? 'SIMULATION : valeurs non fiscales' : null, jeton: config.jeton, maintenant: maintenant);
    reporterMecefSurComplementaire(m, factureId);
    m.journaliser('Normalisation e-MECeF', 'MECEF', 'facture', '${fac['numero']}', {'statutMecef': fac['statutMecef']}, {'statutMecef': 'valide', 'nim': e.nim, 'code': e.codeMecefDgi, 'compteurs': e.compteursBruts});
    return ResultatTransmissionEmecef.ok(e.nim, e.codeMecefDgi);
  } on d.ErreurMecef catch (e) {
    final dgi = e.refus.code == d.mecefCodeRefusDgi;
    attente(e.refus, statut: dgi ? 'rejete' : 'en_attente');
    return ResultatTransmissionEmecef.refus(e.refus);
  } catch (e) {
    final r = d.RefusMecef('MECEF_ERREUR_TRANSMISSION', d.epurerJeton('$e', config.jeton), 'Réessayer (« Retransmettre ») ; la vente reste en attente.');
    attente(r);
    return ResultatTransmissionEmecef.refus(r);
  }
}

/// LA DEMANDE e-MCF D'UN AVOIR (Direction, 06/12/2026) : une FACTURE D'AVOIR (type `FA` du référentiel) dont la RÉFÉRENCE est le code MECeF/DGI de la facture de vente d'origine.
/// Une ligne par ligne annulée, au groupe de taxe de la ligne d'origine de même désignation (à défaut le groupe en vigueur). Le paiement dit comment l'avoir est rendu :
/// sous le mode de la facture quand il est remboursé en espèces, en créance (`CREDIT`, à défaut `AUTRE`) sinon. Lève [d.ErreurMecef] quand un montant n'est pas entier.
d.DemandeFacture demandeEmecefDAvoir(Map<String, Object?> avoir, Map<String, Object?> fac, d.ConfigEmecef config, d.ReferentielEmcf ref, String operateur) {
  final origine = {for (final l in _lignesDe(fac)) '${l['designation']}': l};
  final lignes = <d.LigneFacture>[];
  var total = 0;
  for (final l in [for (final x in (avoir['lignesAnnulees'] as List? ?? const [])) if (x is Map) x.cast<String, Object?>()]) {
    final montant = d.nombreOuZero(l['montant']);
    if (montant != montant.roundToDouble() || montant <= 0) {
      throw d.ErreurMecef(d.RefusMecef('MONTANT_DECIMAL', 'Le montant de « ${l['designation']} » ($montant) n’est pas un nombre entier de FCFA strictement positif.', 'Corriger par un nouvel avoir : un montant normalisé est un entier.'));
    }
    total += montant.round();
    lignes.add(d.LigneFacture(
        nom: '${l['designation'] ?? 'Avoir'}',
        prix: montant.round(),
        quantite: 1,
        groupeTaxe: d.mecefGroupeTaxeDeLigne(origine['${l['designation']}'] ?? const {}, config.groupesTaxeParCategorie, config.groupeTaxe)));
  }
  final especes = avoir['remboursement'] == 'especes';
  return d.DemandeFacture(
    ifuEmetteur: config.ifu,
    type: 'FA',
    lignes: lignes,
    paiements: d.mecefPaiementsFactureEntiere(base: total, partAssureur: especes ? 0 : total, modePatient: fac['modePaiement'], codesDuReferentiel: ref.codesModesPaiement),
    operateur: operateur,
    reference: '${fac['codeMecefDgi'] ?? ''}'.isEmpty ? null : '${fac['codeMecefDgi']}',
  );
}

/// TRANSMET UN AVOIR comme FACTURE D'AVOIR à l'API e-MECeF (deux temps) : l'avoir d'une facture NORMALISÉE reçoit SON PROPRE code MECeF/DGI. Tant que rien n'est rendu, l'avoir
/// reste « en attente » (ou « rejeté » quand la DGI refuse), avec le motif : il ne se dit jamais « transmis ». Ne fait rien (`ignoree`) pour un avoir hors registre fiscal
/// (`sans_objet`), déjà certifié, archivé, module fermé ou hors mode e-MECeF. Chaque étape s'écrit au journal fiscal (type « avoir »).
Future<ResultatTransmissionEmecef> transmettreAvoirEmecef(Magasin m, String avoirId, {required DateTime maintenant, d.AdaptateurMecefDgi? adaptateur, http.Client? client}) async {
  final col = m.collection('avoirs');
  final avoir = col.parId(avoirId);
  if (avoir == null) return const ResultatTransmissionEmecef.refus(d.RefusMecef('AVOIR_INTROUVABLE', 'L’avoir demandé n’existe pas.', 'Choisir un avoir du registre.'));
  if (avoir['statut'] == 'archive' || !const ['en_attente', 'rejete'].contains(avoir['statutMecef']) || '${avoir['numeroMecef'] ?? ''}'.isNotEmpty) return const ResultatTransmissionEmecef.ignoree();
  if (!d.fermeturesEnVigueur(m.collection('modulesActifs').toutes).mecefEnService) return const ResultatTransmissionEmecef.ignoree();
  if (adaptateur == null && modeMecefDuPoste(m, maintenant) != 'emecef') return const ResultatTransmissionEmecef.ignoree();
  final config = configEmecefDuPoste(m, maintenant);
  final reference = '${avoir['reference'] ?? avoir['id']}';
  void attente(d.RefusMecef r, {String statut = 'en_attente'}) {
    final motif = d.epurerJeton(r.motif, config.jeton);
    col.mettreAJour(avoirId, {'statutMecef': statut, 'codeRetour': r.code, 'motifRefusMecef': motif, 'modeMecef': 'emecef'});
    m.journaliser('Transmission e-MECeF de l’avoir non aboutie', 'MECEF', 'avoir', reference, {'statutMecef': avoir['statutMecef']}, {'statutMecef': statut, 'code': r.code, 'motif': motif});
    journaliserEvenementFiscal(m, type: jfAvoir, facture: reference, resultat: statut == 'rejete' ? 'rejeté : ${r.code}' : 'non abouti : ${r.code}', detail: motif, jeton: config.jeton, maintenant: maintenant);
  }

  final fac = m.collection('factures').parId(avoir['factureId']) ?? m.collection('factures').toutes.where((f) => f['numero'] == avoir['factureNumero']).firstOrNull;
  if (fac == null || !d.porteBlocFiscal(fac) || '${fac['codeMecefDgi'] ?? ''}'.isEmpty) {
    final r = d.RefusMecef('AVOIR_SANS_REFERENCE_MECEF', 'La facture ${avoir['factureNumero'] ?? ''} de l’avoir $reference ne porte pas de code MECeF/DGI : la facture d’avoir ne peut pas la référencer.',
        'Normaliser d’abord la facture (« Retransmettre »), puis retransmettre l’avoir.');
    attente(r);
    return ResultatTransmissionEmecef.refus(r);
  }
  final ref = d.ReferentielEmcf.enVigueur(m.collection('referentielsEmcf').actives, d.parametreDateIso(maintenant));
  final refConfig = config.refus;
  if (adaptateur == null && refConfig != null) {
    attente(refConfig);
    return ResultatTransmissionEmecef.refus(refConfig);
  }
  final ad = adaptateur ?? adaptateurEmecefDuPoste(m, maintenant, config, client: client);
  if (ad == null || ref == null) {
    attente(_refusReferentiel);
    return const ResultatTransmissionEmecef.refus(_refusReferentiel);
  }
  try {
    var uid = '${avoir['uidMecef'] ?? ''}';
    if (uid.isEmpty || avoir['etapeMecef'] != 'ouverte') {
      final demande = demandeEmecefDAvoir(avoir, fac, config, ref, m.utilisateur);
      journaliserEvenementFiscal(m,
          type: jfAvoir, facture: reference, resultat: 'demandé', detail: 'Facture d’avoir de ${fac['numero']} (référence ${fac['codeMecefDgi']})', jeton: config.jeton, maintenant: maintenant);
      uid = (await ad.avoir(demande)).uid;
      col.mettreAJour(avoirId, {'uidMecef': uid, 'etapeMecef': 'ouverte'}, journaliser: false);
    }
    final e = await ad.finaliser(uid);
    final champs = d.mecefChampsApresConfirmation(e, uid: uid, maintenantIso: maintenant.toIso8601String());
    jfNoterNimSiChange(m, e.nim, facture: reference, jeton: config.jeton, maintenant: maintenant);
    col.mettreAJour(avoirId, {...champs, 'mecefSimule': e.simulation, 'etapeMecef': null, 'referenceMecefOrigine': fac['codeMecefDgi'], 'normalisePar': m.utilisateur, 'modeMecef': 'emecef'});
    m.journaliser('Avoir normalisé e-MECeF', 'MECEF', 'avoir', reference, {'statutMecef': avoir['statutMecef']}, {'statutMecef': 'valide', 'nim': e.nim, 'code': e.codeMecefDgi, 'referenceOrigine': fac['codeMecefDgi']});
    journaliserEvenementFiscal(m, type: jfAvoir, facture: reference, codeMecef: e.codeMecefDgi, nim: e.nim, resultat: 'validé', detail: 'Avoir de ${fac['numero']}${e.simulation ? ' — SIMULATION : valeurs non fiscales' : ''}', jeton: config.jeton, maintenant: maintenant);
    return ResultatTransmissionEmecef.ok(e.nim, e.codeMecefDgi);
  } on d.ErreurMecef catch (e) {
    attente(e.refus, statut: e.refus.code == d.mecefCodeRefusDgi ? 'rejete' : 'en_attente');
    return ResultatTransmissionEmecef.refus(e.refus);
  } catch (e) {
    final r = d.RefusMecef('MECEF_ERREUR_TRANSMISSION', d.epurerJeton('$e', config.jeton), 'Réessayer : l’avoir reste en attente de certification.');
    attente(r);
    return ResultatTransmissionEmecef.refus(r);
  }
}

/// Transmet TOUS les avoirs en attente de certification (rattrapage : après la normalisation d'une facture, à l'ouverture du registre des avoirs). Rend le nombre d'avoirs certifiés.
Future<int> transmettreAvoirsEnAttente(Magasin m, {required DateTime maintenant, d.AdaptateurMecefDgi? adaptateur, http.Client? client}) async {
  var n = 0;
  final ids = [
    for (final a in m.collection('avoirs').actives)
      if (a['statutMecef'] == 'en_attente' && '${a['numeroMecef'] ?? ''}'.isEmpty) '${a['id']}'
  ];
  for (final id in ids) {
    if ((await transmettreAvoirEmecef(m, id, maintenant: maintenant, adaptateur: adaptateur, client: client)).ok) n++;
  }
  return n;
}
