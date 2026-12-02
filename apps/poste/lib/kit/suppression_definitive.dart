import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sigh_domaine/sigh_domaine.dart';

import '../core/service_installation.dart';
import '../core/service_parametres.dart';
import '../donnees/liaison_maj.dart';
import '../donnees/magasin.dart';
import '../shell/contexte_ecran.dart';
import '../shell/gestes_ecran.dart' show gestePeutEcran;
import 'bouton.dart';
import 'modale.dart';
import 'toast.dart';

/// LA SUPPRESSION DÉFINITIVE D'UNE FICHE ARCHIVÉE (parité SIGH-CBG, décision de la Direction de CBG du 29/11/2026) : l'option de l'onglet « Archivés » de chaque registre. Réservée à
/// l'administrateur (geste `systeme_administrer`), sur une ou plusieurs fiches ARCHIVÉES (jamais une fiche active), avec un MOTIF obligatoire, une SAUVEGARDE chiffrée écrite et relue AVANT, et
/// seulement sur la mère ou un poste autonome (un fileul rattaché ne supprime pas chez lui : la mère diffuse). La fiche devient une pierre tombale (voir
/// [CollectionMagasin.supprimerDefinitivement]) : ses données sont effacées partout, par la synchronisation habituelle. Une fiche encore UTILISÉE par une autre (une facture pour son patient, un
/// mouvement pour son produit) ne se supprime pas : le refus dit qui s'en sert.
///
/// DÉSACTIVÉE PAR DÉFAUT À CNT : la Direction de CNT ne l'a pas accordée (RG-14 : archivage seul). Le réglage de clinique `securite.suppressionDefinitive` vaut `non` ; tant qu'il n'est pas
/// `oui`, la commande est ABSENTE (jamais grisée) et le moteur refuse aussi (`SUPPRESSION_DEFINITIVE_NON_ACCORDEE`) : masquer un bouton ne protège rien.

/// La sauvegarde qui précède la suppression : par défaut la copie chiffrée vérifiée du service de mise à jour du poste (`ServiceMiseAJour.preparer`, relue sur disque) ; les essais en posent
/// une de remplacement. Rend le chemin de la copie. Lève un refus nommé si le service n'est pas en place : l'appelant ne supprime alors rien.
Future<String> Function(Magasin)? sauvegardeAvantSuppressionInjectee;

Future<String> _sauvegardeChiffreeDuPoste(Magasin m) async {
  final s = LiaisonMaj.service;
  if (s == null) {
    throw StateError('SAUVEGARDE_INDISPONIBLE : le service de sauvegarde chiffrée n’est pas en place sur ce poste (poste sans chiffrement) : rien n’est supprimé. Geste : redémarrer le poste avec le chiffrement des fichiers.');
  }
  return s.preparer();
}

/// Le réglage de clinique est-il accordé ? Lu à la date du jour, à chaque appel.
bool suppressionDefinitiveAccordee(ContexteEcran c) {
  final jour = c.aujourdhui;
  return suppressionDefinitiveAccordeeValeur(serviceParametres(c.magasin, auteur: () => 'lecture', horloge: () => jour).valeur(cleSuppressionDefinitive, iso(jour)));
}

/// Qui utilise la fiche [f] de [collection] ? Nombre de fiches (actives ou archivées, hors journal d'audit et hors fiches déjà supprimées) des AUTRES collections qui portent son identifiant dans un
/// champ. Générique : aucune table de références écrite dans le code, les identifiants sont uniques.
Map<String, int> usagesDeLaFiche(Magasin m, String collection, Fiche f) {
  final id = '${f['id'] ?? ''}';
  final idSync = '${f['idSync'] ?? ''}';
  final cibles = {id, if (idSync.isNotEmpty) idSync}..remove('');
  final usages = <String, int>{};
  if (cibles.isEmpty) return usages;
  bool porte(Object? v) => v is String ? cibles.contains(v) : (v is List ? v.any(porte) : (v is Map ? v.values.any(porte) : false));
  for (final nom in m.nomsCollections) {
    if (nom == 'audit' || nom == collection) continue;
    var n = 0;
    for (final x in m.collection(nom).toutes) {
      if (CollectionMagasin.estSupprimee(x)) continue;
      if (x.entries.any((e) => e.key != 'id' && e.key != 'idSync' && porte(e.value))) n++;
    }
    if (n > 0) usages[nom] = n;
  }
  return usages;
}

/// Le refus, avant toute écriture, ou `null` : réglage accordé, droit de l'administrateur, poste non rattaché, fiches toutes archivées, aucune fiche utilisée ailleurs.
String? refusSuppressionDefinitive(ContexteEcran c, CollectionMagasin col, List<Fiche> fiches) {
  if (fiches.isEmpty) return 'Aucune fiche sélectionnée.';
  if (!suppressionDefinitiveAccordee(c)) {
    return 'SUPPRESSION_DEFINITIVE_NON_ACCORDEE : la Direction n’a pas accordé la suppression définitive (réglage de clinique « Suppression définitive d’une fiche archivée »). L’archivage reste la seule voie.';
  }
  if (!gestePeutEcran(c, gesteSystemeAdministrer)) return 'La suppression définitive est réservée à l’administrateur.';
  if (ServiceInstallation.de(c.magasin).rattache) {
    return 'Ce poste est rattaché à une mère : la suppression définitive se fait depuis la mère, qui la transmet aux postes.';
  }
  if (fiches.any((f) => !CollectionMagasin.estArchivee(f))) return 'Seule une fiche archivée peut être supprimée définitivement : archivez-la d’abord.';
  for (final f in fiches) {
    final usages = usagesDeLaFiche(c.magasin, col.nom, f);
    if (usages.isNotEmpty) {
      final qui = usages.entries.map((e) => '${e.key} (${e.value})').join(', ');
      return 'La fiche « ${f['numero'] ?? f['code'] ?? f['libelle'] ?? f['nom'] ?? f['id']} » est encore utilisée par : $qui. Elle ne peut pas être supprimée définitivement.';
    }
  }
  return null;
}

