import 'package:flutter/material.dart';

import 'ton.dart';

/// `.badge` : pastille pleine (rayon 9999), px 8 py 2, 12/16 en 500 — hauteur 20.
class BadgeSigh extends StatelessWidget {
  const BadgeSigh(this.libelle, {super.key, this.ton = TonSigh.neutre, this.icone});
  final String libelle;
  final TonSigh ton;
  /// Une alerte ne se signale jamais par la couleur seule : une icône EN PLUS du libellé (portage de SIGH-CBG).
  final IconData? icone;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
            color: ton.fond50, borderRadius: BorderRadius.circular(9999)),
        child: icone == null
            ? Text(libelle, style: _style)
            : Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icone, size: 12, color: ton.texteBadge),
                const SizedBox(width: 4),
                Flexible(child: Text(libelle, style: _style)),
              ]),
      );

  TextStyle get _style => TextStyle(color: ton.texteBadge, fontSize: 12, height: 16 / 12, fontWeight: FontWeight.w500);
}
