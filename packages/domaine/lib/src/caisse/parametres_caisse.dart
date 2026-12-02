/// LES COUPURES ET LES PARAMÈTRES DE LA CAISSE PAR SESSIONS (lot SESS-CAISSE, PRD EX-06 et EX-26 ; port adapté de SIGH-CBG).
///
///  * COUPURES du franc CFA : un référentiel éditable (`coupuresCaisse`) : créer, modifier, archiver (RG-14, annulable) une coupure ; refus nommés (valeur, nature, doublon, dernière coupure).
///    Défaut semé : celui du PRD, validé par la Direction le 23/11/2026 (billets de 10 000 à 500, pièces de 500 à 5).
///  * COMPTE DU COFFRE : un compte de trésorerie (classe 5), jamais la caisse elle-même (l'écriture d'alimentation serait nulle) ; vide, l'alimentation est refusée en le disant.
///  * Le droit de régler ces paramètres est le geste réservé `regler_coupures_caisse` de la fiche RBAC.
///
/// Rien n'est écrit en dur : les seuils (fond fixe, écart d'ouverture, écart de clôture, liquidité) sont des PARAMÈTRES datés en base (`parametres/definitions_caisse.dart`).
library;

import '../droits/gestes_appairage.dart' show DroitsGestes;
import '../droits/gestes_caisse.dart';
import '../format/js.dart';
import 'encaissement.dart' show compteCaisse;
import 'session_caisse.dart';

double _n(Object? v) => nombreOuZero(v);
bool _actif(Map<String, Object?> f) => f['statut'] != 'archive' && f['actif'] != false;

const String codeParametresCaisseGeste = 'CAISSE_PARAMETRES_GESTE_RESERVE';
const String codeCoupureValeur = 'COUPURE_VALEUR_INVALIDE';
const String codeCoupureNature = 'COUPURE_NATURE_INCONNUE';
const String codeCoupureDoublon = 'COUPURE_DOUBLON';
const String codeCoupureIntrouvable = 'COUPURE_INTROUVABLE';
const String codeCoupureDerniere = 'COUPURE_DERNIERE_EN_SERVICE';
const String codeCoffreCompteInconnu = 'COFFRE_COMPTE_INCONNU';
const String codeCoffreCompteCaisse = 'COFFRE_COMPTE_EST_LA_CAISSE';

/// Les natures d'une coupure (une donnée d'affichage : `billet` ou `piece`).
const Map<String, String> naturesCoupure = {'billet': 'Billet', 'piece': 'Pièce'};

/// Le geste réservé des paramètres de caisse : `null` s'il est détenu, sinon le refus nommé.
RefusSession? refusParametresCaisse(DroitsGestes gestes, String role) => gestes.peut(role, gesteReglerCoupuresCaisse)
    ? null
    : const RefusSession(codeParametresCaisseGeste, 'Régler les paramètres de caisse est le geste réservé « Régler les coupures et les seuils de la caisse » : votre rôle ne le détient pas.',
        geste: gesteReglerCoupuresCaisse);

/// Les coupures du référentiel à AFFICHER : celles de la base ; référentiel vide, les valeurs semées (même règle que [coupuresEnService]). Archivées comprises, la plus grande d'abord.
List<Map<String, Object?>> coupuresPourEcran(Iterable<Map<String, Object?>> fiches) {
  final f = fiches.toList();
  final l = [...(f.isEmpty ? coupuresCaisseSemence() : f)]..sort((a, b) {
      final c = _n(b['valeur']).compareTo(_n(a['valeur']));
      return c != 0 ? c : '${a['nature']}'.compareTo('${b['nature']}');
    });
  return l;
}

