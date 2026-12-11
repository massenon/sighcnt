import 'package:flutter/material.dart';
import 'package:sigh_domaine/sigh_domaine.dart';

import '../../donnees/magasin.dart';
import '../../impression/apercu.dart';
import '../../impression/piece.dart';
import '../../shell/contexte_ecran.dart';
import 'planning_filtres.dart';
import 'rhb_circuit.dart' show rhbToastRefus, rhbPlanningPoste;
import 'rhb_commun.dart';

/// LES ÉTATS IMPRIMÉS DU PLANNING DU PERSONNEL (Direction, 02/12/2026), relevés sur les plannings papier de la clinique : la liste mensuelle de garde et de permanence, la grille des agents de sécurité
/// et d'entretien, le planning des agents selon les filtres de l'écran. La mise en page est celle du domaine (`planning_etats.dart`) ; ici, on lit le magasin, on pose l'en-tête légal (la pièce le
/// pose seule) et la signature. Rien n'est écrit pour la clinique : libellés, horaires et signataire viennent des données ; une case sans vacation reste vide.

/// Les fonctions dont les agents se rangent sur la grille sécurité et entretien, plutôt que sur la liste de garde.
const _fonctionsGrilleAgents = ['securite', 'entretien'];

/// Le mois imprimé : celui de la date [du] (ISO) quand elle est saisie, celui de l'horloge du poste sinon.
DateTime moisImprime(ContexteEcran c, String du) {
  final d = DateTime.tryParse(du);
  final r = d ?? c.aujourdhui;
  return DateTime(r.year, r.month, 1);
}

String _mention(int exclues) => exclues == 0 ? '' : '$exclues vacation(s) du mois en attente de validation ne sont pas imprimées (seul le planning validé compte).';

TableauEtat _tableau(EtatPlanning e, {Set<int> droite = const {}}) => TableauEtat(
    colonnes: [for (final (i, l) in e.colonnes.indexed) ColonneEtat(libelle: l, valeur: (r) => r['c$i'], droite: droite.contains(i))],
    lignes: [
      for (final l in e.lignes) {for (final (i, v) in l.indexed) 'c$i': v}
    ]);

/// Les agents que les filtres de l'écran retiennent (même logique que l'écran : [FiltresPlanning]), tous services et toutes fonctions confondus.
/// [pourVacation] : ne garde que les critères de personne (le régime et la recherche se jugent alors sur chaque vacation, comme au registre de l'écran).
List<Fiche> agentsImpression(ContexteEcran c, FiltresPlanning f, {bool pourVacation = false}) {
  final p = rhbPlanningPoste(c);
  return trierPar([for (final e in rhbActives(c, 'personnel')) if (f.agentRetenu(c, p, e, pourVacation: pourVacation)) e], (e) => e['nomComplet']);
}

/// Les vacations du magasin dont l'agent est dans [agents] ET que les filtres de VACATION de l'écran retiennent (type, régime, validation, validé par). La période n'en fait pas partie : l'état en fixe le mois.
List<Fiche> _vacationsDes(ContexteEcran c, List<Fiche> agents, FiltresPlanning f) {
  final p = rhbPlanningPoste(c);
  final personnel = {for (final a in agents) '${a['id']}': a};
  final sansPeriode = FiltresPlanning(
      q: f.q, agent: f.agent, matricule: f.matricule, service: f.service, fonction: f.fonction, regime: f.regime, type: f.type, validation: f.validation, validePar: f.validePar);
  return [for (final v in rhbActives(c, 'planning')) if (personnel.containsKey('${v['employeId']}') && sansPeriode.vacationRetenue(c, p, v, personnel)) v];
}

/// L'horaire INDIVIDUEL d'une vacation : celui du régime de l'agent à la date, quand la vacation porte la dérogation d'horaire (`derogations` contient `heureDebut` ou `heureFin`).
(String?, String?) Function(Map<String, Object?>) horaireIndividuelDe(ContexteEcran c, Map<String, Fiche> personnel) {
  final p = rhbPlanningPoste(c);
  return (v) {
    final derog = ((v['derogations'] as List?) ?? const []).map((x) => '$x').toSet();
    final agent = personnel['${v['employeId']}'];
    if (agent == null || !(derog.contains('heureDebut') || derog.contains('heureFin'))) return (null, null);
    final r = p.regimeALaDate(agent, '${v['date']}');
    return (derog.contains('heureDebut') ? r.heureDebut : null, derog.contains('heureFin') ? r.heureFin : null);
  };
}

