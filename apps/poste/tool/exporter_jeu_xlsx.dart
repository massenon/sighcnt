// EXPORT EN XLSX DES DONNEES CHIFFREES DU JEU DE SIGH-CNT (dossier docs/donnees-livrees).
//
// Tourne SOUS FLUTTER, depuis `apps/poste`, avec `TZ=UTC` :
//
//   TZ=UTC SIGH_EXPORT_SORTIE=../../docs/donnees-livrees flutter test tool/exporter_jeu_xlsx.dart
//
// Lit `assets/donnees/jeu/*.json` et ecrit un classeur par domaine plus `LISEZ-MOI.md`. DETERMINISTE (ordre du jeu, aucune date du jour).
// Deux formats : « import » (en-tetes exacts du modele du jeu d'import du moteur, rechargeable tel quel : colonne remplie quand la fiche porte le champ de meme cle ou un alias declare) ;
// « propre » (une colonne par champ de la fiche, valeurs imbriquees en JSON, rechargement fiche par fiche). Chaque classeur a une feuille « Donnees » et une feuille « Notice ».
// Aucun prix n'est invente : une cellule vide reste vide. Sans SIGH_EXPORT_SORTIE, ce fichier ne fait rien.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/import/classeur_xlsx.dart';

typedef _Fiche = Map<String, Object?>;

class ClasseurJeu {
  ClasseurJeu(this.fichier, this.domaine, this.sources, this.entetes, this.lignes, this.format, this.rechargement);
  final String fichier, domaine, sources, format, rechargement;
  final List<String> entetes;
  final List<List<Object?>> lignes;
}

List<_Fiche> _lire(String dossier, String nom) {
  final f = File('$dossier/$nom.json');
  if (!f.existsSync()) return const [];
  final d = jsonDecode(f.readAsStringSync());
  if (d is! List) return const [];
  return [for (final x in d) if (x is Map) x.cast<String, Object?>()];
}

Object? _plat(Object? v) {
  if (v == null || v is num || v is bool || v is String) return v;
  if (v is List && v.every((e) => e is String || e is num)) return v.join(' / ');
  return jsonEncode(v);
}

ClasseurJeu _propre(String fichier, String domaine, String sources, List<_Fiche> fiches, String rechargement) {
  final cles = <String>[];
  for (final f in fiches) {
    for (final k in f.keys) {
      if (!cles.contains(k)) cles.add(k);
    }
  }
  return ClasseurJeu(fichier, domaine, sources, cles, [for (final f in fiches) [for (final k in cles) _plat(f[k])]], 'propre', rechargement);
}

/// Alias de colonne : la cle de la colonne d'import n'est pas toujours le nom du champ de la fiche.
const _alias = <String, List<String>>{
  'designation': ['designation', 'libelle', 'label', 'nom'],
  'libelle': ['libelle', 'label', 'designation', 'nom'],
  'nom': ['nom', 'libelle', 'designation'],
  'seuil': ['seuilAlerte', 'seuil'],
  'tel': ['tel', 'telephone'],
  'garantie': ['libelle', 'garantie'],
  'delai': ['delai', 'delaiJours'],
};

Object? _valeur(ColonneImport c, _Fiche f, Map<String, String> choix) {
  Object? x;
  for (final k in [c.cle, ...?_alias[c.cle]]) {
    if (f[k] != null && '${f[k]}'.isNotEmpty) {
      x = f[k];
      break;
    }
  }
  if (x == null) return null;
  x = _plat(x);
  return choix.containsKey('$x') ? choix['$x'] : x;
}

/// Un classeur au format d'import du jeu [j], rempli depuis les fiches de sa collection cible.
ClasseurJeu? _import(JeuImport j, String dossier, String fichier) {
  final cibles = j.cibles;
  if (cibles.isEmpty) return null;
  final fiches = _lire(dossier, cibles.first);
  final cols = j.colonnes;
  final choix = <String, Map<String, String>>{};
  for (final c in cols) {
    if (c.type != 'liste' || c.liste == null) continue;
    try {
      choix[c.cle] = {for (final v in c.liste!(null)) v.valeur: v.label};
    } catch (_) {
      // liste dependant du magasin : la valeur brute est ecrite.
    }
  }
  final lignes = [for (final f in fiches) [for (final c in cols) _valeur(c, f, choix[c.cle] ?? const {})]];
  final rech = 'Importation de données › « ${j.libelle} » (écran ${j.ecran}) : choisir ce classeur, la feuille « Données » est lue.'
      '${j.statut == 'supporte' ? '' : ' Jeu non supporté au poste : saisie fiche par fiche.'}';
  return ClasseurJeu(fichier, j.libelle, cibles.join(', '), [for (final c in cols) c.label], lignes, 'import ${j.ecran}', rech);
}

