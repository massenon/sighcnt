// LES ÉNUMÉRATIONS STRUCTURELLES (portage de SIGH-CBG, 29/11/2026, règle 6) : quatre jeux de codes dont le LIBELLÉ est un réglage daté en base, défaut semé = les constantes d'avant.
// On prouve : (1) la semence est EXACTEMENT ce qu'écrivait le code de CNT ; (2) une version datée change le libellé, jamais le code ni l'ordre des codes ; (3) un code inconnu du logiciel
// est ignoré, un code oublié garde son libellé d'attente ; (4) les écrans du domaine lisent le réglage.
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_domaine/src/stock/mouvements_stock.dart' as mv show categoriesProduit, typesStock;
import 'package:test/test.dart';

Map<String, Object?> version(String cle, String valeur, {String effet = '2026-12-01'}) {
  final d = definitionDeParametre(cle)!;
  return Parametre(cle: cle, famille: d.famille, type: d.type, valeur: valeur, defaut: d.defaut, dateEffet: effet, version: 1, auteur: 'Test', motif: 'essai', creeLe: '2026-11-29T08:00:00.000').toJson();
}

void brancher(List<Map<String, Object?>> fiches, DateTime jour) => ListesReference.brancher(() => fiches, horloge: () => jour);

void main() {
  tearDown(ListesReference.debrancher);

  const semences = <String, List<(String, String)>>{
    'libelles.m6.categoriesProduit': [
      ('medicament', 'Médicaments'),
      ('reactif', 'Réactifs de laboratoire'),
      ('conso_labo', 'Consommables de laboratoire'),
      ('conso_medical', 'Consommables médicaux'),
      ('fourniture', 'Fournitures administratives'),
      ('entretien', 'Produits d’entretien'),
      ('petit_materiel', 'Petit matériel médical'),
      ('immobilisation', 'Immobilisations'),
    ],
    'libelles.m6.typesStock': [('gros', 'Stock gros (magasin central)'), ('detail', 'Stock détail (pharmacie d’urgence)'), ('labo', 'Stock laboratoire')],
    'libelles.m5.servicesDemandeurs': [('maternite', 'Maternité'), ('medecine', 'Médecine'), ('specialite', 'Médecine et spécialité')],
    'libelles.m1.tempsExamen': [('inspection', 'Inspection'), ('palpation', 'Palpation'), ('percussion', 'Percussion'), ('auscultation', 'Auscultation')],
  };

  test('quatre énumérations, chacune avec une définition, une famille libellée et une semence identique aux constantes d\'avant', () {
    expect({for (final e in enumerationsStructurelles) e.cle}, semences.keys.toSet());
    for (final e in enumerationsStructurelles) {
      final d = definitionDeParametre(e.cle);
      expect(d, isNotNull, reason: e.cle);
      expect(libellesFamillesParametres.containsKey(d!.famille), isTrue, reason: e.cle);
      expect(d.mobile, isFalse, reason: e.cle);
      expect(e.paires, semences[e.cle], reason: e.cle);
    }
  });

  test('les lecteurs du domaine rendent la semence tant que rien n\'est réglé', () {
    expect(categoriesProduit.map((c) => (c.id, c.label)).toList(), semences['libelles.m6.categoriesProduit']);
    expect(typesStock.map((t) => (t.id, t.label)).toList(), semences['libelles.m6.typesStock']);
    expect(servicesDemandeursLabo, semences['libelles.m5.servicesDemandeurs']);
    expect([for (final o in blocServicesDemandeurs) (o.id, o.label)], semences['libelles.m5.servicesDemandeurs']);
    expect(patTempsExamen, semences['libelles.m1.tempsExamen']);
    expect(mv.categoriesProduit, semences['libelles.m6.categoriesProduit'], reason: 'la seconde lecture (mouvements de stock) suit le même réglage');
    expect(mv.typesStock, semences['libelles.m6.typesStock']);
  });

  test('une version datée change le LIBELLÉ à sa date, jamais le code, jamais avant', () {
    final f = [version('libelles.m6.typesStock', 'gros=Magasin central; detail=Pharmacie; labo=Labo')];
    brancher(f, DateTime(2026, 11, 30));
    expect(typesStock.first.label, 'Stock gros (magasin central)');
    brancher(f, DateTime(2026, 12, 2));
    expect([for (final t in typesStock) (t.id, t.label)], [('gros', 'Magasin central'), ('detail', 'Pharmacie'), ('labo', 'Labo')]);
    expect(enumTypesStock.libelle('detail'), 'Pharmacie');
    expect(mv.typesStock, [('gros', 'Magasin central'), ('detail', 'Pharmacie'), ('labo', 'Labo')]);
    expect(enumTypesStock.libelle('inconnu'), 'inconnu');
  });

  test('un code inconnu du logiciel est ignoré, un code oublié garde son libellé d\'attente, un réglage vide retombe sur la semence', () {
    brancher([version('libelles.m1.tempsExamen', 'palpation=Toucher; invente=Autre chose')], DateTime(2026, 12, 2));
    final p = patTempsExamen;
    expect(p.map((x) => x.$1).toList(), ['palpation', 'inspection', 'percussion', 'auscultation']);
    expect(p.first.$2, 'Toucher');
    expect(p.any((x) => x.$1 == 'invente'), isFalse);
    brancher([version('libelles.m1.tempsExamen', ' ; ')], DateTime(2026, 12, 2));
    expect(patTempsExamen, semences['libelles.m1.tempsExamen']);
  });
}
