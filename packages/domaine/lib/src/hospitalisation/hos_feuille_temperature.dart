/// LA FEUILLE DE TEMPÉRATURE SELON LE MODÈLE PAPIER DE LA CLINIQUE (document « Feuille de température patient NASSIERA TOO », version imprimable).
///
/// Le modèle papier porte :
///  * un en-tête de patient : NOM, PRÉNOMS, ÂGE, SEXE, POIDS, TAILLE, IMC, SERVICE, N° DOSSIER, CHAMBRE, LIT, MÉDECIN TRAITANT, ANNÉE, MOIS ;
///  * une grille de SEPT dates, trois colonnes par date (M matin, Mi midi, S soir), et cinq échelles (TA en cmHg de 5 à 30, POULS de 60 à 180, T de 36 à 41, FR de 10 à 60,
///    DIUR de 0 à 2,5 L) : les échelles sont celles de `hosEchelles`, déjà portées ;
///  * le NOM DE L'INFIRMIER(ÈRE) au pied de chaque date.
///
/// Ce fichier met en forme, sans rien inventer : l'IMC est CALCULÉ (poids sur taille au carré, « non calculable » quand l'un manque, jamais zéro), la grille ne reprend que ce
/// qui a été relevé (une case sans relevé reste vide), le moment d'un relevé est celui qui a été saisi, à défaut celui que l'heure désigne ([hosMomentDe]).
library;

import '../format/format_fr.dart' show nomDuMois;
import '../labo/dem_regles.dart' show demAgeTexte;
import 'hos_constantes.dart';
import 'hos_regles.dart';

/// Plage physiologique de la température saisie (°C) : unique, reprise par la saisie et par le jeu d'import.
const int hosTemperatureMin = 30, hosTemperatureMax = 45;

/// L'IMC : poids (kg) sur taille (m) au carré, à une décimale. `null` quand le poids ou la taille manque ou n'est pas strictement positif (« non calculable » n'est pas zéro).
double? hosImc(num? poidsKg, num? tailleCm) {
  if (poidsKg == null || tailleCm == null || poidsKg <= 0 || tailleCm <= 0) return null;
  final m = tailleCm / 100;
  return (poidsKg / (m * m) * 10).round() / 10;
}

num? _nb(Object? v) {
  if (v is num) return v;
  final s = '${v ?? ''}'.trim().replaceAll(',', '.');
  return s.isEmpty ? null : num.tryParse(s);
}

/// La colonne de la feuille papier d'un relevé : celle qui a été saisie (`matin`, `midi`, `soir`), à défaut celle que l'heure désigne.
String hosMomentDuReleve(HosFiche r) => '${r['moment'] ?? hosMomentDe(r['heure'])}';

/// Son libellé (« Matin », « Midi », « Soir »).
String hosMomentLibelle(HosFiche r) {
  final m = hosMomentDuReleve(r);
  for (final x in hosMoments) {
    if (x.$1 == m) return x.$3;
  }
  return '';
}

String _cle(HosFiche r) => '${r['date']} ${r['heure']}';

/// La dernière valeur relevée d'une grandeur (poids, taille) dans les relevés, par date puis heure.
num? _derniere(Iterable<HosFiche> releves, String champ) {
  num? v;
  String? k;
  for (final r in releves) {
    final x = _nb(r[champ]);
    if (x == null) continue;
    final c = _cle(r);
    if (k == null || c.compareTo(k) >= 0) {
      v = x;
      k = c;
    }
  }
  return v;
}

/// L'en-tête du modèle papier, dans l'ORDRE du document (ligne par ligne, de gauche à droite) : `(libellé, valeur)`. Une valeur inconnue est une chaîne vide, que l'impression
/// laisse à remplir à la main, comme sur le papier (jamais un tiret ni une valeur supposée).
///  * [serviceParDefaut] : le service de l'admission quand elle n'en porte pas (l'écran donne le sien) ;
///  * [premierJour] : le premier jour de la feuille (`AAAA-MM-JJ`), dont l'année et le mois s'impriment ; vide, ceux de [maintenant].
List<(String, String)> hosEnteteFeuille({
  required HosFiche admission,
  HosFiche? patient,
  Iterable<HosFiche> releves = const [],
  required String serviceParDefaut,
  required DateTime maintenant,
  String? premierJour,
}) {
  String t(Object? v) => '${v ?? ''}'.trim();
  final jour = hosVersDate(premierJour) ?? maintenant;
  final poids = _derniere(releves, 'poids'), taille = _derniere(releves, 'taille');
  final imc = hosImc(poids, taille);
  final sexe = patient == null ? '' : (patient['sexe'] == 'F' ? 'Féminin' : (patient['sexe'] == 'M' ? 'Masculin' : ''));
  final age = patient == null ? '' : demAgeTexte(patient, maintenant: maintenant);
  return [
    ('NOM', patient == null ? t(admission['patient']) : t(patient['nom'])),
    ('SERVICE', t(admission['service']).isEmpty ? serviceParDefaut : t(admission['service'])),
    ('ANNÉE', '${jour.year}'),
    ('PRÉNOMS', patient == null ? '' : t(patient['prenom'])),
    ('N° DOSSIER', t(admission['patientCode'])),
    ('MOIS', nomDuMois(jour.month)),
    ('ÂGE', age == '—' ? '' : age),
    ('SEXE', sexe),
    ('CHAMBRE', t(admission['chambre'])),
    ('LIT', t(admission['lit'])),
    ('POIDS', poids == null ? '' : '${hosNum(poids)} kg'),
    ('TAILLE', taille == null ? '' : '${hosNum(taille)} cm'),
    ('IMC', imc == null ? 'non calculable' : '${hosNum(imc)} kg/m²'),
    ('MÉDECIN TRAITANT', t(admission['medecinTraitant'])),
  ];
}