/// Les collections de configuration exportees « en format propre » (aucun ecran d'import), avec l'ecran de saisie.
const _propres = <(String, String, String, String)>[
  ('catalogue-tarifaire', 'catalogueTarifs', 'Catalogue tarifaire (codes de grille, famille, assurabilité)', 'Écran « Catalogue tarifaire » : pas d’import, à saisir fiche par fiche.'),
  ('tarifs-prestations-complet', 'tarifs', 'Toutes les prestations tarifées, tous champs', 'Vue complète sans perte, pour contrôle ; le rechargement passe par les classeurs au format d’import.'),
  ('analyses-variables-resultats', 'variablesLabo', 'Variables de résultat des examens (unités, bornes, décimales)', 'Écran « Catalogue des analyses » (variables d’un examen), fiche par fiche.'),
  ('imageries-variables-resultats', 'variablesImagerie', 'Variables de compte rendu d’imagerie', 'Écran « Catalogue d’imagerie » (rubriques et variables d’un examen), fiche par fiche.'),
  ('garanties-couvertures', 'couverturesAssurance', 'Couvertures d’assurance (versions datées)', 'Écran « Conventions & garanties », fiche par fiche.'),
  ('secteurs', 'secteurs', 'Secteurs de la clinique', 'Écran « Secteurs » (configuration), fiche par fiche.'),
  ('centres-couts', 'centresCouts', 'Centres de coûts', 'Écran « Centres de coûts » (configuration), fiche par fiche.'),
  ('natures-facture', 'naturesFacture', 'Natures de facture', 'Écran « Natures de facture » (configuration), fiche par fiche.'),
  ('types-pieces-certifiantes', 'typesPiece', 'Types de pièces certifiantes', 'Écran « Types de pièces » (configuration), fiche par fiche.'),
  ('banques', 'banques', 'Banques', 'Écran « Banques », fiche par fiche.'),
  ('postes-organigramme', 'postes', 'Postes de l’organigramme', 'Écran « Organigramme », fiche par fiche.'),
  ('regimes-travail', 'regimesTravail', 'Régimes de travail', 'Écran « Régimes de travail », fiche par fiche.'),
  ('unites-laboratoire', 'unitesLabo', 'Unités de laboratoire', 'Écran « Unités de laboratoire », fiche par fiche.'),
  ('pathologies', 'pathologies', 'Pathologies (liste de codage)', 'Écran « Pathologies », fiche par fiche (liste à valider par un professionnel).'),
  ('chambres', 'chambres', 'Chambres (libellés sans prix)', 'Écran « Chambres et lits », fiche par fiche.'),
  ('lits', 'lits', 'Lits', 'Écran « Chambres et lits », fiche par fiche.'),
  ('emplacements-stock', 'emplacements', 'Emplacements de rangement du stock', 'Écran « Emplacements », fiche par fiche.'),
  ('ambulances', 'ambulances', 'Répertoire des ambulances et structures partenaires', 'Écran « Répertoire des ambulances », fiche par fiche. Numéros fictifs.'),
  ('materiel-parc-technique', 'materiel', 'Parc technique et maintenance', 'Écran « Parc technique & maintenance », fiche par fiche.'),
  ('primes-grille', 'grillePrimes', 'Grille des primes (montants par fonction)', 'Écran « Primes » : version datée, motif.'),
  ('primes-historique', 'historiquePrimes', 'Historique de la grille des primes', 'Lecture seule : l’historique se reconstruit par les versions datées.'),
  ('bareme-sanctions-ns', 'baremeNS131', 'Barème des points de sanction', 'Écran des évaluations : critères, version datée, motif.'),
  ('objectifs-pilotage', 'objectifsPilotage', 'Objectifs chiffrés du pilotage (à valider)', 'Écran des objectifs de pilotage : arrêt par un rôle habilité, motif si le chiffre change.'),
  ('modalites-versement', 'modalitesVersement', 'Types, modalités et opérateurs de versement', 'Écran « Modalités de versement » (geste réservé), fiche par fiche.'),
  ('comptes-syscohada', 'comptes', 'Plan comptable SYSCOHADA', 'Écran « Plan comptable », fiche par fiche.'),
  ('identite-legale', 'identiteLegale', 'Identité légale de la clinique (versions datées)', 'Écran « Identité et papier à en-tête » : version datée.'),
];

/// Jeux d'import qui portent des données d'ACTIVITE ou de PERSONNES (patients, agents, courriers, soldes, stocks, budgets, immobilisations, prestataires) : jamais exportés ici, ce sont des
/// données de la clinique et non de la configuration livrée.
const _jeuxActivite = {'patients', 'personnel', 'courriers', 'soldes-ouverture', 'grand-stock', 'stock-detail-initial', 'transfert-lignes', 'budgets', 'immobilisations', 'prestataires'};

/// Classeurs « propres » déjà couverts par un classeur au format d'import (pas de doublon).
const _doublons = {'centres-couts', 'natures-facture', 'emplacements-stock', 'unites-laboratoire', 'comptes-syscohada'};

