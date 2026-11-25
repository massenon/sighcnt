import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/core/service_parametres.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/donnees/parametres_clinique_poste.dart';
import 'package:sigh_poste/sync/moteur_fileul.dart';
import 'package:sigh_poste/sync/moteur_pair.dart';

/// LOT R80 (25/11/2026) au poste : le délai de réponse du relais est un paramètre de clinique (`relais.delaiReponseMs`, défaut semé 1500, daté), relu au DÉMARRAGE
/// du moteur et passé à sa configuration ; une valeur illisible ou hors bornes laisse le défaut (jamais un poste qui ne démarre pas).
final auj = DateTime(2026, 11, 25);

Magasin magasin() {
  final m = Magasin({'audit': const []});
  serviceParametres(m, auteur: () => 'semis', horloge: () => auj).semerDefauts();
  return m;
}

void main() {
  test('le défaut semé est 1500 ms, le paramètre est de la famille clinique et ne va jamais vers un téléphone', () {
    final m = magasin();
    expect(delaiReponseRelaisPoste(m, auj), 1500);
    final def = pcDefinitions.firstWhere((d) => d.cle == pcCleRelaisDelaiReponse);
    expect(def.famille, pcFamille);
    expect(def.mobile, isFalse);
  });

  test('une version datée réglée par le geste du domaine est lue à sa date, pas avant', () {
    final m = magasin();
    final refus = reglerParametreClinique(m,
        cle: pcCleRelaisDelaiReponse, valeur: 4000, dateEffet: '2026-12-01', gesteAccorde: true, libelleRole: 'Administrateur', motif: 'relais lent mesuré', horloge: () => auj);
    expect(refus, isNull);
    expect(delaiReponseRelaisPoste(m, DateTime(2026, 11, 30)), 1500);
    expect(delaiReponseRelaisPoste(m, DateTime(2026, 12, 1)), 4000);
  });

  test('une valeur hors bornes refusée au réglage ; écrite par ailleurs, la lecture garde le défaut au lieu d\'empêcher le démarrage', () {
    final m = magasin();
    final refus = reglerParametreClinique(m,
        cle: pcCleRelaisDelaiReponse, valeur: 100, dateEffet: '2026-11-25', gesteAccorde: true, libelleRole: 'Administrateur', motif: 'essai', horloge: () => auj);
    expect(refus?.code, 'PARAMETRE_HORS_BORNES');
    final def = pcDefinitions.firstWhere((d) => d.cle == pcCleRelaisDelaiReponse);
    final abime = Magasin({
      'audit': const [],
      parCollectionParametres: [
        {'statut': 'actif', ...Parametre.fromJson({...Parametres.semer(def).toJson(), 'valeur': 100, 'dateEffet': '2026-11-01', 'version': 1}).toJson()}
      ]
    });
    final fiches = abime.collection(parCollectionParametres);
    expect(() => delaiReponseRelaisDe(fiches.toutes, '2026-11-25'), throwsStateError);
    expect(delaiReponseRelaisPoste(abime, auj), 1500);
  });

  test('le moteur fileul porte le délai passé à sa création (1500 par défaut)', () {
    final defaut = MoteurFileul.creer(dbChemin: ':memory:', mere: 'http://127.0.0.1:9');
    expect(defaut.delaiReponseMs, 1500);
    final regle = MoteurFileul.creer(dbChemin: ':memory:', mere: 'http://127.0.0.1:9', delaiReponseMs: 4000);
    expect(regle.delaiReponseMs, 4000);
  });

  test('lot R80-PAIR : le délai du moteur PAIR est un réglage distinct, défaut semé 3000 (valeur d’avant), daté, jamais vers un téléphone ; le réglage du fileul ne le touche pas', () {
    final m = magasin();
    expect(delaiReponseRelaisPairPoste(m, auj), 3000);
    final def = pcDefinitions.firstWhere((d) => d.cle == pcCleRelaisDelaiReponsePair);
    expect(def.famille, pcFamille);
    expect(def.mobile, isFalse);
    final refus = reglerParametreClinique(m,
        cle: pcCleRelaisDelaiReponsePair, valeur: 9000, dateEffet: '2026-12-01', gesteAccorde: true, libelleRole: 'Administrateur', motif: 'relais lent mesuré', horloge: () => auj);
    expect(refus, isNull);
    expect(delaiReponseRelaisPairPoste(m, DateTime(2026, 11, 30)), 3000);
    expect(delaiReponseRelaisPairPoste(m, DateTime(2026, 12, 1)), 9000);
    expect(delaiReponseRelaisPoste(m, DateTime(2026, 12, 1)), 1500, reason: 'le délai du fileul est resté à son défaut');
  });

  test('lot R80-PAIR : une valeur du mode pair hors bornes est refusée au réglage ; écrite par ailleurs, la lecture garde le défaut 3000 (le poste démarre)', () {
    final m = magasin();
    final refus = reglerParametreClinique(m,
        cle: pcCleRelaisDelaiReponsePair, valeur: 100, dateEffet: '2026-11-25', gesteAccorde: true, libelleRole: 'Administrateur', motif: 'essai', horloge: () => auj);
    expect(refus?.code, 'PARAMETRE_HORS_BORNES');
    final def = pcDefinitions.firstWhere((d) => d.cle == pcCleRelaisDelaiReponsePair);
    final abime = Magasin({
      'audit': const [],
      parCollectionParametres: [
        {'statut': 'actif', ...Parametre.fromJson({...Parametres.semer(def).toJson(), 'valeur': 100, 'dateEffet': '2026-11-01', 'version': 1}).toJson()}
      ]
    });
    expect(() => delaiReponseRelaisPairDe(abime.collection(parCollectionParametres).toutes, '2026-11-25'), throwsStateError);
    expect(delaiReponseRelaisPairPoste(abime, auj), 3000);
  });

  test('lot R80-PAIR : le moteur pair porte le délai passé à sa création (3000 par défaut)', () {
    final defaut = MoteurPair.creer(magasin: magasin(), dbChemin: ':memory:', relais: 'http://127.0.0.1:9', cleHex: '00' * 32);
    expect(defaut.delaiReponseMs, 3000);
    final regle = MoteurPair.creer(magasin: magasin(), dbChemin: ':memory:', relais: 'http://127.0.0.1:9', cleHex: '00' * 32, delaiReponseMs: 9000);
    expect(regle.delaiReponseMs, 9000);
  });
}
