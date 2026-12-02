/// LES GESTES RÉSERVÉS DE L'APPAIRAGE ET DES DEMANDES D'ACCÈS (lot ACCES, portage du 29/11/2026).
///
/// Quatre droits de la fiche RBAC, déclarés au manifeste de la maquette (`N.GESTES`, exportés dans la section `gestes` de `rbac.json`) : ce fichier ne porte AUCUN nom de rôle de
/// décision, il LIT la fiche RBAC branchée à chaud (`gesInstaller`, voir `droit_geste.dart`). Les listes ci-dessous ne sont que le DÉFAUT d'origine du manifeste, utilisé quand
/// aucune fiche n'est branchée (banc de protocole, essai pur) ; un test les compare à `rbac.json`.
library;

import '../rapports/rap_modeles.dart' show gesteRapportsModelesEditer;
import 'droit_geste.dart';
import 'gestes_bloc.dart';
import 'gestes_caisse.dart' show gestesCaisseDefaut;
import 'gestes_hos.dart';
import 'gestes_labo.dart';
import 'gestes_mobile.dart' show gestesMobileDefaut;

/// Gérer l'appairage des postes et des mobiles (codes, appareils, demandes d'accès). Origine PROPOSÉE, à valider par la Direction : l'administrateur et la Direction.
const String gesteGererAppairage = 'gerer_appairage';

/// Approuver une demande d'accès à un rôle à privilèges élevés. Origine PROPOSÉE, à valider : l'administrateur, la Direction et la DAF.
const String gesteApprouverAccesEleve = 'approuver_acces_eleve';

/// Administrer le système (poste mère). Origine : l'administrateur et la DAF.
const String gesteSystemeAdministrer = 'systeme_administrer';

/// Émettre un code de reprise d'un poste fileul (changement de machine). Origine PROPOSÉE, à valider : l'administrateur et la DAF.
const String gesteRepriseEmettre = 'reprise_poste_emettre';

/// Déclencher la synchronisation à la main depuis l'icône de la barre supérieure (Direction, 24/11/2026) : « Envoyer », « Recevoir » et, à la mère seule, « Envoi sur tous les postes fileuls ».
/// Sans lui, ces boutons sont ABSENTS (l'état et « Actualiser » restent lisibles). Origine PROPOSÉE, à valider : l'administrateur, la DAF et la Direction.
const String gesteSyncDeclencher = 'sync_declencher';

/// Le défaut d'origine de chaque geste (celui du manifeste).
const Map<String, List<String>> gestesAppairageDefaut = {
  gesteGererAppairage: ['admin', 'direction'],
  gesteApprouverAccesEleve: ['admin', 'direction', 'da'],
  gesteSystemeAdministrer: ['admin', 'da'],
  gesteRepriseEmettre: ['admin', 'da'],
  gesteSyncDeclencher: ['admin', 'da', 'direction'],
  // Parité CBG : éditer les modèles de rapports (la Direction et la DAF, réglable par la fiche de rôle).
  gesteRapportsModelesEditer: ['direction', 'da'],
};

/// PARITÉ CBG (29/11/2026) : deux gestes de RÉDACTION lus par la même fiche RBAC (`DroitsGestes`), leurs constantes vivant avec leur règle (`rap_modeles.dart`, `fiches_aide.dart`) : le défaut d'origine
/// du manifeste, utilisé quand aucune fiche ne nomme le geste. Un test les compare à `rbac.json`.
const Map<String, List<String>> gestesRedactionDefaut = {
  'rapports_modeles_editer': ['direction', 'da'],
  'fiches_aide_valider': ['direction', 'da', 'admin'],
};

/// Un geste de l'appairage tel que ce fichier le connaît (identifiant et rôles d'origine).
class GesteAppairage {
  const GesteAppairage(this.id, this.rolesDefaut);
  final String id;
  final List<String> rolesDefaut;
}

/// Le geste d'identifiant [id], ou `null`.
GesteAppairage? gesteAppairage(String id) => gestesAppairageDefaut.containsKey(id) ? GesteAppairage(id, gestesAppairageDefaut[id]!) : null;

/// La lecture des droits de gestes pour les règles de l'appairage. Trois sources, dans cet ordre :
///  * [fiches] : la collection `rbac` (une fiche par rôle, `droitsGestes.<geste>` vrai ou faux accorde ou retire), sinon le défaut d'origine ;
///  * [lecteur] : un lecteur injecté ;
///  * sans l'un ni l'autre : la fiche RBAC branchée à chaud, sinon le défaut d'origine.
class DroitsGestes {
  DroitsGestes({Iterable<Map<String, Object?>>? fiches, this.lecteur, this.estArchive, this.ecranActif})
      : _decisions = fiches == null
            ? null
            : {
                for (final f in fiches)
                  if ('${f['role'] ?? f['id'] ?? ''}'.isNotEmpty) '${f['role'] ?? f['id']}': f['droitsGestes'] is Map ? (f['droitsGestes'] as Map) : const <Object?, Object?>{},
              };
  final bool Function(String role, String geste)? lecteur;

  /// Le rôle est-il archivé (matrice en force) ? Un rôle archivé n'a aucun geste. `null` : non branché.
  final bool Function(String role)? estArchive;

  /// L'écran de l'activité est-il ouvert ? Accepté pour la parité de signature avec les appelants ; ces gestes n'ont pas d'écran propre, il n'est donc pas lu.
  final bool Function(String ecran, String module)? ecranActif;
  final Map<String, Map<Object?, Object?>>? _decisions;

  /// Le rôle [role] détient-il le geste [geste] ? Rôle vide ou geste inconnu : non.
  bool peut(String role, String geste) {
    final defaut = gestesAppairageDefaut[geste] ?? gestesBlocDefaut[geste] ?? gestesHosDefaut[geste] ?? gestesLaboDefaut[geste] ?? gestesRedactionDefaut[geste] ?? gestesCaisseDefaut[geste] ?? gestesMobileDefaut[geste];
    if (role.isEmpty || defaut == null) return false;
    if (estArchive?.call(role) ?? false) return false;
    final d = _decisions;
    if (d != null) {
      final v = d[role]?[geste];
      return v is bool ? v : defaut.contains(role);
    }
    final l = lecteur;
    if (l != null) return l(role, geste);
    return gesDroit(role, geste, defaut);
  }
}

/// Les droits d'ORIGINE seuls, sans fiche ni lecteur branché (essais et banc de protocole).
DroitsGestes gestesOrigine() => DroitsGestes(fiches: const []);
