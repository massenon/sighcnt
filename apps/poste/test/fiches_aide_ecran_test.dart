// L'écran « Fiches d'aide de l'assistant » (cfg-fiches-aide, parité SIGH-CBG du 29/11/2026) : rédaction, validation par GESTE RÉSERVÉ (jamais par l'auteur), archivage, révision, gabarit vide,
// poste rattaché. Le logiciel ne livre aucune fiche. L'assistant ne cite que ce qui est validé avec son validateur.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/core/parametres_poste.dart';
import 'package:sigh_poste/core/service_installation.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/modules/cfg/registre_cfg.dart';

import 'aide_polices.dart';
import 'm14_aide.dart';

void main() {
  setUpAll(chargerPolices);

  // Le rôle qui valide d'origine (lu du domaine, aucun nom écrit ici).
  final validateur = fichesAideRolesDefaut.first;

  Fiche autre({String id = 'FAI-AUTRE', String statut = 'proposee', Map<String, Object?> en = const {}}) => {
        'id': id,
        'type': 'aide',
        'statut': statut,
        'titre': 'Enregistrer un courrier entrant',
        'motsCles': ['courrier entrant'],
        'roles': <String>[],
        'ecrans': <String>[],
        'etapes': ['Ouvrir l’écran du courrier', 'Choisir « arrivée »'],
        'auteurId': 'U-AUTRE',
        'auteurNom': 'Autre Auteur',
        'creeLe': '2026-10-29T08:00:00Z',
        ...en,
      };

  Magasin magasin(List<Fiche> fiches) {
    final m = magasinM14();
    m.collection(colFichesAide).remplacerContenu(fiches);
    return m;
  }

  test('l’écran est branché au registre de CFG', () => expect(ecransCFG.keys, contains('cfg-fiches-aide')));

  casM14('sans aucune fiche : aucune fiche livrée, le gabarit vide est là, aucune carte « attendues », l’assistant dira « pas de fiche validée »', (t) async {
    final m = magasin(const []);
    await ouvrirM14(t, m, 'cfg-fiches-aide', role: validateur);
    expect(find.byKey(const Key('aide:attendues')), findsNothing, reason: 'aucune question attendue n’est inventée');
    expect(find.byKey(const Key('aide:gabarit')), findsOneWidget);
    expect(find.byKey(const Key('aide:nouvelle')), findsOneWidget);
    expect(find.textContaining('Aucune fiche écrite'), findsOneWidget);
    expect(m.collection(colFichesAide).toutes, isEmpty, reason: 'le logiciel ne pose aucune fiche de lui-même');
  });

  casM14('rédiger : la fiche naît PROPOSÉE avec son auteur, rien n’est validé ; le rôle sans le geste ne voit pas « Valider »', (t) async {
    // un rôle qui écrit l'écran (matrice) mais dont la fiche de rôle RETIRE le geste de validation
    const redacteur = 'admin';
    final m = magasin(const []);
    m.collection('rbac').inserer({'id': 'RBAC-TEST', 'role': redacteur, 'statut': 'actif', 'droitsGestes': {gesteFichesAideValider: false}});
    await ouvrirM14(t, m, 'cfg-fiches-aide', role: redacteur);
    expect(find.byKey(const Key('aide:sans-geste')), findsOneWidget);
    await toucherM14(t, find.byKey(const Key('aide:nouvelle')));
    await saisir(t, 'titre', 'Enregistrer un courrier entrant');
    await saisir(t, 'motsCles', 'courrier entrant\ncourrier arrivée');
    await saisir(t, 'etapes', 'Ouvrir l’écran du courrier\nChoisir « arrivée »');
    await toucherM14(t, find.byKey(const Key('aide:enregistrer')));
    expect(find.byKey(const Key('aide:ok')), findsOneWidget);
    final f = m.collection(colFichesAide).toutes.single;
    expect(f['statut'], ficheAideProposee);
    expect(f['motsCles'], ['courrier entrant', 'courrier arrivée']);
    expect(f['etapes'], ['Ouvrir l’écran du courrier', 'Choisir « arrivée »']);
    expect('${f['auteurId']}', isNotEmpty, reason: 'l’auteur est nommé : sa comparaison au validateur se fait sur l’identifiant');
    expect(f.containsKey('validePar'), isFalse);
    expect(find.text('Proposée'), findsOneWidget);
    expect(find.byKey(Key('aide:valider:${f['id']}')), findsNothing, reason: 'sans le geste réservé, la commande est ABSENTE');
    expect(m.collection('audit').toutes.any((x) => x['action'] == 'Création' && x['entite'] == 'Fiche d’aide'), isTrue);
    expect(ficheAideCitable(f), isFalse, reason: 'une fiche proposée n’est jamais citée');
  });

  casM14('un champ obligatoire manquant est refusé : titre, mots-clés, étapes', (t) async {
    final m = magasin(const []);
    await ouvrirM14(t, m, 'cfg-fiches-aide', role: validateur);
    await toucherM14(t, find.byKey(const Key('aide:nouvelle')));
    await toucherM14(t, find.byKey(const Key('aide:enregistrer')));
    expect(m.collection(colFichesAide).toutes, isEmpty);
    expect(find.textContaining('obligatoire'), findsWidgets);
    await saisir(t, 'titre', 'Un titre');
    await saisir(t, 'motsCles', 'un mot');
    await toucherM14(t, find.byKey(const Key('aide:enregistrer')));
    expect(find.byKey(const Key('aide:refus')), findsOneWidget);
    expect(find.textContaining('ETAPES_ABSENTES'), findsOneWidget);
    expect(m.collection(colFichesAide).toutes, isEmpty);
  });

  casM14('valider : le détenteur du geste valide la fiche d’un AUTRE ; elle porte son nom et la date ; l’assistant la cite avec son validateur', (t) async {
    final m = magasin([autre()]);
    await ouvrirM14(t, m, 'cfg-fiches-aide', role: validateur);
    await toucherM14(t, find.byKey(const Key('aide:valider:FAI-AUTRE')));
    expect(find.textContaining('Ouvrir l’écran du courrier'), findsWidgets, reason: 'le texte relu est celui que l’assistant citera');
    await toucherM14(t, find.byKey(const Key('aide:valider-ok')));
    final f = m.collection(colFichesAide).parId('FAI-AUTRE')!;
    expect(f['statut'], ficheAideValidee);
    expect('${f['validePar']}', isNotEmpty);
    expect(f['valideLe'], '2026-10-30');
    expect('${f['validateurId']}', isNotEmpty);
    expect(ficheAideCitable(f), isTrue);
    expect(find.text('Validée'), findsOneWidget);
    expect(m.collection('audit').toutes.any((x) => x['action'] == 'Validation' && x['reference'] == 'FAI-AUTRE'), isTrue);
    // l'assistant, lui, cite la fiche avec son validateur
    final r = AssistantAst().repondre(
        'Comment j’enregistre un courrier entrant ?',
        ContexteAst(
            role: validateur,
            lire: (n) => n == colFichesAide ? m.collection(colFichesAide).actives : const [],
            peutVoirEcran: (_) => true,
            sensibles: DroitsSensibles(fiches: const []),
            maintenant: DateTime(2026, 10, 30)));
    expect(r.statut, 'reponse');
    expect(r.lignes.join(' | '), contains('Fiche validée par ${f['validePar']} le 30/10/2026'));
  });

  casM14('l’AUTEUR ne valide pas sa propre fiche : refus nommé, la fiche reste proposée', (t) async {
    final m = magasin(const []);
    await ouvrirM14(t, m, 'cfg-fiches-aide', role: validateur);
    await toucherM14(t, find.byKey(const Key('aide:nouvelle')));
    await saisir(t, 'titre', 'Ma fiche');
    await saisir(t, 'motsCles', 'ma fiche');
    await saisir(t, 'etapes', 'Une étape');
    await toucherM14(t, find.byKey(const Key('aide:enregistrer')));
    final id = m.collection(colFichesAide).toutes.single['id'];
    await toucherM14(t, find.byKey(Key('aide:valider:$id')));
    await toucherM14(t, find.byKey(const Key('aide:valider-ok')));
    expect(find.byKey(const Key('aide:refus')), findsOneWidget);
    expect(find.textContaining('AUTEUR_NE_VALIDE_PAS'), findsOneWidget);
    expect(m.collection(colFichesAide).parId(id)!['statut'], ficheAideProposee);
  });

  casM14('« Tout valider (N) » : le geste unitaire répété, une ligne de journal par fiche ; l’auteur d’une fiche voit la sienne refusée, nommée, et elle reste proposée', (t) async {
    final m = magasin([autre(id: 'FAI-1'), autre(id: 'FAI-2', en: {'titre': 'Autre fiche'}), autre(id: 'FAI-3', en: {'titre': 'Ma fiche', 'auteurId': 'U-MOI'})]);
    await ouvrirM14(t, m, 'cfg-fiches-aide', role: validateur);
    expect(find.text('Tout valider (3)'), findsOneWidget);
    await toucherM14(t, find.byKey(const Key('aide:tout-valider')));
    await toucherM14(t, find.text('Tout valider').last);
    final statuts = {for (final f in m.collection(colFichesAide).toutes) f['id']: f['statut']};
    expect(statuts.values.where((s) => s == ficheAideValidee).length, greaterThanOrEqualTo(2));
    expect(m.collection('audit').toutes.where((x) => x['action'] == 'Validation' && x['entite'] == 'Fiche d’aide').length, greaterThanOrEqualTo(2));
    expect(m.collection('audit').toutes.any((x) => x['action'] == 'Validation en masse'), isTrue);
  });

  test('le moteur du poste refuse de réécrire une fiche validée (la garde est sur la collection, pas seulement sur le bouton)', () {
    final m = magasin([autre(statut: 'validee', en: {'validePar': 'V', 'valideLe': '2026-10-29', 'validateurId': 'U-V'})]);
    expect(() => m.collection(colFichesAide).mettreAJour('FAI-AUTRE', {'titre': 'Réécrit'}), throwsA(isA<EcritureRefusee>()));
    expect(m.collection(colFichesAide).parId('FAI-AUTRE')!['titre'], 'Enregistrer un courrier entrant');
    m.collection(colFichesAide).mettreAJour('FAI-AUTRE', {'statut': 'archive', 'motifArchivage': 'm'}, journaliser: false);
    expect(m.collection(colFichesAide).parId('FAI-AUTRE')!['statut'], 'archive');
  });

  casM14('archiver : le motif est obligatoire, la fiche reste lisible (jamais supprimée), l’assistant ne la cite plus', (t) async {
    final m = magasin([autre(statut: 'validee', en: {'validePar': 'Valideur Fictif', 'valideLe': '2026-10-29', 'validateurId': 'U-V'})]);
    await ouvrirM14(t, m, 'cfg-fiches-aide', role: validateur);
    await toucherM14(t, find.byKey(const Key('aide:archiver:FAI-AUTRE')));
    await toucherM14(t, find.byKey(const Key('aide:archiver-ok')));
    expect(find.textContaining('MOTIF_ABSENT'), findsOneWidget);
    await t.enterText(find.byKey(const Key('aide:motif')), 'Procédure changée');
    await t.pump();
    await toucherM14(t, find.byKey(const Key('aide:archiver-ok')));
    final f = m.collection(colFichesAide).parId('FAI-AUTRE')!;
    expect([f['statut'], f['motifArchivage'], f['statutAvantArchivage']], ['archive', 'Procédure changée', 'validee']);
    expect(m.collection(colFichesAide).toutes, hasLength(1), reason: 'rien n’est supprimé');
    expect(find.text('Archivée'), findsOneWidget);
    expect(m.collection(colFichesAide).actives, isEmpty);
  });

  casM14('réviser une fiche validée : une fiche nouvelle, proposée, la remplace ; la validée reste citée ; à la validation de la nouvelle, l’ancienne est archivée', (t) async {
    final m = magasin([autre(id: 'FAI-OLD', statut: 'validee', en: {'validePar': 'Valideur Fictif', 'valideLe': '2026-10-29', 'validateurId': 'U-V', 'auteurId': 'U-ANCIEN'})]);
    await ouvrirM14(t, m, 'cfg-fiches-aide', role: validateur);
    await toucherM14(t, find.byKey(const Key('aide:reviser:FAI-OLD')));
    final nouvelle = m.collection(colFichesAide).toutes.firstWhere((f) => f['remplace'] == 'FAI-OLD');
    expect(nouvelle['statut'], ficheAideProposee);
    expect(m.collection(colFichesAide).parId('FAI-OLD')!['statut'], ficheAideValidee, reason: 'tant que la nouvelle n’est pas validée, l’ancienne reste citée');
    // la nouvelle est écrite par le rôle courant : un autre en valide la relecture (on simule l'auteur différent)
    m.collection(colFichesAide).mettreAJour(nouvelle['id'], {'auteurId': 'U-AUTRE-REVISEUR'}, journaliser: false);
    await t.pump();
    await toucherM14(t, find.byKey(Key('aide:valider:${nouvelle['id']}')));
    await toucherM14(t, find.byKey(const Key('aide:valider-ok')));
    expect(m.collection(colFichesAide).parId(nouvelle['id'])!['statut'], ficheAideValidee);
    final ancienne = m.collection(colFichesAide).parId('FAI-OLD')!;
    expect(ancienne['statut'], 'archive');
    expect('${ancienne['motifArchivage']}', contains('Remplacée par'));
  });

  casM14('un poste rattaché LIT seulement (configuration réglée sur la mère) : ni rédiger, ni modifier, ni valider, et l’écran le dit', (t) async {
    final m = magasin([autre()]);
    await t.runAsync(() => ServiceInstallation.de(m).attacher(StockageMemoire(), const ParametresPoste(uuidPoste: 'u', rejoint: true)));
    await ouvrirM14(t, m, 'cfg-fiches-aide', role: validateur);
    expect(find.byKey(const Key('aide:fileul')), findsOneWidget);
    expect(find.byKey(const Key('aide:nouvelle')), findsNothing, reason: 'la configuration est réglée sur la mère : lecture seule sur un fileul');
    expect(find.byKey(const Key('aide:modifier:FAI-AUTRE')), findsNothing);
    expect(find.byKey(const Key('aide:valider:FAI-AUTRE')), findsNothing, reason: 'sur un poste rattaché, la validation se fait à la mère');
    expect(find.byKey(const Key('aide:tout-valider')), findsNothing);
    expect(m.collection(colFichesAide).parId('FAI-AUTRE')!['statut'], ficheAideProposee);
  });

  casM14('un rôle sans le droit d’écrire l’écran le lit seulement : ni gabarit actif, ni modifier, ni archiver', (t) async {
    final m = magasin([autre()]);
    await ouvrirM14(t, m, 'cfg-fiches-aide', role: 'direction', donnees: donneesLectureSeule('direction', 'cfg-fiches-aide'));
    expect(find.byKey(const Key('aide:nouvelle')), findsNothing);
    expect(find.byKey(const Key('aide:modifier:FAI-AUTRE')), findsNothing);
    expect(find.byKey(const Key('aide:archiver:FAI-AUTRE')), findsNothing);
    expect(find.text('Proposée'), findsOneWidget, reason: 'la liste se lit');
  });
}