/// Le texte d'avertissement de la fenêtre de confirmation.
String avertissementSuppressionDefinitive(int n) =>
    'ATTENTION : cette suppression est DÉFINITIVE et IRRÉVERSIBLE. ${n == 1 ? 'La fiche sera effacée' : 'Les $n fiches seront effacées'} de ce poste et, par la synchronisation, de tous les postes de la clinique : '
    'elle ne pourra plus être restaurée depuis les archives. Une sauvegarde chiffrée du poste est écrite avant la suppression. Le motif, l’auteur et la date sont inscrits au journal.';

/// Le geste complet : refus nommé AVANT tout, confirmation avec motif obligatoire, sauvegarde chiffrée relue, suppression, journal. Rend le nombre de fiches supprimées.
Future<int> supprimerDefinitivement(BuildContext context, CollectionMagasin col, List<Fiche> fiches) async {
  final c = ContexteEcran.of(context);
  final refus = refusSuppressionDefinitive(c, col, fiches);
  if (refus != null) {
    ToastsSigh.afficher(context, refus, type: TypeToast.erreur);
    return 0;
  }
  final n = fiches.length;
  final motif = await confirmerAvecMotif(context,
      titre: n == 1 ? 'Supprimer définitivement cette fiche ?' : 'Supprimer définitivement $n fiches ?',
      message: avertissementSuppressionDefinitive(n),
      libelleOk: 'Supprimer définitivement',
      dangereux: true);
  if (motif == null || !context.mounted) return 0;
  if (motif.trim().isEmpty) {
    ToastsSigh.afficher(context, 'Motif obligatoire : dire pourquoi la suppression est définitive.', type: TypeToast.erreur);
    return 0;
  }
  String sauvegarde;
  try {
    sauvegarde = await (sauvegardeAvantSuppressionInjectee ?? _sauvegardeChiffreeDuPoste)(c.magasin);
  } catch (e) {
    if (context.mounted) ToastsSigh.afficher(context, 'Rien n’est supprimé : la sauvegarde chiffrée préalable a échoué (${e.toString()}).', type: TypeToast.erreur);
    return 0;
  }
  final supprimees = col.supprimerDefinitivement([for (final f in fiches) f['id']], motif: motif, par: c.magasin.utilisateur, quand: c.aujourdhui);
  c.magasin.journaliser('Suppression définitive (sauvegarde)', '—', col.nom, '$supprimees fiche(s)', null, {'sauvegarde': sauvegarde.split(RegExp(r'[\\/]')).last, 'motif': motif.trim()});
  if (context.mounted) {
    ToastsSigh.afficher(context, supprimees == 1 ? 'Fiche supprimée définitivement.' : '$supprimees fiches supprimées définitivement.', type: TypeToast.succes);
  }
  return supprimees;
}

/// Le droit de la commande : réglage accordé par la Direction ET administrateur seul, sur un écran où le profil peut archiver. La commande est ABSENTE sans eux, jamais grisée.
bool peutSuppressionDefinitive(ContexteEcran c) => c.droit.annuler && gestePeutEcran(c, gesteSystemeAdministrer) && suppressionDefinitiveAccordee(c);

/// L'icône « Suppression définitive » d'une ligne de l'onglet « Archivés » (à poser après « Restaurer »).
Widget boutonLigneSuppressionDefinitive(BuildContext ctx, CollectionMagasin col, Fiche f) => BoutonIcone(
    key: const Key('archives:suppression-definitive'),
    icone: LucideIcons.trash2,
    libelle: 'Suppression définitive',
    onPressed: () => supprimerDefinitivement(ctx, col, [f]));

/// L'action de groupe « Suppression définitive » de l'onglet « Archivés » (une ou plusieurs fiches cochées), ou `null` sans le droit.
List<Widget> Function(BuildContext, List<Fiche>, VoidCallback)? actionsGroupeSuppressionDefinitive(BuildContext ctx, ContexteEcran c, CollectionMagasin col) {
  if (!peutSuppressionDefinitive(c)) return null;
  return (context, sel, effacer) => [
        BoutonSigh(
            key: const Key('archives:suppression-definitive-groupe'),
            libelle: 'Suppression définitive',
            icone: LucideIcons.trash2,
            taille: TailleBouton.sm,
            variante: VarianteBouton.danger,
            onPressed: () async {
              final n = await supprimerDefinitivement(ctx, col, sel);
              if (n > 0) effacer();
            }),
      ];
}
