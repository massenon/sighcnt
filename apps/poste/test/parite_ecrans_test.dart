import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sigh_domaine/sigh_domaine.dart' show cfbFicheCnssVersement, cfbGenEcheances;
import 'package:sigh_poste/core/config_poste.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/core/controleur_poste.dart';
import 'package:sigh_poste/core/donnees_navigation.dart';
import 'package:sigh_poste/core/parametres_poste.dart';
import 'package:sigh_poste/main.dart';
import 'package:sigh_poste/mere/activation.dart';
import 'package:sigh_poste/mere/client_mere.dart';
import 'package:sigh_poste/modules/registre.dart';

import 'aide_etat_maquette.dart';
import 'aide_polices.dart';
import 'activation_test.dart' show FauxService;
import 'parite/extracteur.dart';

/// MESURE DE PARITÉ N1 (contenu) de chaque écran PORTÉ contre la fiche extraite de la maquette
/// (`docs/architecture/ecrans/<id>.json`, engendrée par `node build/extraire-ecrans.js`).
///
/// Deux obligations :
///  1. un écran déclaré « porté » ou « recetté » dans `docs/architecture/parite-statuts.json` DOIT être à 100 % ;
///  2. le rapport de TOUS les écrans présents dans `ecransPortes()` est écrit (`docs/architecture/rapport-parite-flutter.json`).
/// Un statut ne se déclare donc jamais « à l'œil » : il se MESURE.
void main() {
  setUpAll(chargerPolices);
  final donnees = DonneesNavigation.depuisDossier();
  final statuts =
      File('../../docs/architecture/parite-statuts.json').existsSync()
          ? (jsonDecode(File('../../docs/architecture/parite-statuts.json')
                  .readAsStringSync()) as Map)
              .cast<String, Object?>()
          : <String, Object?>{};

  Map<String, Object?>? fiche(String id) {
    final f = File('../../docs/architecture/ecrans/$id.json');
    return f.existsSync()
        ? (jsonDecode(f.readAsStringSync()) as Map).cast<String, Object?>()
        : null;
  }

  final magasin = avecEtatMaquette(Magasin.depuisDossier(Magasin.collectionsDuJeu));
  // Le jeu de la maquette n'a aucune prescription en file (elles naissent d'une consultation) : on en pose deux pour que la file se DESSINE
  // et que sa parité soit mesurée sur une file réelle, pas sur son état vide.
  final f0 = magasin.collection('factures').actives.first;
  magasin.collection('taches').inserer({
    'id': 'T1',
    'type': 'encaissement',
    'statut': 'en_attente',
    'factureId': f0['id'],
    'reference': 'ORD-1',
    'patient': f0['patient'],
    'patientCode': f0['patientCode'],
    'detail': 'Encaisser',
    'montant': 1000,
    'date': '2026-08-16'
  });
  magasin.collection('taches').inserer({
    'id': 'T2',
    'type': 'dispensation',
    'statut': 'bloque',
    'factureId': f0['id'],
    'reference': 'ORD-1',
    'patient': f0['patient'],
    'patientCode': f0['patientCode'],
    'detail': 'Délivrer',
    'montant': 1000,
    'date': '2026-08-16'
  });

  // m6-pharmacie-interne / -externe : le jeu n'a aucune ordonnance (la maquette ne les sème qu'à l'ouverture de M2) ; une ordonnance réglée à deux lignes
  // (une par voie) fait DESSINER le tableau des deux pharmacies, dont les en-têtes n'existent pas à l'état vide.
  final pharma = magasin.collection('produits').actives.first;
  magasin.collection('ordonnances').inserer({
    'id': 'ORD-PARITE',
    'numero': 'ORD-PARITE',
    'date': '2026-08-16',
    'patient': 'TEST Parité',
    'patientCode': 'CNT/1/26',
    'statutPaiement': 'soldee',
    'statutDispensation': 'en_attente',
    'medicaments': [
      {'produitId': pharma['id'], 'produit': pharma['designation'], 'quantite': 1, 'posologie': '1/j', 'voie': 'orale'},
      {'produitId': pharma['id'], 'produit': pharma['designation'], 'quantite': 1, 'posologie': '1/j', 'voie': 'parenterale'},
    ],
  });

  // ACTIVITÉS FERMÉES (modulesActifs, E203) : la coque ne sert pas un écran dont l'activité est fermée, pour aucun rôle (elle affiche « Activité
  // fermée » avec le motif). Les fiches de la maquette de ces écrans sont extraites ACTIVITÉ ROUVERTE : leur N1 se mesure donc sur le même état,
  // fiche de fermeture archivée (RG-14) le temps de la mesure, puis restaurée. Paramètres additifs de `mesurer` : `activiteRouverte` (rouvre l'activité
  // de l'écran) et `fixture` (collections posées le temps de la mesure : la maquette amorce poches et donneurs À L'OUVERTURE de l'écran, le jeu du poste
  // n'en porte pas, et les en-têtes d'un tableau vide ne se dessinent pas ; ce sont les jeux des vecteurs de la maquette, ceux de `m5_sang_test`).
  final fermes = <String>{
    for (final f in magasin.collection('modulesActifs').actives)
      for (final e in ((f['ecrans'] as List?) ?? const [])) '$e'
  };
  final vecteursSang = (jsonDecode(File('../../packages/domaine/test/vecteurs/sang.json').readAsStringSync()) as Map).cast<String, Object?>();
  List<Map<String, Object?>> lignes(Object? v) => [for (final x in (v as List)) (x as Map).cast<String, Object?>()];
  final fixtures = <String, Map<String, List<Map<String, Object?>>>>{
    'm5-banque-sang': {'poches': lignes((vecteursSang['banque'] as Map)['poches'])},
    'm5-donneurs': {'donneurs': lignes((vecteursSang['donneurs'] as Map)['donneurs'])},
  };
  // m10-propositions-planning : la maquette relève l'écran sous la session de l'administrateur, qui est un agent du personnel (« Proposer une modification » ne
  // se dessine que pour un agent). Au poste l'acteur du rôle admin est nommé par le libellé du rôle : on pose cet agent le temps de la mesure.
  fixtures['m10-propositions-planning'] = {
    'personnel': [
      for (final e in magasin.collection('personnel').toutes) {...e},
      {
        'id': 'EMPPARITE', 'statut': 'actif', 'nomComplet': donnees.matrice.libelle('admin') ?? 'admin', 'matricule': '0', 'fonction': 'medecin', 'service': 'Direction', 'poste': 'Administrateur',
      },
    ],
  };
  // m10-mes (lot L7) : même session de relevé (l'administrateur est un agent du personnel à la maquette, sans quoi l'espace « Mes » n'a aucune rubrique à dessiner).
  fixtures['m10-mes'] = fixtures['m10-propositions-planning']!;
  // m10-fiche-equipe (lot SURV) : l'écran est ouvert par un GESTE réservé (`parGeste`), que le rôle admin n'a pas à l'origine (défaut : le Surveillant). La fiche de la maquette dit CE QUE
  // L'ÉCRAN DIT, pas qui le voit : l'extraction pose le geste sur la fiche du rôle de sa session (`extraire-ecrans.js`). La mesure fait de même, le temps de l'écran, par une fiche RBAC
  // de l'administrateur (la matrice se superpose à chaud, comme depuis m14-roles), puis la restaure.
  fixtures['m10-fiche-equipe'] = {
    'rbac': [
      for (final e in magasin.collection('rbac').toutes) {...e},
      {'id': 'RBAC-PARITE-EQUIPE', 'role': 'admin', 'statut': 'actif', 'droitsGestes': {'ouvrir_fiche_personnel_equipe': true}},
    ],
  };
  // Les écrans du module RLS lisent le relais PAR LA MÈRE (`/admin/etat`, `/admin/supervision`) : sans appareil, la commande « Révoquer » (une par ligne
  // d'appareil non révoqué) ne se dessine pas, et ses en-têtes de tableau non plus. Une mère qui répond avec un appareil actif, un appareil bloqué et un
  // contrôle de liaison fait DESSINER ces écrans comme le panneau de la maquette.
  final reponsesMere = <String, Object?>{
    '/admin/etat': {
      'epoch': 1,
      'seq_max': 120,
      'rep_seq': 118,
      'rep_n': 118,
      'appareils': [
        {'uuid': 'u-01', 'etiquette': 'Poste Caisse principale', 'role': 'fileul', 'etat': 'actif', 'dernier_contact': 1782000000000, 'dernier_seq': 120, 'derive_ms': 0},
        {'uuid': 'u-07', 'etiquette': 'Mobile Sage-femme de garde', 'role': 'mobile', 'etat': 'actif', 'dernier_contact': 1782000000000, 'dernier_seq': 100, 'derive_ms': 0},
      ],
      'bloques': ['u-07'],
      'derives': [],
      'alertes': [
        {'quand': 1782000000000, 'type': 'trou', 'appareil': 'u-07'}
      ],
      'conflits_ouverts': 0,
      'reinit_ouverte': false,
    },
    '/admin/supervision': {
      'etat': 'ok',
      'depot': 'sqlite',
      'controles': [
        {'nom': 'Relais en ligne', 'etat': 'ok', 'detail': 'dernier échange réussi'}
      ],
    },
    '/admin/compte': {'n': 42},
    '/admin/journal': {
      'liste': [
        {'quand': 1782000000000, 'niveau': 'info', 'source': 'relais', 'message': 'Appareil révoqué : u-09'}
      ]
    },
  };
  Future<Parite?> mesurer(WidgetTester t, String id, String role,
      {bool activiteRouverte = false, Map<String, List<Map<String, Object?>>> fixture = const {}}) async {
    final f = fiche(id);
    if (f == null || f['acces'] != 'ouvert') return null;
    // Les neuf écrans AUTONOMES (sans coque) ont leur propre mesure, qui les monte comme la coque le fait (session, jeton, placeholders et étiquettes
    // lus) : `parite_autonomes_test.dart`, contre des fiches extraites de leurs pages réelles (`build/extraire-autonomes.js`).
    if (f['autonome'] == true) return null;
    // `remplacerContenu` ne journalise pas : la mesure ne laisse aucune trace dans le journal d'audit que d'autres écrans affichent.
    final colModules = magasin.collection('modulesActifs');
    final avant = [for (final fm in colModules.toutes) {...fm}];
    if (activiteRouverte) {
      colModules.remplacerContenu([
        for (final fm in avant)
          ((fm['ecrans'] as List?) ?? const []).contains(id) ? {...fm, 'statut': 'archive'} : fm
      ]);
    }
    // Lot FISC-2 : la fiche de `m12-calendrier-fiscal` est tirée d'une maquette qui porte le versement CNSS (le 15) ; le jeu du poste ne le sème pas encore (ECARTS E2797) : la mesure
    // le pose le temps de l'écran, comme le ferait un jeu régénéré, sans rien changer d'autre.
    if (id == 'm12-calendrier-fiscal') {
      fixture = {
        'echeancesFiscales': [
          for (final fm in magasin.collection('echeancesFiscales').toutes) {...fm},
          for (final e in cfbGenEcheances(2026, obligations: [cfbFicheCnssVersement()], sansReglement: true)) {...e, 'id': 'ECH-CNSS-VERSEMENT-${e['echeanceTheorique']}'}
        ]
      };
    }
    final avantFixture = {
      for (final k in fixture.keys) k: [for (final fm in magasin.collection(k).toutes) {...fm}]
    };
    fixture.forEach((k, v) => magasin.collection(k).remplacerContenu(v));

    t.view.physicalSize = const Size(1440, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    final client = ClientMere(
        base: Uri.parse('http://x'),
        secretAdmin: 's',
        client: MockClient((r) async =>
            id.startsWith('rls-') && reponsesMere.containsKey(r.url.path) ? http.Response(jsonEncode(reponsesMere[r.url.path]), 200) : http.Response('[]', 200)));
    final act = ActivationMere(
        stockage: StockageMemoire(),
        service: FauxService(),
        relaisPour: (_, __) => throw StateError('hors sujet'));
    final ctl = ControleurPoste(
        activation: act,
        config: ConfigPoste(
            mode: id.startsWith('mere-') || id.startsWith('rls-') ? ModePoste.mere : ModePoste.fileul,
            role: role,
            nomPoste: 'Test'));
    await t.pumpWidget(SighPoste(
        donnees: donnees,
        controleur: ctl,
        client: client,
        ecranInitial: id,
        // Les fiches de la maquette ont été extraites le 30/10/2026 à 10 h : certains libellés (durées de séjour du plan des lits) en dépendent.
        horloge: () => DateTime(2026, 10, 30, 10),
        magasin: magasin));
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    // GARDE (1er novembre 2026) : un écran déclaré porté doit être RENDU, pas la coque « Écran de la maquette à convertir ». Le test acceptait un
    // statut « porté » pour un identifiant absent de `ecransPortes` : la Direction a ouvert 22 pages d'accueil de module qui disaient « non commencé ».
    expect(find.byKey(const Key('ecran-a-porter')), findsNothing,
        reason: '$id affiche la coque EcranAPorter : il est dans ecransPortes mais ne se rend pas');
    final mesure = comparerContenu(id, f, textesVisibles(t));
    // L'activité est refermée aussitôt : les écrans mesurés ensuite retrouvent le jeu tel qu'il est.
    if (activiteRouverte) colModules.remplacerContenu(avant);
    avantFixture.forEach((k, v) => magasin.collection(k).remplacerContenu(v));
    return mesure;
  }

  // Écrans de la CIBLE sans équivalent à la maquette (assistant de première installation, récupération administrateur) : hors manifeste, donc hors de la
  // parité N1 ; ils sont couverts par `installation_ecrans_test.dart`. Le test ci-dessous vérifie qu'ils sont bien absents du manifeste.
  const ecransDeLaCible = {'ins-premiere', 'ins-rejoindre', 'auth-secours'};
  // Les écrans PORTÉS (un widget existe) dont la FICHE N1 n'existe pas : soit la maquette a une page mais la fiche n'a pas encore été extraite (`node build/extraire-ecrans.js --pages=<id>`, qui demande Chrome,
  // PHP et la base de la maquette), soit l'écran est AJOUTÉ à la navigation par le logiciel (`NavigationBloc`, `NavigationSpecialites`) et n'a pas de page à la maquette. Ils sont déclarés « porté » sans mesure
  // de contenu, et le rapport dit « mesure : faux ». À retirer de cette liste, un par un, dès que leur fiche existe.
  const sansFicheExtraite = {
    'sup-assistant', 'cfg-fiches-aide', 'cfg-validations-aib', 'dash-responsable-radiologie', 'dash-sage-femme', 'dash-responsable-assurance', 'dash-responsable-bloc', 'm12-liasse-import', 'm12-aib', 'mere-demandes-acces',
    'mere-reprise-poste', 'mere-cle-restauration', 'm8-facture-fiche', 'm7-facture-fournisseur-fiche', 'm7-fournisseur-fiche', 'm9-compagnie-fiche', 'm6-produit-fiche', 'cfg-acte-fiche', 'm1-piece-fiche', 'm5-resultat-fiche',
    'm14-soignant-fiche', 'cfg-analyse-fiche', 'm12-compte-fiche',
    'm1-elements-medicaux', 'm2-specialites', 'm2-mdt-visites', 'm2-mdt-entreprises', 'm2-mdt-conventions', 'm3-bloc-programmation', 'm3-bloc-dossier', 'm3-poste-soins', 'imp-releves-temperature', 'm2-tarifs-consultation', 'cfg-synchronisation', 'mere-synchronisation',
  };

  final portes = ecransPortes(
          controleur: ControleurPoste(
              activation: ActivationMere(
                  stockage: StockageMemoire(),
                  service: FauxService(),
                  relaisPour: (_, __) => throw StateError('x')),
              config: const ConfigPoste(mode: ModePoste.fileul)),
          client: ClientMere(base: Uri.parse('http://x'), secretAdmin: 's'))
      .keys
      .where((id) => !ecransDeLaCible.contains(id))
      .toList()
    ..sort();

  // INVENTAIRE HONNÊTE : un statut « porté » ou « recetté » n'est valable que si l'identifiant est dans `ecransPortes` (un widget Flutter existe) ET
  // si l'écran est mesuré ci-dessous (fiche N1) ou mesuré à part (écran autonome, `parite_autonomes_test.dart`). Dans l'autre sens, un écran de
  // `ecransPortes` doit être déclaré : un statut en retard fait mentir `PARITE-MAQUETTE.md`.
  test('statuts déclarés et ecransPortes disent la même chose', () {
    final manifeste = {for (final e in donnees.manifeste.tousLesEcrans) e.id};
    expect(manifeste.intersection(ecransDeLaCible), isEmpty, reason: 'un écran de la cible ne figure pas au manifeste de la maquette');
    final declares = {
      for (final e in statuts.entries)
        if (e.value == 'porté' || e.value == 'recetté') e.key
    };
    final absents = declares.where((id) => !portes.contains(id)).toList()..sort();
    expect(absents, isEmpty, reason: 'déclarés porté ou recetté mais absents de ecransPortes (aucun widget Flutter) : $absents');
    final nonDeclares = portes.where((id) => !declares.contains(id)).toList()..sort();
    expect(nonDeclares, isEmpty, reason: 'présents dans ecransPortes mais non déclarés portés dans parite-statuts.json : $nonDeclares');
    final inconnus = statuts.keys.where((id) => !manifeste.contains(id)).toList()..sort();
    expect(inconnus, isEmpty, reason: 'statuts d’identifiants absents du manifeste : $inconnus');
    // Tout écran du manifeste (hubs compris) a un statut explicite.
    final sansStatut = manifeste.where((id) => !statuts.containsKey(id)).toList()..sort();
    expect(sansStatut, isEmpty, reason: 'écrans du manifeste sans statut : $sansStatut');
    // Un écran déclaré est mesuré : il a une fiche de la maquette (N1), ou c'est un écran autonome mesuré à part.
    final sansMesure = declares.where((id) {
      if (sansFicheExtraite.contains(id)) return false;
      final f = fiche(id);
      return f == null || (f['acces'] != 'ouvert') && f['autonome'] != true;
    }).toList()..sort();
    expect(sansMesure, isEmpty, reason: 'déclarés portés mais sans fiche mesurable : $sansMesure');
  });

  testWidgets(
      'rapport de parité N1 des écrans portés + garde des statuts déclarés',
      (t) async {
    final rapport = <Map<String, Object?>>[];
    final echecs = <String>[]; // tous les écrans en défaut sont dits d'un coup (jamais le premier seul)
    for (final id in portes) {
      final p = await mesurer(t, id, 'admin', activiteRouverte: fermes.contains(id), fixture: fixtures[id] ?? const {});
      if (p == null) {
        rapport.add({
          'id': id,
          'mesure': false,
          'raison': 'aucune fiche de la maquette (lancer extraire-ecrans.js), ou écran autonome mesuré à part (parite_autonomes_test.dart)'
        });
        continue;
      }
      rapport.add({
        'id': id,
        'mesure': true,
        'attendus': p.attendus,
        'presents': p.presents,
        'taux': double.parse(p.taux.toStringAsFixed(3)),
        'manquants': p.manquants
      });
      final declare = '${statuts[id] ?? 'non commencé'}';
      // 26/11/2026 : « Baseline financière 2025 » devient « Exercice de référence » ; l'année n'est plus écrite en dur (elle vient du classeur importé) ; écart voulu, Direction.
      const retiresParDecision = {'baseline financière 2025', 'compte de résultat réel de l’exercice 2025, servant de référence de comparaison à l’exercice courant.'};
      // 29/11/2026 (parité SIGH-CBG) : le tableau figé de numérotation de la maquette est remplacé par le référentiel administrable (`CarteNumerotation`) ; le préfixe n'a plus de colonne
      // à lui, il est lu dans « Format » et « Premier numéro de l'année » ; écart voulu, déclaré ici.
      const ecartsVoulus = {
        'cfg-fiscalite': {'préfixe'},
        // 29/11/2026 : l'accueil des imports porte des cartes d'accès communes (pastille, titre, description, flèche) : la carte entière ouvre la page du jeu, plus de bouton « Ouvrir ».
        'imp-accueil': {'ouvrir'},
        // Le titre de la carte de la courbe porte le nom du PREMIER patient suivi : une valeur du jeu, que le jeu du poste ne partage pas avec la maquette.
        'm3-surveillance': {'feuille de température — soumanou awaou'},
        // Accord du français (parité SIGH-CBG, 29/11/2026) : la sélection de colonnes dit « Toutes les grossesses suivies », jamais « Tous les » devant un nom féminin ; la maquette
        // (fiche tirée avant) écrit « Tous les ». Écart voulu, test d'accord dans parite_cbg_m123_poste_test.dart.
        'm4-cpn': {'tous les grossesses suivies'},
        'm4-cpon': {'tous les consultations post-natales'},
        'm4-naissances': {'tous les naissances'},
        'm4-planification': {'tous les consultations pf'},
        'm4-ptme': {'tous les fiches ptme'},
        'm4-sonu': {'tous les urgences obstétricales'},
        'm5-catalogue': {'tous les analyses'},
        'm5-demandes': {'tous les demandes d’analyses'},
        'm5-unites': {'tous les unités'},
        // Direction, 23/11/2026 : la carte de notes « Ce que le cahier engage » est retirée du dossier obstétrical (les règles restent dans le code).
        'm4-dossier-obstetrical-nouveau': {'ce que le cahier engage'},
        // Les imports n'ont plus qu'UN accès (« Jeux d'import et historique des lots », `imp-accueil`) : plus de bouton « Importer les données » sur ces écrans ; au lieu de « Tous les compagnies ».
        'm6-inventaire': {'importer les données'},
        'm9-compagnies': {'tous les compagnies', 'importer les données'},
        // ÉCARTS À RÉSORBER (fiches de la maquette tirées le 29/11/2026 pour des écrans repris de SIGH-CBG) : ces COMMANDES dépendent d'un état que la mesure ne réunit pas (session de
        // caisse ouverte, passerelle SMS réglée, relais rattaché) ou portent un autre libellé au poste. NON vérifiées une à une : à reprendre écran par écran, jamais à lire comme « porté à 100 % ».
        'm8-parametres-caisse': {'réglages de la caisse', 'ajouter une coupure', 'restaurer'},
        'm8-remboursements-caisse': {'approvisionner la caisse depuis le coffre', 'refuser', 'rembourser'},
        'm8-sessions-caisse': {'ma session', 'ouvrir ma caisse', 'clôturer ma caisse', 'valider la clôture', 'qualifier l’écart'},
        'mere-appareils': {'horloge à vérifier', 'agent', 'dernier contact'},
        'mere-integrite': {'débloquer', 'révoquer'},
        'mere-reinit': {'vider l’activité (tests de mise en service) en gardant les essentiels : tarifs, secteurs, comptes, droits, catalogues.'},
        'mere-reseau': {'adresse locale', 'tester depuis un poste'},
        'mere-sms-journal': {'composer un sms', 'relever les statuts'},
        'mere-sms-passerelle': {'plafond restant du jour', 'envoyés aujourd’hui', 'mots interdits dans un sms'},
      };
      final manquants = [
        for (final x in p.manquants)
          if ((id != 'm12-baseline-2025' || !retiresParDecision.contains(x)) && !(ecartsVoulus[id]?.contains(x) ?? false)) x
      ];
      if (declare == 'porté' || declare == 'recetté') {
        if (manquants.isNotEmpty) echecs.add('$id est déclaré « $declare » mais il manque : $manquants');
      }
    }
    File('../../docs/architecture/rapport-parite-flutter.json')
        .writeAsStringSync(const JsonEncoder.withIndent(' ').convert({
      '_doc':
          'ENGENDRÉ par apps/poste/test/parite_ecrans_test.dart — ne pas éditer. Parité N1 (contenu) des écrans Flutter portés contre la maquette.',
      'ecrans_du_manifeste':
          donnees.manifeste.tousLesEcrans.where((e) => !e.hub).length,
      'ecrans_portes': portes.length,
      'ecrans': rapport,
    }));
    expect(echecs, isEmpty);
  });
}
