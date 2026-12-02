import 'package:sigh_domaine/sigh_domaine.dart' as d;

import 'magasin.dart';

/// LES PARAMÈTRES DE L'AIB LUS EN BASE à une date (collection `parametresAib`, versionnée) : base de la retenue sur les factures fournisseurs, branchement de l'IFU, taux de repli,
/// longueur de l'IFU, comptes de l'AIB. Portage de SIGH-CBG (29/11/2026). Ils vivent À CÔTÉ du barème de la clinique (`baremeAib`, `reglagesAib` du lot FISC-2) : le barème tient les taux
/// par situation, ces paramètres tiennent ce que le barème ne dit pas. Aucune valeur n'est lue dans le code : la graine ne sert qu'à amorcer la collection et à répondre quand elle est
/// vide.

/// Sème la graine de la collection (une version 1 par rubrique, marquée « à valider ») quand la rubrique n'a encore aucune fiche : EN MÉMOIRE et sans journal (valeur d'attente, pas
/// une décision), idempotent, jamais d'écrasement. Comme `AibPoste.amorcer` pour le barème.
void amorcerParametresAib(Magasin m) {
  final col = m.collection(d.cpaCollection);
  final rubriques = {for (final f in col.toutes) '${f['rubrique']}'};
  for (final f in d.cpaFichesGraine()) {
    if (!rubriques.contains('${f['rubrique']}')) col.ajouterSansJournal({...f, 'creeLe': '2026-11-09', 'creePar': 'Semence du socle'});
  }
}

/// Les paramètres en vigueur à [date] (base, branchement IFU, repli, longueur de l'IFU).
d.CpdParametresAib parametresAib(Magasin m, DateTime date) {
  amorcerParametresAib(m);
  return d.cpaParametresALaDate(m.collection(d.cpaCollection).actives, date);
}

/// Les COMPTES de l'AIB en vigueur à [date] : AIB subi, AIB retenu, imputation, fournisseur. Un moteur de pièce les lit À LA DATE DE LA PIÈCE ; [d.CpdComptesAib.deLaGraine] dit quand rien
/// n'est enregistré.
d.CpdComptesAib comptesAib(Magasin m, DateTime date) {
  amorcerParametresAib(m);
  return d.cpaComptesALaDate(m.collection(d.cpaCollection).actives, date);
}
