import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:sigh_domaine/sigh_domaine.dart';

import '../core/jetons_shell.dart';
import '../donnees/magasin.dart';

/// Le LOGO de la clinique (`assets/img/logo.png`, converti du JPEG le 02/11/2026 ; déclaré par `assets/img/` dans `pubspec.yaml`). UN seul endroit le charge pour la barre, la connexion,
/// le verrou et la feuille A4 : un logo qui manque ne doit JAMAIS disparaître en silence (retour de terrain du 01/11/2026, poste Windows : l'ancien
/// `errorBuilder` rendait une boîte vide, et rien ne disait que le fichier n'avait pas été lu). En cas d'échec, le monogramme « CNT » prend la place et
/// la cause est écrite dans la console.
class LogoClinique extends StatelessWidget {
  const LogoClinique({super.key, this.largeur = 48, this.hauteur = 48, this.fondSombre = false, this.impression = false});

  /// Version MONOCHROME NOIRE du logo, pour le papier (en-tête des impressions : lisible en noir et blanc, photocopie, télécopie). C'est le REPLI : quand la
  /// clinique a déposé son propre logo monochrome (ressource `logo_mono`), c'est lui qui sert ([monoDeBase]).
  static const assetImpression = 'assets/img/logo-monochrome-noir.png';

  /// LE LOGO MONOCHROME DÉPOSÉ EN BASE (écran « Identité visuelle », emplacement « Logo monochrome », collection `ressources`) : renseigné et lisible (PNG ou
  /// JPEG), il sert aux impressions ; sinon [assetImpression] est le repli (la clinique n'est jamais sans en-tête). Relu à chaque édition par [actualiserMono].
  static Uint8List? monoDeBase;

  /// Les octets de la dernière ressource ACTIVE de type `logo_mono` (data URI base64, PNG ou JPEG) ; `null` : aucune, ou illisible (le repli joue).
  static Uint8List? lireMono(Magasin magasin) {
    final ressources = magasin.collection('ressources').actives.where((r) => r['type'] == 'logo_mono').toList();
    for (final r in ressources.reversed) {
      final m = RegExp(r'^data:image/(png|jpeg);base64,(.+)$', dotAll: true).firstMatch('${r['donnees'] ?? ''}');
      if (m == null) continue;
      try {
        final o = base64Decode(m.group(2)!.replaceAll(RegExp(r'\s'), ''));
        if (o.isNotEmpty) return o;
      } on FormatException {
        continue;
      }
    }
    return null;
  }

  /// Relit le logo monochrome en base et le garde pour les impressions (`null` : sans magasin, le repli joue).
  static void actualiserMono(Magasin? magasin) => monoDeBase = magasin == null ? null : lireMono(magasin);

  /// Vrai : le widget charge la version monochrome noire (en-tête des impressions).
  final bool impression;

  /// Chemin de l'asset (testé : il doit figurer dans les assets déclarés et se décoder).
  static const asset = 'assets/img/logo.png';

  final double largeur, hauteur;

  /// Le monogramme de repli se lit sur fond sombre (texte blanc) ou clair (texte navy).
  final bool fondSombre;

  Widget _repli(BuildContext _, Object erreur, StackTrace? __) {
    debugPrint('Logo de la clinique illisible ($asset) : $erreur');
    return SizedBox(
        key: const Key('logo-clinique-repli'),
        width: largeur,
        height: hauteur,
        child: Center(
            child: Text(IdentiteClinique.sigle,
                style: TextStyle(
                    color: fondSombre ? Colors.white : JetonsShell.navy900,
                    fontWeight: FontWeight.w700,
                    fontSize: (hauteur * 0.34).clamp(10, 24)))));
  }

  @override
  Widget build(BuildContext context) {
    final octets = impression ? monoDeBase : null;
    return octets != null
        ? Image.memory(octets,
            key: const Key('logo-clinique'),
            width: largeur,
            height: hauteur,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            semanticLabel: 'Logo de la clinique',
            errorBuilder: _repli)
        : Image.asset(
            impression ? assetImpression : asset,
            key: const Key('logo-clinique'),
            width: largeur,
            height: hauteur,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
            semanticLabel: 'Logo de la clinique',
            errorBuilder: _repli,
          );
  }
}
