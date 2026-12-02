/// M1 — RÉPERTOIRE DES PATIENTS ET ANTÉCÉDENTS : règles portées de `m1-patients.js`, rejouées sur les vecteurs tirés des écrans RÉELS
/// (`test/vecteurs/pat_patients.json`, `pat_antecedents.json`, `pat_profil.json`).
///
/// RG-01 : le code patient `CNT/n/AA` est généré par la fabrique UNIQUE [codePatient] ; il ne se modifie plus. RG-09 : la validité de la carte
/// se lit à la date (moteur `carteValide` de la caisse), jamais sur une copie locale. RG-14 : on archive, on ne supprime pas.
library;

import '../parametres/elements_reference.dart';
import '../parametres/listes_reference.dart' show ListesReference;
import '../caisse/prise_en_charge.dart' show carteValide;
import '../format/format_fr.dart';
import '../referentiels/regles.dart' show codePatient, resultatRendu;
import '../labo/res_saisie.dart' show agePatient;

typedef FichePat = Map<String, Object?>;

bool patVrai(Object? v) => v != null && v != '' && v != 0 && v != false;

/// Les huit groupes sanguins (`D.GROUPES_SANGUINS`).
const patGroupesSanguins = ['O+', 'O-', 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-'];

/// Les listes de choix des antécédents et des allergies : la liste d'attente du paramètre (`listes.m1.antecedents`, `listes.m1.allergies`, versions datées) COMPLÉTÉE par les éléments de la collection
/// `elementsReference` (écran « Éléments médicaux »). La dernière entrée est l'absence d'élément : elle ne se coche pas, elle se déduit d'une liste vide.
const patAucunAntecedent = 'Aucun antécédent notable';
const patAucuneAllergie = 'Aucune allergie connue';
List<String> get patAntecedents => ElementsReference.valeurs(refListeAntecedents, ListesReference.valeurs('listes.m1.antecedents'), enFin: const [patAucunAntecedent]);
List<String> get patAllergies => ElementsReference.valeurs(refListeAllergies, ListesReference.valeurs('listes.m1.allergies'), enFin: const [patAucuneAllergie]);
List<String> get patAntecedentsRisque => ListesReference.valeurs('listes.m1.antecedentsARisque');

/// `liste(v)` : antécédents et allergies acceptent une liste OU l'ancienne chaîne unique ; « Aucun… » n'est pas une valeur.
List<String> patListe(Object? v) {
  if (v == null || v == '') return const [];
  final t = v is List ? v : [v];
  return [
    for (final x in t)
      if (patVrai(x) &&
          x != 'Aucun antécédent notable' &&
          x != 'Aucune allergie connue')
        '$x'
  ];
}

String patTexteListe(Object? v, [String vide = '—']) {
  final t = patListe(v);
  return t.isEmpty ? vide : t.join(', ');
}

/// `age(p)` : par `C.ageDe` — la fabrique unique, qui connaît l'âge DÉCLARÉ (écart E301).
int? patAge(FichePat p, DateTime maintenant) => agePatient(p, maintenant);

// ---------------------------------------------------------------------------------------------------------------------------------------------
// RG-01 — le prochain code
// ---------------------------------------------------------------------------------------------------------------------------------------------

/// `prochainCode()` : le plus grand rang de l'année lu sur les DEUX formes (`CNT/n/AA` et l'ancien `CNTn/AA`), archivés compris — un code attribué
/// ne se réutilise pas (RG-01) — puis la fabrique unique. Écart E300 : l'ancienne expression ne reconnaissait que l'ancien format.
String patProchainCode(Iterable<FichePat> patients, DateTime maintenant) {
  final suffixe = '${maintenant.year}'.substring('${maintenant.year}'.length - 2);
  final re = RegExp(r'^CNT/?(\d+)/(\d{2})$');
  var max = 0;
  for (final p in patients) {
    final m = re.firstMatch('${p['code'] ?? ''}');
    if (m != null && m.group(2) == suffixe) {
      final n = int.parse(m.group(1)!);
      if (n > max) max = n;
    }
  }
  return codePatient(max + 1, maintenant.year);
}

/// `beforeSave` : le code réservé à l'ouverture de l'écran a pu être pris entre-temps (deux guichets).
String? patRefusCode(Iterable<FichePat> patients, String code) =>
    patients.any((p) => p['code'] == code)
        ? 'Ce code dossier est déjà attribué. Recharger la page pour obtenir le suivant.'
        : null;

/// `transformerPatient(v, record)` : ce que l'enregistrement DÉDUIT de la saisie — le nom de la compagnie et l'âge. L'âge est une DÉCLARATION datée
/// quand la date de naissance est inconnue ; l'âge déjà déclaré ne se re-date pas (le re-dater le rajeunirait à chaque ouverture).
FichePat patTransformerPatient(FichePat saisie, FichePat? record, DateTime maintenant, {Iterable<FichePat> assureurs = const []}) {
  final v = {...saisie};
  // Le NOM de la compagnie se lit sur le référentiel des assureurs (`assureurs`, administrable) passé en argument : plus de copie des treize compagnies dans le code (règle de paramétrage).
  final a = assureurs.where((x) => x['statut'] != 'archive' && x['code'] == v['assureur']).firstOrNull;
  v['assureurNom'] = a?['nom'];
  if ('${v['naissanceConnue'] ?? 'date'}' == 'age') {
    v['dateNaissance'] = '';
    final age = v['age'];
    final inchange = record != null &&
        patVrai(record['ageReferenceLe']) &&
        '${record['age']}' == '$age';
    v['ageReferenceLe'] = inchange ? record['ageReferenceLe'] : iso(maintenant);
  } else {
    v['age'] = '';
    v['ageReferenceLe'] = '';
  }
  v.remove('naissanceConnue');
  return v;
}

// ---------------------------------------------------------------------------------------------------------------------------------------------
// Répertoire : indicateurs et filtres
// ---------------------------------------------------------------------------------------------------------------------------------------------

/// RG-09 à la MÊME date que la caisse.
bool patCarteValide(FichePat p, Iterable<FichePat> couvertures, DateTime maintenant) =>
    carteValide(p, [for (final c in couvertures) c], iso(maintenant));

class PatKpisRepertoire {
  const PatKpisRepertoire(this.actifs, this.creesExercice, this.assures, this.expirees, this.partAssures);
  final int actifs;
  /// Les dossiers créés pendant l'EXERCICE DU JOUR (l'année de `maintenant`, lot MIL) : l'intitulé « Créés en AAAA » le dit.
  final int creesExercice;
  final int assures;
  final int expirees;

  /// « 57.1 % du répertoire ».
  final String partAssures;
}

PatKpisRepertoire patKpisRepertoire(List<FichePat> rows, Iterable<FichePat> couvertures, DateTime maintenant) {
  final assures = rows.where((p) => patVrai(p['assureur'])).toList();
  final expirees = assures.where((p) => !patCarteValide(p, couvertures, maintenant)).length;
  // « Créés en AAAA » : l'exercice du jour (lot MIL), jamais une année écrite.
  final annee = rows.where((p) {
    final d = DateTime.tryParse('${p['dateCreation'] ?? ''}');
    return d != null && d.year == maintenant.year;
  }).length;
  return PatKpisRepertoire(rows.length, annee, assures.length, expirees,
      pourcent(rows.isNotEmpty ? assures.length / rows.length * 100 : 0));
}

/// Filtre « Couverture » : assurés · non assurés · carte expirée.
bool patFiltreCouverture(FichePat p, String v, Iterable<FichePat> couvertures, DateTime maintenant) {
  if (v == 'assure') return patVrai(p['assureur']);
  if (v == 'non') return !patVrai(p['assureur']);
  if (v == 'expiree') {
    return patVrai(p['assureur']) && !patCarteValide(p, couvertures, maintenant);
  }
  return true;
}

// ---------------------------------------------------------------------------------------------------------------------------------------------
// Antécédents & allergies
// ---------------------------------------------------------------------------------------------------------------------------------------------

bool patRisque(FichePat p) =>
    patListe(p['antecedents']).any(patAntecedentsRisque.contains);
bool patAllergique(FichePat p) => patListe(p['allergies']).isNotEmpty;

class PatKpisAntecedents {
  const PatKpisAntecedents(this.renseignes, this.allergies, this.risque, this.sansAntecedent);
  final int renseignes;
  final int allergies;
  final int risque;
  final int sansAntecedent;
}

PatKpisAntecedents patKpisAntecedents(List<FichePat> rows) => PatKpisAntecedents(
    rows.where((p) => patListe(p['antecedents']).isNotEmpty).length,
    rows.where(patAllergique).length,
    rows.where(patRisque).length,
    rows.where((p) => patListe(p['antecedents']).isEmpty).length);

/// Filtres « Allergie » / « Antécédent » : la valeur se cherche DANS la liste (écart E305) ; « Aucun… » = liste vide.
bool patFiltreAllergie(FichePat p, String v) => v == 'Aucune allergie connue'
    ? patListe(p['allergies']).isEmpty
    : patListe(p['allergies']).contains(v);
bool patFiltreAntecedent(FichePat p, String v) => v == 'Aucun antécédent notable'
    ? patListe(p['antecedents']).isEmpty
    : patListe(p['antecedents']).contains(v);

// ---------------------------------------------------------------------------------------------------------------------------------------------
// Documents numérisés
// ---------------------------------------------------------------------------------------------------------------------------------------------

/// Le type « Autres » (Direction de CBG, 23/11/2026, repris pour CNT) : la DERNIÈRE option de la liste, toujours ; le titre du document y est alors obligatoire ([patTitreDocumentRequis]).
const patTypeDocumentAutres = 'Autres';

/// Les types proposés au dépôt, « Autres » toujours en dernier quelle que soit la liste reçue.
List<String> patTypesDocumentOrdonnes(Iterable<String> types) {
  final l = [for (final t in types) if (t != patTypeDocumentAutres) t];
  return [...l, patTypeDocumentAutres];
}

/// Le titre est obligatoire quand le type est « Autres » (sans lui, le document ne se retrouve que par son nom de fichier) ; facultatif sinon.
bool patTitreDocumentRequis(Object? type) => '${type ?? ''}'.trim() == patTypeDocumentAutres;

/// Le refus nommé d'un titre manquant (`null` : recevable). Code `TITRE_DOCUMENT_REQUIS`, motif et geste de correction.
({String code, String motif, String geste})? patRefusTitreDocument(Object? type, Object? titre) =>
    patTitreDocumentRequis(type) && '${titre ?? ''}'.trim().isEmpty
        ? (code: 'TITRE_DOCUMENT_REQUIS', motif: 'Le type « Autres » exige un titre : sans lui, le document ne se retrouve pas.', geste: 'Renseigner le titre du document.')
        : null;

/// Le titre à AFFICHER d'un document : son titre quand il est renseigné, sinon le nom du fichier déposé (`nomOrigine` de l'objet `fichier`), sinon le type.
String patTitreAffiche(Map<String, Object?> f) {
  final t = '${f['titre'] ?? ''}'.trim();
  if (t.isNotEmpty) return t;
  final fic = f['fichier'];
  final nom = fic is Map ? '${fic['nomOrigine'] ?? ''}'.trim() : '${fic ?? ''}'.trim();
  return nom.isNotEmpty ? nom : '${f['type'] ?? ''}';
}

const patTypesDocument = [
  'Ordonnance',
  'Résultat de laboratoire',
  'Compte rendu médical',
  'Consentement éclairé',
  'Imagerie / Échographie',
  'Bulletin d’hospitalisation',
  'Facture',
  'Pièce d’identité',
  'Carte d’assurance',
  'Certificat médical',
  patTypeDocumentAutres,
];

/// `poidsDoc(o)` : « — », « 2 Ko », « 3.0 Mo » (JS : `toFixed(1)` et `Math.round`).
String patPoidsDoc(Object? o) {
  final n = o is num ? o : num.tryParse('${o ?? ''}');
  if (n == null || n == 0) return '—';
  if (n > 1024 * 1024) return '${(n / 1024 / 1024).toStringAsFixed(1)} Mo';
  return '${(n / 1024).round()} Ko';
}

class PatKpisDocuments {
  const PatKpisDocuments(this.total, this.valides, this.enAttente, this.dossiers);
  final int total;
  final int valides;
  final int enAttente;
  final int dossiers;
}

PatKpisDocuments patKpisDocuments(List<FichePat> rows) => PatKpisDocuments(
    rows.length,
    rows.where((r) => r['etat'] == 'valide').length,
    rows.where((r) => r['etat'] == 'en_attente').length,
    {for (final r in rows) '${r['code']}'}.length);

/// « GED-00005 » : le rang suit le NOMBRE de fiches du registre (archivées comprises), comme la maquette.
String patReferenceDocument(int nbFiches) =>
    'GED-${(nbFiches + 1).toString().padLeft(5, '0')}';

/// Fichier d'un document : « PDF · 2 Ko » et la mention déposé / référencé.
String patFormatDocument(String? nomFichier) {
  final f = (nomFichier ?? '').toLowerCase();
  if (f.endsWith('pdf')) return 'PDF';
  if (f.endsWith('png')) return 'PNG';
  if (f.endsWith('webp')) return 'WEBP';
  return 'JPEG';
}

/// Une ligne de la vue unifiée du dossier : un RENVOI vers une pièce que le logiciel produit (jamais une copie). [ecran] : l'écran qui tient la pièce, ou `null` si le profil ne l'ouvre pas.
class PatPieceProduite {
  const PatPieceProduite(this.famille, this.reference, this.date, this.resume, this.ecran);
  final String famille, reference, date, resume;
  final String? ecran;
}

/// `piecesProduites(patientId)` de `m1-patients.js` (lot 8 : élargie aux comptes rendus de maternité et aux fiches de consultation, décision de la Direction du 14/11/2026). [collections] :
/// les fiches ACTIVES de chaque collection lue (`ordonnances`, `demandesAnalyses`, `crOperatoires`, `resultatsImagerie`, `crMaternite`, `dossiersConsultation`). [peutVoirResultat] : la règle
/// d'habilitation du résultat (une analyse n'est listée que rendue ET lisible du profil). [renvoi] : l'écran si le profil l'ouvre, sinon `null`. La ZONE (pièces médicales, RG-13) se vérifie
/// AVANT : la vue entière est réservée aux profils qui lisent la zone médicale, un profil qui ne la lit pas ne voit pas un seul renvoi. Trié par date décroissante, à date égale dans l'ordre
/// des familles puis des fiches (tri stable de la maquette).
List<PatPieceProduite> patPiecesProduites({
  required String patientId,
  required Map<String, List<FichePat>> collections,
  required bool Function(FichePat demande) peutVoirResultat,
  required String? Function(String ecran) renvoi,
}) {
  List<FichePat> sien(String nom) => [
        for (final x in collections[nom] ?? const <FichePat>[])
          if (x['patientId'] == patientId) x
      ];
  String jour(Object? v) {
    final t = v == null ? '' : '$v';
    return t.length > 10 ? t.substring(0, 10) : t;
  }

  final out = <PatPieceProduite>[];
  for (final o in sien('ordonnances')) {
    out.add(PatPieceProduite('Ordonnance', _pieceVrai(o['numero']) ? '${o['numero']}' : '${o['id']}', jour(o['date']), _pieceVrai(o['diagnostic']) ? '${o['diagnostic']}' : 'Ordonnance', renvoi('m2-ordonnances')));
  }
  for (final d in sien('demandesAnalyses')) {
    final rendu = _pieceVrai(d['resultat']) && (!_pieceVrai(d['etatAnalyse']) || resultatRendu('${d['etatAnalyse']}'));
    if (rendu && peutVoirResultat(d)) {
      out.add(PatPieceProduite('Résultat d’analyse rendu', _pieceVrai(d['reference']) ? '${d['reference']}' : '${d['id']}', jour(d['dateHeure']), '${d['analyse'] ?? ''}', renvoi('m5-impression-resultats')));
    }
  }
  for (final c in sien('crOperatoires')) {
    out.add(PatPieceProduite('Compte rendu opératoire', _pieceVrai(c['reference']) ? '${c['reference']}' : '${c['id']}', jour(c['dateOperation']), '${c['intervention'] ?? ''}', renvoi('m3-bloc-cro')));
  }
  for (final r in sien('resultatsImagerie')) {
    if (r['statut'] == 'rendu') {
      out.add(PatPieceProduite('Compte rendu d’imagerie', _pieceVrai(r['reference']) ? '${r['reference']}' : '${r['id']}', jour(r['date']), '${r['examen'] ?? ''}', renvoi('m2-imagerie-demandes')));
    }
  }
  for (final c in sien('crMaternite')) {
    out.add(PatPieceProduite('Compte rendu de maternité', _pieceVrai(c['reference']) ? '${c['reference']}' : '${c['id']}', jour(c['dateHeure']),
        _pieceVrai(c['typeLabel']) ? '${c['typeLabel']}' : 'Compte rendu de maternité', renvoi('m4-comptes-rendus')));
  }
  for (final d in sien('dossiersConsultation')) {
    out.add(PatPieceProduite('Fiche de consultation', _pieceVrai(d['reference']) ? '${d['reference']}' : '${d['id']}', jour(d['dateArrivee']),
        _pieceVrai(d['motifVenue']) ? '${d['motifVenue']}' : 'Fiche de consultation', renvoi('m2-consultation-fiche')));
  }
  // Date décroissante, tri STABLE (les ex æquo gardent leur ordre d'écriture, comme `C.sortBy` de la maquette).
  final rang = {for (var i = 0; i < out.length; i++) out[i]: i};
  final tries = [...out]..sort((a, b) {
      final c = b.date.compareTo(a.date);
      return c != 0 ? c : rang[a]!.compareTo(rang[b]!);
    });
  return tries;
}

bool _pieceVrai(Object? v) => v != null && v != '' && v != false && v != 0;
