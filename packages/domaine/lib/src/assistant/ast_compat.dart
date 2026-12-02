/// COMPATIBILITÉ DE L'ASSISTANT AVEC LE DOMAINE DE CNT : les quelques lectures que les exécuteurs demandent au domaine et que ce dépôt tient sous un autre nom ou sous une autre
/// forme. Chaque fonction relit une règle qui existe déjà (aucune règle n'est réécrite ici) ; ce qui n'existe pas à CNT se dit dans le commentaire de la fonction.
library;

import '../achats/commandes.dart' show gesteValiderCommandeStock;
import '../parametres/parametres_clinique.dart' show TranchesCreances, pcDelaiPeremption, pcTranches;
import '../parametres/seuil_entier.dart' show seuilEntierA;

export '../parametres/seuil_entier.dart' show seuilEntierA, seuilSeme;

/// Le geste réservé qui valide une commande de stock gros (RG-04), tel que la fiche RBAC le porte.
const String astGesteValiderAchats = gesteValiderCommandeStock;

/// La forme d'un code patient : un sigle en capitales, la barre facultative de l'ancien format, le rang, l'année sur deux chiffres. Le sigle n'est pas imposé à la lecture.
final RegExp _reCodePatient = RegExp(r'^[A-Z]{2,6}/?(\d+)/(\d{2})$');

/// Lit un code patient : (rang, année sur deux chiffres), ou `null` s'il n'a pas la forme d'un code.
({int rang, String annee})? lireCodePatient(Object? code) {
  final m = _reCodePatient.firstMatch('${code ?? ''}');
  return m == null ? null : (rang: int.parse(m.group(1)!), annee: m.group(2)!);
}

/// Les bornes de la balance âgée : CNT n'a qu'UN réglage (`pcTranches`, paramètres de clinique datés) pour les patients ET les assureurs.
({int borne1, int borne2}) bornesBalanceAgeeA(Iterable<Map<String, Object?>> fichesParametres, String date) {
  final TranchesCreances t = pcTranches([for (final f in fichesParametres) f], date);
  return (borne1: t.courte, borne2: t.longue);
}

/// Les trois tranches d'une balance âgée, dans l'ordre : libellé, borne basse EXCLUE, borne haute INCLUSE (`null` : sans borne).
List<({String libelle, int min, int? max})> tranchesBalanceAgee(int borne1, int borne2) => [
      (libelle: 'Moins de $borne1 jours', min: -1000000, max: borne1),
      (libelle: 'De $borne1 à $borne2 jours', min: borne1, max: borne2),
      (libelle: 'Plus de $borne2 jours', min: borne2, max: null),
    ];

/// Le préavis de péremption en vigueur à [date] (jours), lu du paramètre de clinique daté.
int delaiPreavisPeremptionA(Iterable<Map<String, Object?>> fichesParametres, String date) => pcDelaiPeremption([for (final f in fichesParametres) f], date);

/// La durée au-delà de laquelle un article est dit « immobile » quand la question ne la dit pas : CNT n'a pas de réglage propre, la durée est celle de l'horizon par défaut des
/// questions (`assistant.horizonQuestionJours`), lue en base.
int joursArticlesImmobilesA(Iterable<Map<String, Object?>> fichesParametres, String date) => seuilEntierA(fichesParametres, 'assistant.horizonQuestionJours', date);

/// Un versement d'une facture tel que l'état le lit.
class VersementLu {
  const VersementLu({required this.montant, required this.type, required this.date});
  final num montant;
  final String type, date;
}

num _n(Object? v) => v is num ? v : num.tryParse('${v ?? ''}') ?? 0;

/// Les versements écrits d'une facture (`versementsCaisse`), contre-passations déduites ; à défaut, un versement implicite du mode unique de la pièce pour le montant payé.
List<VersementLu> versementsDeFacture(Map<String, Object?> facture, Iterable<Map<String, Object?>> versements) {
  final id = facture['id'];
  final siens = [for (final v in versements) if (v['factureId'] == id && v['statut'] != 'archive') v];
  if (siens.isNotEmpty) {
    final annules = {for (final v in siens) if (v['sens'] == 'contrepassation') '${v['annule']}'};
    return [
      for (final v in siens)
        if (v['sens'] != 'contrepassation' && !annules.contains('${v['id']}')) VersementLu(montant: _n(v['montant']), type: '${v['type']}', date: '${v['date'] ?? ''}'),
    ];
  }
  final paye = _n(facture['montantPaye']);
  if (paye <= 0) return const [];
  final jour = '${facture['dateReglement'] ?? facture['date'] ?? ''}';
  return [VersementLu(montant: paye, type: '${facture['modePaiement'] ?? ''}', date: jour.length >= 10 ? jour.substring(0, 10) : jour)];
}

/// Le libellé d'un type de versement : celui de sa fiche (`modalitesVersement`, famille type), sinon le code.
String libelleDeType(Iterable<Map<String, Object?>> typesFiches, Object? code, {String Function(String)? repli}) {
  final c = '${code ?? ''}';
  if (c.isEmpty) return 'Mode non renseigné';
  for (final f in typesFiches) {
    if ('${f['code']}' == c && f['famille'] == 'type') return '${f['libelle'] ?? c}';
  }
  return repli != null ? repli(c) : c;
}

/// Une fiche d'aide n'est citée par l'assistant que VALIDÉE, avec son validateur nommé et la date de sa validation : une fiche seulement proposée ne se cite jamais.
bool ficheAideCitable(Map<String, Object?> f) =>
    f['statut'] == 'validee' && '${f['validePar'] ?? f['validateurNom'] ?? ''}'.trim().isNotEmpty && '${f['valideLe'] ?? f['dateValidation'] ?? ''}'.trim().isNotEmpty;
