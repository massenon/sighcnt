import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:sigh_domaine/sigh_domaine.dart' as d;

import '../core/service_installation.dart';
import '../core/service_parametres.dart';
import 'gestes_magasin.dart';
import 'magasin.dart';

/// LA CAISSE PAR SESSIONS, côté poste (lot SESS-CAISSE, Direction, 23/11/2026, section BK ; PRD EX-01 à EX-30) : l'orchestration du domaine `session_caisse.dart` sur le magasin. Les RÈGLES (billetage,
/// écart, théorique, bon, versement d'origine, remboursement, alimentation, liquidité) sont au domaine ; ici on lit les fiches, on écrit ce que le domaine rend, on journalise (RG-12) et on pose les
/// écritures comptables. Tous les seuils, comptes et coupures sont lus EN BASE (paramètres datés, référentiel `coupuresCaisse`), jamais d'une constante de ce fichier.
///
/// L'identité d'un caissier est la clé de l'acteur de la session (`cleActeur`), son guichet est `Magasin.poste` : une seule session OUVERTE par caissier et par guichet (sauf réglage de clinique).
class SessionCaissePoste {
  const SessionCaissePoste._();

  /// INTERRUPTEUR D'ESSAI : les tests qui n'ont pas la session pour objet le posent à `true` (`flutter_test_config.dart`) pour ne pas rouvrir une caisse à chaque fiche. Jamais posé par le
  /// logiciel : le verrou est la règle de la Direction (23/11/2026) ; `m8_sessions_caisse_test.dart` le remet à `false` et prouve le verrou.
  @visibleForTesting
  static bool desactiveEnEssai = false;

  static Fiche? ouverte(Magasin m) => d.sessionOuverteDe(m.collection(d.colSessionsCaisse).actives, utilisateur: m.cleActeur, poste: m.poste);

  /// Le réglage de clinique « pas d'encaissement ni de facturation sans session ouverte » : OUI par défaut (décision de la Direction) ; seul un `false` explicite le lève.
  static bool obligatoire(Magasin m, DateTime date) => serviceParametres(m, auteur: () => 'lecture').valeur(d.cleCaisseSessionObligatoire, d.parametreDateIso(date)) != false;

  /// Le verrou de la facturation et de l'encaissement : `null` quand une session est OUVERTE à ce nom et à ce guichet (ou quand le réglage de clinique lève l'obligation).
  static d.RefusSession? verrou(Magasin m) {
    if (desactiveEnEssai || !obligatoire(m, m.horloge())) return null;
    return d.refusSessionRequise(m.collection(d.colSessionsCaisse).actives, utilisateur: m.cleActeur, poste: m.poste);
  }

  /// Les coupures EN SERVICE : celles du référentiel en base ; un poste dont le référentiel est vide lit le défaut semé (qui s'enregistre à la première ouverture, voir [enregistrerCoupures]).
  static List<d.Coupure> coupures(Magasin m) => d.coupuresEnService(m.collection(d.colCoupuresCaisse).toutes);

  /// Le SOLDE du crédit d'un patient (avoirs non remboursés en espèces, trop-perçus conservés, moins remboursements et bons promis), rattaché au DOSSIER du patient. Patient inconnu : 0.
  static num creditDuPatient(Magasin m, String patientId) => patientId.isEmpty
      ? 0
      : d.creditPatientDisponible(patientId, m.collection('avoirs').actives, m.collection(d.colMouvementsCaisse).toutes,
          versements: m.collection('versementsCaisse').toutes, bons: m.collection(d.colBonsRetour).toutes);

  /// Les COMPTES de la caisse (crédit patient 4191, attente d'écart 471, manquant 658, excédent 758) lus des paramètres à la date : jamais écrits dans une règle.
  static d.ComptesCaisse comptes(Magasin m, DateTime date) {
    final s = serviceParametres(m, auteur: () => 'lecture');
    return d.ComptesCaisse.depuis((cle) => s.valeur(cle, d.parametreDateIso(date)));
  }

