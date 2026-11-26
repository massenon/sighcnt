import 'dart:async';

import 'package:sigh_domaine/sigh_domaine.dart' show mecefCollectionDemandes;

import '../core/donnees_navigation.dart';
import '../donnees/demandes_mecef_poste.dart';
import '../donnees/magasin.dart';

/// LE SERVICE DE LA MÈRE QUI APPLIQUE LES DEMANDES DE RÉGLAGE MECeF des fileuls habilités (lot MECEF-CAISSE, 26/11/2026). Même patron que `ServiceDemandesIdentite` : il écoute la collection
/// `demandesMecef`, laisse un court délai pour grouper les arrivées, puis `DemandesMecefPoste.appliquer` refait le contrôle du geste réservé de la fiche RBAC SOUS LE RÔLE DE L'AUTEUR, à la date
/// de sa SIGNATURE, pose le réglage (qui descend aux fileuls par le registre des paramètres) et pose le verdict sur la demande (qui revient au fileul par le pont).
///
/// Idempotent : seule une demande « déposée » est traitée. Il ne tourne qu'à la MÈRE. Un échec d'un tour ne perd rien : la demande reste « déposée » et repart au tour suivant.
class ServiceDemandesMecef {
  ServiceDemandesMecef(this.magasin, {Future<DonneesNavigation> Function()? donnees, DateTime Function()? horloge, this.delai = const Duration(milliseconds: 400)})
      : _donnees = donnees ?? DonneesNavigation.chargerAssets,
        _horloge = horloge ?? DateTime.now;
  final Magasin magasin;
  final Future<DonneesNavigation> Function() _donnees;
  final DateTime Function() _horloge;
  final Duration delai;
  Timer? _minuterie;
  bool _enCours = false, _demarre = false;

  /// Nombre de demandes traitées depuis le démarrage.
  int traitees = 0;
  Object? derniereErreur;

  void demarrer() {
    if (_demarre) return;
    _demarre = true;
    magasin.collection(mecefCollectionDemandes).addListener(_armer);
    _armer();
  }

  void arreter() {
    _demarre = false;
    magasin.collection(mecefCollectionDemandes).removeListener(_armer);
    _minuterie?.cancel();
  }

  void _armer() {
    _minuterie?.cancel();
    _minuterie = Timer(delai, () => unawaited(traiter()));
  }

  /// Un tour : applique les demandes déposées. Rend le nombre de demandes traitées.
  Future<int> traiter() async {
    if (_enCours) return 0;
    _enCours = true;
    try {
      final nav = await _donnees();
      final n = DemandesMecefPoste(magasin, matrice: nav.aChaud(magasin).matrice, horloge: _horloge, etiquette: 'M').appliquer();
      traitees += n;
      derniereErreur = null;
      return n;
    } catch (e) {
      derniereErreur = e;
      return 0;
    } finally {
      _enCours = false;
    }
  }
}
