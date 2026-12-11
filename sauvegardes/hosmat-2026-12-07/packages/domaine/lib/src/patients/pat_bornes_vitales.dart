/// M1 — LES BORNES D'ALERTE COMPLÉMENTAIRES DES CONSTANTES (Direction, 06/12/2026) : tension, glycémie, douleur (EVA), périmètres crânien et brachial.
///
/// La règle existante (`patAnormale`) ne porte que la température, le pouls, la fréquence respiratoire et la SpO₂. Aucune borne de tension ni de glycémie
/// n'a de source : elles se lisent du réglage daté `constantes.bornesVitales`, semé VIDE (« à valider par le médecin chef »). Réglage vide : AUCUNE alerte
/// sur ces constantes, et l'écran le dit ([patBornesVitalesNonReglees]). Fonctions PURES.
library;

import 'pat_patients.dart';
import 'pat_releves.dart' show patAnormale;

const cleBornesVitales = 'constantes.bornesVitales';

/// Les constantes que le réglage peut borner, et leur libellé d'alerte.
const patBornesVitalesCles = <String, String>{
  'tas': 'tension systolique',
  'tad': 'tension diastolique',
  'glycemie': 'glycémie',
  'eva': 'douleur (EVA)',
  'pc': 'périmètre crânien',
  'pb': 'périmètre brachial',
};

/// Le réglage lu : « tas=90-140; tad=60-90; eva=-6 ». Une entrée illisible ou une clé inconnue est ignorée ; une borne vide ne s'applique pas.
Map<String, ({num? min, num? max})> patBornesVitales(Object? reglage) {
  final out = <String, ({num? min, num? max})>{};
  for (final e in '${reglage ?? ''}'.split(';')) {
    final kv = e.split('=');
    if (kv.length != 2) continue;
    final cle = kv[0].trim();
    if (!patBornesVitalesCles.containsKey(cle)) continue;
    final m = RegExp(r'^\s*([0-9]+(?:\.[0-9]+)?)?\s*-\s*([0-9]+(?:\.[0-9]+)?)?\s*$').firstMatch(kv[1]);
    if (m == null) continue;
    final min = num.tryParse(m.group(1) ?? '');
    final max = num.tryParse(m.group(2) ?? '');
    if (min == null && max == null) continue;
    out[cle] = (min: min, max: max);
  }
  return out;
}

/// Le réglage ne borne-t-il AUCUNE constante ? (l'écran le dit : « bornes à valider par le médecin chef »)
bool patBornesVitalesNonReglees(Object? reglage) => patBornesVitales(reglage).isEmpty;

num? _n(Object? v) => v is num ? v : num.tryParse('${v ?? ''}'.replaceAll(',', '.').trim());

/// La tension d'un relevé : les champs `tas` / `tad`, sinon le texte « 160/95 » du champ `tension`.
({num? tas, num? tad}) patTensionDe(FichePat r) {
  final tas = _n(r['tas']);
  final tad = _n(r['tad']);
  if (tas != null || tad != null) return (tas: tas, tad: tad);
  final m = RegExp(r'^\s*(\d+(?:[.,]\d+)?)\s*/\s*(\d+(?:[.,]\d+)?)\s*$').firstMatch('${r['tension'] ?? ''}');
  if (m == null) return (tas: null, tad: null);
  return (tas: _n(m.group(1)), tad: _n(m.group(2)));
}

/// Les constantes du relevé HORS des bornes réglées (libellés d'alerte). Vide : rien à signaler, ou aucune borne réglée.
List<String> patAnomaliesComplementaires(FichePat r, Map<String, ({num? min, num? max})> bornes) {
  if (bornes.isEmpty) return const [];
  final t = patTensionDe(r);
  final valeurs = <String, num?>{
    'tas': t.tas,
    'tad': t.tad,
    'glycemie': _n(r['glycemie']),
    'eva': _n(r['eva']),
    'pc': _n(r['perimetreCranien']),
    'pb': _n(r['perimetreBrachial']),
  };
  final out = <String>[];
  for (final e in patBornesVitalesCles.entries) {
    final b = bornes[e.key];
    final v = valeurs[e.key];
    if (b == null || v == null) continue;
    if ((b.min != null && v < b.min!) || (b.max != null && v > b.max!)) out.add(e.value);
  }
  return out;
}

/// Toutes les anomalies d'un relevé : la règle existante, puis les bornes réglées.
List<String> patAnomaliesReleve(FichePat r, Object? reglageBornes) => [...patAnormale(r), ...patAnomaliesComplementaires(r, patBornesVitales(reglageBornes))];
