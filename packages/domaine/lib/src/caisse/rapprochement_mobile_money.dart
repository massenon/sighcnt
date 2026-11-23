/// LE RAPPROCHEMENT MOBILE MONEY PAR LA RÉFÉRENCE (lot PAIE-V2, Direction, 23/11/2026, point 12 ; section BI).
///
/// Port de `prototype_html/assets/js/parcours.js` (bloc « LE RAPPROCHEMENT MOBILE MONEY PAR LA RÉFÉRENCE » : `refusPointageMM`, `etatRapprochementMM`, `versementsMobileMoney`,
/// `totauxMobileMoneyParOperateur`, la garde de `pointagesMobileMoney`). Vecteurs : `test/vecteurs/rapprochement_mm.json` (`prototype_html/build/vecteurs-rapprochement-mm.js`, tirés de la maquette
/// ouverte dans Chrome).
///
/// Le comptable POINTE un versement de mobile money contre le relevé de l'opérateur qu'il saisit à la main (montant, référence, date) : jamais d'appel à un opérateur. Le pointage est VERSIONNÉ et SIGNÉ
/// (une fiche par version, jamais réécrite) ; l'état d'un versement est celui de sa dernière version : à rapprocher, rapproché, écart (nommé en francs, motivé). Un rapproché ne se repointe pas.
library;

import '../format/format_fr.dart';
import '../format/js.dart';
import 'versements.dart' show RefusVersement;

/// Le geste réservé de la fiche RBAC (jamais un nom de rôle) ; d'origine l'administrateur, la Directrice Administrative et le comptable (proposition à valider).
const String gesteRapprocherMobileMoney = 'rapprocher_mobile_money';

const String collectionPointagesMobileMoney = 'pointagesMobileMoney';

double _n(Object? v) => nombreOuZero(v);

String _norme(Object? x) => '${x ?? ''}'.replaceAll(RegExp(r'\s+'), '').toUpperCase();

String _jour(Object? d) => '$d'.length >= 10 ? '$d'.substring(0, 10) : '$d';

/// Les pointages d'un versement, de la première à la dernière version (les archivés n'y sont pas).
/// Le lien est l'identifiant du versement, ou, ENTRE POSTES (l'identifiant local d'un versement n'est pas le même partout), le trio pièce, opérateur et référence de la transaction ([versement]).
List<Map<String, Object?>> pointagesDuVersement(List<Map<String, Object?>> pointages, Object? versementId, {Map<String, Object?>? versement}) {
  bool meme(Map<String, Object?> p) =>
      p['versementId'] == versementId ||
      (versement != null &&
          '${p['factureNumero'] ?? ''}'.isNotEmpty &&
          p['factureNumero'] == versement['factureNumero'] &&
          p['operateur'] == versement['operateur'] &&
          _norme(p['referenceTransaction']) == _norme(versement['referenceTransaction']));
  final l = [for (final p in pointages) if (p['statut'] != 'archive' && meme(p)) p];
  l.sort((a, b) => _n(a['version']).compareTo(_n(b['version'])));
  return l;
}

/// L'état d'un versement : `a_rapprocher`, `rapproche` ou `ecart` (avec l'écart et la version).
Map<String, Object?> etatRapprochement(List<Map<String, Object?>> pointages, Object? versementId, {Map<String, Object?>? versement}) {
  final l = pointagesDuVersement(pointages, versementId, versement: versement);
  if (l.isEmpty) return {'code': 'a_rapprocher', 'libelle': 'À rapprocher', 'version': 0};
  final d = l.last;
  return d['etat'] == 'rapproche'
      ? {'code': 'rapproche', 'libelle': 'Rapproché', 'version': d['version']}
      : {'code': 'ecart', 'libelle': 'Écart de ${_n(d['ecart']) > 0 ? '+' : ''}${money(d['ecart'])}', 'ecart': d['ecart'], 'version': d['version']};
}

