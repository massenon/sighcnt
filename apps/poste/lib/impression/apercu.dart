import 'dart:io';

import 'package:file_selector/file_selector.dart' as fs;
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:sigh_domaine/sigh_domaine.dart';

import '../kit/kit.dart';
import '../shell/contexte_ecran.dart';
import 'feuilles.dart';
import 'identite_poste.dart';
import 'pdf.dart';
import 'piece.dart';

/// Écriture du PDF : injectable (le poste y branchera l'imprimante / le dossier d'archivage ; les tests, un faux). Par défaut : le dossier
/// temporaire du système — l'impression physique n'est PAS branchée ici et l'écran le dit en annonçant le chemin.
class ImpressionPoste {
  ImpressionPoste._();
  static Future<String> Function(List<int> pdf, String nom) enregistrer =
      (pdf, nom) async {
    final f = File('${Directory.systemTemp.path}/$nom.pdf');
    await f.writeAsBytes(pdf);
    return f.path;
  };

  /// « Télécharger » (lot R27) : le PDF est écrit à l'emplacement CHOISI par l'agent (boîte « Enregistrer sous », `file_selector`). Rend le chemin écrit, ou
  /// `null` si l'agent annule (aucun fichier). Injectable : un test pose le sien, aucune fenêtre du système. L'échec d'écriture lève : l'appelant le dit.
  static Future<String?> Function(List<int> pdf, String nom) telecharger = (pdf, nom) async {
    final lieu = await fs.getSaveLocation(suggestedName: '$nom.pdf', acceptedTypeGroups: [const fs.XTypeGroup(label: 'Document PDF', extensions: ['pdf'])]);
    if (lieu == null) return null;
    final chemin = lieu.path.toLowerCase().endsWith('.pdf') ? lieu.path : '${lieu.path}.pdf';
    await File(chemin).writeAsBytes(pdf);
    return chemin;
  };

  /// Écriture d'un fichier TEXTE (archive de clôture : CSV, états, manifeste) sous son nom : injectable. Par défaut : le dossier temporaire du système.
  static Future<String> Function(String contenu, String nom) enregistrerTexte = (contenu, nom) async {
    final f = File('${Directory.systemTemp.path}/$nom');
    await f.writeAsString(contenu);
    return f.path;
  };

  /// Exécuteur de commande (injectable : les tests n'envoient rien à une imprimante).
  static Future<ProcessResult> Function(String exe, List<String> args) lancer =
      (exe, args) => Process.run(exe, args);

  /// Système d'exploitation (injectable pour tester la commande de chaque plateforme).
  static String systeme = Platform.operatingSystem;

  /// Commande d'impression d'un PDF vers l'imprimante PAR DÉFAUT du système : `lp` (Linux, macOS, CUPS) ou le verbe « Print » du shell (Windows).
  /// Le résultat est RENDU, jamais avalé : pas d'imprimante par défaut, pas de pilote → un refus nommé que l'écran affiche.
  static (String, List<String>) commande(String chemin) => switch (systeme) {
        'windows' => (
            'powershell',
            [
              '-NoProfile',
              '-Command',
              'Start-Process -FilePath "${chemin.replaceAll('"', '')}" -Verb Print'
            ]
          ),
        _ => ('lp', [chemin]),
      };

  /// Imprime sur l'imprimante par défaut. `null` = lancée ; sinon le motif du refus. NON testé ici sur matériel réel.
  static Future<String?> imprimer(String chemin) async {
    final (exe, args) = commande(chemin);
    try {
      final r = await lancer(exe, args);
      if (r.exitCode == 0) return null;
      final detail = '${r.stderr}'.trim();
      return 'Impression refusée par le système (code ${r.exitCode})${detail.isEmpty ? '' : ' : $detail'}. Vérifier qu’une imprimante par défaut est installée.';
    } on ProcessException catch (e) {
      return 'Aucune commande d’impression disponible (${e.executable}). Enregistrer le PDF puis l’imprimer depuis un lecteur de PDF.';
    }
  }

  static int _compteur = 0;
  static int prochainNumero() => ++_compteur;
}

/// La pièce avec son en-tête légal : celui de la DATE DE LA PIÈCE (`P.etat({date})`). Une pièce qui fixe déjà son identité la garde ; sans magasin, la pièce
/// est rendue telle quelle.
PieceA4 pieceComplete(BuildContext context, PieceA4 piece0) {
  final magasin = ContexteEcran.maybeOf(context)?.magasin;
  return piece0.identite != null || magasin == null ? piece0 : piece0.avecIdentite(identiteImprimeeDe(magasin, piece0.edite));
}

