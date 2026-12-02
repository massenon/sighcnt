import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_poste/kit/accord.dart';

/// L'accord en genre des libellés (parité CBG) : « Nouvelle admission », « Toutes les consultations ». Un gabarit générique ne devine pas le genre d'une entité
/// (c'est `accord.dart` qui le sait). La garde ci-dessous ne couvre que les modules de stock et d'achats (M6 et M7) : les autres modules adoptent l'accord un par un.
void main() {
  test('les fonctions d’accord', () {
    expect(nouvelleEntite('admission'), 'Nouvelle admission');
    expect(entiteCreee('admission'), 'Nouvelle admission créée.');
    expect(nouvelleEntite('patient'), 'Nouveau patient');
    expect(entiteCreee('patient'), 'Nouveau patient créé.');
    expect(nouvelleEntite('accouchement'), 'Nouvel accouchement');
    expect(entiteCreee('agent'), 'Nouvel agent créé.');
    expect(nouvelleEntite('facture fournisseur'), 'Nouvelle facture fournisseur');
    expect(nouvelleEntite('rendez-vous'), 'Nouveau rendez-vous');
    expect(tousLesEntites('commande', 'commandes'), 'Toutes les commandes');
    expect(tousLesEntites('lot', 'lots'), 'Tous les lots');
    expect(modifierEntite('facture'), 'Modifier la facture');
    expect(modifierEntite('lot'), 'Modifier le lot');
    expect(modifierEntite('emplacement'), 'Modifier l’emplacement');
    expect(rechercherEntite('livraison'), 'Rechercher une livraison…');
    expect(rechercherEntite('produit'), 'Rechercher un produit…');
    expect(aucuneEntiteEnregistree('ordonnance'), 'Aucune ordonnance enregistrée.');
    expect(aucuneEntiteEnregistree('produit'), 'Aucun produit enregistré.');
  });

  test('aucun gabarit de M6 et M7 n’assemble « Nouveau », « Aucun » ou « Tous les » et une entité à la main', () {
    final motif = RegExp(r"(Nouveau|Modifier le|Rechercher un|Aucun|Tous les) \$\{?(widget\.)?(entite|entiteP)\b");
    final fautes = <String>[];
    for (final racine in ['lib/modules/m6', 'lib/modules/m7']) {
      final dossier = Directory(racine);
      if (!dossier.existsSync()) continue;
      for (final f in dossier.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
        final lignes = f.readAsLinesSync();
        for (var i = 0; i < lignes.length; i++) {
          final l = lignes[i].trim();
          if (l.startsWith('//')) continue;
          if (motif.hasMatch(l)) fautes.add('${f.path}:${i + 1}  $l');
        }
      }
    }
    expect(fautes, isEmpty, reason: 'utiliser nouvelleEntite(), entiteCreee(), rechercherEntite(), aucuneEntiteEnregistree(), tousLesEntites() :\n${fautes.join('\n')}');
  });
}