/// Contrôle PUR d'un pointage : null si recevable, sinon le refus nommé (code, motif, geste). [saisie] : `releveMontant`, `releveReference`, `releveDate`, `motif` ; [jourMax] : aujourd'hui.
RefusVersement? refusPointageMobileMoney(Map<String, Object?>? v, List<Map<String, Object?>> existants, Map<String, Object?> saisie, String jourMax) {
  if (v == null) return const RefusVersement('RAPPROCHEMENT_VERSEMENT_INCONNU', 'Le versement à rapprocher n’existe pas.', 'Choisir un versement de la liste.');
  if (v['modalite'] != 'mobile_money' || v['operateur'] == null || '${v['operateur']}'.isEmpty) {
    return const RefusVersement('RAPPROCHEMENT_NON_MOBILE_MONEY', 'Seul un versement de mobile money se rapproche d’un relevé d’opérateur.', 'Choisir un versement de mobile money.');
  }
  final brut = saisie['releveMontant'];
  final n = brut is num ? brut.toDouble() : (brut is String && brut.trim().isNotEmpty ? double.tryParse(brut.trim()) : null);
  if (n == null || !n.isFinite || n != n.floorToDouble() || n <= 0) {
    return RefusVersement('RAPPROCHEMENT_MONTANT_INVALIDE', 'Le montant du relevé est un nombre entier de francs strictement positif (reçu « ${brut ?? ''} »).',
        'Saisir le montant tel que le relevé de l’opérateur le porte.');
  }
  final date = '${saisie['releveDate'] ?? ''}';
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date) || date.compareTo(jourMax) > 0) {
    return RefusVersement('RAPPROCHEMENT_DATE_INVALIDE', 'La date du relevé est illisible ou dans le futur (reçu « $date »).', 'Saisir la date de l’opération au relevé (AAAA-MM-JJ, au plus aujourd’hui).');
  }
  if (_norme(saisie['releveReference']).isEmpty) {
    return const RefusVersement('RAPPROCHEMENT_RELEVE_REFERENCE_ABSENTE', 'La référence du relevé est obligatoire : c’est elle qui rapproche le versement de la ligne du relevé.',
        'Recopier la référence de la transaction telle que le relevé de l’opérateur la porte.');
  }
  if (_norme(saisie['releveReference']) != _norme(v['referenceTransaction'])) {
    return RefusVersement('RAPPROCHEMENT_REFERENCE_DIFFERENTE',
        'La référence du relevé (${saisie['releveReference']}) n’est pas celle du versement (${(v['referenceTransaction'] == null || '${v['referenceTransaction']}'.isEmpty) ? 'aucune' : v['referenceTransaction']}).',
        'Vérifier la ligne du relevé : une autre référence est une autre transaction.');
  }
  final d = existants.isEmpty ? null : existants.last;
  if (d != null && d['etat'] == 'rapproche') {
    return RefusVersement('RAPPROCHEMENT_DEJA_RAPPROCHE', 'Ce versement est déjà rapproché (version ${d['version']}) : un pointage rapproché ne se reprend pas.', 'Rien à faire ; une erreur se signale à la Direction.');
  }
  final ecart = n - _n(v['montant']);
  if (ecart != 0 && '${saisie['motif'] ?? ''}'.trim().length < 3) {
    return RefusVersement('RAPPROCHEMENT_ECART_SANS_MOTIF',
        'Le relevé (${money(n)}) diffère du versement (${money(v['montant'])}) : écart de ${ecart > 0 ? '+' : ''}${money(ecart)}. Un motif est obligatoire.',
        'Saisir le motif de l’écart (frais d’opérateur, erreur de saisie, versement partiel).',
        reste: ecart);
  }
  return null;
}

/// La FICHE du pointage (version suivante, écart et état calculés, signature) : à poser par le poste. [signePar], [signeRole], [signeLe] : l'agent de la session, son rôle, l'instant.
Map<String, Object?> fichePointage(Map<String, Object?> v, List<Map<String, Object?>> existants, Map<String, Object?> saisie,
    {required String signePar, required String signeRole, required String signeLe}) {
  final brut = saisie['releveMontant'];
  final n = brut is num ? brut.toDouble() : double.parse('${brut}'.trim());
  final ecart = n - _n(v['montant']);
  final motif = '${saisie['motif'] ?? ''}'.trim();
  return {
    'versementId': v['id'],
    'factureNumero': v['factureNumero'],
    'operateur': v['operateur'],
    'operateurLibelle': v['operateurLibelle'],
    'referenceTransaction': v['referenceTransaction'],
    'montantVersement': _n(v['montant']),
    'releveMontant': n,
    'releveReference': '${saisie['releveReference']}'.trim(),
    'releveDate': '${saisie['releveDate']}',
    'ecart': ecart,
    'etat': ecart == 0 ? 'rapproche' : 'ecart',
    'version': existants.length + 1,
    'signePar': signePar,
    'signeRole': signeRole,
    'signeLe': signeLe,
    if (ecart != 0 || motif.isNotEmpty) 'motif': motif,
  };
}

