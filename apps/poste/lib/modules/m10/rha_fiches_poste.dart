import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sigh_domaine/sigh_domaine.dart';

import '../../core/jetons_shell.dart';
import '../../donnees/magasin.dart';
import '../../impression/piece.dart';
import '../../kit/kit.dart';
import '../../shell/contexte_ecran.dart';
import '../m13/adm_commun.dart';
import '../m4/mat_commun.dart';
import 'rha_commun.dart';

/// `m10-fiches-poste` — description de poste : identification, missions et INDICATEURS CHIFFRÉS (ce sont eux qui rendent l'évaluation
/// mesurable), relations fonctionnelles, compétences. Seules deux fiches viennent d'un document remis par la clinique ; les autres postes sont recensés
/// à l'organigramme et leur fiche est VIDE, marquée « à rédiger » — jamais inventée.
class EcranFichesPoste extends StatelessWidget with EcranMaquette {
  const EcranFichesPoste({super.key});
  @override
  String get titre => 'Fiches de poste';
  @override
  String get description => 'Identification, missions, indicateurs de performance, relations fonctionnelles et compétences requises.';
  @override
  String? get regle =>
      'Le gabarit est celui des deux descriptions de poste remises par la clinique. Les indicateurs chiffrés en sont le cœur : ce sont eux qui rendent l’évaluation mesurable. Les postes sans document reçoivent une fiche vide et marquée — les inventer donnerait à la clinique des missions qu’elle n’a jamais écrites.';

  /// Les rubriques du formulaire sont celles du modèle papier de la clinique (description de poste), dans le même ordre : I identification, II missions,
  /// activités et tâches, III relations fonctionnelles et environnement de travail, IV compétences et qualifications requises.
  static List<ChampDef> get _champs => [
        ChampDef.section('I. Identification du poste'),
        const ChampDef(nom: 'elaboration', libelle: 'Date d’élaboration', type: TypeChamp.date),
        const ChampDef(nom: 'miseAJour', libelle: 'Date de mise à jour', type: TypeChamp.date),
        const ChampDef(nom: 'intitule', libelle: 'Intitulé du poste', requis: true),
        const ChampDef(nom: 'archivage', libelle: 'Numéro d’archivage'),
        const ChampDef(nom: 'rattachement', libelle: 'Structure de rattachement', requis: true),
        const ChampDef(nom: 'niveauN', libelle: 'Niveau hiérarchique : N'),
        const ChampDef(nom: 'niveauSup', libelle: 'Niveau hiérarchique : N+1'),
        const ChampDef(nom: 'niveauInf', libelle: 'Niveau hiérarchique : N−1'),
        const ChampDef(nom: 'statut', libelle: 'Statut du titulaire'),
        const ChampDef(nom: 'textes', libelle: 'Textes réglementaires liés au poste', type: TypeChamp.texteRiche, stockageTexte: true, lignes: 2),
        const ChampDef(nom: 'resume', libelle: 'Résumé succinct du poste', type: TypeChamp.texteRiche, stockageTexte: true, lignes: 2, requis: true),
        ChampDef.section('II. Missions, activités et tâches'),
        ChampDef(
            nom: 'missionsTexte',
            libelle: 'Missions, activités et résultats attendus',
            type: TypeChamp.textarea,
            lignes: 10,
            col: ColChamp.plein,
            indicatif: 'Mission 1 : intitulé\nActivité 1 : tâche\nRésultat attendu : indicateur',
            aide: 'Une ligne par élément : « Mission 1 : intitulé », puis ses « Activité 1 : tâche » et ses « Résultat attendu : indicateur ». Les numéros du document se gardent ; sans numéro, ils se suivent.',
            valider: (v, _) => fdpMissionsDepuisTexte(v as String?).message),
        ChampDef.section('III. Relations fonctionnelles et environnement de travail'),
        const ChampDef(nom: 'relationsInternes', libelle: 'Au plan interne : poste et entités', type: TypeChamp.texteRiche, stockageTexte: true, lignes: 2),
        const ChampDef(nom: 'contactsInternes', libelle: 'Au plan interne : moyens de contact', type: TypeChamp.texteRiche, stockageTexte: true, lignes: 2),
        const ChampDef(nom: 'relationsExternes', libelle: 'Au plan externe : entités', type: TypeChamp.texteRiche, stockageTexte: true, lignes: 2),
        const ChampDef(nom: 'contactsExternes', libelle: 'Au plan externe : moyens de contact', type: TypeChamp.texteRiche, stockageTexte: true, lignes: 2),
        const ChampDef(nom: 'environnementLieux', libelle: 'Environnement de travail : lieux', type: TypeChamp.texteRiche, stockageTexte: true, lignes: 2),
        const ChampDef(nom: 'environnement', libelle: 'Environnement et moyens de travail', type: TypeChamp.texteRiche, stockageTexte: true, lignes: 2),
        ChampDef.section('IV. Compétences et qualifications requises'),
        const ChampDef(nom: 'diplomes', libelle: 'Diplômes attendus', type: TypeChamp.texteRiche, stockageTexte: true, lignes: 2),
        const ChampDef(nom: 'savoirFaire', libelle: 'Compétences techniques (savoir-faire)', type: TypeChamp.texteRiche, stockageTexte: true, lignes: 3),
        const ChampDef(nom: 'savoirEtre', libelle: 'Savoir-être', type: TypeChamp.texteRiche, stockageTexte: true, lignes: 3),
      ];

