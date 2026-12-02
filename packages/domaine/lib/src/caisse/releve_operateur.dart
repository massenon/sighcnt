/// L'IMPORT DU RELEVÉ D'OPÉRATEUR DE MOBILE MONEY (parité SIGH-CBG, 29/11/2026 ; lève le « NON FAIT : import du relevé d'opérateur » du lot PAIE-V2).
///
/// Le comptable COLLE le relevé de l'opérateur (une ligne par transaction : `référence ; montant`, éventuellement `; date`) : jamais un appel à un opérateur, jamais un fichier lu en silence.
/// Chaque ligne est rapprochée d'UN versement de mobile money par sa RÉFÉRENCE (comparée sans casse ni espace). Une ligne dont le montant égale celui du versement donne un pointage « rapproché »
/// par les règles du pointage manuel (`refusPointageMobileMoney`, `fichePointage`). Tout le reste est un refus NOMMÉ avec son geste et n'écrit rien : référence inconnue, doublon dans le
/// relevé, montant illisible, montant différent (l'écart se consigne par le pointage manuel, motif obligatoire), versement déjà rapproché.
library;

import 'rapprochement_mobile_money.dart';
import 'versements.dart' show RefusVersement;

const String codeReleveReferenceInconnue = 'RAPPROCHEMENT_REFERENCE_INCONNUE';
const String codeReleveMontantDifferent = 'RAPPROCHEMENT_MONTANT_DIFFERENT';
const String codeReleveDejaRapproche = 'RAPPROCHEMENT_DEJA_FAIT';
const String codeReleveDoublon = 'RAPPROCHEMENT_DOUBLON_RELEVE';
const String codeReleveMontantIllisible = 'RAPPROCHEMENT_MONTANT_INVALIDE';
const String codeReleveReferenceAmbigue = 'RAPPROCHEMENT_REFERENCE_AMBIGUE';

/// Une ligne du relevé de l'opérateur : la référence, le montant (`NaN` quand il est illisible), la date facultative `AAAA-MM-JJ`, son rang dans le texte collé.
class LigneReleveOperateur {
  const LigneReleveOperateur({required this.reference, required this.montant, this.date, this.numeroLigne = 0});
  final String reference;
  final num montant;
  final String? date;
  final int numeroLigne;
}

String _norme(String x) => x.replaceAll(RegExp(r'\s+'), '').toUpperCase();

/// Lit un relevé collé : séparateur `;` ou tabulation (sinon le dernier mot est le montant) ; montant avec espaces (milliers) et suffixe `FCFA`, `XOF` ou `F` admis ; troisième champ
/// facultatif : la date (`AAAA-MM-JJ` ou `JJ/MM/AAAA`). Les lignes vides sont ignorées.
List<LigneReleveOperateur> lireReleveOperateur(String texte) {
  final out = <LigneReleveOperateur>[];
  var i = 0;
  for (final brut in texte.split(RegExp(r'\r?\n'))) {
    i++;
    final l = brut.trim();
    if (l.isEmpty) continue;
    String ref, montant, date = '';
    if (RegExp(r'[;\t]').hasMatch(l)) {
      final p = l.split(RegExp(r'[;\t]')).map((x) => x.trim()).toList();
      ref = p[0];
      montant = p.length > 1 ? p[1] : '';
      date = p.length > 2 ? p[2] : '';
    } else {
      final k = l.lastIndexOf(RegExp(r'\s'));
      ref = k < 0 ? l : l.substring(0, k).trim();
      montant = k < 0 ? '' : l.substring(k + 1).trim();
    }
    final net = montant.replaceAll(RegExp(r'[\s  ]'), '').replaceAll(RegExp(r'(fcfa|xof|f)$', caseSensitive: false), '').replaceAll(',', '.');
    String? jour;
    final m1 = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(date);
    final m2 = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(date);
    if (m1 != null) jour = date;
    if (m2 != null) jour = '${m2.group(3)}-${m2.group(2)}-${m2.group(1)}';
    out.add(LigneReleveOperateur(reference: ref, montant: num.tryParse(net) ?? double.nan, date: jour, numeroLigne: i));
  }
  return out;
}

/// Le sort d'une ligne : la saisie du pointage à écrire (`releveReference`, `releveMontant`, `releveDate`) avec le versement visé, ou un refus nommé.
class IssueReleve {
  const IssueReleve({required this.ligne, this.versement, this.saisie, this.refus});
  final LigneReleveOperateur ligne;
  final Map<String, Object?>? versement;
  final Map<String, Object?>? saisie;
  final RefusVersement? refus;
  bool get ok => refus == null;
}

