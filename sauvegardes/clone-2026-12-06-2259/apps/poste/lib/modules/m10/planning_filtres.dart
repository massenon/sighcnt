import 'package:sigh_domaine/sigh_domaine.dart';

import '../../donnees/magasin.dart';
import '../../donnees/planning_rh_poste.dart';
import '../../shell/contexte_ecran.dart';
import 'rhb_commun.dart';

/// LES FILTRES AVANCÉS DU PLANNING, UNE SEULE SOURCE : l'écran « Planning & gardes » (grille et registre) ET les états imprimés lisent la même logique. Les valeurs sont celles des onze champs de la barre
/// (texte vide : critère inactif ; `__individuel` et `__aucun` sont les deux valeurs particulières des listes « Régime » et « Validé par »).
class FiltresPlanning {
  const FiltresPlanning({this.q = '', this.agent = '', this.matricule = '', this.service = '', this.fonction = '', this.regime = '', this.type = '', this.validation = '', this.validePar = '', this.du = '', this.au = ''});
  final String q, agent, matricule, service, fonction, regime, type, validation, validePar, du, au;

  /// L'agent est-il retenu ? [pourVacation] : ne tient compte que des critères de personne (agent, matricule, service, fonction).
  bool agentRetenu(ContexteEcran c, PlanningRhPoste p, Fiche e, {bool pourVacation = false}) {
    if (agent.isNotEmpty && e['id'] != agent) return false;
    if (matricule.isNotEmpty && e['matricule'] != matricule) return false;
    if (service.isNotEmpty && !ServicesClinique.memeService(e['service'], service)) return false;
    if (fonction.isNotEmpty && e['fonction'] != fonction) return false;
    if (pourVacation) return true;
    if (regime.isNotEmpty) {
      final r = p.regimeALaDate(e, iso(c.aujourdhui));
      if (regime == '__individuel' ? !r.individuel : r.categorie != regime) return false;
    }
    final rech = q.trim().toLowerCase();
    if (rech.isNotEmpty && !'${e['nomComplet']} ${e['matricule']} ${e['poste'] ?? ''}'.toLowerCase().contains(rech)) return false;
    return true;
  }

  /// La vacation [v] est-elle retenue (type, période, validation, validateur, régime, et l'agent qui la porte) ?
  bool vacationRetenue(ContexteEcran c, PlanningRhPoste p, Fiche v, Map<String, Fiche> personnel) {
    if (type.isNotEmpty && v['type'] != type) return false;
    final d = '${v['date']}';
    if (du.isNotEmpty && d.compareTo(du) < 0) return false;
    if (au.isNotEmpty && d.compareTo(au) > 0) return false;
    final etat = v['validationEtat'] == null || v['validationEtat'] == '' ? vacationEtatValidee : '${v['validationEtat']}';
    if (validation.isNotEmpty && etat != validation) return false;
    if (validePar.isNotEmpty && ((v['validePar'] == null || v['validePar'] == '') ? '__aucun' : '${v['validePar']}') != validePar) return false;
    if (regime.isNotEmpty) {
      final derog = (v['derogations'] as List?)?.isNotEmpty ?? false;
      final lib = (v['regimeLibelle'] != null && v['regimeLibelle'] != '') ? '${v['regimeLibelle']}' : rhbRegimeDe(rhbActives(c, 'regimesTravail'), '${v['fonction']}')?.libelle;
      if (regime == '__individuel' ? !derog : lib != regime) return false;
    }
    final e = personnel['${v['employeId']}'];
    if (e != null && !agentRetenu(c, p, e, pourVacation: true)) return false;
    if (e == null && (agent.isNotEmpty || matricule.isNotEmpty || service.isNotEmpty || fonction.isNotEmpty)) return false;
    final rech = q.trim().toLowerCase();
    if (rech.isNotEmpty && !'${v['employe'] ?? ''} ${e?['matricule'] ?? ''} ${rhbTypePlanningLabel(v['type'])} ${v['service'] ?? ''}'.toLowerCase().contains(rech)) return false;
    return true;
  }
}