  /// La fiche écrite depuis le formulaire : le texte des missions est relu en missions structurées (le champ `missionsTexte` n'est jamais enregistré).
  static Fiche _fiche(Map<String, Object?> v, Fiche? existante) {
    final f = {...v};
    final lu = fdpMissionsDepuisTexte(f.remove('missionsTexte') as String?);
    f['missions'] = lu.missions;
    return existante == null ? rhaFicheDePosteEnregistrable(f) : f;
  }

  /// La fiche telle que le formulaire la montre à la modification : ses missions écrites en texte.
  static Fiche _pourFormulaire(Fiche f) => {...f, 'missionsTexte': fdpMissionsEnTexte(f)};

  @override
  Widget build(BuildContext context) {
    final c = ContexteEcran.of(context);
    final col = c.magasin.collection('fichesPoste');
    return ListenableBuilder(
        listenable: col,
        builder: (context, _) {
          final rows = col.actives;
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            KpiGrilleSigh(kpis: rhaKpisW(rhaKpisFichesPoste(rows), const [LucideIcons.fileBadge, LucideIcons.checkCheck, LucideIcons.target, LucideIcons.gauge])),
            const SizedBox(height: 16),
            if (rows.isEmpty)
              const NoteSigh(
                  'Aucune fiche de poste n’est enregistrée. Les fiches de démonstration (deux descriptions remises par la clinique, vingt-six postes recensés « à rédiger ») reviennent avec « Régénérer le jeu de données » ; sinon, créer une fiche avec « Nouvelle fiche de poste ».',
                  icone: LucideIcons.fileQuestionMark)
            else
              const NoteSigh(
                'Seules deux fiches proviennent d’un document remis par la clinique. Les autres postes sont recensés depuis l’organigramme et leur fiche est vide, marquée « à rédiger » — les inventer donnerait à la clinique des missions qu’elle n’a jamais écrites, et ces missions serviraient ensuite à évaluer des agents.',
                ton: TonSigh.attention,
                icone: LucideIcons.fileQuestionMark),
            const SizedBox(height: 16),
            TableauSigh(
              colonnes: [
                const ColonneTableau(cle: 'intitule', libelle: 'Intitulé du poste'),
                const ColonneTableau(cle: 'rattachement', libelle: 'Rattachement'),
                ColonneTableau(cle: 'archivage', libelle: 'N° d’archivage', texte: (r) => rhaVrai(r['archivage']) ? '${r['archivage']}' : '—'),
                ColonneTableau(cle: 'missions', libelle: 'Missions', texte: (r) => nombre(rhaMissionsDeFiche(r).length)),
                ColonneTableau(
                    cle: 'redigee',
                    libelle: 'État',
                    texte: (r) => rhaVrai(r['redigee']) ? 'Rédigée' : 'À rédiger',
                    rendu: (_, r) => rhaVrai(r['redigee']) ? const BadgeSigh('Rédigée', ton: TonSigh.succes) : const BadgeSigh('À rédiger', ton: TonSigh.attention)),
              ],
              lignes: trierPar(rows, (r) => r['intitule']),
              messageVide: 'Aucune fiche de poste.',
              nomExport: 'fichesPoste',
              actions: [
                if (c.droit.editer)
                  BoutonSigh(
                      libelle: 'Nouvelle fiche de poste',
                      icone: LucideIcons.plus,
                      taille: TailleBouton.sm,
                      onPressed: () => admSaisir(context,
                          col: col,
                          champs: _champs,
                          titreCreation: 'Fiche de poste',
                          entite: 'Fiche de poste',
                          prefixeId: 'FDP',
                          taille: TailleModale.lg,
                          fiche: _fiche)),
              ],
              actionsLigne: (ctx, r) => [
                BoutonIcone(icone: LucideIcons.printer, libelle: 'Imprimer la fiche de poste', onPressed: () => _imprimer(context, r)),
                BoutonIcone(
                    icone: LucideIcons.eye,
                    libelle: 'Consulter',
                    onPressed: () => afficherTiroir<void>(context, titre: '${r['intitule']}', largeurMax: 672, corps: _detail(r))),
                ...admActionsLigne(context, c, col, r,
                    modifier: (f) => admSaisir(context, col: col, champs: _champs, titreCreation: '', entite: 'Fiche de poste', taille: TailleModale.lg, existante: _pourFormulaire(f), fiche: _fiche)),
              ],
            ),
          ]);
        });
  }

  Widget _section(String titre, Widget child) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: CarteSigh(titre: titre, child: child));

  /// Une rubrique vide se dit : jamais une valeur inventée.
  static const String _aRenseigner = 'À renseigner';

  static String _t(Object? v) => rhaVrai(v) ? '$v' : _aRenseigner;

  /// Les lignes d'une rubrique à lignes, ou « À renseigner ».
  static String _lignesTexte(Object? v) {
    final l = fdpLignes(v);
    return l.isEmpty ? _aRenseigner : l.join('\n');
  }

  Widget _detail(Fiche r) {
    final missions = rhaMissionsDeFiche(r);
    final numeros = fdpNumerosActivites(missions);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: DescListeSigh([
            ('Élaboration', rhaVrai(r['elaboration']) ? rhaDateFR(r['elaboration']) : _aRenseigner),
            ('Mise à jour', rhaVrai(r['miseAJour']) ? rhaDateFR(r['miseAJour']) : '—'),
            ('Intitulé du poste', r['intitule'] as String?),
            ('Numéro d’archivage', _t(r['archivage'])),
            ('Structure de rattachement', _t(r['rattachement'])),
            ('Niveau N', _t(r['niveauN'])),
            ('Niveau N+1', _t(r['niveauSup'])),
            ('Niveau N−1', _t(r['niveauInf'])),
            ('Statut du titulaire', _t(r['statut'])),
            ('Textes réglementaires liés au poste', _lignesTexte(r['textes'])),
            ('Source', _t(r['source'])),
          ])),
      if (rhaVrai(r['anomalie'])) Padding(padding: const EdgeInsets.only(bottom: 16), child: NoteSigh('${r['anomalie']}', ton: TonSigh.attention, icone: LucideIcons.triangleAlert)),
      _section('Résumé succinct du poste', Text(_t(r['resume']), style: const TextStyle(color: JetonsShell.slate600, fontSize: 14, height: 20 / 14))),
      for (final (i, m) in missions.indexed)
        _section(
            'Mission ${fdpNumeroMission(m, i)} — ${m['mission']}',
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              MiniTableauSigh(colonnes: [ColonneMini('Activités et tâches', (l) => '${l['a']}')], lignes: [
                for (final (j, a) in (m['activites'] as List? ?? const []).indexed) {'a': 'Activité ${numeros[i][j]} : $a'}
              ]),
              const SizedBox(height: 12),
              if ((m['indicateurs'] as List? ?? const []).isNotEmpty) ...[
                const Text('RÉSULTATS ATTENDUS',
                    style: TextStyle(color: JetonsShell.slate500, fontSize: 12, height: 16 / 12, fontWeight: FontWeight.w600, letterSpacing: 0.6)),
                const SizedBox(height: 4),
                MiniTableauSigh(colonnes: [ColonneMini('Indicateur', (l) => '${l['a']}')], lignes: [for (final a in (m['indicateurs'] as List)) {'a': a}]),
              ] else
                const Text('Aucun indicateur chiffré au document.', style: TextStyle(color: JetonsShell.slate400, fontSize: 12, height: 16 / 12, fontStyle: FontStyle.italic)),
            ])),
      if (missions.isEmpty)
        const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: NoteSigh('Cette fiche n’a pas encore été rédigée : la clinique n’a remis de description de poste que pour l’Infirmier Général et l’Assistant de Direction.',
                ton: TonSigh.attention, icone: LucideIcons.fileQuestionMark)),
      _section(
          'Relations fonctionnelles et compétences',
          MiniTableauSigh(colonnes: [
            ColonneMini('Rubrique', (l) => '${l['k']}'),
            ColonneMini('Contenu', (l) => '${l['v']}'),
          ], lignes: [
            {'k': 'Au plan interne : poste et entités', 'v': _lignesTexte(r['relationsInternes'])},
            {'k': 'Au plan interne : moyens de contact', 'v': _lignesTexte(r['contactsInternes'])},
            {'k': 'Au plan externe : entités', 'v': _lignesTexte(r['relationsExternes'])},
            {'k': 'Au plan externe : moyens de contact', 'v': _lignesTexte(r['contactsExternes'])},
            {'k': 'Environnement de travail : lieux', 'v': _lignesTexte(r['environnementLieux'])},
            {'k': 'Environnement et moyens', 'v': _t(r['environnement'])},
            {'k': 'Diplômes attendus', 'v': _lignesTexte(r['diplomes'])},
            {'k': 'Savoir-faire', 'v': _lignesTexte(r['savoirFaire'])},
            {'k': 'Savoir-être', 'v': _lignesTexte(r['savoirEtre'])},
          ])),
    ]);
  }

  // -------------------------------------------------------------------------------------------------------------------------------------------
  // L'IMPRESSION : la mise en page du modèle papier de la clinique (description de poste), sous l'en-tête officiel de la pièce (identité lue en base).
  // Les grilles sont des formulaires imprimés (cellules bordées) : une mission, une rangée à trois cellules (mission, activités, résultats attendus).
  // -------------------------------------------------------------------------------------------------------------------------------------------

  /// Une cellule de lignes de texte ; [puces] préfixe chaque ligne d'un tiret de liste ; une rubrique vide se dit « À renseigner » (en italique).
  static CelluleForm cellule(Iterable<String> lignes, {int flex = 1, bool gras = false, bool centre = false, double? taille, bool puces = false, bool videDit = false}) {
    final l = lignes.where((x) => x.trim().isNotEmpty).toList();
    if (l.isEmpty) {
      return CelluleForm([
        if (videDit) [const TxtForm(_aRenseigner, italique: true)] else [const TxtForm('')]
      ], flex: flex, centre: centre, taille: taille);
    }
    return CelluleForm([
      for (final x in l) [TxtForm(puces ? '- $x' : x, gras: gras)]
    ], flex: flex, centre: centre, taille: taille);
  }

  static CelluleForm _titre(String t, {int flex = 1, bool centre = false}) => cellule([t], flex: flex, gras: true, centre: centre);

  /// Les blocs de la description de poste : I identification, II missions (une grille par mission), III relations, IV compétences. Aucune identité écrite ici.
  static List<BlocPiece> blocsDescription(Fiche r) {
    final missions = rhaMissionsDeFiche(r);
    final numeros = fdpNumerosActivites(missions);
    String date(Object? v) => rhaVrai(v) ? rhaDateFR(v) : '';
    List<String> l(Object? v) => fdpLignes(v);
    final maj = date(r['miseAJour']);
    return [
      const BlocTexte('I- IDENTIFICATION DU POSTE', gras: true),
      BlocFormulaire([
        RangeeForm([_titre('ELABORATION', flex: 3, centre: true), _titre('MISE A JOUR', flex: 3, centre: true), _titre('INTITULE DU POSTE', flex: 8, centre: true), _titre('NUMERO D’ARCHIVAGE', flex: 4, centre: true)]),
        RangeeForm([
          cellule([date(r['elaboration'])], flex: 3, centre: true, videDit: true),
          cellule([maj], flex: 3, centre: true),
          cellule(['${r['intitule'] ?? ''}'.toUpperCase()], flex: 8, centre: true, gras: true, taille: 12),
          cellule(['${r['archivage'] ?? ''}'], flex: 4, centre: true, gras: true, videDit: true),
        ]),
        RangeeForm([_titre('STRUCTURE DE RATTACHEMENT', flex: 6), _titre('NIVEAU HIERARCHIQUE', flex: 6, centre: true), _titre('STATUT DU TITULAIRE', flex: 6, centre: true)]),
        RangeeForm([
          cellule(['${r['rattachement'] ?? ''}'], flex: 6, videDit: true),
          CelluleForm([
            [const TxtForm('N', gras: true)],
            [TxtForm('${r['niveauN'] ?? ''}')]
          ], flex: 2, centre: true),
          CelluleForm([
            [const TxtForm('N+1', gras: true)],
            [TxtForm('${r['niveauSup'] ?? ''}')]
          ], flex: 2, centre: true),
          CelluleForm([
            [const TxtForm('N-1', gras: true)],
            [TxtForm('${r['niveauInf'] ?? ''}')]
          ], flex: 2, centre: true),
          cellule(['${r['statut'] ?? ''}'], flex: 6, centre: true, videDit: true),
        ]),
        RangeeForm([_titre('TEXTES REGLEMENTAIRES LIES AU POSTE', flex: 5), cellule(l(r['textes']), flex: 13, puces: true, videDit: true)]),
        RangeeForm([_titre('Résumé succinct du poste', flex: 5), cellule(['${r['resume'] ?? ''}'], flex: 13, videDit: true)]),
      ]),
      const BlocTexte('II- MISSIONS, ACTIVITES ET TACHES', gras: true),
      if (missions.isEmpty)
        BlocFormulaire([
          RangeeForm([_titre('MISSIONS', flex: 3), _titre('ACTIVITES ET TACHES', flex: 6), _titre('RESULTATS ATTENDUS', flex: 4)]),
          RangeeForm([cellule(const [], flex: 3, videDit: true), cellule(const [], flex: 6, videDit: true), cellule(const [], flex: 4, videDit: true)]),
        ]),
      for (final (i, m) in missions.indexed)
        BlocFormulaire([
          if (i == 0) RangeeForm([_titre('MISSIONS', flex: 3), _titre('ACTIVITES ET TACHES', flex: 6), _titre('RESULTATS ATTENDUS', flex: 4)]),
          RangeeForm([
            cellule(['Mission ${fdpNumeroMission(m, i)} :', '${m['mission']}'], flex: 3, gras: true),
            cellule([
              for (final (j, a) in (m['activites'] as List? ?? const []).indexed) 'Activité ${numeros[i][j]} : $a'
            ], flex: 6),
            cellule([for (final x in (m['indicateurs'] as List? ?? const [])) '$x'], flex: 4, puces: true),
          ]),
        ]),
      const BlocTexte('III- RELATIONS FONCTIONNELLES ET ENVIRONNEMENT DE TRAVAIL', gras: true),
      BlocFormulaire([
        RangeeForm([_titre('1- RELATIONS FONCTIONNELLES')]),
        RangeeForm([_titre('AU PLAN INTERNE', flex: 6, centre: true), _titre('AU PLAN EXTERNE', flex: 6, centre: true)]),
        RangeeForm([_titre('POSTE ET ENTITES', flex: 3), _titre('MOYENS DE CONTACT', flex: 3), _titre('ENTITES', flex: 3), _titre('MOYENS DE CONTACT', flex: 3)]),
        RangeeForm([
          cellule(l(r['relationsInternes']), flex: 3, puces: true, videDit: true),
          cellule(l(r['contactsInternes']), flex: 3, puces: true, videDit: true),
          cellule(l(r['relationsExternes']), flex: 3, puces: true, videDit: true),
          cellule(l(r['contactsExternes']), flex: 3, puces: true, videDit: true),
        ]),
        RangeeForm([_titre('2- ENVIRONNEMENT ET MOYENS DE TRAVAIL')]),
        RangeeForm([cellule(l(r['environnementLieux']), flex: 3, puces: true, videDit: true), cellule(l(r['environnement']), flex: 9, videDit: true)]),
      ]),
      const BlocTexte('IV- COMPETENCES ET QUALIFICATIONS REQUISES', gras: true),
      BlocFormulaire([
        RangeeForm([_titre('DIPLOMES ATTENDUS', flex: 3), _titre('COMPETENCES TECHNIQUES (SAVOIR-FAIRE)', flex: 5), _titre('SAVOIR-ETRE', flex: 4, centre: true)]),
        RangeeForm([
          cellule(l(r['diplomes']), flex: 3, puces: true, videDit: true),
          cellule(l(r['savoirFaire']), flex: 5, puces: true, videDit: true),
          cellule(l(r['savoirEtre']), flex: 4, puces: true, videDit: true),
        ]),
      ]),
    ];
  }

  void _imprimer(BuildContext ctx, Fiche r) {
    matImprimer(ctx, titre: 'DESCRIPTION DE POSTE', blocs: blocsDescription(r));
  }
}
