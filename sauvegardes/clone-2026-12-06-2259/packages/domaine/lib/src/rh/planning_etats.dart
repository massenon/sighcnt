import '../format/format_fr.dart';
import 'rhb_regles.dart';

/// MISE EN PAGE PURE des états imprimés du planning du personnel (Direction, 02/12/2026). Trois modèles relevés sur les plannings réels de la clinique : la liste mensuelle
/// « DATE | GARDE | [PERMANENCE] | REPOS » (médecins, sages-femmes, dispensatrices), la grille agents × jours (sécurité et entretien, cases « P », « EGJ » ou vides) et le planning d'un agent
/// selon les filtres de l'écran. Aucune donnée n'est inventée : une case sans vacation reste vide ; seules les vacations qui COMPTENT (RG-11, [vacationCompteRh]) sont imprimées,
/// les autres sont dénombrées pour que la pièce le dise. Les libellés et horaires viennent du référentiel des types de vacation ([rhbTypesPlanning]), jamais d'un texte écrit ici.

/// Les lettres des jours de la semaine, du dimanche (index 0) au samedi, comme sur les plannings papier.
const List<String> lettresJoursPlanning = ['D', 'L', 'M', 'M', 'J', 'V', 'S'];

String _lettreJour(DateTime d) => lettresJoursPlanning[d.weekday % 7];

/// « 08:00 » devient « 8h », « 18:30 » devient « 18h30 ».
String heurePlanning(String h) {
  final p = h.split(':');
  if (p.length != 2) return h;
  final hh = int.tryParse(p[0]);
  if (hh == null) return h;
  return p[1] == '00' ? '${hh}h' : '${hh}h${p[1]}';
}

/// « 8h-18h » pour un type qui a des horaires, `null` sinon (repos, congé).
String? horairesTypePlanning(String type) {
  final t = rhbTypePlanning(type);
  if (t == null || t.debut == null || t.fin == null) return null;
  return '${heurePlanning(t.debut!)}-${heurePlanning(t.fin!)}';
}

/// Le signe qui marque, sur la pièce, un horaire INDIVIDUEL (dérogation propre à l'agent) et la légende qui l'explique.
const String marqueHoraireIndividuel = '*';
const String legendeHoraireIndividuel = '* Horaire individuel : dérogation propre à l’agent, imprimée à la place de l’horaire du type de vacation.';

/// L'horaire imprimé d'une vacation. Un début ou une fin PROPRES à la vacation (`heureDebut`, `heureFin`) priment ; à défaut, ceux que [individuel] lit au régime de l'agent à cette date
/// (dérogation individuelle) ; à défaut, ceux du type de vacation. Seul l'horaire individuel est marqué ([marqueHoraireIndividuel]). Un type sans horaire (repos, congé) et sans horaire propre reste vide.
({String texte, bool individuel}) horairesVacation(Map<String, Object?> vacation, {(String?, String?) Function(Map<String, Object?> vacation)? individuel}) {
  String? net(Object? h) => h == null || '$h'.trim().isEmpty ? null : '$h'.trim();
  var d = net(vacation['heureDebut']);
  var f = net(vacation['heureFin']);
  if (d == null && f == null && individuel != null) {
    final r = individuel(vacation);
    d = net(r.$1);
    f = net(r.$2);
  }
  final t = rhbTypePlanning(vacation['type']);
  if (d == null && f == null) return (texte: horairesTypePlanning('${vacation['type']}') ?? '', individuel: false);
  final debut = d ?? t?.debut;
  final fin = f ?? t?.fin;
  if (debut == null || fin == null) return (texte: '', individuel: false);
  return (texte: '${heurePlanning(debut)}-${heurePlanning(fin)} $marqueHoraireIndividuel', individuel: true);
}

/// Les types de vacation de la colonne GARDE, PERMANENCE et REPOS de la liste mensuelle.
const List<String> typesColonneGarde = ['garde', 'garde_hospi', 'garde_soins', 'soiree'];
const List<String> typesColonnePermanence = ['permanence'];
const List<String> typesColonneRepos = ['repos24', 'repos48'];