  /// Le réglage de clinique « plusieurs sessions par guichet » (non par défaut) : seul un `true` explicite le permet.
  static bool plusieursParGuichet(Magasin m, DateTime date) => serviceParametres(m, auteur: () => 'lecture').valeur(d.cleCaissePlusieursSessionsParGuichet, d.parametreDateIso(date)) == true;

  static int fondFixe(Magasin m, DateTime date) => seuilClinique(m, d.cleCaisseFondFixe, date);
  static int reserveLiquidite(Magasin m, DateTime date) => seuilClinique(m, d.cleCaisseReserveLiquidite, date);
  static int seuilEcartOuverture(Magasin m, DateTime date) => seuilClinique(m, d.cleCaisseSeuilEcartOuverture, date);
  static int seuilEcartCloture(Magasin m, DateTime date) => seuilClinique(m, d.cleCaisseSeuilEcartCloture, date);
  static String compteCoffre(Magasin m, DateTime date) => '${serviceParametres(m, auteur: () => 'lecture').valeur(d.cleCaisseCompteCoffre, d.parametreDateIso(date)) ?? ''}'.trim();

  /// La fiche à poser sur un journal (versement) de la session ouverte : `sessionId`, sans toucher la fiche d'origine. Les pièces d'avant le lot restent « non rattachées à une session » : jamais
  /// réattribuées. Sans session ouverte (réglage de clinique levé), la fiche reste non rattachée.
  static Fiche rattacher(Magasin m, Fiche fiche) {
    final s = ouverte(m);
    return s == null ? fiche : {...fiche, 'sessionId': s['id']};
  }

  /// L'identifiant naît à l'insertion (préfixé de l'étiquette du poste) : un identifiant vide rendu par le domaine est retiré.
  static Fiche _sansId(Fiche f) => {...f}..remove('id');

  static d.DroitsGestes _gestes(Magasin m) => gestesDuMagasin(m);

  /// Les coupures du défaut semé s'ENREGISTRENT en base avant la première ouverture : la clinique les règle ensuite (créer, modifier, archiver), rien ne reste écrit en dur. Idempotent.
  static void enregistrerCoupures(Magasin m) {
    final col = m.collection(d.colCoupuresCaisse);
    if (col.toutes.isNotEmpty) return;
    for (final f in d.coupuresCaisseSemence()) {
      col.inserer(f);
    }
  }

  /// OUVRE la caisse. Une session valide est écrite ; l'écart d'ouverture est dit par les alertes du résultat.
  static d.ResultatSession ouvrir(Magasin m,
      {required String role, required Map<String, Object?> billetage, required DateTime maintenant, String motifEcart = '', String tiroir = '', bool rapide = false, String motifRapide = ''}) {
    enregistrerCoupures(m);
    final r = d.ouvrirSession(
      sessions: m.collection(d.colSessionsCaisse).toutes,
      id: '',
      utilisateur: m.cleActeur,
      nomUtilisateur: m.utilisateur,
      role: role,
      gestes: _gestes(m),
      poste: m.poste,
      billetage: billetage,
      coupures: coupures(m),
      maintenant: maintenant.toIso8601String(),
      fondFixe: fondFixe(m, maintenant),
      motifEcart: motifEcart,
      plusieursParGuichet: plusieursParGuichet(m, maintenant),
      tiroir: tiroir,
      rapide: rapide,
      motifRapide: motifRapide,
      seuilEcart: seuilEcartOuverture(m, maintenant),
      // EX-24 : sur un fileul rattaché le numéro est provisoire par poste, la mère attribue le rang définitif.
      fileul: ServiceInstallation.de(m).rattache,
    );
    if (!r.ok) return r;
    final ins = m.collection(d.colSessionsCaisse).inserer(_sansId(r.fiche!), prefixe: 'SES');
    m.journaliser(rapide ? 'Ouverture rapide de caisse' : 'Ouverture de caisse', 'M8', 'Session de caisse', '${ins.fiche['numero']}', null,
        {'fond': ins.fiche['montantOuverture'], 'attendu': ins.fiche['montantAttenduOuverture'], 'ecart': ins.fiche['ecartOuverture'], if (rapide) 'motifRapide': motifRapide.trim(), if (tiroir.isNotEmpty) 'tiroir': tiroir});
    return d.ResultatSession(fiche: ins.fiche, alertes: r.alertes);
  }

