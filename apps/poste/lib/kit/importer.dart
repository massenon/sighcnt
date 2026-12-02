import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sigh_domaine/sigh_domaine.dart';

import '../shell/contexte_ecran.dart';
import 'bouton.dart';

/// Les jeux d'import que l'écran courant héberge (déclarés au manifeste, ouverts au profil) : posés par la coque au-dessus de l'écran, lus par un tableau VIDE pour proposer
/// l'importation sans quitter l'écran (la fenêtre d'import s'ouvre par-dessus). Absent : l'écran n'importe rien, ou le profil n'en a pas le droit. [ouvrir] est la fenêtre du bouton
/// « Importer les données » de l'en-tête (`ouvrirFenetreImport`) : UNE seule fenêtre, deux portes.
class JeuImportEcran extends InheritedWidget {
  const JeuImportEcran({super.key, required this.jeux, required this.ouvrir, required super.child});
  final List<DeclarationImport> jeux;
  final VoidCallback ouvrir;

  static JeuImportEcran? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<JeuImportEcran>();

  @override
  bool updateShouldNotify(JeuImportEcran o) => o.jeux.map((j) => j.id).join('|') != jeux.map((j) => j.id).join('|');
}

/// Le bouton d'import d'un tableau vide : « Importer » (même fenêtre, mêmes droits) quand l'écran déclare un jeu ; `null` sinon.
Widget? actionImporterTableauVide(BuildContext context) {
  final e = JeuImportEcran.maybeOf(context);
  final c = ContexteEcran.maybeOf(context);
  if (e == null || e.jeux.isEmpty || c == null) return null;
  // Seulement quand les données que les jeux alimentent sont ABSENTES : un tableau secondaire vide d'un écran qui a déjà ses données ne propose pas d'importer.
  final dejaDesDonnees = e.jeux.any((d) {
    final jeu = jeuImportParId(d.id);
    if (jeu == null) return false;
    return jeu.cibles.any((nom) {
      try {
        return c.magasin.collection(nom).actives.isNotEmpty;
      } catch (_) {
        return false;
      }
    });
  });
  if (dejaDesDonnees) return null;
  return BoutonSigh(
      key: Key('vide-importer-${e.jeux.first.id}'),
      libelle: 'Importer',
      icone: LucideIcons.fileUp,
      variante: VarianteBouton.secondaire,
      onPressed: e.ouvrir);
}
