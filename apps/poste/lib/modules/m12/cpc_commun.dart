import 'package:flutter/material.dart';
import 'package:sigh_domaine/sigh_domaine.dart';

import '../../donnees/circuit_cloture_poste.dart';
import '../../donnees/magasin.dart';
import '../../kit/kit.dart';
import '../../shell/contexte_ecran.dart';
import '../m7/besoins_commun.dart' show notifierPoste;
export 'cpa_commun.dart';

/// Aucun document fiscal déposé n'est importé en base : l'écran le DIT au lieu de montrer des zéros qui se liraient comme des soldes (la liasse déposée et le classeur de l'exercice de référence
/// sont des données importées et datées, plus des constantes du code). [quoi] : « liasse déposée » ou « classeur de l'exercice de référence ».
Widget noteSansDocumentFiscal(String quoi) => NoteSigh(
    '${quoi.startsWith('classeur') ? 'Aucun $quoi n’est encore importé.' : 'Aucune $quoi n’est encore importée.'} Il s’importe depuis « Import de la liasse fiscale » ; sans lui, aucun chiffre n’est affiché.',
    ton: TonSigh.attention);

/// Briques communes à la tranche M12 « synthèse, exercices, pilotage » (états financiers, baseline 2025, échéances, clôture, ouverture, BFR, coût à
/// l'activité). Les règles chiffrées vivent dans `packages/domaine/lib/src/comptabilite/cpc_*.dart`.

/// `exercices()` amorce la collection (une fiche par année portée par le journal, l'horloge et la liasse déposée). À appeler AVANT le premier rendu :
/// insérer pendant un rendu déclencherait les écouteurs en pleine construction.
///
/// LOT CLO C4 : l'ouverture elle-même est [ouvrirExercices] (donnees/circuit_cloture_poste.dart), la même que celle de la tâche quotidienne du poste. Rend les années ouvertes.
List<int> amorcerExercices(Magasin m, DateTime auj) {
  final ouvertes = ouvrirExercices(m, auj);
  // La table PARAMÉTRABLE des comptes de résultat (131 bénéfice, 139 perte) : amorcée une fois, modifiable ensuite.
  final cr = m.collection('comptesResultat');
  if (cr.toutes.isEmpty) {
    for (final f in cpcComptesResultatDefaut) {
      cr.inserer({...f});
    }
  }
  return ouvertes;
}

List<Fiche> exercicesActifs(Magasin m) => cpcListeExercices(m.collection('exercices').toutes);

/// Le nom de l'agent porté par chaque geste (RG-12) : celui de l'agent de la session (A1, E800 levé). L'IDENTIFIANT ([acteurIdDe]) sert aux contrôles
/// de séparation des tâches ; le nom, à l'affichage et aux pièces.
String acteurDe(ContexteEcran c) => acteurNom(c);

/// L'identifiant du compte de l'agent : la clé de « demandeur différent du validateur », jamais le libellé du rôle.
String acteurIdDe(ContexteEcran c) => acteur(c).utilisateurId;

/// L'écran d'un contrôle de pré-clôture, nommé comme au manifeste (« → Écritures comptables »).
const Map<String, String> libellesEcransM12 = {
  'm12-ecritures': 'Écritures comptables',
  'm12-balance': 'Balance générale & âgée',
  'm12-ouverture': 'Bilan d’ouverture & à-nouveaux',
  'm12-grand-livre': 'Grand livre',
};

/// Un refus d'écriture par la garde de la collection : toast nommé (le journal est déjà écrit par la collection).
bool refuseSiClos(BuildContext ctx, void Function() ecriture) {
  try {
    ecriture();
    return false;
  } on EcritureRefusee catch (e) {
    ToastsSigh.afficher(ctx, 'Écriture refusée.', type: TypeToast.erreur, detail: e.motif);
    return true;
  }
}

/// `PR.notifier` : une notification de POSTE.
void notifier(ContexteEcran c, {required String type, required String poste, required String libelle, String? detail, String priorite = 'normale', String? reference}) =>
    notifierPoste(c.magasin, {'type': type, 'poste': poste, 'libelle': libelle, 'detail': detail, 'priorite': priorite, 'reference': reference}, c.aujourdhui);