/// Rapproche chaque ligne du relevé d'un versement de mobile money. [versements] : `versementsCaisse` ; [pointages] : `pointagesMobileMoney` ; [jourDefaut] : la date de la ligne quand le relevé n'en
/// porte pas (aujourd'hui) ; [jourMax] : aujourd'hui. Ne lit ni n'écrit rien : le poste écrit les saisies recevables.
List<IssueReleve> rapprocherReleveOperateur(
  List<LigneReleveOperateur> lignes,
  List<Map<String, Object?>> versements,
  List<Map<String, Object?>> pointages, {
  required String jourDefaut,
  required String jourMax,
}) {
  final vus = <String>{};
  final out = <IssueReleve>[];
  for (final l in lignes) {
    IssueReleve refus(String code, String motif, String geste) => IssueReleve(ligne: l, refus: RefusVersement(code, motif, geste));
    final cle = _norme(l.reference);
    if (cle.isEmpty) {
      out.add(refus('RAPPROCHEMENT_RELEVE_REFERENCE_ABSENTE', 'Ligne ${l.numeroLigne} : la référence est vide.', 'Recopier la référence de la transaction telle que le relevé de l’opérateur la porte.'));
      continue;
    }
    if (!vus.add(cle)) {
      out.add(refus(codeReleveDoublon, 'Ligne ${l.numeroLigne}, référence « ${l.reference} » : elle figure deux fois dans le relevé collé ; une transaction ne se rapproche qu’une fois.', 'Retirer la ligne en double du relevé.'));
      continue;
    }
    if (l.montant.isNaN || l.montant <= 0 || l.montant != l.montant.truncateToDouble()) {
      out.add(refus(codeReleveMontantIllisible, 'Ligne ${l.numeroLigne}, référence « ${l.reference} » : le montant n’est pas un nombre entier de francs strictement positif.', 'Corriger le montant tel que le relevé de l’opérateur le porte.'));
      continue;
    }
    final cibles = [
      for (final x in versements)
        if (x['statut'] != 'archive' && x['modalite'] == 'mobile_money' && x['operateur'] != null && _norme('${x['referenceTransaction'] ?? ''}') == cle) x
    ];
    if (cibles.isEmpty) {
      out.add(refus(codeReleveReferenceInconnue, 'Ligne ${l.numeroLigne}, référence « ${l.reference} » : aucun versement de mobile money de la clinique ne porte cette référence.', 'Vérifier la référence ; la transaction n’est peut-être pas encore saisie à la caisse.'));
      continue;
    }
    if (cibles.length > 1) {
      out.add(refus(codeReleveReferenceAmbigue, 'Ligne ${l.numeroLigne}, référence « ${l.reference} » : ${cibles.length} versements la portent.', 'Rapprocher ces versements un à un par le pointage manuel.'));
      continue;
    }
    final v = cibles.single;
    if (etatRapprochement(pointages, v['id'], versement: v)['code'] == 'rapproche') {
      out.add(refus(codeReleveDejaRapproche, 'Ligne ${l.numeroLigne}, référence « ${l.reference} » : ce versement est déjà rapproché.', 'Rien à faire : un versement rapproché ne se repointe pas.'));
      continue;
    }
    final montantVerse = v['montant'] is num ? v['montant'] as num : num.tryParse('${v['montant']}') ?? double.nan;
    if (montantVerse != l.montant) {
      final ecart = l.montant - montantVerse;
      out.add(refus(codeReleveMontantDifferent, 'Ligne ${l.numeroLigne}, référence « ${l.reference} » : le relevé (${l.montant}) diffère du versement ($montantVerse), écart de ${ecart > 0 ? '+' : ''}$ecart francs.', 'Consigner l’écart par le pointage manuel du versement (motif obligatoire).'));
      continue;
    }
    final saisie = <String, Object?>{'releveReference': l.reference.trim(), 'releveMontant': l.montant, 'releveDate': l.date ?? jourDefaut};
    final r = refusPointageMobileMoney(v, pointagesDuVersement(pointages, v['id'], versement: v), saisie, jourMax);
    out.add(r != null ? IssueReleve(ligne: l, versement: v, refus: r) : IssueReleve(ligne: l, versement: v, saisie: saisie));
  }
  return out;
}