  /// CLÔTURE la session ouverte : comptage, écart, EN_ATTENTE_VALIDATION.
  static d.ResultatSession cloturer(Magasin m, Fiche session, {required String role, required Map<String, Object?> billetage, required DateTime maintenant, String motifEcart = '', int? montantLaisse}) {
    final r = d.cloturerSession(
      session: session,
      utilisateur: m.cleActeur,
      role: role,
      gestes: _gestes(m),
      billetage: billetage,
      coupures: coupures(m),
      maintenant: maintenant.toIso8601String(),
      versements: m.collection('versementsCaisse').toutes,
      mouvements: m.collection(d.colMouvementsCaisse).toutes,
      motifEcart: motifEcart,
      comptes: comptes(m, maintenant),
      seuilEcart: seuilEcartCloture(m, maintenant),
      montantLaisse: montantLaisse,
    );
    if (!r.ok) return r;
    m.collection(d.colSessionsCaisse).mettreAJour(session['id'], {for (final e in r.fiche!.entries) if (e.key != 'id') e.key: e.value});
    // L'écart repose au compte d'ATTENTE tant que le comptable ne l'a pas qualifié : écriture équilibrée en brouillon.
    for (final e in r.ecritures) {
      m.collection('ecritures').inserer(e, prefixe: 'ECR');
    }
    m.journaliser('Clôture de caisse', 'M8', 'Session de caisse', '${session['numero']}', null,
        {'theorique': r.fiche!['montantTheorique'], 'reel': r.fiche!['montantReel'], 'ecart': r.fiche!['ecart'], if (r.fiche!['motifEcart'] != null) 'motif': r.fiche!['motifEcart'], if (montantLaisse != null) 'laisse': montantLaisse, if (montantLaisse != null) 'verseAuComptable': r.fiche!['versementComptable']});
    return d.ResultatSession(fiche: m.collection(d.colSessionsCaisse).parId(session['id']), alertes: r.alertes);
  }

  /// VALIDE la clôture : EN_ATTENTE_VALIDATION devient CLOTUREE (jamais par l'agent de la session).
  static d.ResultatSession validerCloture(Magasin m, Fiche session, {required String role, required DateTime maintenant, String observation = ''}) {
    final r = d.validerCloture(session: session, utilisateur: m.cleActeur, nomUtilisateur: m.utilisateur, role: role, gestes: _gestes(m), maintenant: maintenant.toIso8601String(), observation: observation);
    if (!r.ok) return r;
    m.collection(d.colSessionsCaisse).mettreAJour(session['id'], {for (final e in r.fiche!.entries) if (e.key != 'id') e.key: e.value});
    m.journaliser('Validation de clôture de caisse', 'M8', 'Session de caisse', '${session['numero']}', null, {'ecart': session['ecart']});
    return d.ResultatSession(fiche: m.collection(d.colSessionsCaisse).parId(session['id']));
  }

  /// Les versements ACTIFS d'une pièce, parmi lesquels le bon désigne son versement d'origine.
  static List<Fiche> versementsDeLaPiece(Magasin m, Fiche avoir) => [
        for (final v in m.collection('versementsCaisse').actives)
          if ('${avoir['factureNumero'] ?? ''}'.isNotEmpty && '${v['factureNumero'] ?? ''}'.isNotEmpty ? avoir['factureNumero'] == v['factureNumero'] : avoir['factureId'] == v['factureId']) v
      ];

