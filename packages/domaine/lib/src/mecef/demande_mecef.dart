// LOT MECEF-CAISSE (26/11/2026, demande de la Direction) : LA CAISSE RÈGLE LE MODE ET L'IMPRIMANTE, DEPUIS SON POSTE, ET LE RÉGLAGE SE PROPAGE.
//
// Avant ce lot, un FILEUL était en lecture seule (`FILEUL_LECTURE_SEULE`) : le caissier d'un poste de caisse ne pouvait régler ni le mode de facturation normalisée ni l'imprimante, il fallait
// aller au poste de la mère. Désormais, comme l'identité (lot IDENT) et les décisions de validation (lot CONT) :
//  - le droit est un GESTE RÉSERVÉ de la fiche RBAC (`regler_mode_mecef`, `regler_imprimante_caisse`), jamais un nom de rôle ; d'origine admin, DAF, caissier ;
//  - sur la MÈRE, le réglage est posé directement (registre des paramètres, famille `mecef`), après le même contrôle de droit ;
//  - sur un FILEUL, la demande est SIGNÉE (qui, rôle, quand) et DÉPOSÉE dans `demandesMecef` (famille A : le fileul dépose, la mère complète du verdict). La mère REVÉRIFIE sous le rôle de
//    l'auteur, à la date de la SIGNATURE, pose le réglage (jamais une réécriture : une version datée de plus) et le propage aux autres fileuls par la configuration ; refus nommé, jamais avalé ;
//  - un rejeu ne double jamais (seule une demande « déposée » est traitée) ;
//  - RIEN de tout cela ne part vers un téléphone ([collectionsMecefJamaisMobile], RG-13).
//
// Le TEST du boîtier ([mecefGesteTester]) est un geste distinct du réglage : il n'écrit rien, il ne fabrique aucun numéro fiscal et ne dit jamais « relié » sans adaptateur réel.
// NON FAIT, dit : la liaison du boîtier lui-même (USB) n'est pas un réglage de clinique (le boîtier est branché à UN poste) ; aucun jeu de commandes du boîtier n'est publié (règle 1).
library;

import '../parametres/service.dart' show parametreDateIso;
import '../validation/validation.dart' show valInstant;
import 'caisse.dart';
import 'mode.dart' show AdaptateurMecef;
import 'montants.dart' show RefusMecef;

/// Les demandes de réglage MECeF d'un fileul (famille A de la synchronisation).
const String mecefCollectionDemandes = 'demandesMecef';

/// Un réglage de clinique : jamais vers un téléphone (RG-13).
const Set<String> collectionsMecefJamaisMobile = {mecefCollectionDemandes};

/// Le geste réservé qui TESTE le boîtier (clé de `rbac.json`) : distinct des deux gestes de réglage.
const String mecefGesteTester = 'tester_boitier';

const String mecefTypeMode = 'mode', mecefTypeImprimante = 'imprimante';
const String mecefEtatDeposee = 'deposee', mecefEtatAppliquee = 'appliquee', mecefEtatRefusee = 'refusee';

/// Le geste réservé qui commande un type de demande.
String mecefGestePourType(String type) => type == mecefTypeMode ? mecefGesteMode : mecefGesteImprimante;

/// Ce que le dépôt rend : un refus nommé, ou la fiche à INSÉRER dans [mecefCollectionDemandes].
class VerdictDepotMecef {
  const VerdictDepotMecef.refus(this.refus) : fiche = null;
  const VerdictDepotMecef.ok(this.fiche) : refus = null;
  final RefusMecef? refus;
  final Map<String, Object?>? fiche;
  bool get ok => refus == null;
}

/// Les demandes qui attendent encore la mère (« déposée », archivées exclues), de la plus ancienne à la plus récente.
List<Map<String, Object?>> mecefDemandesEnAttente(Iterable<Map<String, Object?>> demandes) => [
      for (final d in demandes)
        if (d['statut'] != 'archive' && d['etat'] == mecefEtatDeposee) d
    ]..sort((a, b) => '${a['demandeLe']}${a['id']}'.compareTo('${b['demandeLe']}${b['id']}'));

