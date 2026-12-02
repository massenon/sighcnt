import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:test/test.dart';

/// Import du relevé d'opérateur de mobile money (parité CBG) : lecture du texte collé, rapprochement par la référence, refus nommés, rien d'écrit sur un refus.
void main() {
  Map<String, Object?> v(String id, String ref, num montant, {String statut = 'actif'}) =>
      {'id': id, 'statut': statut, 'modalite': 'mobile_money', 'operateur': 'MTN', 'referenceTransaction': ref, 'montant': montant, 'factureNumero': 'F-$id', 'date': '2026-11-29'};

  List<IssueReleve> lire(String texte, List<Map<String, Object?>> versements, [List<Map<String, Object?>> pointages = const []]) =>
      rapprocherReleveOperateur(lireReleveOperateur(texte), versements, [...pointages], jourDefaut: '2026-11-29', jourMax: '2026-11-29');

  test('lecture : ; tabulation ou dernier mot, milliers et suffixe FCFA, date facultative, lignes vides ignorées', () {
    final l = lireReleveOperateur('MP1;5 000 FCFA;29/11/2026\n\nMP2\t3000\nMP3 1200\nMP4;abc');
    expect(l.map((x) => (x.reference, x.montant.isNaN ? null : x.montant, x.date)).toList(), [('MP1', 5000, '2026-11-29'), ('MP2', 3000, null), ('MP3', 1200, null), ('MP4', null, null)]);
    expect(l.last.numeroLigne, 5);
  });

  test('une ligne qui égale le versement donne la saisie du pointage ; référence comparée sans casse ni espace', () {
    final r = lire('mp 1 ; 5000', [v('V1', 'MP1', 5000)]);
    expect(r.single.ok, isTrue, reason: '${r.single.refus}');
    expect(r.single.saisie!['releveReference'], 'mp 1'.trim());
    expect(r.single.saisie!['releveDate'], '2026-11-29');
  });

  test('refus nommés, rien à écrire : inconnue, doublon, montant illisible, montant différent, déjà rapproché', () {
    final r = lire('X9;100\nMP1;5000\nMP1;5000\nMP2;abc\nMP3;1000\nMP4;700', [
      v('V1', 'MP1', 5000),
      v('V2', 'MP2', 800),
      v('V3', 'MP3', 900),
      v('V4', 'MP4', 700),
    ], [
      {'id': 'P4', 'versementId': 'V4', 'etat': 'rapproche', 'version': 1, 'statut': 'actif'}
    ]);
    expect(r.map((x) => x.refus?.code).toList(), [
      codeReleveReferenceInconnue,
      null,
      codeReleveDoublon,
      codeReleveMontantIllisible,
      codeReleveMontantDifferent,
      codeReleveDejaRapproche,
    ]);
    expect(r.where((x) => x.saisie != null).length, 1);
    expect(r[4].refus!.geste, contains('pointage manuel'));
  });

  test('un versement archivé ou qui n\'est pas du mobile money n\'est jamais une cible', () {
    final r = lire('MP1;5000', [v('V1', 'MP1', 5000, statut: 'archive'), {...v('V2', 'MP1', 5000), 'modalite': 'especes'}]);
    expect(r.single.refus!.code, codeReleveReferenceInconnue);
  });
}