  /// PROPOSE un bon de retour sur un avoir, rattaché au VERSEMENT D'ORIGINE [versementId] (EX-20).
  static d.ResultatBon proposerBon(Magasin m, String avoirId, {required String versementId, required num montant, required String motifCode, required DateTime maintenant, String observations = ''}) {
    final avoir = m.collection('avoirs').parId(avoirId);
    final r = d.proposerBon(
      avoir: avoir,
      bons: m.collection(d.colBonsRetour).toutes,
      mouvements: m.collection(d.colMouvementsCaisse).toutes,
      id: '',
      montant: montant,
      motifCode: motifCode,
      utilisateur: m.utilisateur,
      maintenant: maintenant.toIso8601String(),
      observations: observations,
      // Un bon ne dépasse pas ce qui reste du crédit du patient (une partie a pu être promise à un autre bon).
      creditDisponible: '${avoir?['patientId'] ?? ''}'.isEmpty ? null : creditDuPatient(m, '${avoir!['patientId']}'),
      versement: m.collection('versementsCaisse').parId(versementId),
    );
    if (!r.ok) return r;
    final ins = m.collection(d.colBonsRetour).inserer(_sansId(r.fiche!), prefixe: 'BRT');
    m.journaliser('Proposition de bon de retour', 'M8', 'Bon de retour', '${ins.fiche['numero']}', null, {'avoir': ins.fiche['avoirReference'], 'versement': versementId, 'montant': montant, 'motif': ins.fiche['motif']});
    return d.ResultatBon(fiche: ins.fiche);
  }

  /// VALIDE ou REFUSE un bon.
  static d.ResultatBon validerBon(Magasin m, Fiche bon, {required String role, required DateTime maintenant, bool refuser = false, String motifRefus = ''}) {
    final r = d.validerBon(bon: bon, utilisateur: m.utilisateur, role: role, gestes: _gestes(m), maintenant: maintenant.toIso8601String(), refuser: refuser, motifRefus: motifRefus);
    if (!r.ok) return r;
    m.collection(d.colBonsRetour).mettreAJour(bon['id'], {for (final e in r.fiche!.entries) if (e.key != 'id') e.key: e.value});
    m.journaliser(refuser ? 'Refus de bon de retour' : 'Validation de bon de retour', 'M8', 'Bon de retour', '${bon['numero']}', null, {'montant': bon['montant']});
    return d.ResultatBon(fiche: m.collection(d.colBonsRetour).parId(bon['id']));
  }

  static d.ResultatMouvement _ecrire(Magasin m, d.ResultatMouvement r, String action, String entite) {
    final ins = m.collection(d.colMouvementsCaisse).inserer(_sansId(r.mouvement!), prefixe: 'MVC');
    for (final e in r.ecritures) {
      m.collection('ecritures').inserer(e, prefixe: 'ECR');
    }
    m.journaliser(action, 'M8', entite, '${ins.fiche['numero']}', null, {'montant': ins.fiche['montant'], 'session': ins.fiche['sessionId']});
    // La fiche rendue est celle qui est écrite (identifiant du poste compris).
    return d.ResultatMouvement(mouvement: ins.fiche, ecritures: r.ecritures);
  }

  /// REMBOURSE un bon validé dans la session ouverte : en espèces, ou sur la modalité d'origine (mobile money, TPE) hors du tiroir (EX-21).
  static d.ResultatMouvement rembourser(Magasin m, Fiche bon, {required String role, required DateTime maintenant, num? montant}) {
    final r = d.rembourserBon(
      bon: bon,
      session: ouverte(m),
      utilisateur: m.cleActeur,
      role: role,
      gestes: _gestes(m),
      mouvements: m.collection(d.colMouvementsCaisse).toutes,
      versements: m.collection('versementsCaisse').toutes,
      id: '',
      maintenant: maintenant.toIso8601String(),
      montant: montant,
      comptes: comptes(m, maintenant),
    );
    if (!r.ok) return r;
    return _ecrire(m, r, 'Remboursement en caisse', 'Mouvement de caisse');
  }