/// « Télécharger le PDF » d'une pièce A4 (lot R27) : composition puis écriture à l'emplacement choisi. JAMAIS silencieux : l'annulation et l'échec (génération
/// ou écriture) se disent à l'écran, avec la cause pour l'échec.
Future<void> telechargerPdf(BuildContext context, PieceA4 piece0) async {
  try {
    final piece = pieceComplete(context, piece0);
    final p = await PolicesPdf.charger();
    final octets = await pdfA4(piece, p);
    final chemin = await ImpressionPoste.telecharger(octets, piece.reference);
    if (!context.mounted) return;
    if (chemin == null) {
      ToastsSigh.afficher(context, 'Téléchargement annulé : aucun fichier n’a été écrit.', type: TypeToast.info);
      return;
    }
    ToastsSigh.afficher(context, 'PDF téléchargé.', type: TypeToast.succes, detail: chemin);
  } catch (e) {
    if (context.mounted) ToastsSigh.afficher(context, 'Téléchargement impossible : le PDF n’a pas été écrit.', type: TypeToast.erreur, detail: '$e');
  }
}

/// « Enregistrer en PDF » de l'aperçu : l'erreur d'écriture (ou de génération) n'est PAS avalée, elle s'affiche avec sa cause (lot R27). Le comportement
/// nominal est inchangé.
Future<void> _enregistrerPdf(BuildContext context, Future<List<int>> Function() fabriquer, String reference) async {
  try {
    final octets = await fabriquer();
    final chemin = await ImpressionPoste.enregistrer(octets, reference);
    if (context.mounted) ToastsSigh.afficher(context, 'PDF enregistré.', type: TypeToast.succes, detail: chemin);
  } catch (e) {
    if (context.mounted) ToastsSigh.afficher(context, 'Enregistrement impossible : le PDF n’a pas été écrit.', type: TypeToast.erreur, detail: '$e');
  }
}

/// Aperçu commun (`afficher()` de print.js) : la feuille dans une modale large, « Fermer » et « Imprimer / PDF ».
Future<void> afficherApercu(BuildContext context, PieceA4 piece0) {
  // « Archiver » (`afficher(…, archivable)` de print.js) : l'édition est journalisée (RG-12, module RAP) — c'est ce journal que lit l'historique des éditions.
  final magasin = ContexteEcran.maybeOf(context)?.magasin;
  // L'EN-TÊTE LÉGAL EST CELUI DE LA DATE DE LA PIÈCE (`P.etat({date})`) : une pièce qui ne fixe pas son identité (état du jour) reçoit la version en force à la
  // date d'édition, lue au magasin ; une facture, un avoir, un reçu l'ont fixée à leur date.
  final piece = pieceComplete(context, piece0);
  return afficherModale<void>(
      context,
      titre: piece.titre,
      sousTitre: piece.reference,
      taille: TailleModale.xl,
      corps: Container(
        color: const Color(0xFFE2E8F0),
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Center(child: FeuilleA4(piece: piece))),
      ),
      pied: (fermer) => [
        BoutonSigh(
            libelle: 'Fermer',
            variante: VarianteBouton.secondaire,
            onPressed: fermer),
        BoutonSigh(
            libelle: 'Enregistrer en PDF',
            icone: LucideIcons.fileDown,
            variante: VarianteBouton.secondaire,
            onPressed: () => _enregistrerPdf(context, () async => pdfA4(piece, await PolicesPdf.charger()), piece.reference)),
        if (magasin != null)
          BoutonSigh(
              libelle: 'Archiver',
              icone: LucideIcons.archive,
              variante: VarianteBouton.secondaire,
              onPressed: () {
                magasin.journaliser('Impression', 'RAP', 'Document', piece.reference, null, {'titre': piece.titre});
                ToastsSigh.afficher(context, 'Édition archivée au journal des éditions (RG-12).', type: TypeToast.succes, detail: 'Réf. ${piece.reference}');
              }),
      ],
    );
}

/// Aperçu du ROULEAU de caisse 80 mm (`P.ticket`) : gabarit distinct du A4, même modale, même enregistrement PDF.
Future<void> afficherApercuTicket(
        BuildContext context, EntreeTicket entree, String reference) {
  final magasin = ContexteEcran.maybeOf(context)?.magasin;
  final identite = magasin == null ? IdentiteImprimee.semence : identiteImprimeeDe(magasin, entree.date);
  return afficherModale<void>(
      context,
      titre: 'Ticket de caisse',
      sousTitre: reference,
      taille: TailleModale.sm,
      corps: Container(
        color: const Color(0xFFE2E8F0),
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Center(
                child: FeuilleTicket(entree: entree, reference: reference, identite: identite))),
      ),
      pied: (fermer) => [
        BoutonSigh(
            libelle: 'Fermer',
            variante: VarianteBouton.secondaire,
            onPressed: fermer),
        BoutonSigh(
            libelle: 'Enregistrer en PDF',
            icone: LucideIcons.fileDown,
            variante: VarianteBouton.secondaire,
            onPressed: () => _enregistrerPdf(context, () async => pdfTicket(entree, reference, await PolicesPdf.charger(), identite: identite), reference)),
      ],
    );
}
