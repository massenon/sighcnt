import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart' show cfbMotifArchivageJeuDemo;
import 'package:sigh_poste/donnees/fiches_poste_poste.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/modules/cfg/cfb_systeme.dart';
import 'aide_cnt_sans_demo.dart';

/// UNE FICHE DE POSTE PAR POSTE DE L'ORGANIGRAMME (Direction, 29/11/2026) : l'amorçage crée la fiche de chaque poste actif, sans rien inventer, sans doublon, et le vidage du jeu de démonstration
/// la conserve (c'est un document de la clinique, comme l'organigramme).
void main() {
  Magasin jeu() => Magasin.depuisDossier(Magasin.collectionsDuJeu, 'assets/donnees/jeu');

  test('chaque poste actif de l\'organigramme reçoit sa fiche rédigée et validée, identifiant déterministe, idempotent', () {
    final m = jeu();
    m.collection('fichesPoste').remplacerContenu(const []);
    final postes = m.collection('postes').actives.where((p) => '${p['poste']}'.trim().isNotEmpty).toList();
    // ADAPTÉ (décisions de l'utilisateur du 10/12/2026) : le poste « Médecin Généraliste » (PST017) faisait doublon avec PST011 : retiré de la graine ; seize postes.
    // La branche PST017 ci-dessous reste pour une base qui l'aurait reçu avant son retrait : sa fiche y est « à rédiger » (rien d'inventé).
    expect(postes.length, 16, reason: 'les seize postes de l’organigramme de la clinique');
    expect(amorcerFichesPoste(m), postes.length);
    final fiches = m.collection('fichesPoste').actives;
    expect(fiches.length, postes.length);
    for (final p in postes) {
      final f = fiches.firstWhere((x) => x['posteId'] == p['id']);
      if (p['id'] == 'PST017') {
        expect(f['id'], 'FDP-PST017');
        expect(f['redigee'], isNot(true), reason: 'poste ajouté le 10/12/2026 : fiche à rédiger par la Direction, aucun contenu inventé');
        continue;
      }
      expect('${f['intitule']}'.trim(), isNotEmpty);
      expect(f['redigee'], true, reason: '${p['id']} : fiche rédigée et validée (graine du 02/12/2026)');
      expect(f['missions'], isNotEmpty);
      expect(f['id'], 'FDP-${p['id']}');
      expect(f['statut'], 'actif');
      expect(f['rattachement'], isNot('À compléter par la Direction'));
      expect('${f['archivage']}', isNotEmpty);
    }
    // Idempotent : un second passage ne crée rien.
    expect(amorcerFichesPoste(m), 0);
    expect(m.collection('fichesPoste').actives.length, postes.length);
  });

  test('un poste déjà décrit, un poste archivé et une fiche archivée : aucune fiche en plus', () {
    final m = jeu();
    final postes = m.collection('postes').actives;
    m.collection('fichesPoste').remplacerContenu([
      {'id': 'FDP-X1', 'intitule': ' ${postes.first['poste']} ', 'statut': 'actif'},
      {'id': 'FDP-X2', 'intitule': '${postes[1]['poste']}', 'statut': 'archive'},
    ]);
    m.collection('postes').archiver(postes.last['id']);
    final attendu = postes.length - 2 - 1;
    expect(amorcerFichesPoste(m), attendu);
    expect(m.collection('fichesPoste').toutes.length, 2 + attendu);
  });

  test('mise en production : le jeu archivé ou effacé emporte les fiches, l\'organigramme reste, l\'amorçage les rétablit (jamais deux fiches par poste)', () {
    if (sansDemoCnt()) return;
    // Archivage du jeu : les fiches de poste partent avec lui, puis sont rétablies.
    final a = jeu();
    amorcerFichesPoste(a);
    final postes = [for (final p in a.collection('postes').actives) if ('${p['poste']}'.trim().isNotEmpty) '${p['id']}'];
    final avant = a.collection('fichesPoste').actives.where((f) => '${f['id']}'.startsWith('FDP-')).length;
    expect(avant, postes.length);
    // Ce que fait l'archivage du jeu (`cfbArchiverJeuDemo`) à chaque collection d'activité : les fiches actives passent à « archivé », marquées du motif du jeu.
    a.collection('fichesPoste').archiverTout(marques: {'_archiveLe': '2026-11-29T10:00:00.000', '_archivePar': 'Admin', '_motifArchivage': cfbMotifArchivageJeuDemo});
    expect(a.collection('fichesPoste').actives.where((f) => '${f['id']}'.startsWith('FDP-')), isEmpty, reason: 'archivées avec le jeu');
    final reels = a.collection('postes').actives.where((p) => '${p['poste']}'.trim().isNotEmpty).length;
    expect(amorcerFichesPoste(a), reels, reason: 'une fiche rétablie par poste réel de l\'organigramme conservé');
    expect(a.collection('fichesPoste').actives.where((f) => '${f['id']}'.startsWith('FDP-')).length, reels);
    expect(amorcerFichesPoste(a), 0, reason: 'idempotent');

    // Suppression du jeu : les fiches sont effacées, puis recréées.
    final s = jeu();
    amorcerFichesPoste(s);
    cfbViderActivite(s, 'essai');
    expect(s.collection('fichesPoste').toutes.where((f) => '${f['id']}'.startsWith('FDP-')), isEmpty);
    final reelsS = s.collection('postes').actives.where((p) => '${p['poste']}'.trim().isNotEmpty).length;
    expect(amorcerFichesPoste(s), reelsS);
    expect(s.collection('fichesPoste').actives.where((f) => '${f['id']}'.startsWith('FDP-')).length, reelsS);
  });
}