/// Le contrôle d'une coupure à créer ou à modifier. [idExclu] : la coupure modifiée (elle ne fait pas doublon avec elle-même). Rend le refus nommé, ou `null`.
RefusSession? refusCoupure({
  required DroitsGestes gestes,
  required String role,
  required Object? valeur,
  required String nature,
  required Iterable<Map<String, Object?>> existantes,
  String? idExclu,
}) {
  final g = refusParametresCaisse(gestes, role);
  if (g != null) return g;
  final v = valeur is num ? valeur : num.tryParse('${valeur ?? ''}'.trim());
  if (v == null || !(v > 0) || v != v.truncate()) {
    return const RefusSession(codeCoupureValeur, 'La valeur d’une coupure est un entier de francs strictement supérieur à 0.', geste: 'Corriger la valeur.');
  }
  if (!naturesCoupure.containsKey(nature)) {
    return const RefusSession(codeCoupureNature, 'La nature d’une coupure est « billet » ou « pièce ».', geste: 'Choisir billet ou pièce.');
  }
  for (final x in existantes.isEmpty ? coupuresCaisseSemence() : existantes) {
    if ('${x['id']}' == idExclu || !_actif(x)) continue;
    if (_n(x['valeur']) == v && '${x['nature']}' == nature) {
      return RefusSession(codeCoupureDoublon, 'Une coupure en service a déjà cette valeur et cette nature (${x['libelle'] ?? '${x['valeur']}'}).', geste: 'Modifier la coupure existante, ou l’archiver avant d’en créer une autre.');
    }
  }
  return null;
}

/// La fiche d'une coupure créée par la clinique : sa valeur n'est plus une valeur d'attente.
Map<String, Object?> ficheCoupure({required Object? valeur, required String nature, required int ordre, String libelle = ''}) {
  final v = _n(valeur).toInt();
  return {
    'valeur': v,
    'nature': nature,
    'libelle': libelle.trim().isEmpty ? '${naturesCoupure[nature]} de $v' : libelle.trim(),
    'actif': true,
    'ordre': ordre,
    'aConfirmer': false,
    'source': 'Saisie par la clinique (Paramètres de caisse).',
  };
}

/// Archiver une coupure : jamais la DERNIÈRE en service (aucun billetage ne serait plus possible).
RefusSession? refusArchivageCoupure({required DroitsGestes gestes, required String role, required Iterable<Map<String, Object?>> existantes, required String id}) {
  final g = refusParametresCaisse(gestes, role);
  if (g != null) return g;
  final toutes = existantes.isEmpty ? coupuresCaisseSemence() : existantes;
  if (!toutes.any((x) => '${x['id']}' == id)) return const RefusSession(codeCoupureIntrouvable, 'Cette coupure n’existe pas.', geste: 'Choisir une coupure du référentiel.');
  if (!toutes.any((x) => '${x['id']}' != id && _actif(x))) {
    return const RefusSession(codeCoupureDerniere, 'C’est la dernière coupure en service : sans elle, aucun billetage n’est possible.', geste: 'Créer une autre coupure avant d’archiver celle-ci.');
  }
  return null;
}

/// Le compte du coffre : vide (désactivé, l'alimentation est alors refusée en le disant), sinon un compte de trésorerie de six chiffres de la classe 5, et jamais la caisse.
RefusSession? refusCompteCoffre(String compte) {
  final c = compte.trim();
  if (c.isEmpty) return null;
  if (c == compteCaisse) {
    return const RefusSession(codeCoffreCompteCaisse, 'Le compte du coffre ne peut pas être celui de la caisse : l’écriture d’alimentation serait nulle.', geste: 'Choisir le compte du coffre (classe 5), distinct de la caisse.');
  }
  if (!RegExp(r'^5\d{5}$').hasMatch(c)) {
    return RefusSession(codeCoffreCompteInconnu, 'Le compte « $c » n’est pas un compte de trésorerie (six chiffres, classe 5).', geste: 'Choisir un compte de la classe 5 du plan comptable.');
  }
  return null;
}

// ---------------------------------------------------------------------------------------------------------------------------------------------
// NATURE « CONSOMMABLE » (PRD EX-29, Direction, 23/11/2026)
// ---------------------------------------------------------------------------------------------------------------------------------------------

/// La nature de LIGNE « consommable » (à côté de médicament, acte, analyse, imagerie) : elle ventile le brouillard de caisse. Les lignes d'avant le lot sont « catégorie non renseignée ».
const String natureLigneConsommable = 'consommable';

/// Les catégories de PRODUIT du stock qui se vendent comme consommables au patient (le stock les nomme ainsi ; les réactifs et consommables de laboratoire ne se vendent pas).
const Set<String> categoriesProduitConsommable = {'conso_medical', 'petit_materiel'};

bool produitEstConsommable(Map<String, Object?> produit) => categoriesProduitConsommable.contains('${produit['categorie'] ?? ''}');
