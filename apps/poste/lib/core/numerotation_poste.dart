import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:sigh_domaine/sigh_domaine.dart';

import '../donnees/magasin.dart';

/// LE RÉFÉRENTIEL DE NUMÉROTATION BRANCHÉ SUR LE MAGASIN (lot 2, 16/11/2026).
///
/// La fabrique du domaine (`numeroSuivant`, `numeroFormate`, `racineNumero`…) lit un registre de processus ; ce fichier l'alimente avec les versions
/// ACTIVES de la collection `seriesNumerotation` : au démarrage du poste, puis à chaque écriture de la collection — une version écrite à la mère, ou reçue
/// par la synchronisation chez un fileul (famille R), s'applique aux pièces suivantes sans redémarrage. Même mécanisme que l'identité de la clinique.
/// Une collection vide laisse les SEMENCES faire foi (formats du code au 16/11/2026, « à valider »).

/// Change à chaque application : l'écran d'administration des séries se reconstruit.
final ValueNotifier<int> versionNumerotation = ValueNotifier<int>(0);

/// Applique les versions du magasin au registre de numérotation.
void appliquerNumerotation(Magasin m) {
  Numerotation.appliquer(m.collection(colSeriesNumerotation).toutes);
  // Appliquée pendant une construction (ouverture de la coque), l'annonce attend la fin de l'image : notifier en pleine construction est refusé par le cadre.
  final liant = SchedulerBinding.instance;
  if (liant.schedulerPhase == SchedulerPhase.persistentCallbacks) {
    liant.addPostFrameCallback((_) => versionNumerotation.value++);
  } else {
    versionNumerotation.value++;
  }
}

final Expando<VoidCallback> _branches = Expando<VoidCallback>('numerotation');

/// Branche le registre sur le magasin : application immédiate, puis à chaque changement de la collection. Idempotent.
void brancherNumerotation(Magasin m) {
  appliquerNumerotation(m);
  if (_branches[m] != null) return;
  void ecoute() => appliquerNumerotation(m);
  m.collection(colSeriesNumerotation).addListener(ecoute);
  _branches[m] = ecoute;
}

/// MODIFIER UNE SÉRIE (lot numérotation, 29/11/2026) : écrit une VERSION DATÉE de `seriesNumerotation` sur la MÈRE (ou un poste autonome), sous le geste réservé `numerotation_modifier`,
/// journalisée (RG-12). Un poste rattaché ([fileul]) ne l'écrit pas (famille R) : refus nommé `NUMEROTATION_DE_LA_MERE`. Les contrôles sont ceux du domaine ([serieControler]), refaits ici
/// même si l'écran a retiré la commande (un bouton absent ne protège rien).
({RefusValidation? refus, Fiche? version}) modifierSerieNumerotation(Magasin m, String code, Map<String, Object?> valeurs, String dateEffet,
    {required String role, required String acteur, required bool fileul, String? motif}) {
  final fiches = m.collection(colSeriesNumerotation).toutes;
  final c = serieControler(code: code, valeurs: valeurs, dateEffet: dateEffet, role: role, acteur: acteur, fileul: fileul, fiches: fiches, maintenant: m.horloge(), motif: motif);
  if (c.refus != null) return (refus: c.refus, version: null);
  if (c.sansEffet) {
    return (refus: const RefusValidation('DEJA_EN_VIGUEUR', 'La série a déjà ce format à cette date : aucune version n’est écrite.', 'Aucun'), version: null);
  }
  final avant = serieALaDate(code, fiches, dateEffet).toJson();
  final v = m.collection(colSeriesNumerotation).inserer(c.version!).fiche;
  m.journaliser('Modification d’une série de numérotation (geste réservé)', 'CFG', 'Série de numérotation', code, avant, {...c.version!, 'par': acteur, 'rôle': role});
  return (refus: null, version: v);
}