  /// CONSERVE un TROP-PERÇU comme crédit patient (débit 571 / crédit 4191), rattaché au dossier du patient, dans la session ouverte.
  static d.ResultatMouvement conserverTropPercu(Magasin m, String patientId, {required String role, required num montant, required DateTime maintenant, String factureId = '', String motif = ''}) {
    final p = m.collection('patients').parId(patientId);
    final f = factureId.isEmpty ? null : m.collection('factures').parId(factureId);
    final r = d.conserverTropPercu(
      session: ouverte(m),
      utilisateur: m.cleActeur,
      role: role,
      gestes: _gestes(m),
      mouvements: m.collection(d.colMouvementsCaisse).toutes,
      id: '',
      montant: montant,
      patientId: patientId,
      patient: p == null ? '' : '${p['nom'] ?? ''} ${p['prenom'] ?? ''}'.trim(),
      patientCode: '${p?['code'] ?? ''}',
      factureId: factureId,
      factureNumero: '${f?['numero'] ?? ''}',
      maintenant: maintenant.toIso8601String(),
      comptes: comptes(m, maintenant),
      motif: motif,
    );
    if (!r.ok) return r;
    return _ecrire(m, r, 'Trop-perçu conservé en crédit patient', 'Mouvement de caisse');
  }

  /// RENDRE un trop-perçu en espèces : choix tracé, aucun crédit.
  static d.ResultatMouvement rendreTropPercu(Magasin m, {required String role, required num montant, required DateTime maintenant, String factureId = '', String motif = ''}) {
    final f = factureId.isEmpty ? null : m.collection('factures').parId(factureId);
    final r = d.rendreTropPercu(
      session: ouverte(m),
      utilisateur: m.cleActeur,
      role: role,
      gestes: _gestes(m),
      mouvements: m.collection(d.colMouvementsCaisse).toutes,
      id: '',
      montant: montant,
      maintenant: maintenant.toIso8601String(),
      factureNumero: '${f?['numero'] ?? ''}',
      motif: motif,
    );
    if (!r.ok) return r;
    return _ecrire(m, r, 'Trop-perçu rendu en espèces', 'Mouvement de caisse');
  }

  /// PROPOSE un bon de restitution d'un crédit (trop-perçu conservé).
  static d.ResultatBon proposerBonCredit(Magasin m, String tropPercuId, {required num montant, required String motifCode, required DateTime maintenant, String observations = ''}) {
    final tp = m.collection(d.colMouvementsCaisse).parId(tropPercuId);
    final r = d.proposerBonCredit(
      tropPercu: tp,
      bons: m.collection(d.colBonsRetour).toutes,
      id: '',
      montant: montant,
      motifCode: motifCode,
      utilisateur: m.utilisateur,
      maintenant: maintenant.toIso8601String(),
      creditDisponible: tp == null ? 0 : creditDuPatient(m, '${tp['patientId'] ?? ''}'),
      observations: observations,
    );
    if (!r.ok) return r;
    final ins = m.collection(d.colBonsRetour).inserer(_sansId(r.fiche!), prefixe: 'BRT');
    m.journaliser('Proposition de bon de restitution de crédit', 'M8', 'Bon de retour', '${ins.fiche['numero']}', null, {'trop_percu': ins.fiche['tropPercuNumero'], 'montant': montant, 'motif': ins.fiche['motif']});
    return d.ResultatBon(fiche: ins.fiche);
  }

  /// QUALIFIE et VALIDE l'écart d'une session close (comptable) : manquant ou excédent, écriture de régularisation datée et motivée ; la session n'est pas réécrite.
  static d.ResultatMouvement qualifierEcart(Magasin m, Fiche session, {required String role, required String qualification, required String motif, required DateTime maintenant}) {
    final r = d.qualifierEcart(
      session: session,
      qualification: qualification,
      motif: motif,
      utilisateur: m.cleActeur,
      role: role,
      gestes: _gestes(m),
      mouvements: m.collection(d.colMouvementsCaisse).toutes,
      id: '',
      maintenant: maintenant.toIso8601String(),
      comptes: comptes(m, maintenant),
    );
    if (!r.ok) return r;
    return _ecrire(m, r, 'Régularisation d’un écart de caisse', 'Mouvement de caisse');
  }

