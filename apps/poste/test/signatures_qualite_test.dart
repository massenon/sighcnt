import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/impression/piece.dart';

import 'aide_signataires.dart';

/// Les SIGNATAIRES d'une pièce se lisent au dossier du personnel selon leur QUALITÉ (`Signature.qualite`), jamais dans le code : « sans titulaire, la ligne reste à signer à la main ».
/// Rejoué sur le personnel RÉEL de la clinique (`test/fixtures/jeu_demo/personnel.json`, aucun nom n'est recopié ici).
PieceA4 _piece(List<Signature> s) => PieceA4(titre: 'Test', reference: 'T-1', utilisateur: 'u', edite: DateTime(2026, 10, 30), signatures: s);

void main() {
  final personnel = personnelDuJeu();

  test('une signature à qualité reçoit le nom du titulaire au personnel ; l\'ancienne forme écrite à la main n\'existe plus', () {
    final p = _piece(const [
      Signature('La Direction', qualite: PaiQualite.daf),
      Signature('Le Comptable', qualite: PaiQualite.comptable),
      Signature('Le Gestionnaire de Stock', qualite: PaiQualite.gestionnaireStock),
    ]).avecSignatures(personnel);
    expect(p.signatures[0].nom, titulaire(PaiQualite.daf));
    expect(p.signatures[1].nom, titulaire(PaiQualite.comptable));
    expect(p.signatures[2].nom, titulaire(PaiQualite.gestionnaireStock));
    expect(p.signatures.every((s) => s.nom != null && s.nom!.isNotEmpty), isTrue);
  });

  test('sans titulaire, la ligne reste SANS nom, à signer à la main (jamais un nom deviné)', () {
    final p = _piece(const [Signature('Le Surveillant Général', qualite: PaiQualite.surveillant)]).avecSignatures(const []);
    expect(p.signatures.single.nom, isNull);
    final sansSurveillant = [for (final a in personnel) if (!'${a['poste']}'.toLowerCase().contains('surveillant')) a];
    expect(_piece(const [Signature('Le Surveillant Général', qualite: PaiQualite.surveillant)]).avecSignatures(sansSurveillant).signatures.single.nom, isNull);
  });

  test('le nom ENREGISTRÉ sur la pièce (nomFige) ne se remplace jamais, même vide : un signataire d\'époque ne se devine pas', () {
    final p = _piece(const [
      Signature('Le Comptable', nom: 'Un signataire d’époque', qualite: PaiQualite.comptable, nomFige: true),
      Signature('Le Laborantin', nom: '', qualite: PaiQualite.laborantin, nomFige: true),
    ]).avecSignatures(personnel);
    expect(p.signatures[0].nom, 'Un signataire d’époque');
    expect(p.signatures[1].nom, '', reason: 'laborantin enregistré vide : la ligne reste à signer à la main');
  });

  test('un nom déjà posé sur la signature n\'est pas écrasé ; une signature sans qualité reste telle quelle', () {
    final sans = const Signature('Le Patient', nom: 'Patient X');
    final p = _piece([const Signature('Le Comptable', nom: 'Nom posé', qualite: PaiQualite.comptable), sans]).avecSignatures(personnel);
    expect(p.signatures[0].nom, 'Nom posé');
    expect(identical(p.signatures[1], sans), isTrue);
    final intacte = _piece([sans]);
    expect(identical(intacte.avecSignatures(personnel), intacte), isTrue, reason: 'aucune qualité : la pièce n\'est pas refaite');
  });

  test('l\'intitulé du poste se lit à l\'organigramme ; la direction administrative s\'imprime « La Directrice Administrative » (Direction, 30/11/2026)', () {
    final postes = [
      {'poste': 'Comptable principal', 'titulaire': 'X', 'statut': 'actif'},
      {'poste': 'Directrice Administrative (DA)', 'titulaire': 'Y', 'statut': 'actif'},
    ];
    final p = _piece(const [Signature('Le Comptable', qualite: PaiQualite.comptable), Signature('La Direction', qualite: PaiQualite.daf)]).avecSignatures(personnel, postes: postes);
    expect(p.signatures[0].role, 'Comptable principal');
    expect(p.signatures[1].role, 'La Directrice Administrative');
    expect(const Signature('La Direction').role, 'La Directrice Administrative', reason: 'ancien libellé sans qualité : celui de la direction administrative');
    expect(const Signature('La Direction', qualite: PaiQualite.directeurMedical).role, 'La Direction', reason: 'la direction médicale garde son libellé');
    final repli = _piece(const [Signature('Le Comptable', qualite: PaiQualite.comptable)]).avecSignatures(personnel);
    expect(repli.signatures.single.role, 'Le Comptable', reason: 'sans poste lisible, l\'intitulé écrit à l\'appelant reste le repli');
  });

  test('un changement de titulaire ne demande aucune reprogrammation : la pièce suivante porte le nouveau nom', () {
    final autre = [
      for (final a in personnel) if (a['poste'] == 'Comptable') {...a, 'nomComplet': 'NOUVEAU Comptable'} else a
    ];
    expect(_piece(const [Signature('Le Comptable', qualite: PaiQualite.comptable)]).avecSignatures(autre).signatures.single.nom, 'NOUVEAU Comptable');
  });

  test('les textes imprimés de la pièce résolue portent le nom lu au personnel', () {
    final p = _piece(const [Signature('Le Comptable', qualite: PaiQualite.comptable)]).avecSignatures(personnel);
    expect(p.textesImprimes, contains(titulaire(PaiQualite.comptable)));
  });
}
