/// LE NUMÉRO D'UNE SESSION DE CAISSE `SC-AAAA-nnnn` (PRD EX-24, Direction, 23/11/2026, section BK point 18) : rang PROVISOIRE par poste, puis rang DÉFINITIF de la mère.
///
/// Pourquoi : deux fileuls coupés de la mère qui ouvrent chacun une session tireraient le même rang d'une série `SC-2026-nnnn` ; seul le rang de la mère est unique (même principe que le
/// code patient et que la commande de stock gros du lot CMD).
///
///  1. Une session ouverte sur un FILEUL porte une référence PROVISOIRE `SC-<année de la pièce>-P<poste>-nnnn` (le rang suit les provisoires de CE poste et de cette année). L'année est celle de
///     la DATE DE LA PIÈCE par la fabrique unique `anneeDePiece` (jamais une constante).
///  2. La MÈRE attribue le rang DÉFINITIF `SC-<année>-nnnn` à l'adoption (le plus grand rang définitif de cette année, plus un). Les provisoires ne comptent pas dans la série.
///  3. Une référence définitive ne se réécrit JAMAIS (une pièce émise ne se réécrit pas) : refus nommé `SESSION_NUMERO_FIGE` à la mère, sur l'écriture d'un autre poste qui la changerait.
///  4. Le numéro n'entre PAS dans l'identité de la session (`SES-<empreinte de l'agent, du guichet et de la date d'ouverture>`) : il est provisoire puis réécrit une seule fois par la mère.
///  5. Un DOUBLON est MARQUÉ, jamais corrigé en silence : tant que la mère n'a pas répondu, deux sessions de deux postes ne portent jamais la même référence provisoire (le poste est dans la
///     référence) ; si deux fileuls portent la même étiquette de poste, [sessionsEnDoublonProvisoire] les nomme pour que l'écran les signale.
library;

import '../numerotation/reference_annuelle.dart' show anneeDePiece;
import '../numerotation/numerotation.dart' show estNumeroDefinitif, estNumeroProvisoire, numeroDefinitifDuProvisoire, numeroProvisoirePoste;

/// La série du référentiel de numérotation qui porte le numéro d'une session de caisse.
const String serieSession = 'caisse.sessions';

/// Une référence `SC-AAAA-P<poste>-nnnn` : attribuée par un fileul, en attente du rang de la mère. Le format est celui de la série `caisse.sessions`.
bool estNumeroSessionProvisoire(Object? r) => estNumeroProvisoire(serieSession, r);

/// Une référence définitive `SC-AAAA-nnnn` (celle de la mère, ou celle d'une session ouverte sur la mère).
bool estNumeroSessionDefinitif(Object? r) => estNumeroDefinitif(serieSession, r);

/// Le numéro PROVISOIRE d'une session ouverte sur le fileul [poste] : l'année est celle de la date de la pièce, le rang suit les provisoires de CE poste et de cette année déjà écrites dans
/// [sessions] (archivées comprises). [poste] : lettres et chiffres seuls (le reste est retiré), `X` s'il n'en reste aucun.
String numeroSessionProvisoire({required Object? date, required String poste, required Iterable<Map<String, Object?>> sessions, required DateTime maintenant}) =>
    numeroProvisoirePoste(serieSession, date: date, annee: anneeDePiece(date, maintenant), poste: poste, existants: sessions, champ: 'numero');

/// LA MÈRE : le rang DÉFINITIF de la session dont le numéro provisoire est [provisoire]. L'année est celle de la provisoire ; le rang est le plus grand rang DÉFINITIF de cette année parmi
/// [numerosExistants], plus un. `null` si [provisoire] n'en est pas une (un numéro définitif ne se réécrit jamais).
String? numeroSessionDefinitif(String provisoire, Iterable<String> numerosExistants) => numeroDefinitifDuProvisoire(serieSession, provisoire, numerosExistants);

/// Le refus nommé de la garde du numéro : code, motif, geste.
class RefusNumeroSession {
  const RefusNumeroSession(this.code, this.motif, this.geste);
  final String code;
  final String motif;
  final String geste;
}

/// LA MÈRE, sur une MODIFICATION reçue d'un autre poste : une référence DÉFINITIVE ne se réécrit jamais. Sans cette garde un poste pourrait poser `SC-2026-9999` et décaler le rang définitif de
/// toutes les sessions suivantes. [avant] : la fiche d'avant ; [apres] : la fiche telle qu'elle serait.
RefusNumeroSession? refusRejeuNumeroSession(Map<String, Object?>? avant, Map<String, Object?> apres) {
  if (avant != null && estNumeroSessionDefinitif(avant['numero']) && '${apres['numero'] ?? ''}' != '${avant['numero']}') {
    return RefusNumeroSession('SESSION_NUMERO_FIGE', 'Le numéro ${avant['numero']} de la session est définitif : il ne se réécrit pas (écriture reçue : « ${apres['numero'] ?? ''} »).',
        'Laisser le numéro que la mère a attribué ; une erreur se corrige par une écriture motivée, jamais par un autre numéro.');
  }
  return null;
}

/// Les sessions qui portent le MÊME numéro provisoire (deux fileuls de même étiquette de poste coupés de la mère) : le doublon est MARQUÉ jusqu'au rang de la mère, jamais corrigé en silence.
/// Rend, pour chaque numéro provisoire partagé, les identifiants des sessions concernées.
Map<String, List<String>> sessionsEnDoublonProvisoire(Iterable<Map<String, Object?>> sessions) {
  final par = <String, List<String>>{};
  for (final s in sessions) {
    final n = '${s['numero'] ?? ''}';
    if (s['statut'] == 'archive' || !estNumeroSessionProvisoire(n)) continue;
    par.putIfAbsent(n, () => []).add('${s['id']}');
  }
  par.removeWhere((_, ids) => ids.length < 2);
  return par;
}