  /// APPROVISIONNE la caisse depuis le coffre (geste `approvisionner_caisse`) : la session visée est la session OUVERTE [session] d'un caissier (à défaut, la sienne) ; le mouvement porte l'auteur
  /// qui le signe.
  static d.ResultatMouvement alimenter(Magasin m, {required String role, required num montant, required DateTime maintenant, String motif = '', Fiche? session}) {
    final r = d.alimenterCaisse(
      session: session ?? ouverte(m),
      utilisateur: m.cleActeur,
      role: role,
      gestes: _gestes(m),
      mouvements: m.collection(d.colMouvementsCaisse).toutes,
      id: '',
      montant: montant,
      compteCoffre: compteCoffre(m, maintenant),
      maintenant: maintenant.toIso8601String(),
      motif: motif,
    );
    if (!r.ok) return r;
    return _ecrire(m, r, 'Alimentation de caisse', 'Mouvement de caisse');
  }

  /// VERSE des espèces au comptable (ou au régisseur) pendant la session ouverte (PRD EX-11) : mouvement tracé, signé, qui diminue le théorique des espèces. Aucune écriture (le compte de
  /// destination n'a pas de source : question ouverte Q2).
  static d.ResultatMouvement verserAuComptable(Magasin m, {required String role, required num montant, required DateTime maintenant, String recuPar = '', String motif = ''}) {
    final s = ouverte(m);
    final t = s == null ? null : d.totauxSession(s, versements: m.collection('versementsCaisse').toutes, mouvements: m.collection(d.colMouvementsCaisse).toutes);
    final r = d.verserAuComptable(
      session: s,
      utilisateur: m.cleActeur,
      role: role,
      gestes: _gestes(m),
      mouvements: m.collection(d.colMouvementsCaisse).toutes,
      id: '',
      montant: montant,
      especesTheoriques: t?.theorique ?? 0,
      maintenant: maintenant.toIso8601String(),
      recuPar: recuPar,
      motif: motif,
    );
    if (!r.ok) return r;
    return _ecrire(m, r, 'Versement de caisse au comptable', 'Mouvement de caisse');
  }

  /// Les espèces que la session ouverte détient, et l'alerte de liquidité contre les remboursements en attente.
  static ({num especes, num enAttente, d.RefusSession? alerte}) liquidite(Magasin m, DateTime date) {
    final s = ouverte(m);
    final mouvements = m.collection(d.colMouvementsCaisse).toutes;
    final enAttente = d.remboursementsAEffectuer(m.collection(d.colBonsRetour).toutes, mouvements).fold<num>(0, (a, e) => a + e.reste);
    final especes = s == null ? 0 : d.totauxSession(s, versements: m.collection('versementsCaisse').toutes, mouvements: mouvements).theorique;
    return (especes: especes, enAttente: enAttente, alerte: d.alerteLiquidite(especes: especes, remboursementsEnAttente: enAttente, reserve: reserveLiquidite(m, date)));
  }

  // ---------------------------------------------------------------------------------------------------------------------------------------------
  // LES COUPURES (référentiel `coupuresCaisse`) : créer, modifier, archiver (annulable), sous le geste `regler_coupures_caisse`
  // ---------------------------------------------------------------------------------------------------------------------------------------------

  /// CRÉE une coupure. Rend le refus nommé, ou `null`.
  static d.RefusSession? creerCoupure(Magasin m, {required String role, required Object? valeur, required String nature, String libelle = ''}) {
    final col = m.collection(d.colCoupuresCaisse);
    final refus = d.refusCoupure(gestes: _gestes(m), role: role, valeur: valeur, nature: nature, existantes: col.toutes);
    if (refus != null) return refus;
    enregistrerCoupures(m);
    final ordre = col.toutes.length + 1;
    final ins = col.inserer(d.ficheCoupure(valeur: valeur, nature: nature, ordre: ordre, libelle: libelle), prefixe: 'CP');
    m.journaliser('Création d’une coupure', 'M8', 'Coupure de caisse', '${ins.fiche['libelle']}', null, {'valeur': ins.fiche['valeur'], 'nature': nature});
    return null;
  }

