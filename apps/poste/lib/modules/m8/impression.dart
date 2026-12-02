import 'package:flutter/material.dart';
import 'package:sigh_domaine/sigh_domaine.dart' show IdentiteImprimee, cleCaisseProformaReservationJours;

import '../../donnees/magasin.dart';
import '../../donnees/versements_poste.dart';
import '../../impression/apercu.dart';
import '../../impression/identite_poste.dart';
import '../../impression/piece.dart';
import '../../core/service_parametres.dart' show seuilClinique;
import '../../kit/acteur.dart';
import '../../shell/contexte_ecran.dart';
import 'commun.dart';

String _ref(ContexteEcran c) =>
    PieceA4.reference_(c.aujourdhui, ImpressionPoste.prochainNumero());

/// L'EN-TÊTE D'UNE PIÈCE DE CAISSE EST CELUI DE SA DATE (`P.etat({date: f.date})`, Direction 06/11/2026) : une facture d'hier garde l'identité d'hier.
IdentiteImprimee _identite(ContexteEcran c, Fiche f) => identiteImprimeeDe(c.magasin, datePiece(f, c.aujourdhui));

/// Aperçu de la facture (ou pro-forma) : la pièce est établie à l'instant de l'impression, par l'agent connecté (RG-12).
Future<void> imprimerFacture(BuildContext ctx, Fiche f,
    {bool proforma = false, Fiche? jumelle}) {
  final c = ContexteEcran.of(ctx);
  return afficherApercu(
      ctx,
      pieceFacture(f,
          proforma: proforma,
          jumelle: jumelle,
          utilisateur: acteur(c).nom,
          edite: c.aujourdhui,
          reference: _ref(c),
          reservationJours: proforma ? seuilClinique(c.magasin, cleCaisseProformaReservationJours, c.aujourdhui) : 0,
          identite: _identite(c, f)));
}

Future<void> imprimerRecu(BuildContext ctx, Fiche f, {Fiche? versement, List<Fiche>? lot}) {
  final c = ContexteEcran.of(ctx);
  return afficherApercu(
      ctx,
      pieceRecu(f,
          versement: versement,
          versementsPiece: versementsDePiecePoste(c.magasin, f),
          lot: lot,
          utilisateur: acteur(c).nom,
          edite: c.aujourdhui,
          reference: _ref(c),
          identite: _identite(c, f)));
}

Future<void> imprimerEngagement(BuildContext ctx, Fiche f) {
  final c = ContexteEcran.of(ctx);
  return afficherApercu(
      ctx,
      pieceEngagement(f,
          utilisateur: acteur(c).nom, edite: c.aujourdhui, reference: _ref(c), identite: _identite(c, f)));
}
