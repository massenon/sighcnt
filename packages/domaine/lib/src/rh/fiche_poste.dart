import 'rha_regles.dart' show RhaFiche, rhaMissionsDeFiche;

/// Fiche de poste : le MODÈLE PAPIER de la clinique (description de poste : I identification, II missions, activités et tâches avec résultats attendus,
/// III relations fonctionnelles et environnement de travail, IV compétences et qualifications requises). Ce fichier porte ce que le formulaire, l'écran et
/// l'impression partagent, une seule fois : la lecture des rubriques à lignes, l'écriture des missions en texte (formulaire) et leur relecture, la
/// numérotation des activités telle que le document la donne, et la couverture de l'organigramme par les fiches.
///
/// Une mission est `{numero, mission, activites: [texte], numerosActivites: [numero du document], indicateurs: [résultat attendu]}`. Les numéros sont ceux du
/// DOCUMENT (il en saute et en double) : ils se gardent tels quels ; sans numéro, l'impression numérote à la suite. Les résultats attendus couvrent la
/// mission entière (cellule fusionnée du modèle papier).

/// Les lignes non vides d'une rubrique (`textes`, `savoirFaire`, `relationsExternes`, …), chacune sans espace de bord ni puce.
List<String> fdpLignes(Object? v) {
  if (v == null) return const [];
  return [
    for (final l in '$v'.split(RegExp(r'\r?\n')))
      if (l.trim().isNotEmpty) l.trim().replaceFirst(RegExp(r'^[-•]\s+'), ''),
  ];
}

/// Le résultat de la lecture du texte des missions : les missions lues OU la première erreur NOMMÉE (code, ligne, motif, geste de correction).
class FdpMissionsLues {
  const FdpMissionsLues(this.missions, {this.code, this.ligne, this.motif});
  final List<RhaFiche> missions;
  final String? code;
  final int? ligne;
  final String? motif;
  bool get refusee => code != null;

  /// Le message du refus, prêt à afficher.
  String? get message => code == null ? null : '$code (ligne $ligne) : $motif';
}

final RegExp _missionLigne = RegExp(r'^Mission\s*([^\s:]*)\s*:\s*(.*)$', caseSensitive: false);
final RegExp _activiteLigne = RegExp(r'^Activit[ée]\s*([^\s:]*)\s*:\s*(.*)$', caseSensitive: false);
final RegExp _resultatLigne = RegExp(r'^R[ée]sultats?(?:\s+attendus?)?\s*:\s*(.*)$', caseSensitive: false);

