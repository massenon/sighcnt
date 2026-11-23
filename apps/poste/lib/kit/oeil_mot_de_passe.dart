import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/jetons_shell.dart';

/// Libellés de l'œil (infobulle et accessibilité) : le même texte pour tous les champs.
const libelleOeilAfficher = 'Afficher le mot de passe';
const libelleOeilMasquer = 'Masquer le mot de passe';

/// Le « masqué / visible » d'un champ de mot de passe. L'état vit ICI (jamais gardé : un écran rouvert est masqué) ;
/// `construire` reçoit l'état et le bouton à poser en suffixe du champ. Clé de test du bouton : `<nomCle>:oeil`.
/// Le composant ne lit jamais la valeur saisie et ne la met dans aucune infobulle.
class OeilMotDePasse extends StatefulWidget {
  const OeilMotDePasse({super.key, required this.nomCle, required this.construire});

  /// Préfixe de la clé du bouton (la clé du champ).
  final String nomCle;
  final Widget Function(BuildContext context, bool masque, Widget oeil) construire;

  @override
  State<OeilMotDePasse> createState() => _EtatOeil();
}

class _EtatOeil extends State<OeilMotDePasse> {
  bool _masque = true;

  @override
  Widget build(BuildContext context) {
    final oeil = IconButton(
        key: Key('${widget.nomCle}:oeil'),
        tooltip: _masque ? libelleOeilAfficher : libelleOeilMasquer,
        visualDensity: VisualDensity.compact,
        icon: Icon(_masque ? LucideIcons.eye : LucideIcons.eyeOff, size: 16, color: JetonsShell.slate400),
        onPressed: () => setState(() => _masque = !_masque));
    return widget.construire(context, _masque, oeil);
  }
}

/// Le nom de clé d'un champ (`Key('acces:motdepasse')` donne `acces:motdepasse`).
String nomCleChamp(Key? cle, String repli) => cle is ValueKey<String> ? cle.value : repli;
