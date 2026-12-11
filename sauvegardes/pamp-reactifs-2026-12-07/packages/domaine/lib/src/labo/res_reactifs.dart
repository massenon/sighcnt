/// LES RÉACTIFS NON VISÉS SONT BLOQUÉS AU LABORATOIRE (Direction, 06/12/2026, point 6 quinquies de la passe d'intégration) : un lot de réactifs reçu par un PV de réception qui
/// n'a pas le VISA DU BIOLOGISTE (ou qui conclut « Non conforme ») ne s'utilise pas. La règle est celle des achats (`achRefusUtilisationReactifs`) : ce fichier la RELIE à la
/// saisie d'un résultat — un lot saisi dans une variable de traçabilité de type « lot » est retrouvé sur les bons de livraison (`lignes[].lot`), puis sur le PV de réactifs de ce
/// bon (`livraisonRef`). Un lot qu'aucun bon de livraison ne porte (stock d'ouverture, saisie libre) n'est pas jugé ici : aucun PV ne le couvre, rien n'est présumé.
library;

import '../achats/achats_v2.dart' show AchRefus, achRefusUtilisationReactifs;
import '../achats/pv_reception.dart' show natureReactifs;

String _t(Object? v) => v == null ? '' : '$v'.trim();

/// Le refus d'utiliser les lots saisis dans [valeurs] (variables [variables] de l'examen), ou `null`. [livraisons] : les bons de livraison ; [pvs] : les PV de réception.
/// Le refus NOMME le lot et le PV.
AchRefus? resRefusLotsReactifs({
  required Iterable<Map<String, Object?>> variables,
  required Map<String, Object?> valeurs,
  required Iterable<Map<String, Object?>> livraisons,
  required Iterable<Map<String, Object?>> pvs,
}) {
  final lots = <String>{
    for (final v in variables)
      if (v['type'] == 'lot' && _t(valeurs['${v['code']}']).isNotEmpty) _t(valeurs['${v['code']}'])
  };
  for (final lot in lots) {
    final refs = <String>{
      for (final l in livraisons)
        if (l['statut'] != 'archive' && (l['lignes'] as List? ?? const []).whereType<Map>().any((x) => _t(x['lot']) == lot)) _t(l['reference'])
    }..remove('');
    for (final pv in pvs) {
      if (pv['statut'] == 'archive' || pv['nature'] != natureReactifs || !refs.contains(_t(pv['livraisonRef']))) continue;
      final r = achRefusUtilisationReactifs(pv);
      if (r != null) return AchRefus(r.code, 'Lot $lot : ${r.motif}', r.geste);
    }
  }
  return null;
}
