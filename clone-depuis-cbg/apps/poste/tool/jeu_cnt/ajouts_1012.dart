// LES AJOUTS DU 10/12/2026 AU JEU DE CNT (décisions de l'utilisateur du 10/12/2026), appliqués à la base de façon IDEMPOTENTE : une base qui les porte déjà ressort inchangée.
//
//  1. Organigramme : le poste « Médecin Généraliste » (PST017) ajouté le matin faisait doublon avec « Médecins Généralistes » (PST011) ; il n'est pas dans le jeu engendré
//     (graine non livrée : RG-14 ne la vise pas) ; l'effectif de PST011 est 3.
//  2. Plan comptable : 401100 (fournisseur de la sous-traitance du laboratoire) et les sous-comptes de la maternité 706110, 706120, 706130 (sous le 7061).
//  3. Droits par défaut : le Gestionnaire de stock (`stock`) a le module Assurances (M9, voir et modifier, sans annuler) ; le Laborantin voit et modifie « Banque de sang » et
//     « Donneurs & transfusions » (sans archivage).
import 'jeu.dart';

void appliquer(JeuCnt jeu) {
  _organigramme(jeu);
  _comptes(jeu);
  _droits(jeu);
}

void _organigramme(JeuCnt jeu) {
  final postes = jeu.collection('postes');
  final avant = postes.length;
  postes.removeWhere((p) => p['id'] == 'PST017');
  final pst011 = postes.where((p) => p['id'] == 'PST011').toList();
  if (pst011.length != 1 || pst011.single['role'] != 'medecin') throw StateError('Le poste PST011 « Médecins Généralistes » (rôle medecin) manque à la base.');
  pst011.single['effectif'] = 3;
  jeu.notes.add('organigramme : ${postes.length} postes (doublon PST017 ${avant == postes.length ? 'absent' : 'retiré'}), PST011 « ${pst011.single['poste']} » effectif 3');
}

/// Les comptes ajoutés (numéro, libellé, classe, journal). Rien n'est réécrit : un compte déjà au plan est laissé tel quel.
const List<(String, String, int, String)> comptesAjoutes1012 = [
  ('401100', 'Fournisseurs — sous-traitance du laboratoire', 4, 'ACH'),
  ('706110', 'Prestations — Maternité : accouchements', 7, 'VTE'),
  ('706120', 'Prestations — Maternité : CPN, CPoN et planification familiale', 7, 'VTE'),
  ('706130', 'Prestations — Maternité : hospitalisation et suites de couches', 7, 'VTE'),
];

void _comptes(JeuCnt jeu) {
  final comptes = jeu.collection('comptes');
  final nums = {for (final c in comptes) '${c['num']}'};
  var dernier = 0;
  for (final c in comptes) {
    final n = int.tryParse('${c['id']}'.replaceFirst('CPT', '')) ?? 0;
    if (n > dernier) dernier = n;
  }
  final ajoutes = <String>[];
  for (final (num, libelle, classe, journal) in comptesAjoutes1012) {
    if (nums.contains(num)) continue;
    dernier++;
    comptes.add({
      'id': 'CPT${dernier.toString().padLeft(3, '0')}',
      'statut': 'actif',
      'num': num,
      'libelle': libelle,
      'classe': classe,
      'journal': journal,
      'source': 'Décision de l’utilisateur du 10/12/2026 (modifiable par le comptable)',
    });
    ajoutes.add(num);
  }
  jeu.notes.add('plan comptable : ${comptes.length} comptes${ajoutes.isEmpty ? '' : ' (ajoutés : ${ajoutes.join(', ')})'}');
}

void _droits(JeuCnt jeu) {
  const ecriture = {'voir': true, 'editer': true, 'annuler': false};
  final rbac = jeu.collection('rbac');
  final stock = rbac.where((f) => f['role'] == 'stock').toList();
  final labo = rbac.where((f) => f['role'] == 'laborantin').toList();
  if (stock.isEmpty || labo.isEmpty) throw StateError('Les fiches de rôle « stock » et « laborantin » manquent à la base.');
  for (final f in stock) {
    f['droits'] = {...((f['droits'] as Map?) ?? const {}).cast<String, Object?>(), 'M9': ecriture};
  }
  for (final f in labo) {
    f['droitsEcrans'] = {...((f['droitsEcrans'] as Map?) ?? const {}).cast<String, Object?>(), 'm5-banque-sang': ecriture, 'm5-donneurs': ecriture};
  }
  jeu.notes.add('droits par défaut : stock → M9 (voir, modifier) ; laborantin → m5-banque-sang, m5-donneurs (voir, modifier, sans annuler)');
}
