import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/donnees/tarifs_poste.dart';

/// Parité CBG (décision de la Direction du 16/11/2026) : un prix EN DOUBLON se range à l'arbitrage ; « Garder celui-ci » archive l'autre avec motif (RG-14) ; refus nommés ; un fileul ne tranche pas.
/// Le jeu est construit ici (deux lignes d'une liste de départ qui portent le même code à des prix différents) : aucune donnée de CBG.
final jour = DateTime(2026, 11, 16, 10);

Magasin jeu() => Magasin({
      'catalogueTarifs': [
        {'id': 'TAR1', 'statut': 'actif', 'code': 'CERT-X', 'libelle': 'Certificat X', 'prixNonAssure': 7000, 'prixAssure': 7000},
        {'id': 'TAR2', 'statut': 'actif', 'code': 'CERT-X', 'libelle': 'Certificat X bis', 'prixNonAssure': 5000, 'prixAssure': 5000},
        {'id': 'TAR3', 'statut': 'actif', 'code': 'CERT-Y', 'libelle': 'Certificat Y', 'prixNonAssure': 3000, 'prixAssure': 3000},
        {'id': 'TAR4', 'statut': 'actif', 'code': 'CERT-Y', 'libelle': 'Certificat Y', 'prixNonAssure': 3000, 'prixAssure': 3000},
      ],
      'actes': const <Fiche>[],
      'audit': const <Fiche>[],
    })
      ..horloge = () => jour;

TarifsPoste poste(Magasin m, {String role = 'direction', bool fileul = false}) => TarifsPoste(m, role: role, auteur: () => 'LA DIRECTION', fileul: fileul, peutEditerEcran: true, horloge: () => jour);

void main() {
  test('seul un code porté deux fois à des prix DIFFÉRENTS est à arbitrer : deux lignes de même prix ne se choisissent pas', () {
    final d = TarifsPoste.doublonsPrix(jeu());
    expect([for (final x in d) x.code], ['CERT-X']);
    expect([for (final f in d.single.candidats) f['id']], ['TAR1', 'TAR2']);
  });

  test('refus nommés, rien d\'écrit : geste manquant, motif absent, candidat inconnu, fileul', () {
    final m = jeu();
    final d = TarifsPoste.doublonsPrix(m).single;
    expect(poste(m, role: 'caissier').arbitrerDoublon(d, 'TAR2', 'Prix du barème').refus!.code, 'ARBITRAGE_RESERVE');
    expect(poste(m).arbitrerDoublon(d, 'TAR2', '  ').refus!.code, 'MOTIF_REQUIS');
    expect(poste(m).arbitrerDoublon(d, 'ZZZ', 'x').refus!.code, 'CANDIDAT_INCONNU');
    expect(poste(m, fileul: true).arbitrerDoublon(d, 'TAR2', 'x').refus!.code, 'CONFIGURATION_DE_LA_MERE');
    expect(m.collection('catalogueTarifs').parId('TAR1')!['statut'], 'actif');
    expect(m.collection('catalogueTarifs').parId('TAR2')!['statut'], 'actif');
  });

  test('garder la ligne à 5 000 : l\'autre est ARCHIVÉE avec motif, auteur et date (jamais supprimée), le doublon disparaît, une ligne de journal', () {
    final m = jeu();
    final d = TarifsPoste.doublonsPrix(m).single;
    final r = poste(m).arbitrerDoublon(d, 'TAR2', 'Prix du barème de la clinique');
    expect(r.ok, isTrue, reason: '${r.refus}');
    final perdu = m.collection('catalogueTarifs').parId('TAR1')!;
    expect(perdu['statut'], 'archive');
    expect(perdu['motifArchivage'], 'Prix du barème de la clinique');
    expect(perdu['arbitrageDoublonGarde'], 'TAR2');
    expect(perdu['archivePar'], 'LA DIRECTION');
    expect(m.collection('catalogueTarifs').parId('TAR2')!['statut'], 'actif');
    expect(TarifsPoste.doublonsPrix(m), isEmpty);
    expect(m.collection('audit').toutes.where((a) => '${a['action']}'.contains('Arbitrage d’un prix en doublon')), isNotEmpty);
  });
}
