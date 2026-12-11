import 'package:flutter/material.dart';
import 'package:sigh_domaine/sigh_domaine.dart';

import '../core/jetons_shell.dart';
import '../shell/logo_clinique.dart';

/// L'en-tête légal du papier : feuille A4 de l'écran ET aperçu de `cfg-branding`. Mise en page de la clinique (02/12/2026) : deux logos (un de chaque côté du bloc centré), nom en
/// 22 px gras navy, coordonnées centrées en 9–10 px, filet navy-900 de 4 px pleine largeur dessous. Un champ vide n'imprime rien. Le PDF (`pdf.dart`) suit le même ordre.
/// Les jetons de la charte, aucune couleur en dur.
class EnteteLegal extends StatelessWidget {
  const EnteteLegal({super.key, required this.identite, this.echelle = 1});
  final IdentiteImprimee identite;

  /// 1 pour la feuille ; moins pour l'aperçu en carte (les proportions sont celles de la pièce).
  final double echelle;

  @override
  Widget build(BuildContext context) {
    final i = identite, k = echelle;
    TextStyle s(double t, {FontWeight w = FontWeight.w400, Color c = JetonsShell.slate700, FontStyle st = FontStyle.normal, double h = 1.375}) =>
        TextStyle(fontFamily: 'Inter', fontSize: t * k, fontWeight: w, fontStyle: st, height: h, color: c);
    return Container(
        key: const Key('impression:entete'),
        padding: EdgeInsets.only(bottom: 8 * k),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: JetonsShell.navy900, width: 4 * k))),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          LogoClinique(largeur: 64 * k, hauteur: 64 * k, impression: true),
          SizedBox(width: 16 * k),
          Flexible(
            child: Column(children: [
              Text(i.nomCourt,
                  key: const Key('impression:entete:nom'),
                  style: TextStyle(fontFamily: 'Inter', fontSize: 22 * k, fontWeight: FontWeight.w700, height: 1.25, letterSpacing: -0.5, color: JetonsShell.navy950)),
              Text('${i.bp}   TÉL. : ${i.telephones.join('  /  ')}', textAlign: TextAlign.center, style: s(10)),
              if (i.autorisation.isNotEmpty) Text('AUTORISATION D’OUVERTURE ${i.autorisation}', textAlign: TextAlign.center, style: s(9)),
              Text('IFU : ${i.ifu}   RCCM : ${i.rccm}', key: const Key('impression:entete:ifu-rccm'), textAlign: TextAlign.center, style: s(9, w: FontWeight.w600, c: JetonsShell.slate800)),
              Text('E-mail : ${i.email}', textAlign: TextAlign.center, style: s(9)),
              if (i.slogan.isNotEmpty) Text(i.slogan, textAlign: TextAlign.center, style: s(9, w: FontWeight.w600, st: FontStyle.italic, c: JetonsShell.navy800)),
            ]),
          ),
          SizedBox(width: 16 * k),
          LogoClinique(largeur: 64 * k, hauteur: 64 * k, impression: true),
        ]),
      );
  }
}