/// Une feuille du modèle papier : au plus sept dates (dans l'ordre), et les rangées imprimées. Chaque rangée porte son libellé et 3 cases par date (M, Mi, S).
class HosGrillePapier {
  HosGrillePapier(this.jours, this.rangees);

  /// Les dates de la feuille (`AAAA-MM-JJ`), au plus [hosJoursParFeuille].
  final List<String> jours;

  /// `(libellé, cases)` : la rangée « DATE » (la date sous le M de chaque jour), TA, POULS, T, FR, DIUR, puis le nom de l'infirmier(ère) de chaque date.
  final List<(String, List<String>)> rangees;

  /// Les libellés de colonne, répétés pour chaque date : `M`, `Mi`, `S`.
  List<String> get entetes => [
        for (var i = 0; i < jours.length; i++)
          for (final m in hosMoments) m.$2
      ];
}

/// Le nombre de dates d'une feuille papier.
const int hosJoursParFeuille = 7;

String _jj(String iso) => iso.length >= 10 ? '${iso.substring(8, 10)}/${iso.substring(5, 7)}' : iso;

/// LES FEUILLES du modèle papier, une par tranche de sept dates relevées (la plus ancienne d'abord). Rien n'est reporté d'une feuille à l'autre. Quand deux relevés tombent dans la
/// même case (même date, même moment), la case porte le PLUS TARDIF (par heure) : l'ensemble des relevés reste lisible au tableau détaillé de l'écran et de l'impression.
List<HosGrillePapier> hosGrillesPapier(Iterable<HosFiche> releves) {
  final tries = [for (final r in releves) r]..sort((a, b) => _cle(a).compareTo(_cle(b)));
  final jours = <String>[];
  for (final r in tries) {
    final j = '${r['date']}';
    if (j.isNotEmpty && !jours.contains(j)) jours.add(j);
  }
  final feuilles = <HosGrillePapier>[];
  for (var d = 0; d < jours.length; d += hosJoursParFeuille) {
    final js = jours.sublist(d, d + hosJoursParFeuille > jours.length ? jours.length : d + hosJoursParFeuille);
    final cases = <String, HosFiche>{};
    final infirmiers = <String, List<String>>{};
    for (final r in tries) {
      final j = '${r['date']}';
      if (!js.contains(j)) continue;
      final moment = hosMomentDuReleve(r);
      cases['$j|$moment'] = r;
      final nom = '${r['infirmier'] ?? ''}'.trim();
      if (nom.isNotEmpty && !(infirmiers[j] ??= []).contains(nom)) infirmiers[j]!.add(nom);
    }
    List<String> rang(String Function(HosFiche?) f) => [
          for (final j in js)
            for (final m in hosMoments) f(cases['$j|${m.$1}'])
        ];
    String nombre(Object? v) {
      final n = _nb(v);
      return n == null ? '' : hosNum(n);
    }

    feuilles.add(HosGrillePapier(js, [
      ('DATE', [
        for (final j in js)
          for (final m in hosMoments) m.$1 == 'matin' ? _jj(j) : ''
      ]),
      ('TA ($hosUniteTension)', rang((r) => r == null ? '' : (hosTensionAffichee(r) ?? ''))),
      ('POULS', rang((r) => nombre(r?['fc']))),
      ('T (°C)', rang((r) => nombre(r?['temperature']))),
      ('FR', rang((r) => nombre(r?['fr']))),
      ('DIUR ($hosUniteDiurese)', rang((r) => nombre(r?['diurese']))),
      ('NOM DE L’INFIRMIER(ÈRE)', [
        for (final j in js)
          for (final m in hosMoments) m.$1 == 'matin' ? (infirmiers[j] ?? const []).join(' / ') : ''
      ]),
    ]));
  }
  return feuilles;
}