/// Contrôle d'un réglage SANS la garde « fileul » (décider n'est pas écrire la configuration) : mêmes refus, même ordre que la pose directe.
RefusMecef? _controler({
  required String type,
  required Map<String, Object?> valeur,
  required String? dateEffet,
  required String? motif,
  required bool droit,
  required String aujourdhui,
  required String libelleRole,
  required String rolesQuiLeDetiennent,
}) {
  if (type == mecefTypeMode) {
    return mecefModeControler(mode: valeur['mode'], aDroit: droit, fileul: false, libelleRole: libelleRole, rolesQuiLeDetiennent: rolesQuiLeDetiennent);
  }
  if (type == mecefTypeImprimante) {
    return imprimanteControler(
        aDroit: droit,
        fileul: false,
        motif: motif,
        dateEffet: dateEffet ?? aujourdhui,
        aujourdhui: aujourdhui,
        nom: valeur['nom'] as String?,
        liaison: valeur['liaison'] as String?,
        libelleRole: libelleRole,
        rolesQuiLeDetiennent: rolesQuiLeDetiennent);
  }
  return RefusMecef('DEMANDE_TYPE_INCONNU', 'Type de demande inconnu : « $type ».', 'Choisir « mode » ou « imprimante ».');
}

/// Le DÉPÔT d'une demande par un FILEUL. [valeur] : `{mode}` pour le mode, `{nom, liaison}` pour l'imprimante. [droit] est le geste réservé du rôle courant (lu de la fiche RBAC).
/// Une demande identique déjà en attente est refusée en nommant (`DEMANDE_DEJA_DEPOSEE`). Ne modifie rien : rend la fiche à écrire. [etiquette] distingue deux postes qui déposent
/// à la même microseconde.
VerdictDepotMecef mecefDeposerDemande({
  required String type,
  required Map<String, Object?> valeur,
  String? dateEffet,
  String? motif,
  required Iterable<Map<String, Object?>> demandes,
  required String role,
  required String libelleRole,
  required bool droit,
  required String acteur,
  required DateTime maintenant,
  String rolesQuiLeDetiennent = 'aucun rôle ne le détient',
  String etiquette = 'F',
}) {
  final auj = parametreDateIso(maintenant);
  final refus = _controler(
      type: type, valeur: valeur, dateEffet: dateEffet, motif: motif, droit: droit, aujourdhui: auj, libelleRole: libelleRole, rolesQuiLeDetiennent: rolesQuiLeDetiennent);
  if (refus != null) return VerdictDepotMecef.refus(refus);
  final effet = dateEffet ?? auj;
  for (final x in mecefDemandesEnAttente(demandes)) {
    if (x['type'] == type && '${x['dateEffet']}' == effet) {
      return VerdictDepotMecef.refus(RefusMecef('DEMANDE_DEJA_DEPOSEE', 'Un réglage du même type prenant effet le $effet est déjà déposé par ${x['demandePar']}.',
          'Rien à faire : la mère l’applique dès qu’elle est joignable. Le travail courant n’est pas bloqué.'));
    }
  }
  return VerdictDepotMecef.ok({
    'id': 'DM$etiquette${maintenant.microsecondsSinceEpoch}${demandes.length}',
    'statut': 'actif',
    'etat': mecefEtatDeposee,
    'type': type,
    'valeur': {...valeur},
    'dateEffet': effet,
    'motif': (motif ?? '').trim(),
    'demandePar': acteur,
    'demandeRole': role,
    'demandeLe': valInstant(maintenant),
  });
}

/// Ce que la mère rend après avoir rejoué une demande : le réglage à poser ([type], [valeur], [dateEffet], [motif]) ou `null`, et les champs du verdict à poser sur la demande.
class ApplicationDemandeMecef {
  const ApplicationDemandeMecef({required this.type, required this.valeur, required this.dateEffet, required this.motif, required this.champsDemande, required this.refus});
  final String? type;
  final Map<String, Object?>? valeur;
  final String? dateEffet;
  final String? motif;

  /// À fusionner dans la fiche de la demande : `etat`, `traiteLe`, et, en cas de refus, `resultatCode`, `resultatMotif`, `resultatGeste`.
  final Map<String, Object?> champsDemande;
  final RefusMecef? refus;
  bool get ok => refus == null;
}