/// (a) « Planning mensuel de garde et de permanence » : un tableau « DATE | GARDE | [PERMANENCE] | REPOS » par fonction (les agents de sécurité et d'entretien ont leur grille). Refus nommé : aucun agent.
({PieceA4? piece, Map<String, Object?>? refus}) pieceDuPlanningMensuel(ContexteEcran c, {required FiltresPlanning f, List<(String, String)> filtres = const []}) {
  final mois = moisImprime(c, f.du);
  final agents = agentsImpression(c, f);
  final concernes = [for (final a in agents) if (!_fonctionsGrilleAgents.contains(a['fonction'])) a];
  if (concernes.isEmpty) {
    return (piece: null, refus: {'code': 'PLANNING_SANS_AGENT', 'motif': 'Aucun agent de garde ne correspond aux filtres.', 'geste': 'Élargir ou effacer un filtre, puis relancer l’impression.'});
  }
  final tous = vacationsImprimablesDuMois(_vacationsDes(c, concernes, f), mois.year, mois.month);
  final blocs = <BlocPiece>[];
  final parFonction = rhbGrouper(concernes, (a) => '${a['fonction']}');
  // Une fonction dont personne n'a de vacation ce mois-ci n'a pas de tableau (une liste de cases vides ne planifie rien) ; chaque fonction commence sa page, comme les plannings papier.
  for (final g in parFonction.entries) {
    final v = [for (final x in tous.retenues) if (g.value.any((a) => a['id'] == x['employeId'])) x];
    if (v.isEmpty) continue;
    if (blocs.isNotEmpty) blocs.add(const SautDePage());
    blocs.add(BlocTableau(_tableau(planningMensuelGarde(v, mois.year, mois.month)), titre: 'Planning de travail : ${rhbFonctionLabel(g.key)} — ${moisAnnee(mois)}'));
  }
  if (blocs.isEmpty) {
    return (piece: null, refus: {'code': 'PLANNING_VIDE', 'motif': 'Aucune vacation validée en ${moisAnnee(mois)} pour cette sélection.', 'geste': 'Changer le mois ou les filtres, ou programmer et valider des vacations.'});
  }
  final mention = _mention(tous.exclues);
  return (piece: rhbPiece(c,
          titre: 'Planning mensuel de garde et de permanence',
          sousTitre: 'Mois de ${moisAnnee(mois)}',
          filtres: filtres,
          cartouche: [('Mois', moisAnnee(mois)), ('Agents concernés', nombre(concernes.length)), ('Vacations imprimées', nombre(tous.retenues.length)), ('Date d’édition', dateFR(c.aujourdhui))],
          blocs: [...blocs, if (mention.isNotEmpty) BlocTexte(mention, italique: true)],
          signatures: [rhbSignPlanning(c)]), refus: null);
}

/// (b) « Planning des agents de sécurité et d'entretien » : la grille agents × jours du mois, légende des codes employés. Refus nommé : aucun agent de ces fonctions dans la sélection.
({PieceA4? piece, Map<String, Object?>? refus}) pieceDuPlanningSecuriteEntretien(ContexteEcran c, {required FiltresPlanning f, List<(String, String)> filtres = const []}) {
  final mois = moisImprime(c, f.du);
  final agents = agentsImpression(c, f);
  final concernes = [for (final a in agents) if (_fonctionsGrilleAgents.contains(a['fonction'])) a];
  if (concernes.isEmpty) {
    return (piece: null, refus: {'code': 'PLANNING_SANS_AGENT', 'motif': 'Aucun agent de sécurité ni d’entretien ne correspond aux filtres.', 'geste': 'Élargir ou effacer un filtre, puis relancer l’impression.'});
  }
  final tous = vacationsImprimablesDuMois(_vacationsDes(c, concernes, f), mois.year, mois.month);
  // Seuls les agents qui ont une vacation ce mois-ci figurent sur la grille, comme sur le planning papier.
  final planifies = [for (final a in concernes) if (tous.retenues.any((x) => x['employeId'] == a['id'])) a];
  if (planifies.isEmpty) {
    return (piece: null, refus: {'code': 'PLANNING_VIDE', 'motif': 'Aucune vacation validée en ${moisAnnee(mois)} pour les agents de sécurité et d’entretien de cette sélection.', 'geste': 'Changer le mois ou les filtres, ou programmer et valider des vacations.'});
  }
  final grille = grilleAgentsJours(planifies, tous.retenues, mois.year, mois.month);
  final mention = _mention(tous.exclues);
  return (piece: rhbPiece(c,
          titre: 'Planning des agents de sécurité et d’entretien',
          sousTitre: 'Mois de ${moisAnnee(mois)}',
          paysage: true,
          filtres: filtres,
          cartouche: [('Mois', moisAnnee(mois)), ('Agents concernés', nombre(planifies.length)), ('Date d’édition', dateFR(c.aujourdhui))],
          blocs: [
            BlocTableau(_tableau(grille)),
            if (grille.legende.isNotEmpty) BlocTexte('LÉGENDE : ${grille.legende}', gras: true),
            if (mention.isNotEmpty) BlocTexte(mention, italique: true),
          ],
          signatures: [rhbSignPlanning(c)]), refus: null);
}