/// Les vacations retenues pour l'impression : validées (RG-11) et du mois [annee]/[mois] (mois de 1 à 12) ; [exclues] compte celles du mois qui attendent encore leur validation.
({List<Map<String, Object?>> retenues, int exclues}) vacationsImprimablesDuMois(Iterable<Map<String, Object?>> vacations, int annee, int mois) {
  final pref = '$annee-${mois.toString().padLeft(2, '0')}';
  final retenues = <Map<String, Object?>>[];
  var exclues = 0;
  for (final v in vacations) {
    if (!'${v['date']}'.startsWith(pref)) continue;
    if (vacationCompteRh(v)) {
      retenues.add(v);
    } else {
      exclues++;
    }
  }
  return (retenues: retenues, exclues: exclues);
}

/// Un état en colonnes : en-têtes, lignes (même largeur) et mentions de bas de page.
class EtatPlanning {
  const EtatPlanning({required this.colonnes, required this.lignes, this.legende = '', this.vacations = 0});
  final List<String> colonnes;
  final List<List<String>> lignes;

  /// La légende des codes de case (grille), vide quand l'état n'en emploie pas.
  final String legende;

  /// Nombre de vacations imprimées.
  final int vacations;
}

String _nomsDuJour(Iterable<Map<String, Object?>> v) {
  final noms = <String>[];
  for (final x in v) {
    final n = '${x['employe'] ?? ''}'.trim();
    if (n.isNotEmpty && !noms.contains(n)) noms.add(n);
  }
  noms.sort();
  return noms.join(', ');
}

String _enteteHoraire(String base, List<String> types, Iterable<Map<String, Object?>> v) {
  final presents = {for (final x in v) if (types.contains(x['type'])) '${x['type']}'};
  final horaires = {for (final t in presents) horairesTypePlanning(t) ?? ''}..remove('');
  return horaires.length == 1 ? '$base ${horaires.first}' : base;
}

/// LA LISTE MENSUELLE « DATE | GARDE | [PERMANENCE] | REPOS » : une ligne par jour du mois, les noms de ceux qui sont de garde, de permanence ou au repos. La colonne PERMANENCE et la colonne REPOS
/// n'existent que si le mois en contient (le modèle des médecins n'a pas de permanence) ; leur en-tête reprend l'horaire ou la durée du type, quand tous les types présents le partagent.
/// [vacations] sont déjà celles du groupe imprimé (une fonction, un service) et du mois : voir [vacationsImprimablesDuMois].
EtatPlanning planningMensuelGarde(Iterable<Map<String, Object?>> vacations, int annee, int mois) {
  final v = vacations.toList();
  final jours = DateTime(annee, mois + 1, 0).day;
  final avecPerm = v.any((x) => typesColonnePermanence.contains(x['type']));
  final reposPresents = {for (final x in v) if (typesColonneRepos.contains(x['type'])) '${x['type']}'};
  final colonnes = [
    'DATE',
    _enteteHoraire('GARDE', typesColonneGarde, v).toUpperCase(),
    if (avecPerm) _enteteHoraire('PERMANENCE', typesColonnePermanence, v).toUpperCase(),
    if (reposPresents.isNotEmpty) (reposPresents.length == 1 ? rhbTypePlanningLabel(reposPresents.first) : 'Repos').toUpperCase(),
  ];
  final lignes = <List<String>>[];
  for (var j = 1; j <= jours; j++) {
    final d = DateTime(annee, mois, j);
    final du = [for (final x in v) if (x['date'] == iso(d)) x];
    lignes.add([
      '${_lettreJour(d)}/${dateFR(d)}',
      _nomsDuJour(du.where((x) => typesColonneGarde.contains(x['type']))),
      if (avecPerm) _nomsDuJour(du.where((x) => typesColonnePermanence.contains(x['type']))),
      if (reposPresents.isNotEmpty) _nomsDuJour(du.where((x) => typesColonneRepos.contains(x['type']))),
    ]);
  }
  return EtatPlanning(colonnes: colonnes, lignes: lignes, vacations: v.length);
}