/// La MÈRE applique une demande « déposée » : mêmes contrôles que la pose directe, sous le rôle de l'AUTEUR, à la date de sa SIGNATURE. [droitDeLAuteur] est le geste réservé de la fiche
/// RBAC pour le RÔLE de l'auteur (lu de la matrice de la mère, jamais déclaré par le fileul). `null` si la demande n'est pas « déposée » (idempotence). Ne modifie rien.
ApplicationDemandeMecef? mecefAppliquerDemande(
  Map<String, Object?> demande, {
  required bool droitDeLAuteur,
  required String libelleRoleAuteur,
  required DateTime maintenant,
  String rolesQuiLeDetiennent = 'aucun rôle ne le détient',
}) {
  if (demande['etat'] != mecefEtatDeposee) return null;
  final signeLe = DateTime.tryParse('${demande['demandeLe']}') ?? maintenant;
  ApplicationDemandeMecef refuse(RefusMecef r) => ApplicationDemandeMecef(type: null, valeur: null, dateEffet: null, motif: null, refus: r, champsDemande: {
        'etat': mecefEtatRefusee,
        'traiteLe': valInstant(maintenant),
        'resultatCode': r.code,
        'resultatMotif': r.motif,
        'resultatGeste': r.geste,
      });
  final type = '${demande['type']}';
  final valeur = ((demande['valeur'] as Map?) ?? const {}).cast<String, Object?>();
  final effet = '${demande['dateEffet']}';
  final r = _controler(
      type: type,
      valeur: valeur,
      dateEffet: effet,
      motif: '${demande['motif'] ?? ''}',
      droit: droitDeLAuteur,
      aujourdhui: parametreDateIso(signeLe),
      libelleRole: libelleRoleAuteur,
      rolesQuiLeDetiennent: rolesQuiLeDetiennent);
  if (r != null) return refuse(r);
  return ApplicationDemandeMecef(
      type: type,
      valeur: valeur,
      dateEffet: effet,
      motif: '${demande['motif'] ?? ''}',
      refus: null,
      champsDemande: {'etat': mecefEtatAppliquee, 'traiteLe': valInstant(maintenant)});
}

/// Ce que rend le TEST du boîtier : un refus de droit, ou un résultat NOMMÉ. Il n'écrit rien, ne fabrique aucun numéro et ne dit JAMAIS « relié » sans adaptateur réel.
class ResultatTestBoitier {
  const ResultatTestBoitier({required this.ok, required this.relie, required this.mode, required this.code, required this.motif, required this.geste});
  final bool ok;
  final bool relie;
  final String? mode;
  final String code;
  final String motif;
  final String? geste;
}

/// `TEST_BOITIER_RESERVE` : le test est un geste réservé de la fiche RBAC ([mecefGesteTester]), distinct du réglage. Le moteur refuse même si le bouton a été masqué ou non.
/// Un adaptateur non configuré rend son refus nommé (`MECEF_NON_CONFIGURE`, motif, geste) comme RÉSULTAT du test (`ok`, jamais `relie`) ; un adaptateur branché dont aucun test de
/// liaison n'est défini rend `TEST_NON_DEFINI` : rien ne se devine (règle 1), « relié » n'est jamais affirmé.
ResultatTestBoitier mecefTesterBoitier({
  required bool aDroit,
  required AdaptateurMecef adaptateur,
  String libelleRole = 'ce rôle',
  String rolesQuiLeDetiennent = 'aucun rôle ne le détient',
}) {
  if (!aDroit) {
    return ResultatTestBoitier(
        ok: false,
        relie: false,
        mode: null,
        code: 'TEST_BOITIER_RESERVE',
        motif: 'Tester le boîtier est un droit réservé de la fiche du rôle (« $mecefGesteTester ») : « $libelleRole » ne l’a pas.',
        geste: 'Demander le test à un rôle qui détient le droit « Tester la liaison avec le boîtier » ($rolesQuiLeDetiennent).');
  }
  if (!adaptateur.configure) {
    final r = adaptateur.refus!;
    return ResultatTestBoitier(ok: true, relie: false, mode: adaptateur.mode, code: r.code, motif: r.motif, geste: r.geste);
  }
  return ResultatTestBoitier(
      ok: true,
      relie: false,
      mode: adaptateur.mode,
      code: 'TEST_NON_DEFINI',
      motif: 'L’adaptateur est branché mais aucun test de liaison n’est défini pour cet appareil : rien n’est supposé.',
      geste: 'Fournir le jeu de commandes de l’appareil.');
}
