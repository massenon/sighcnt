// LE MODÈLE DU BOÎTIER MECeF (modèle NON identifié pour Nassiera Too, 02/12/2026 : semé VIDE, « à confirmer » ; MODELE-ESSAI n'est qu'une valeur d'essai) : un réglage de clinique, semé, qui NOMME l'appareil — et
// n'invente aucun protocole : l'adaptateur reste non configuré et le dit.
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

void main() {
  test('la définition du registre : famille mecef, texte, semée VIDE (modèle non identifié, 02/12/2026), jamais vers un téléphone, sourcée', () {
    final d = definitionsParametres.firstWhere((x) => x.cle == mecefCleModeleBoitier);
    expect(d.famille, 'mecef');
    expect(d.type, TypeParametre.texte);
    expect(d.defaut, ''); // 02/12/2026 : le modèle de l'autre clinique n'est plus semé
    expect(d.defaut, mecefModeleBoitierDefaut);
    expect(d.mobile, isFalse);
    expect(Parametres.autoriseMobile(Parametres.semer(d).toJson()), isFalse);
    expect(d.source, isNotEmpty);
    expect(d.branche, isTrue);
  });

  test('le modèle en vigueur : texte nettoyé ; vide ou absent : non renseigné (jamais un modèle supposé)', () {
    expect(mecefModeleBoitierEnVigueur('  MODELE-ESSAI '), 'MODELE-ESSAI');
    expect(mecefModeleBoitierEnVigueur(''), isNull);
    expect(mecefModeleBoitierEnVigueur(null), isNull);
    expect(mecefModeleBoitierEnVigueur(42), isNull);
  });

  test('mode boîtier : l’adaptateur reste NON CONFIGURÉ et nomme le modèle — « intégration à fournir par l’éditeur du boîtier »', () async {
    final a = adaptateurPourMode('boitier', modeleBoitier: 'MODELE-ESSAI');
    expect(a.configure, isFalse);
    expect(a.refus!.code, mecefCodeNonConfigure);
    expect(a.refus!.motif, contains('Boîtier non configuré'));
    expect(a.refus!.motif, contains('adaptateur MODELE-ESSAI : intégration à fournir par l’éditeur du boîtier'));
    final r = await a.emettre(const DemandeCertification(cle: 'F1', total: 1000, base: 1000, aib: 10));
    expect(r.ok, isFalse);
    expect(r.numero, isNull, reason: 'aucun numéro n’est fabriqué');
    expect(mecefMentionAdaptateurBoitier(null), contains('modèle non renseigné'));
  });

  test('mode e-MECeF : le modèle du boîtier ne change rien au refus de la maquette', () {
    expect(adaptateurPourMode('emecef', modeleBoitier: 'MODELE-ESSAI').refus!.motif, adaptateurPourMode('emecef').refus!.motif);
  });

  test('la pièce porte le modèle là où elle porte le mode : seulement en mode boîtier, et seulement s’il est renseigné', () {
    expect(champsAppareilMecef('boitier', 'MODELE-ESSAI'), {'modeleBoitierMecef': 'MODELE-ESSAI'});
    expect(champsAppareilMecef('emecef', 'MODELE-ESSAI'), isEmpty);
    expect(champsAppareilMecef('boitier', null), isEmpty);
    // Les champs de la maquette (vecteurs) sont inchangés.
    final c = champsEnAttenteCertification(adaptateurPourMode('boitier', modeleBoitier: 'MODELE-ESSAI').refus!, 'boitier');
    expect(c.keys.toSet(), {'statutMecef', 'codeRetour', 'motifRefusMecef', 'modeMecef'});
  });
}
