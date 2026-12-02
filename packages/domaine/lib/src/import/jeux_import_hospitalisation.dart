part of 'jeux_import.dart';

/// LOT FEUILLE DE TEMPÉRATURE (29/11/2026) : « importation d'une fiche de température patient hospitalisé ».
///
/// Le modèle suit la feuille papier de la clinique (document « Feuille de température patient NASSIERA TOO ») : une LIGNE par case de la feuille, c'est-à-dire par date et par moment
/// (M matin, Mi midi, S soir), avec les cinq grandeurs du tracé (TA en deux nombres, cmHg ; pouls ; T en °C ; FR ; diurèse en mL) et le nom de l'infirmier(ère). Le poids et la saturation,
/// que l'écran de saisie porte aussi, sont des colonnes facultatives. TOUT OU RIEN (le moteur) : un fichier dont une ligne est refusée n'écrit aucun relevé. Chaque relevé écrit
/// porte `source`, `lotImport`, `validePar` et `dateImport`, et l'écriture est journalisée (RG-12). Un lot s'annule en archivant ses relevés (RG-14).
///
/// Les bornes de saisie sont celles de l'écran (`hosTemperatureMin`, `hosTensionSysMin`... : PROPOSITIONS à valider par un soignant, reprises de l'accueil), jamais de nouvelles bornes.
/// Refus nommés propres au jeu : `DOSSIER_INCONNU`, `ADMISSION_ABSENTE`, `DATE_FUTURE`, `DATE_AVANT_ENTREE`, `RELEVE_VIDE`, `TENSION_INCOMPLETE`.
final JeuImport jeuRelevesTemperature = JeuImport(
  id: 'releves-temperature',
  ecran: 'imp-releves-temperature',
  libelle: 'Importation d’une fiche de température (patient hospitalisé)',
  module: 'M3',
  statut: 'supporte',
  description:
      'Reprise d’une feuille de température : une ligne par date et par moment (matin, midi, soir), avec la température, la tension en deux nombres (cmHg), le pouls, la fréquence respiratoire, la diurèse (mL) et l’infirmier(ère).',
  source: 'Feuille de température patient NASSIERA TOO (modèle papier) : sept dates, trois colonnes M, Mi, S par date, échelles TA, pouls, T, FR, diurèse ; nom de l’infirmier(ère) au pied de chaque date.',
  limite:
      'Le patient doit avoir une hospitalisation EN COURS : la feuille est celle d’un patient hospitalisé. Une case déjà relevée (même date, même moment) est refusée, jamais écrasée. Une grandeur laissée vide reste vide (jamais zéro) ; une ligne sans aucune grandeur est refusée. La tension se donne en DEUX nombres ou pas du tout. Les bornes sont celles de l’écran « Feuille de température » (propositions à valider par un soignant).',
  cibles: const ['releves'],
  fichierModele: 'modele-import-releves-temperature',
  gesteExiste: 'Retirez la ligne : la case de cette feuille est déjà relevée. Un relevé se corrige en l’archivant à l’écran « Feuille de température » puis en le ressaisissant.',
  colonnes: [
    _oblig('patientCode', 'Code dossier', 'texte', longueurMax: 30, exemple: 'CNT/158/26', aide: 'Le code du dossier du patient hospitalisé, tel qu’il figure au répertoire.'),
    _oblig('date', 'Date', 'date', exemple: '2026-08-09', aide: 'La date de la colonne de la feuille.'),
    _oblig('moment', 'Moment', 'liste', liste: (_) => [for (final m in hosMoments) ValeurListe(m.$1, m.$3)], exemple: 'Matin', aide: 'M = Matin, Mi = Midi, S = Soir : les trois colonnes de la feuille papier.'),
    _col('heure', 'Heure', 'texte', longueurMax: 5, motif: RegExp(r'^([01]?\d|2[0-3]):[0-5]\d$'), motifTexte: 'heure de la forme HH:mm', exemple: '08:00', aide: 'Facultative : la feuille papier ne porte que le moment.'),
    _col('temperature', 'T (°C)', 'decimal', min: hosTemperatureMin, max: hosTemperatureMax, exemple: 37.5),
    _col('tensionSys', 'TA systolique (cmHg)', 'entier', min: hosTensionSysMin, max: hosTensionSysMax, exemple: 13, aide: 'Deux nombres, comme l’échelle de la feuille (5 à 30) : 13 et 8 pour « 13/8 ».'),
    _col('tensionDia', 'TA diastolique (cmHg)', 'entier', min: hosTensionDiaMin, max: hosTensionDiaMax, exemple: 8),
    _col('fc', 'Pouls (bpm)', 'entier', min: 0, exemple: 80),
    _col('fr', 'FR (cycles par minute)', 'entier', min: 0, exemple: 20),
    _col('diurese', 'Diurèse (mL)', 'entier', min: hosDiureseMin, max: hosDiureseMax, exemple: 1500, aide: 'En millilitres, sans décimale.'),
    _col('poids', 'Poids (kg)', 'decimal', min: 0, exemple: 70),
    _col('spo2', 'SpO2 (%)', 'entier', min: 0, max: 100, exemple: 97),
    _col('infirmier', 'Nom de l’infirmier(ère)', 'texte', longueurMax: 100, exemple: 'NOM Prénom'),
  ],
  contexte: (port) {
    final patients = {for (final p in port.actives('patients')) _n(p['code']): p};
    final adm = <Object?, _V>{};
    for (final a in port.actives('admissions')) {
      if (a['statut'] == 'en_cours') adm[a['patientId']] = a;
    }
    final cases = <String>{};
    for (final r in port.actives('releves')) {
      cases.add('${r['admissionId']}|${r['date']}|${r['moment'] ?? hosMomentDe(r['heure'])}');
    }
    return {'patients': patients, 'adm': adm, 'cases': cases, 'jour': port.jour};
  },
  cle: (v) => ['${_n(v['patientCode'])}|${v['date']}|${v['moment']}'],
  existe: (v, ctx) {
    final p = (ctx['patients'] as Map)[_n(v['patientCode'])] as _V?;
    final a = p == null ? null : (ctx['adm'] as Map)[p['id']] as _V?;
    if (a == null) return null;
    return (ctx['cases'] as Set).contains('${a['id']}|${v['date']}|${v['moment']}') ? 'la case ${v['date']}, ${v['moment']} de la feuille de ${a['patient']} est déjà relevée' : null;
  },
  regles: (v, ctx, sc, n) {
    final pb = <ProblemeImport>[];
    final p = (ctx['patients'] as Map)[_n(v['patientCode'])] as _V?;
    if (p == null) {
      pb.add(_p('Code dossier', v['patientCode'], 'DOSSIER_INCONNU', importRefus, 'aucun dossier ne porte ce code au répertoire', 'Corrigez le code, ou ouvrez le dossier à l’écran Patients.'));
    } else {
      final a = (ctx['adm'] as Map)[p['id']] as _V?;
      if (a == null) {
        pb.add(_p('Code dossier', v['patientCode'], 'ADMISSION_ABSENTE', importRefus, '${p['nom']} ${p['prenom']} n’a aucune hospitalisation en cours : la feuille de température est celle d’un patient hospitalisé', 'Ouvrez l’admission à l’écran « Admissions », puis réimportez la feuille.'));
      } else if (v['date'] != null && '${a['dateEntree']}'.compareTo('${v['date']}') > 0) {
        pb.add(_p('Date', v['date'], 'DATE_AVANT_ENTREE', importRefus, 'la date précède l’entrée du patient (${a['dateEntree']})', 'Corrigez la date de la colonne.'));
      }
    }
    final jour = ctx['jour'] as String;
    if (v['date'] != null && '${v['date']}'.compareTo(jour) > 0) {
      pb.add(_p('Date', v['date'], 'DATE_FUTURE', importRefus, 'la date est dans le futur', 'Corrigez la date.'));
    }
    final sys = v['tensionSys'], dia = v['tensionDia'];
    if ((sys == null) != (dia == null)) {
      pb.add(_p(sys == null ? 'TA systolique (cmHg)' : 'TA diastolique (cmHg)', '', 'TENSION_INCOMPLETE', importRefus, 'la tension se donne en DEUX nombres : on n’écrit pas une moitié de tension', 'Renseignez la systolique ET la diastolique, ou aucune des deux.'));
    }
    const grandeurs = ['temperature', 'tensionSys', 'tensionDia', 'fc', 'fr', 'diurese', 'poids', 'spo2'];
    if (grandeurs.every((k) => v[k] == null)) {
      pb.add(_p('T (°C)', '', 'RELEVE_VIDE', importRefus, 'la ligne ne porte aucune grandeur relevée', 'Renseignez au moins une grandeur, ou retirez la ligne.'));
    }
    return pb;
  },
  ecrire: (lignes, ecrireFiche, lot, ctx, port, declarer) {
    for (final l in lignes) {
      final v = l.v;
      final p = (ctx['patients'] as Map)[_n(v['patientCode'])] as _V;
      final a = (ctx['adm'] as Map)[p['id']] as _V;
      ecrireFiche('releves', {
        'statut': 'actif',
        'admissionId': a['id'],
        'date': v['date'],
        'moment': v['moment'],
        for (final k in const ['heure', 'temperature', 'tensionSys', 'tensionDia', 'fc', 'fr', 'diurese', 'poids', 'spo2', 'infirmier'])
          if (v[k] != null) k: v[k],
        'saisiPar': port.utilisateur,
      });
    }
  },
  // Un relevé importé s'archive avec son lot (RG-14) : aucun acte ne s'appuie sur lui.
  dependances: (lot, port) => null,
);
