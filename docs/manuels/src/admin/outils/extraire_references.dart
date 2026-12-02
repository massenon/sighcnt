// EXTRAIT DU CODE les listes de référence du manuel administrateur : gestes réservés (fiche RBAC) et paramètres de la clinique (registre du domaine).
// Rien n'est recopié à la main : le fichier references.json est engendré, on ne l'édite pas.
//
// Depuis la racine du dépôt (après `flutter pub get` dans apps/poste) :
//   dart --packages=apps/poste/.dart_tool/package_config.json docs/manuels/src/admin/outils/extraire_references.dart > docs/manuels/src/admin/references.json
import 'dart:convert';
import 'dart:io';

import 'package:sigh_domaine/sigh_domaine.dart';

void main() {
  final roles = <String, String>{};
  final rbac = jsonDecode(File('apps/poste/assets/donnees/rbac.json').readAsStringSync()) as Map;
  for (final r in (rbac['roles'] as List).cast<Map>()) {
    roles['${r['id']}'] = '${r['label']}';
  }
  final jeux = ((rbac['gestes'] as Map)['jeux'] as List).cast<Map>();
  final sortie = {
    'gestes': [
      for (final g in jeux)
        {
          'id': g['id'],
          'libelle': g['libelle'],
          'module': g['module'],
          'ecran': g['ecran'],
          'rolesDefaut': [for (final r in (g['rolesDefaut'] as List? ?? const [])) roles['$r'] ?? '$r'],
          'suitEcran': (g['rolesDefaut'] as List? ?? const []).isEmpty,
          'aide': g['aide'] ?? '',
        }
    ],
    'familles': libellesFamillesParametres,
    'parametres': [
      for (final d in definitionsParametres)
        {
          'cle': d.cle,
          'famille': d.famille,
          'type': d.type.name,
          // Un réglage de CONTACT (coordonnées de personnes) ne livre jamais sa valeur d'attente à l'annexe.
          'defaut': d.cle.startsWith('support.editeur') ? '' : (d.defaut is Duration ? '${d.defaut}' : d.defaut),
          if (d.cle.startsWith('support.editeur')) 'contact': true,
          'libelle': d.libelle,
          'choix': d.choix,
          'libellesChoix': d.libellesChoix,
          'branche': d.branche,
          'sensible': d.sensible,
          if (d.min != null) 'min': d.min,
          if (d.max != null) 'max': d.max,
          'aide': d.aide,
          'source': d.source,
        }
    ],
  };
  // Règle de rédaction : ni tiret cadratin, ni numéro de règle de gestion dans un texte remis à l'utilisateur.
  Object? net(Object? v) {
    if (v is String) {
      return v.replaceAll(RegExp(r'\s*\(RG-\d+\)'), '').replaceAll(RegExp(r'\s+[—–]\s+'), ', ').replaceAll(RegExp(r'[—–]'), ',');
    }
    if (v is List) return [for (final x in v) net(x)];
    if (v is Map) return {for (final e in v.entries) '${e.key}': net(e.value)};
    return v;
  }

  stdout.writeln(const JsonEncoder.withIndent('  ').convert(net(sortie)));
}
