import 'package:flutter/material.dart';
import 'package:sigh_domaine/sigh_domaine.dart';

import '../../donnees/affectations_poste.dart' show textePosteAffiche;
import '../../donnees/magasin.dart';
import '../../donnees/remunerations_poste.dart' show lignesRemunerationDuMagasin;
import '../../impression/apercu.dart';
import '../../impression/piece.dart';
import '../../shell/contexte_ecran.dart';
import 'planning_imprime.dart' show horaireIndividuelDe;
import 'rha_commun.dart';
import 'rhb_commun.dart';

/// LA « FICHE DU PERSONNEL » IMPRIMÉE (Direction, 02/12/2026), depuis l'écran fiche employé : identité, fonction, service, rôle, contrat s'il y en a un, primes applicables, planning du mois. Tout
/// vient du dossier : une rubrique sans donnée n'est pas imprimée (rien n'est inventé). Les montants (salaire, primes) ne s'impriment qu'avec le droit de lire la rémunération, et la portée
/// « équipe » ne reçoit jamais les champs de paie : [agent] arrive déjà masqué par l'écran.
PieceA4 pieceFichePersonnel(ContexteEcran c, Fiche agent, {required bool reserve}) {
  final auj = c.aujourdhui;
  final remuneration = voitRemunerationAgent(c) && !reserve;
  String t(Object? v) => v == null ? '' : '$v'.trim();
  final compte = c.magasin.collection('utilisateurs').actives.where((u) => u['employeId'] == agent['id']).firstOrNull;
  final role = compte == null ? '' : (c.donnees?.matrice.libelle('${compte['role']}') ?? t(compte['role']));

  List<(String, String)> sansVide(List<(String, String)> l) => [for (final x in l) if (x.$2.isNotEmpty) x];
  TableauEtat rubriques(List<(String, String)> l) => TableauEtat(
      colonnes: [ColonneEtat(libelle: 'Rubrique', valeur: (r) => r['k']), ColonneEtat(libelle: 'Valeur', valeur: (r) => r['v'])],
      lignes: [for (final (k, v) in sansVide(l)) {'k': k, 'v': v}]);

  final identite = [
    ('Matricule', t(agent['matricule'])),
    ('Nom et prénoms', t(agent['nomComplet'])),
    ('Sexe', agent['sexe'] == 'F' ? 'Féminin' : (agent['sexe'] == 'M' ? 'Masculin' : '')),
    ('Date de naissance', rhaVrai(agent['dateNaissance']) ? rhaDateFR(agent['dateNaissance']) : ''),
    ('Téléphone', t(agent['telephone'])),
    ('Situation matrimoniale', t(agent['situation'])),
    ('IFU', t(agent['ifu'])),
  ];
  final emploi = [
    ('Fonction', rhaFonctionLabel(agent['fonction'])),
    ('Poste', textePosteAffiche(c.magasin, agent, auj)),
    ('Service', t(agent['service'])),
    ('Rôle dans le logiciel', role),
    if (!reserve) ('Date d’embauche', rhaVrai(agent['dateEmbauche']) ? rhaDateFR(agent['dateEmbauche']) : ''),
    if (!reserve) ('Ancienneté', rhaVrai(agent['dateEmbauche']) ? rhaAncienneteLongue(agent['dateEmbauche'], auj) : ''),
    if (!reserve) ('Catégorie / échelon', t(agent['categorie'])),
    if (remuneration) ('Salaire de base', _salaire(c, agent, auj)),
  ];

  // Le contrat : le plus récent par date de début, archivés exclus ; sans contrat, la rubrique n'existe pas.
  final contrats = trierPar([for (final x in c.magasin.collection('contrats').actives) if (x['employeId'] == agent['id']) x], (x) => '${x['dateDebut']}', descendant: true);
  final contrat = contrats.firstOrNull;
  final blocContrat = contrat == null
      ? null
      : rubriques([
          ('Référence', t(contrat['reference'])),
          ('Nature', t(contrat['nature'])),
          ('Début', rhaVrai(contrat['dateDebut']) ? rhaDateFR(contrat['dateDebut']) : ''),
          ('Échéance', rhaVrai(contrat['dateFin']) ? rhaDateFR(contrat['dateFin']) : 'Indéterminée'),
          ('Période d’essai', t(contrat['essai'])),
          if (remuneration) ('Salaire du contrat', money(contrat['salaire'])),
        ]);

  // Les primes applicables : grille en vigueur, seulement avec le droit de lire la rémunération et si l'activité n'est pas fermée.
  final vac = [for (final p in rhaVacations(c.magasin.collection('planning').actives, agent['id'], auj.year, auj.month)) if (vacationCompteRh(p)) p];
  final primes = remuneration && paiActivites(c.magasin.collection('modulesActifs').toutes).primesNs132
      ? rhaPrimesAgent(c.magasin.collection('grillePrimes').actives, agent['fonction'], rhaCompter(vac, 'garde'), rhaCompter(vac, 'permanence'),
          historique: c.magasin.collection('historiquePrimes').actives,
          designations: c.magasin.collection('beneficiairesPrimes').actives,
          agentId: agent['id'],
          date: iso(auj))
      : <RhaLignePrime>[];

  final planning = trierPar(vac, (p) => '${p['date']}');
  final horaires = {for (final p in planning) '${p['id']}': horairesVacation(p, individuel: horaireIndividuelDe(c, {'${agent['id']}': agent}))};
  final marque = horaires.values.any((h) => h.individuel);
  final blocs = <BlocPiece>[
    BlocTableau(rubriques(identite), titre: 'Identité'),
    BlocTableau(rubriques(emploi), titre: 'Fonction, service et rôle'),
    if (blocContrat != null && blocContrat.lignes.isNotEmpty) BlocTableau(blocContrat, titre: 'Contrat'),
    if (primes.isNotEmpty)
      BlocTableau(
          TableauEtat(colonnes: [
            ColonneEtat(libelle: 'Prime', valeur: (r) => r['prime']),
            ColonneEtat(libelle: 'Mode', valeur: (r) => r['mode']),
            ColonneEtat(libelle: 'Montant unitaire', valeur: (r) => money(r['montant'], avecDevise: false), droite: true),
            ColonneEtat(libelle: 'Nombre', valeur: (r) => r['nb'], droite: true),
            ColonneEtat(libelle: 'Total du mois', valeur: (r) => money(r['total'], avecDevise: false), droite: true, somme: (r) => r['total'] as num),
          ], lignes: [
            for (final l in primes) {'prime': l.prime, 'mode': l.mode, 'montant': l.montant, 'nb': l.nb, 'total': l.total}
          ]),
          titre: 'Primes applicables'),
    if (planning.isNotEmpty)
      BlocTableau(
          TableauEtat(colonnes: [
            ColonneEtat(libelle: 'Date', valeur: (r) => r['d']),
            ColonneEtat(libelle: 'Vacation', valeur: (r) => r['t']),
            ColonneEtat(libelle: 'Horaires', valeur: (r) => r['h']),
          ], lignes: [
            for (final p in planning)
              {
                'd': dateJour(DateTime.parse('${p['date']}')),
                't': rhbTypePlanningLabel(p['type']),
                'h': horaires['${p['id']}']!.texte,
              }
          ]),
          titre: 'Planning de ${moisAnnee(auj)}'),
    if (marque) const BlocTexte(legendeHoraireIndividuel, italique: true),
    if (planning.isEmpty) BlocTexte('Aucune vacation validée en ${moisAnnee(auj)}.', italique: true),
  ];
  return rhbPiece(c,
          titre: 'Fiche du personnel',
          sousTitre: t(agent['nomComplet']),
          cartouche: [('Matricule', t(agent['matricule'])), ('Date d’édition', dateFR(auj))],
          blocs: blocs,
          signatures: const [rhbSignDaf]);
}

void imprimerFichePersonnel(BuildContext ctx, ContexteEcran c, Fiche agent, {required bool reserve}) => afficherApercu(ctx, pieceFichePersonnel(c, agent, reserve: reserve));

String _salaire(ContexteEcran c, Fiche e, DateTime auj) {
  final l = ligneEnVigueur(lignesRemunerationDuMagasin(c.magasin), '${e['id']}', iso(auj));
  if (l != null) return money(l.nouveauMontant);
  return rhaVrai(e['salaireBase']) ? '${money(e['salaireBase'])} (dossier, non validé)' : '';
}