List<ClasseurJeu> classeursDuJeu(String dossier) {
  final out = <ClasseurJeu>[];
  for (final j in jeuxImport) {
    if (_jeuxActivite.contains(j.id)) continue;
    final c = _import(j, dossier, 'import-${j.id}');
    if (c == null || c.lignes.isEmpty) continue;
    out.add(c);
  }
  for (final (fichier, coll, domaine, recharg) in _propres) {
    if (_doublons.contains(fichier)) continue;
    final fiches = _lire(dossier, coll);
    if (fiches.isEmpty) continue;
    out.add(_propre(fichier, domaine, coll, fiches, recharg));
  }
  out.sort((a, b) => a.fichier.compareTo(b.fichier));
  return out;
}

List<int> octetsClasseur(ClasseurJeu c) {
  final notice = <List<Object?>>[
    ['Classeur', c.fichier],
    ['Domaine', c.domaine],
    ['Collections du jeu', c.sources],
    ['Format', c.format.startsWith('import') ? 'Format d’IMPORT (${c.format.substring(7)}) : en-têtes exacts du modèle d’importation de l’écran' : 'Format propre (aucun écran d’import) : une colonne par champ de la fiche, valeurs imbriquées en JSON'],
    ['Lignes', c.lignes.length],
    ['Pour recharger', c.rechargement],
    ['Données', 'Fictives ou pseudonymisées (jeu de démonstration du dépôt). À contrôler et compléter par la clinique avant tout usage ; aucun prix n’est inventé par le logiciel : une cellule vide reste « à valider ».'],
    ['Date', 'Export du 29/11/2026 (outil apps/poste/tool/exporter_jeu_xlsx.dart, déterministe)'],
  ];
  return ecrireClasseur([
    FeuilleXlsx('Données', [c.entetes, ...c.lignes], largeurs: [for (final e in c.entetes) e.length + 4 < 14 ? 14.0 : e.length + 4.0]),
    FeuilleXlsx('Notice', notice, entete: false, largeurs: const [22, 120]),
  ]);
}

String lisezMoi(List<ClasseurJeu> classeurs) {
  final b = StringBuffer()
    ..writeln('# Données livrées en classeurs xlsx (SIGH-CNT)')
    ..writeln()
    ..writeln('Export du 29/11/2026 des données du jeu de la CLINIQUE NASSIERA TOO SARL (fictives ou pseudonymisées). Un build sans jeu ne les contient pas : on les recharge ici, par l\'écran d\'import quand il existe, ou à l\'écran de saisie.')
    ..writeln()
    ..writeln('Régénération déterministe (mêmes données, mêmes octets), depuis `apps/poste` :')
    ..writeln()
    ..writeln('```')
    ..writeln('TZ=UTC SIGH_EXPORT_SORTIE=../../docs/donnees-livrees flutter test tool/exporter_jeu_xlsx.dart')
    ..writeln('```')
    ..writeln()
    ..writeln('Chaque classeur a une feuille « Données » (en-têtes en ligne 1) et une feuille « Notice » (comment recharger). Les classeurs `import-*` ont les en-têtes exacts du modèle de l\'écran « Importation de données ».')
    ..writeln('Les prix absents du jeu restent vides : prix non assuré, prix assuré et date d\'effet sont obligatoires à l\'import et se remplissent avant.')
    ..writeln()
    ..writeln('| Classeur | Domaine | Lignes | Format | Pour recharger |')
    ..writeln('|---|---|---:|---|---|');
  var total = 0;
  for (final c in classeurs) {
    total += c.lignes.length;
    b.writeln('| `${c.fichier}.xlsx` | ${c.domaine} | ${c.lignes.length} | ${c.format} | ${c.rechargement.replaceAll('|', '/')} |');
  }
  b
    ..writeln()
    ..writeln('Total : ${classeurs.length} classeurs, $total lignes.')
    ..writeln()
    ..writeln('Ne sont pas exportées : les collections d\'activité (patients, factures, consultations, mouvements, écritures, journaux), qui sont des données de la clinique et non de la configuration.');
  return b.toString();
}

void main() {
  final sortie = Platform.environment['SIGH_EXPORT_SORTIE'];
  test('exporte les données chiffrées du jeu en classeurs xlsx', () {
    final classeurs = classeursDuJeu('assets/donnees/jeu');
    final dossier = Directory(sortie!);
    dossier.createSync(recursive: true);
    for (final f in dossier.listSync().whereType<File>()) {
      if (f.path.endsWith('.xlsx') || f.path.endsWith('LISEZ-MOI.md')) f.deleteSync();
    }
    for (final c in classeurs) {
      final octets = octetsClasseur(c);
      File('${dossier.path}/${c.fichier}.xlsx').writeAsBytesSync(octets);
      final relu = lireClasseur(octets).first;
      expect(relu.lignes.length - 1, c.lignes.length, reason: c.fichier);
    }
    File('${dossier.path}/LISEZ-MOI.md').writeAsStringSync(lisezMoi(classeurs).replaceAll('\n', '\r\n'));
    // ignore: avoid_print
    print('Export : ${classeurs.length} classeurs dans ${dossier.path}');
  }, skip: sortie == null || sortie.isEmpty ? 'SIGH_EXPORT_SORTIE non défini : rien à exporter' : false);
}