  /// MODIFIE une coupure (valeur, nature, libellé) : la valeur d'une coupure déjà comptée reste gelée sur ses billetages passés.
  static d.RefusSession? modifierCoupure(Magasin m, String id, {required String role, required Object? valeur, required String nature, String libelle = ''}) {
    final col = m.collection(d.colCoupuresCaisse);
    final refus = d.refusCoupure(gestes: _gestes(m), role: role, valeur: valeur, nature: nature, existantes: col.toutes, idExclu: id);
    if (refus != null) return refus;
    enregistrerCoupures(m);
    final v = d.nombreOuZero(valeur).toInt();
    col.mettreAJour(id, {'valeur': v, 'nature': nature, 'libelle': libelle.trim().isEmpty ? '${d.naturesCoupure[nature]} de $v' : libelle.trim(), 'aConfirmer': false, 'source': 'Saisie par la clinique (Paramètres de caisse).'});
    m.journaliser('Modification d’une coupure', 'M8', 'Coupure de caisse', id, null, {'valeur': v, 'nature': nature});
    return null;
  }

  /// ARCHIVE une coupure (RG-14, annulable : [restaurerCoupure]). Jamais la dernière en service.
  static d.RefusSession? archiverCoupure(Magasin m, String id, {required String role}) {
    final col = m.collection(d.colCoupuresCaisse);
    final refus = d.refusArchivageCoupure(gestes: _gestes(m), role: role, existantes: col.toutes, id: id);
    if (refus != null) return refus;
    enregistrerCoupures(m);
    col.archiver(id);
    m.journaliser('Archivage d’une coupure', 'M8', 'Coupure de caisse', id, null, null);
    return null;
  }

  static d.RefusSession? restaurerCoupure(Magasin m, String id, {required String role}) {
    final refus = d.refusParametresCaisse(_gestes(m), role);
    if (refus != null) return refus;
    final col = m.collection(d.colCoupuresCaisse);
    final f = col.parId(id);
    if (f != null) {
      final doublon = d.refusCoupure(gestes: _gestes(m), role: role, valeur: f['valeur'], nature: '${f['nature']}', existantes: col.toutes, idExclu: id);
      if (doublon != null) return doublon;
    }
    col.restaurer(id);
    m.journaliser('Restauration d’une coupure', 'M8', 'Coupure de caisse', id, null, null);
    return null;
  }

  // ---------------------------------------------------------------------------------------------------------------------------------------------
  // LES GARDES DE COLLECTION (le moteur refuse aussi : masquer un bouton ne protège rien)
  // ---------------------------------------------------------------------------------------------------------------------------------------------

  /// La garde de `sessionsCaisse` : une session close ne se réécrit jamais (INV-04), une session ne s'archive ni ne se supprime (RG-14, son statut dit où elle en est).
  static String? gardeSession(String operation, Fiche apres, Fiche? avant) {
    if (operation == 'archiver') return 'SESSION_NON_ARCHIVABLE : une session de caisse ne s’archive pas, son statut dit où elle en est.';
    if (operation == 'modifier' && avant != null && avant['statut'] == d.statutSessionCloturee) {
      return 'SESSION_CLOTUREE_FIGEE : une session close ne se réécrit jamais ; l’écart se qualifie par une régularisation datée et motivée du comptable.';
    }
    return null;
  }

  /// La garde du journal `mouvementsCaisse` : ajout seul (RG-14).
  static String? gardeMouvement(String operation, Fiche apres) => d.gardeMouvementCaisse(operation, apres);

  /// La garde de `bonsRetour` : un bon décidé (validé ou refusé) ne se réécrit pas ; seule la décision d'un bon proposé se pose ; rien ne s'archive.
  static String? gardeBon(String operation, Fiche apres, Fiche? avant) {
    if (operation == 'archiver') return 'BON_NON_ARCHIVABLE : un bon de retour ne s’archive pas ; un bon refusé garde son motif.';
    if (operation == 'modifier' && avant != null && avant['statut'] != d.statutBonPropose) {
      return 'BON_FIGE : un bon validé ou refusé ne se réécrit pas.';
    }
    return null;
  }
}