/// Les versements de mobile money filtrés (`operateur`, `du`, `au`, `reference`, `etat`), du plus récent au plus ancien, chacun avec son état.
List<({Map<String, Object?> versement, Map<String, Object?> etat})> versementsMobileMoney(List<Map<String, Object?>> versements, List<Map<String, Object?>> pointages, [Map<String, Object?> filtre = const {}]) {
  final ref = _norme(filtre['reference']);
  final rows = [
    for (final v in versements)
      if (v['statut'] != 'archive' && v['modalite'] == 'mobile_money' && v['operateur'] != null)
        if (_ok(filtre['operateur'], (x) => v['operateur'] == x) &&
            _ok(filtre['du'], (x) => _jour(v['date']).compareTo('$x') >= 0) &&
            _ok(filtre['au'], (x) => _jour(v['date']).compareTo('$x') <= 0) &&
            (ref.isEmpty || _norme(v['referenceTransaction']).contains(ref)))
          (versement: v, etat: etatRapprochement(pointages, v['id'], versement: v))
  ].where((x) => _ok(filtre['etat'], (e) => x.etat['code'] == e)).toList();
  rows.sort((a, b) => '${b.versement['horodatage']}'.compareTo('${a.versement['horodatage']}'));
  return rows;
}

bool _ok(Object? f, bool Function(Object) t) => f == null || '$f'.isEmpty || t(f);

/// Totaux par opérateur : `{operateur, libelle, nb, montant, rapproches, ecarts, aRapprocher}`, dans l'ordre alphabétique des codes.
List<Map<String, Object?>> totauxMobileMoneyParOperateur(List<({Map<String, Object?> versement, Map<String, Object?> etat})> rows) {
  final t = <String, Map<String, Object?>>{};
  for (final x in rows) {
    final v = x.versement;
    final o = t.putIfAbsent('${v['operateur']}', () => {'operateur': '${v['operateur']}', 'libelle': v['operateurLibelle'] ?? '${v['operateur']}', 'nb': 0, 'montant': 0.0, 'rapproches': 0, 'ecarts': 0, 'aRapprocher': 0});
    o['nb'] = (o['nb']! as int) + 1;
    o['montant'] = (o['montant']! as double) + _n(v['montant']);
    final k = x.etat['code'] == 'rapproche' ? 'rapproches' : (x.etat['code'] == 'ecart' ? 'ecarts' : 'aRapprocher');
    o[k] = (o[k]! as int) + 1;
  }
  final codes = t.keys.toList()..sort();
  return [for (final c in codes) t[c]!];
}

/// LE REJEU (synchronisation, famille A) : la mère REFAIT le contrôle d'un pointage arrivé d'un autre poste (le moteur refuse aussi) : versement connu et de mobile money, référence égale, écart motivé,
/// version SUIVANTE, écart et état cohérents, signature. Retourne le refus nommé, ou null. [versement] : la fiche du versement connue de la mère (null : inconnu).
RefusVersement? refusRejeuPointage(Map<String, Object?>? versement, List<Map<String, Object?>> existants, Map<String, Object?> entrant, String jourMax) {
  final r = refusPointageMobileMoney(versement, existants, entrant, jourMax);
  if (r != null) return r;
  final v = versement!;
  if (_n(entrant['version']) != existants.length + 1) {
    return RefusVersement('POINTAGE_VERSION_INCOHERENTE', 'La version doit être la suivante (${existants.length + 1}).', 'Rejouer le pointage depuis l’état courant du versement.');
  }
  final ecart = _n(entrant['releveMontant']) - _n(v['montant']);
  if (_n(entrant['ecart']) != ecart || entrant['etat'] != (ecart == 0 ? 'rapproche' : 'ecart')) {
    return const RefusVersement('POINTAGE_ECART_INCOHERENT', 'L’écart et l’état se calculent du relevé et du versement.', 'Recalculer le pointage.');
  }
  if ('${entrant['signePar'] ?? ''}'.isEmpty || '${entrant['signeLe'] ?? ''}'.isEmpty) {
    return const RefusVersement('POINTAGE_NON_SIGNE', 'Un pointage porte qui l’a signé et quand.', 'Signer le pointage.');
  }
  return null;
}
