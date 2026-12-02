import 'dart:async';

import 'package:sigh_poste/donnees/session_caisse_poste.dart';
import 'package:sigh_poste/shell/coque.dart';

/// Les bancs écrits avant le 03/11/2026 supposent la mise en page « panneau du méga-menu ouvert » (hauteurs de liste, éléments construits). Ils la gardent ;
/// le défaut LIVRÉ (panneau replié) est mesuré par `coque_test.dart`, qui le rétablit.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  CoquePoste.panneauOuvertAuDemarrage = true;
  // Lot SESS-CAISSE : les essais qui n'ont pas la session pour objet n'ouvrent pas une caisse à chaque fiche ; `m8_sessions_caisse_test.dart` remet le verrou et le prouve.
  SessionCaissePoste.desactiveEnEssai = true;
  await testMain();
}
