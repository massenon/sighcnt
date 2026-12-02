// Le barème de l'AIB vu par la retenue sur facture fournisseur et par l'AIB subi : une LECTURE du barème de la clinique (lot FISC-2, `aib.dart`), jamais un second barème.
// Seule une version ARRÊTÉE s'applique ; un taux non arrêté est nommé, jamais appliqué ; les deux barèmes (famille `acheteur`, famille `retenue_tiers`) restent distincts ;
// le choix du barème et de la catégorie se fait à chaque opération, sans défaut silencieux. Rejoué contre les semences réelles du barème (`aibSituationsSemees`, `aibBaremeSeme`).
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

List<CpdFiche> semences(List<Map<String, Object?>> l) => [for (final x in l) {'statut': 'actif', ...x}];

void main() {
  // Les semences réelles : toutes « à valider » tant que la Direction n'a rien arrêté (le jeu du socle les pose avec `aValider`).
  final situations = semences(aibSituationsSemees);
  final versions = [for (final b in semences(aibBaremeSeme)) {...b, 'aValider': true}];

  test('rien n\'est arrêté au socle : aucun taux ne s\'applique, le refus le nomme et propose ce qui attend la Direction', () {
    final r = cpdTauxAibALaDate(versions, 'ifu_inactif_ou_absent', DateTime(2026, 10, 1), situations: situations);
    expect(r.taux, isNull);
    expect(r.ok, isFalse);
    expect(r.code, cpdCodeAibSansBareme);
    expect(r.motif, contains('n’est pas arrêté'));
    expect(r.enAttente, isNotEmpty);
  });

  test('une version ARRÊTÉE s\'applique à sa date, et à elle seule : l\'ancienne reste celle d\'avant', () {
    final arretees = [for (final v in versions) v['id'] == 'BAI002' ? {...v, 'aValider': false} : v];
    final avant = cpdTauxAibALaDate(arretees, 'ifu_inactif_ou_absent', DateTime(2026, 9, 1), situations: situations);
    expect(avant.taux, isNull, reason: 'la version à 1 % de janvier est encore à valider');
    final apres = cpdTauxAibALaDate(arretees, 'ifu_inactif_ou_absent', DateTime(2026, 10, 1), situations: situations);
    expect(apres.taux, 5);
    expect(apres.version!['id'], 'BAI002');
    expect(apres.motif, contains('07/09/2026'));
  });

  test('une situation absente ou archivée est refusée en le disant (un tiret n\'est pas un zéro)', () {
    expect(cpdTauxAibALaDate(versions, 'inconnue', DateTime(2026, 10, 1), situations: situations).code, cpdCodeAibSansBareme);
    final archivee = [for (final s in situations) s['code'] == 'ifu_actif' ? {...s, 'statut': 'archive'} : s];
    expect(cpdTauxAibALaDate(versions, 'ifu_actif', DateTime(2026, 10, 1), situations: archivee).ok, isFalse);
  });

  test('les deux barèmes sont ceux de la famille de la situation ; une situation sans famille est du barème de l\'acheteur', () {
    final physique = situations.firstWhere((s) => s['code'] == 'personne_physique');
    expect(cpdBaremeDeSituation(physique), cpdBaremeRetenueTiers);
    expect(cpdBaremeDeSituation({'code': 'x'}), cpdBaremeSituationAcheteur);
    final tiers = cpdBaremeEnVigueur(situations, versions, DateTime(2026, 10, 1), bareme: cpdBaremeRetenueTiers).map((b) => b.code).toList();
    expect(tiers, containsAll(['personne_physique', 'personne_morale']));
    expect(tiers, isNot(contains('ifu_actif')));
  });

  test('le choix du barème est OBLIGATOIRE, connu, et la catégorie lui appartient (aucun défaut silencieux)', () {
    expect(cpdRefusChoixBareme('', 'ifu_actif', situations), contains('AIB_BAREME_REQUIS'));
    expect(cpdRefusChoixBareme('inconnu', 'ifu_actif', situations), contains('AIB_BAREME_INCONNU'));
    expect(cpdRefusChoixBareme(cpdBaremeSituationAcheteur, '', situations), contains('AIB_SITUATION_INCONNUE'));
    expect(cpdRefusChoixBareme(cpdBaremeSituationAcheteur, 'personne_morale', situations), contains('AIB_SITUATION_HORS_BAREME'));
    expect(cpdRefusChoixBareme(cpdBaremeSituationAcheteur, 'ifu_actif', situations), isNull);
    expect(cpdRefusChoixBareme(cpdBaremeRetenueTiers, 'personne_morale', situations), isNull);
  });

  test('le montant est arrondi au franc', () {
    expect(cpdMontantAib(246450, 5), 12323);
    expect(cpdMontantAib(169492, 5), 8475);
    expect(cpdMontantAib(100000, 1), 1000);
  });
}
