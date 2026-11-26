import 'package:sigh_domaine/sigh_domaine.dart';

import 'magasin.dart';
import 'mecef_caisse_poste.dart';

/// LE RÉGLAGE MECeF DE LA CAISSE AU POSTE (lot MECEF-CAISSE, 26/11/2026) : la colle entre les règles pures de `packages/domaine/lib/src/mecef/demande_mecef.dart` et le magasin du poste. Aucune règle ici.
///
///  * MÈRE : [poser] règle directement (mode, imprimante) après le contrôle du GESTE RÉSERVÉ de la fiche RBAC (le moteur refuse, masquer la commande ne protège rien). Le registre des paramètres
///    (famille `mecef`) descend aux fileuls par le canal habituel, jamais vers un téléphone.
///  * FILEUL (une caisse) : [poser] SIGNE la demande (qui, rôle, quand) et la DÉPOSE dans `demandesMecef` (famille A). Mère coupée : elle reste « déposée » au journal du fileul, rejouée à la reconnexion.
///  * MÈRE : [appliquer] refait le contrôle SOUS LE RÔLE DE L'AUTEUR (lu de sa propre matrice), à la date de la SIGNATURE, pose le réglage au nom de l'auteur, journalise (RG-12) et pose le verdict
///    sur la demande (qui revient au fileul). Rejeu sans effet.
class DemandesMecefPoste {
  DemandesMecefPoste(this.m, {this.matrice, DateTime Function()? horloge, this.etiquette = 'F'}) : _horloge = horloge ?? m.horloge;
  final Magasin m;
  final MatriceDroits? matrice;
  final String etiquette;
  final DateTime Function() _horloge;

  CollectionMagasin get demandes => m.collection(mecefCollectionDemandes);

  String libelleRole(String role) => matrice?.libelle(role) ?? role;

  /// Le geste réservé de la fiche RBAC pour ce rôle et ce type de réglage (sans matrice : faux, jamais un droit supposé).
  bool droit(String role, String type) => matrice?.matriceGestes.droit(role, mecefGestePourType(type)) ?? false;

  /// Le droit de TESTER le boîtier : geste distinct du réglage.
  bool peutTester(String role) => matrice?.matriceGestes.droit(role, mecefGesteTester) ?? false;

  String detenteurs(String type) {
    final ids = matrice?.matriceGestes.rolesAvec(mecefGestePourType(type)) ?? const <String>[];
    return ids.isEmpty ? 'aucun rôle ne le détient' : ids.map(libelleRole).join(', ');
  }

  /// Les demandes qui attendent la mère.
  List<Fiche> enAttente() => mecefDemandesEnAttente(demandes.toutes);

  /// Règle le mode ou l'imprimante. [fileul] : le poste est rattaché à une mère (dépôt) ; sinon écriture directe. Rend le refus nommé, ou le mode (`directe`, `deposee`).
  /// [valeur] : `{mode}` pour le mode, `{nom, liaison}` pour l'imprimante.
  ({RefusMecef? refus, String? mode}) poser({
    required bool fileul,
    required String type,
    required Map<String, Object?> valeur,
    required String role,
    required String acteur,
    String? dateEffet,
    String? motif,
  }) {
    final maintenant = _horloge();
    final aDroit = droit(role, type);
    if (fileul) {
      final r = mecefDeposerDemande(
          type: type,
          valeur: valeur,
          dateEffet: dateEffet,
          motif: motif,
          demandes: demandes.toutes,
          role: role,
          libelleRole: libelleRole(role),
          droit: aDroit,
          acteur: acteur,
          maintenant: maintenant,
          rolesQuiLeDetiennent: detenteurs(type),
          etiquette: etiquette);
      if (!r.ok) return (refus: r.refus, mode: null);
      try {
        demandes.inserer(r.fiche!);
      } on EcritureRefusee catch (e) {
        return (refus: RefusMecef('ECRITURE_REFUSEE', e.motif, 'Réessayer ; la demande n’a pas été déposée.'), mode: null);
      }
      m.journaliser('Réglage MECeF : demande déposée à la mère (signée)', 'MECEF', 'demandesMecef', '${r.fiche!['id']}', null,
          {'type': type, 'role': role, 'demandePar': acteur, 'demandeLe': r.fiche!['demandeLe'], 'dateEffet': r.fiche!['dateEffet']});
      return (refus: null, mode: 'deposee');
    }
    final refus = _poserDirectement(type, valeur, aDroit: aDroit, role: role, dateEffet: dateEffet, motif: motif, auteur: acteur, horloge: _horloge);
    return (refus: refus, mode: refus == null ? 'directe' : null);
  }