/// (c) « Planning d'un agent » selon les filtres de l'écran (agent, service, fonction, type, régime, validation, validé par, période) : mêmes critères que l'écran ([FiltresPlanning]). Sans filtre de validation,
/// seules les vacations validées s'impriment (RG-11) ; « À valider » demandé, c'est ce que le papier montre. Sans période saisie, le mois courant. Un horaire individuel est imprimé à la place de celui du type,
/// marqué d'un astérisque et expliqué en légende. Refus nommé : aucune vacation.
({PieceA4? piece, Map<String, Object?>? refus}) pieceDuPlanningAgents(ContexteEcran c, {required FiltresPlanning f, List<(String, String)> filtres = const []}) {
  final debut = f.du.isNotEmpty ? f.du : (f.au.isEmpty ? iso(moisImprime(c, '')) : '');
  final fin = f.au.isNotEmpty ? f.au : (f.du.isEmpty ? iso(DateTime(c.aujourdhui.year, c.aujourdhui.month + 1, 0)) : '');
  final p = rhbPlanningPoste(c);
  final agents = agentsImpression(c, f, pourVacation: true);
  final personnel = {for (final a in agents) '${a['id']}': a};
  final retenues = [
    for (final v in rhbActives(c, 'planning'))
      if (personnel.containsKey('${v['employeId']}') && f.vacationRetenue(c, p, v, personnel) && (f.validation.isNotEmpty || vacationCompteRh(v))) v
  ];
  final etat = planningAgents(retenues, du: debut, au: fin, horaireIndividuel: horaireIndividuelDe(c, personnel));
  if (etat.lignes.isEmpty) {
    return (piece: null, refus: {'code': 'PLANNING_VIDE', 'motif': 'Aucune vacation pour cette sélection et cette période.', 'geste': 'Changer la période ou les filtres, ou programmer et valider des vacations.'});
  }
  String bord(String s) => DateTime.tryParse(s) == null ? '…' : dateFR(DateTime.parse(s));
  final seul = {for (final l in etat.lignes) l[1]}.length == 1;
  return (piece: rhbPiece(c,
          titre: seul ? 'Planning d’un agent' : 'Planning des agents',
          sousTitre: 'Du ${bord(debut)} au ${bord(fin)}',
          filtres: filtres,
          cartouche: [
            if (seul) ('Agent', etat.lignes.first[1]) else ('Agents concernés', nombre({for (final l in etat.lignes) l[1]}.length)),
            ('Période', '${bord(debut)} – ${bord(fin)}'),
            ('Vacations imprimées', nombre(etat.vacations)),
            ('Date d’édition', dateFR(c.aujourdhui)),
          ],
          tableaux: [_tableau(etat)],
          blocs: [if (etat.legende.isNotEmpty) BlocTexte(etat.legende, italique: true)],
          signatures: [rhbSignPlanning(c)]), refus: null);
}

/// Les trois états, ouverts à l'aperçu ; un refus nommé s'affiche en toast.
void _ouvrir(BuildContext ctx, ({PieceA4? piece, Map<String, Object?>? refus}) r) {
  if (r.refus != null) {
    rhbToastRefus(ctx, r.refus!);
  } else {
    afficherApercu(ctx, r.piece!);
  }
}

void imprimerPlanningMensuel(BuildContext ctx, ContexteEcran c, {required FiltresPlanning f, List<(String, String)> filtres = const []}) => _ouvrir(ctx, pieceDuPlanningMensuel(c, f: f, filtres: filtres));

void imprimerPlanningSecuriteEntretien(BuildContext ctx, ContexteEcran c, {required FiltresPlanning f, List<(String, String)> filtres = const []}) =>
    _ouvrir(ctx, pieceDuPlanningSecuriteEntretien(c, f: f, filtres: filtres));

void imprimerPlanningAgents(BuildContext ctx, ContexteEcran c, {required FiltresPlanning f, List<(String, String)> filtres = const []}) => _ouvrir(ctx, pieceDuPlanningAgents(c, f: f, filtres: filtres));