/// LA GRILLE AGENTS × JOURS (sécurité et entretien) : une ligne par agent de [agents] (fiches `id`, `nomComplet`), une colonne par jour du mois (en-tête « L\n1 »), la case porte le code court du
/// type de vacation ([RhbTypePlanning.court] : « P », « EGJ »…) ; sans vacation, elle reste vide. La [EtatPlanning.legende] décrit les seuls codes employés, « CODE = LIBELLÉ ».
EtatPlanning grilleAgentsJours(Iterable<Map<String, Object?>> agents, Iterable<Map<String, Object?>> vacations, int annee, int mois) {
  final v = vacations.toList();
  final jours = DateTime(annee, mois + 1, 0).day;
  final colonnes = ['NOMS', for (var j = 1; j <= jours; j++) '${_lettreJour(DateTime(annee, mois, j))}\n$j'];
  final codes = <String>[];
  final lignes = <List<String>>[];
  var n = 0;
  for (final a in agents) {
    final siens = [for (final x in v) if (x['employeId'] == a['id']) x];
    final ligne = ['${a['nomComplet']}'.toUpperCase()];
    for (var j = 1; j <= jours; j++) {
      final iso_ = iso(DateTime(annee, mois, j));
      final types = [for (final x in siens) if (x['date'] == iso_) '${x['type']}'];
      n += types.length;
      final cases = <String>[];
      for (final t in types) {
        final c = rhbTypePlanning(t)?.court ?? t;
        if (!cases.contains(c)) cases.add(c);
        if (!codes.contains(t)) codes.add(t);
      }
      ligne.add(cases.join('/'));
    }
    lignes.add(ligne);
  }
  codes.sort((a, b) => rhbTypesPlanning.indexWhere((t) => t.id == a).compareTo(rhbTypesPlanning.indexWhere((t) => t.id == b)));
  final legende = [for (final t in codes) '${rhbTypePlanning(t)?.court ?? t} = ${rhbTypePlanningLabel(t).toUpperCase()}'].join(' ; ');
  return EtatPlanning(colonnes: colonnes, lignes: lignes, legende: legende, vacations: n);
}

/// LE PLANNING D'UN AGENT (ou de la sélection des filtres) : une ligne par vacation retenue de [du] à [au] (ISO, bornes comprises, une borne vide ne limite pas), triée par agent puis par date.
/// Colonnes : Date, Agent, Fonction, Service, Vacation, Horaires (ceux du type, vides pour un repos), Validation. [libelleFonction] traduit l'identifiant de fonction.
EtatPlanning planningAgents(Iterable<Map<String, Object?>> vacations,
    {String du = '', String au = '', String Function(Object?)? libelleFonction, (String?, String?) Function(Map<String, Object?> vacation)? horaireIndividuel}) {
  final lib = libelleFonction ?? rhbFonctionLabel;
  final v = [
    for (final x in vacations)
      if ((du.isEmpty || '${x['date']}'.compareTo(du) >= 0) && (au.isEmpty || '${x['date']}'.compareTo(au) <= 0)) x
  ]..sort((a, b) {
      final c = '${a['employe']}'.compareTo('${b['employe']}');
      return c != 0 ? c : '${a['date']}'.compareTo('${b['date']}');
    });
  final lignes = <List<String>>[];
  var marque = false;
  for (final x in v) {
    final d = DateTime.tryParse('${x['date']}');
    final h = horairesVacation(x, individuel: horaireIndividuel);
    marque = marque || h.individuel;
    lignes.add([
      d == null ? '${x['date']}' : '${_lettreJour(d)}/${dateFR(d)}',
      '${x['employe'] ?? ''}',
      '${x['fonction'] == null || x['fonction'] == '' ? '' : lib(x['fonction'])}',
      '${x['service'] ?? ''}',
      rhbTypePlanningLabel(x['type']),
      h.texte,
      vacationEtatLibelleRh(x),
    ]);
  }
  return EtatPlanning(
      colonnes: const ['Date', 'Agent', 'Fonction', 'Service', 'Vacation', 'Horaires', 'Validation'], lignes: lignes, legende: marque ? legendeHoraireIndividuel : '', vacations: v.length);
}
