import 'package:sigh_domaine/sigh_domaine.dart' show tarCollectionVersions;

import 'magasin.dart';
import 'tarifs_poste.dart';

/// LES PRIX DE DÉPART POSÉS ET VALIDÉS PAR LA DIRECTION LE 03/12/2026 (décision du décideur, qui lève pour ces prix la règle « ne rien inventer » : prix plausibles, validés, modifiables).
///
/// La SOURCE est le jeu livré (`assets/donnees/jeu/versionsTarif.json`) : cette migration n'écrit aucun montant, elle ALIGNE un poste déjà amorcé sur ce que le jeu dit, par les seuls
/// gestes que le magasin autorise (garde IMMUABLE respectée : une version n'est jamais réécrite) :
///   - une version du jeu décidée ce jour par la Direction (`decidePar` = Direction et `decideLe` posée : le jour est celui du jeu) et absente du poste est AJOUTÉE ;
///   - une proposition « en attente » du poste que le jeu donne pour validée reçoit la DÉCISION (statut, décideur, date d'effet d'une proposition « à dater », motif) ;
///   - une version « provisoire » du poste que le jeu donne pour arrêtée voit son marquage LEVÉ (`provisoire` faux, `arreteLe`, `arretePar`), comme le Oui d'une version.
/// Une version que la clinique a déjà décidée, refusée ou retouchée n'est jamais touchée. Idempotent : rejouée, elle ne fait rien. La MÈRE seule l'exécute (famille R).
class PrixDepartPoste {
  static const String decideur = 'Direction';

  /// Rend le nombre de versions ajoutées, décidées ou arrêtées (0 : rien à faire).
  static int aligner(Magasin m, {DateTime Function()? horloge}) {
    final jeu = m.jeuDOrigine(tarCollectionVersions);
    if (jeu.isEmpty) return 0;
    final versions = m.collection(tarCollectionVersions);
    final codes = <String>{};
    var n = 0;
    for (final j in jeu) {
      final id = j['id'];
      final existante = versions.parId(id);
      final decideeLeJour = j['statut'] == 'valide' && j['decidePar'] == decideur && j['decideLe'] != null;
      final arreteeLeJour = j['provisoire'] != true && j['arretePar'] == decideur && j['arreteLe'] != null;
      if (decideeLeJour) {
        if (existante == null) {
          versions.ajouterSansJournal({...j}, notifier: false);
          codes.add('${j['code']}');
          n++;
        } else if (existante['statut'] == 'propose') {
          versions.mettreAJour(id, {
            'statut': 'valide',
            if (existante['dateEffet'] == null && j['dateEffet'] != null) 'dateEffet': j['dateEffet'],
            'decidePar': j['decidePar'],
            'decideLe': j['decideLe'],
            if (j['roleDecision'] != null) 'roleDecision': j['roleDecision'],
            if (j['motifDecision'] != null) 'motifDecision': j['motifDecision'],
            if (j['motif'] != null) 'motif': j['motif'],
          }, journaliser: false);
          codes.add('${j['code']}');
          n++;
        }
      }
      if (arreteeLeJour && existante != null && existante['provisoire'] == true) {
        versions.mettreAJour(id, {'provisoire': false, 'arreteLe': j['arreteLe'], 'arretePar': j['arretePar'], if (j['motif'] != null) 'motif': j['motif']}, journaliser: false);
        codes.add('${j['code']}');
        n++;
      }
    }
    if (n == 0) return 0;
    // Les fiches de lecture de ces prestations (analyses, catalogue tarifaire, actes) perdent leur marquage « valeur d'attente » ; leurs prix suivent la projection.
    final h = TarifsPoste.lire(m);
    for (final code in codes) {
      final p = h.parCode[code];
      if (p == null) continue;
      for (final (collection, cle) in [('actes', p['codeActe']), ('analyses', p['codeAnalyse']), ('catalogueTarifs', p['codeGrille'])]) {
        if (cle == null) continue;
        for (final f in m.collection(collection).actives.where((f) => f['code'] == cle)) {
          if (f['tarifProvisoire'] == true) m.collection(collection).mettreAJour(f['id'], {'tarifProvisoire': false}, journaliser: false);
        }
      }
    }
    versions.signaler();
    m.journaliser('Prix de départ validés : alignement du poste sur le jeu livré', 'CFG', 'prix', 'prix-depart', null, {'versions': n, 'prestations': codes.length});
    TarifsPoste.projeter(m, (horloge ?? m.horloge)());
    return n;
  }
}