/// Lit le texte du formulaire :
/// ```
/// Mission 1 : Tenir la comptabilité
/// Activité 1 : mettre à jour les livres de compte
/// Résultat attendu : 100 % des livres de compte sont à jour
/// ```
/// Un texte vide donne aucune mission. Une ligne qui n'est ni mission, ni activité, ni résultat est REFUSÉE en la nommant : le logiciel ne devine pas où la ranger.
FdpMissionsLues fdpMissionsDepuisTexte(String? texte) {
  final missions = <RhaFiche>[];
  RhaFiche? courante;
  FdpMissionsLues refus(String code, int ligne, String motif) => FdpMissionsLues(const [], code: code, ligne: ligne, motif: motif);
  final lignes = (texte ?? '').split(RegExp(r'\r?\n'));
  for (var i = 0; i < lignes.length; i++) {
    final l = lignes[i].trim();
    if (l.isEmpty) continue;
    final n = i + 1;
    final m = _missionLigne.firstMatch(l);
    if (m != null) {
      final intitule = m.group(2)!.trim();
      if (intitule.isEmpty) return refus('FICHE_POSTE_MISSION_SANS_INTITULE', n, 'une mission porte un intitulé après les deux-points ; écrire « Mission 1 : intitulé ».');
      courante = {
        if (m.group(1)!.isNotEmpty) 'numero': m.group(1)!,
        'mission': intitule,
        'activites': <Object?>[],
        'numerosActivites': <Object?>[],
        'indicateurs': <Object?>[],
      };
      missions.add(courante);
      continue;
    }
    final a = _activiteLigne.firstMatch(l);
    if (a != null) {
      if (courante == null) return refus('FICHE_POSTE_ACTIVITE_SANS_MISSION', n, 'une activité se range sous une mission ; commencer par une ligne « Mission 1 : intitulé ».');
      final t = a.group(2)!.trim();
      if (t.isEmpty) return refus('FICHE_POSTE_ACTIVITE_SANS_TEXTE', n, 'une activité porte son texte après les deux-points ; écrire « Activité 1 : texte ».');
      (courante['activites'] as List).add(t);
      (courante['numerosActivites'] as List).add(a.group(1)!);
      continue;
    }
    final r = _resultatLigne.firstMatch(l);
    if (r != null) {
      if (courante == null) return refus('FICHE_POSTE_RESULTAT_SANS_MISSION', n, 'un résultat attendu se range sous une mission ; commencer par une ligne « Mission 1 : intitulé ».');
      final t = r.group(1)!.trim();
      if (t.isEmpty) return refus('FICHE_POSTE_RESULTAT_SANS_TEXTE', n, 'un résultat attendu porte son texte après les deux-points ; écrire « Résultat attendu : texte ».');
      (courante['indicateurs'] as List).add(t);
      continue;
    }
    return refus('FICHE_POSTE_LIGNE_NON_RECONNUE', n, 'la ligne doit commencer par « Mission », « Activité » ou « Résultat attendu » suivi de deux-points.');
  }
  return FdpMissionsLues(missions);
}

/// Le numéro de la mission : celui du document, sinon son rang.
String fdpNumeroMission(RhaFiche m, int rang) {
  final n = '${m['numero'] ?? ''}'.trim();
  return n.isEmpty ? '${rang + 1}' : n;
}

/// Les numéros d'activité de chaque mission : ceux du document, sinon la suite courante de la fiche entière.
List<List<String>> fdpNumerosActivites(List<RhaFiche> missions) {
  var suite = 0;
  return [
    for (final m in missions)
      [
        for (var j = 0; j < ((m['activites'] as List?)?.length ?? 0); j++)
          () {
            suite += 1;
            final n = j < ((m['numerosActivites'] as List?)?.length ?? 0) ? '${(m['numerosActivites'] as List)[j] ?? ''}'.trim() : '';
            return n.isEmpty ? '$suite' : n;
          }(),
      ],
  ];
}

/// Les missions d'une fiche, écrites comme le formulaire les relit ([fdpMissionsDepuisTexte]) : l'aller-retour est sans perte.
String fdpMissionsEnTexte(RhaFiche fiche) {
  final missions = rhaMissionsDeFiche(fiche);
  final numeros = fdpNumerosActivites(missions);
  final sortie = StringBuffer();
  for (var i = 0; i < missions.length; i++) {
    final m = missions[i];
    if (i > 0) sortie.writeln();
    sortie.writeln('Mission ${fdpNumeroMission(m, i)} : ${m['mission']}');
    final acts = (m['activites'] as List? ?? const []);
    for (var j = 0; j < acts.length; j++) {
      sortie.writeln('Activité ${numeros[i][j]} : ${acts[j]}');
    }
    for (final r in (m['indicateurs'] as List? ?? const [])) {
      sortie.writeln('Résultat attendu : $r');
    }
  }
  return sortie.toString().trimRight();
}

/// Les postes de l'organigramme (`postes`, actifs) qu'AUCUNE fiche active ne décrit (`posteId`). Vide : tout poste de l'organigramme a sa fiche, rédigée ou « à renseigner ».
List<RhaFiche> fdpPostesSansFiche(List<RhaFiche> postes, List<RhaFiche> fiches) {
  final couverts = {
    for (final f in fiches)
      if (f['statut'] != 'archive' && '${f['posteId'] ?? ''}'.isNotEmpty) '${f['posteId']}',
  };
  return [
    for (final p in postes)
      if (p['statut'] != 'archive' && !couverts.contains('${p['id']}')) p,
  ];
}
