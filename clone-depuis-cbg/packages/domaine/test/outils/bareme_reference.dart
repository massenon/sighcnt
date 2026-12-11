// Le barème de référence du régime employeur, tel que le JEU DE RÉFÉRENCE le porte (`referentiels.garanties`, daté) : les tests le lisent à la même source que le poste, jamais une copie.
// 02/12/2026 (clone CNT) : le jeu LIVRÉ de la Clinique Nassiera Too ne porte pas de barème (aucune valeur d'assureur n'est livrée) ; les tests lisent donc le jeu de référence
// `apps/poste/test/fixtures/jeu_reference`, qui le porte.
import 'dart:convert';
import 'dart:io';

import 'package:sigh_domaine/sigh_domaine.dart';

AssBareme baremeDuJeu() => AssBareme.depuis((jsonDecode(File('../../apps/poste/test/fixtures/jeu_reference/referentiels.json').readAsStringSync()) as Map)['garanties']);