  RefusMecef? _poserDirectement(String type, Map<String, Object?> valeur,
      {required bool aDroit, required String role, String? dateEffet, String? motif, required String auteur, required DateTime Function() horloge}) {
    if (type == mecefTypeMode) {
      return reglerModeMecefDuPoste(m,
          mode: valeur['mode'],
          gesteAccorde: aDroit,
          fileul: false,
          libelleRole: libelleRole(role),
          rolesQuiLeDetiennent: detenteurs(type),
          auteur: auteur,
          motif: motif,
          horloge: horloge);
    }
    if (type == mecefTypeImprimante) {
      return reglerImprimanteDuPoste(m,
          gesteAccorde: aDroit,
          fileul: false,
          libelleRole: libelleRole(role),
          rolesQuiLeDetiennent: detenteurs(type),
          nom: valeur['nom'] as String?,
          liaison: valeur['liaison'] as String?,
          dateEffet: dateEffet ?? parametreDateIso(horloge()),
          motif: motif,
          auteur: auteur,
          horloge: horloge);
    }
    return RefusMecef('DEMANDE_TYPE_INCONNU', 'Type de demande inconnu : « $type ».', 'Choisir « mode » ou « imprimante ».');
  }

  /// MÈRE : applique les demandes déposées. Rend le nombre de demandes traitées (appliquées ou refusées en nommant).
  int appliquer() {
    var n = 0;
    for (final d in enAttente()) {
      final role = '${d['demandeRole']}';
      final a = mecefAppliquerDemande(d,
          droitDeLAuteur: droit(role, '${d['type']}'), libelleRoleAuteur: libelleRole(role), maintenant: _horloge(), rolesQuiLeDetiennent: detenteurs('${d['type']}'));
      if (a == null) continue;
      var champs = a.champsDemande;
      var refusPose = a.refus;
      if (a.ok) {
        // Le réglage est posé AU NOM DE L'AUTEUR, à la date de sa signature (le contrôle du domaine l'a déjà jugé à cette date).
        final signeLe = DateTime.tryParse('${d['demandeLe']}') ?? _horloge();
        refusPose = _poserDirectement(a.type!, a.valeur!,
            aDroit: true, role: role, dateEffet: a.dateEffet, motif: a.motif, auteur: '${d['demandePar']}', horloge: () => signeLe);
        if (refusPose != null) {
          champs = {
            'etat': mecefEtatRefusee,
            'traiteLe': champs['traiteLe'],
            'resultatCode': refusPose.code,
            'resultatMotif': refusPose.motif,
            'resultatGeste': refusPose.geste,
          };
        }
      }
      demandes.mettreAJour(d['id'], {...champs, 'traitePar': 'Mère'}, journaliser: false);
      m.journaliser(refusPose == null ? 'Réglage MECeF : demande d’un fileul appliquée' : 'Réglage MECeF : demande d’un fileul refusée', 'MECEF', 'demandesMecef', '${d['id']}', null,
          {'type': d['type'], 'demandePar': d['demandePar'], 'demandeLe': d['demandeLe'], 'etat': champs['etat'], if (refusPose != null) 'resultatCode': refusPose.code});
      n++;
    }
    return n;
  }
}
