import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sigh_poste/core/config_poste.dart';
import 'package:sigh_poste/core/controleur_poste.dart';
import 'package:sigh_poste/core/donnees_navigation.dart';
import 'package:sigh_poste/core/parametres_poste.dart';
import 'package:sigh_poste/main.dart';
import 'package:sigh_poste/mere/activation.dart';
import 'package:sigh_poste/mere/client_mere.dart';
import 'package:sigh_poste/sync/etat_sync.dart';

import 'activation_test.dart' show FauxService;

/// Relais simulé qui applique la règle du vrai : une seule mère.
RelaisMere relaisUnique(List<String> journal, {String? dejaActive}) =>
    RelaisMereHttp(
      base: Uri.parse('https://relais.test'),
      secretMere: 's3cret',
      client: MockClient((req) async {
        journal.add('${req.method} ${req.url.path} ${req.headers['x-mere']}');
        if (dejaActive != null && req.url.path == '/mere/activer') {
          return http.Response(
              '{"code":"mere_deja_active","motif":"Une mère est déjà active : « $dejaActive »."}',
              409);
        }
        return http.Response('{"ok":true}', 200);
      }),
    );

final donnees = DonneesNavigation.depuisDossier();

ControleurPoste controleur(
    {String? dejaActive, List<String>? journal, FauxService? service}) {
  final j = journal ?? <String>[];
  final act = ActivationMere(
      stockage: StockageMemoire(),
      service: service ?? FauxService(),
      relaisPour: (_, __) => relaisUnique(j, dejaActive: dejaActive));
  return ControleurPoste(
      activation: act,
      config: const ConfigPoste(mode: ModePoste.fileul, role: 'admin'));
}

Future<void> monter(WidgetTester t, ControleurPoste c, {SourceEtatSync? etatSync, Size taille = const Size(1800, 1400)}) async {
  t.view.physicalSize = taille;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  await t.pumpWidget(SighPoste(
      donnees: donnees,
      controleur: c,
      etatSync: etatSync,
      client: ClientMere(base: Uri.parse('http://x'), secretAdmin: 's')));
  await t.pump();
}

/// « Système » → « Ce poste (mode fileul / mère) » : le geste de l'agent dans le ruban.
Future<void> ouvrirPoste(WidgetTester t) async {
  await t.tap(find.byKey(const Key('domaine-Système')));
  await t.pump();
  await t.tap(find.byKey(const Key('pastille-cfg-poste')));
  await t.pumpAndSettle();
}

Future<void> remplir(WidgetTester t) async {
  await t.enterText(find.byKey(const Key('relais')), 'https://relais.test');
  await t.enterText(find.byKey(const Key('secret')), 's3cret');
  await t.enterText(find.byKey(const Key('cle')), 'CLE-DE-CLINIQUE-0123456789');
}

void main() {
  testWidgets(
      'un poste FILEUL activé devient MÈRE sans recompiler : les modules « Poste mère » apparaissent',
      (t) async {
    final c = controleur();
    await monter(t, c);
    expect(find.byKey(const Key('domaine-Poste mère')), findsNothing);
    await ouvrirPoste(t);
    expect(find.text('Ce poste est un poste fileul'), findsOneWidget);
    await remplir(t);
    await t.tap(find.byKey(const Key('activer')));
    await t.pumpAndSettle();
    expect(find.text('SIGH — poste mère'), findsOneWidget);
    expect(find.byKey(const Key('domaine-Poste mère')), findsOneWidget);
    expect(find.byKey(const Key('domaine-Soins')), findsOneWidget,
        reason: 'la mère garde les domaines du fileul');
  });

  testWidgets(
      'une mère déjà active : le refus du relais s\'affiche TEL QUEL, le poste reste fileul',
      (t) async {
    final c = controleur(dejaActive: 'Serveur DAF');
    await monter(t, c);
    await ouvrirPoste(t);
    await remplir(t);
    await t.tap(find.byKey(const Key('activer')));
    await t.pumpAndSettle();
    expect(find.textContaining('Serveur DAF'), findsOneWidget);
    expect(find.text('SIGH — Gestion hospitalière'), findsOneWidget);
    expect(find.byKey(const Key('domaine-Poste mère')), findsNothing);
    expect(find.byKey(const Key('remplacer')), findsOneWidget,
        reason: 'la reprise explicite n\'est proposée qu\'après ce refus');
  });

  testWidgets('la reprise explicite n\'est PAS proposée d\'emblée', (t) async {
    await monter(t, controleur());
    await ouvrirPoste(t);
    expect(find.byKey(const Key('remplacer')), findsNothing);
  });

  testWidgets(
      'une clé de clinique trop courte est refusée en la nommant, sans appeler le relais',
      (t) async {
    final journal = <String>[];
    await monter(t, controleur(journal: journal));
    await ouvrirPoste(t);
    await t.enterText(find.byKey(const Key('relais')), 'https://relais.test');
    await t.enterText(find.byKey(const Key('secret')), 's3cret');
    await t.enterText(find.byKey(const Key('cle')), 'courte');
    await t.tap(find.byKey(const Key('activer')));
    await t.pumpAndSettle();
    expect(
        find.textContaining('clé de clinique est obligatoire'), findsOneWidget);
    expect(journal, isEmpty);
  });

  testWidgets(
      'désactivation : le poste redevient fileul et les modules de la mère disparaissent',
      (t) async {
    final c = controleur();
    await monter(t, c);
    await ouvrirPoste(t);
    await remplir(t);
    await t.tap(find.byKey(const Key('activer')));
    await t.pumpAndSettle();
    await ouvrirPoste(t);
    await t.enterText(find.byKey(const Key('secret')), 's3cret');
    await t.tap(find.byKey(const Key('desactiver')));
    await t.pumpAndSettle();
    expect(find.text('SIGH — Gestion hospitalière'), findsOneWidget);
    expect(find.byKey(const Key('domaine-Poste mère')), findsNothing);
  });

  testWidgets(
      'un agent sans droit d\'administrer (caissier) ne voit pas « Ce poste »',
      (t) async {
    final act = ActivationMere(
        stockage: StockageMemoire(),
        service: FauxService(),
        relaisPour: (_, __) => relaisUnique([]));
    final c = ControleurPoste(
        activation: act,
        config: const ConfigPoste(mode: ModePoste.fileul, role: 'caissier'));
    await monter(t, c);
    expect(find.byKey(const Key('domaine-Système')), findsNothing,
        reason: 'le caissier n\'a pas « Ce poste »');
    expect(find.byKey(const Key('domaine-Financier')), findsOneWidget);
  });

  // Lot R45 (reprise sighcbg) : « Ce poste » en DEUX blocs, l'activation et la santé de la synchronisation.
  group('deux blocs : activation et santé de la synchronisation (R45)', () {
    final depuis = DateTime.now().subtract(const Duration(minutes: 42));

    testWidgets('large : les deux blocs côte à côte, l\'activation à gauche', (t) async {
      await monter(t, controleur());
      await ouvrirPoste(t);
      final f = find.byKey(const Key('reglages:bloc-formulaire'));
      final s = find.byKey(const Key('reglages:bloc-sante'));
      expect(f, findsOneWidget);
      expect(s, findsOneWidget);
      expect(t.getTopLeft(s).dx, greaterThan(t.getTopRight(f).dx - 1), reason: 'la santé est à droite de l\'activation');
      expect(t.getTopLeft(s).dy, t.getTopLeft(f).dy, reason: 'mêmes hauteurs de départ');
      expect(find.descendant(of: f, matching: find.byKey(const Key('activer'))), findsOneWidget, reason: 'le formulaire est DANS le bloc d\'activation');
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('étroit : les deux blocs s\'empilent, le formulaire d\'abord', (t) async {
      await monter(t, controleur());
      await ouvrirPoste(t);
      // La fenêtre se resserre sous 1024 px de contenu : les blocs s'empilent (le ruban n'est pas le sujet, on ouvre l'écran d'abord).
      t.view.physicalSize = const Size(1000, 1600);
      await t.pump(const Duration(milliseconds: 300));
      t.takeException(); // la barre du haut de la coque déborde sous 1100 px (sans lien avec l'écran)
      final f = find.byKey(const Key('reglages:bloc-formulaire'));
      final s = find.byKey(const Key('reglages:bloc-sante'));
      expect(t.getTopLeft(s).dy, greaterThan(t.getBottomLeft(f).dy - 1), reason: 'la santé est sous l\'activation');
      expect(t.getTopLeft(s).dx, t.getTopLeft(f).dx);
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('la santé se lit sur la MÊME source que la pastille : liaison, depuis, file d\'attente, refus à traiter', (t) async {
      final source = ValueNotifier(EtatSync(niveau: NiveauSync.horsLigne, enAttente: 3, depuis: depuis));
      await monter(t, controleur(), etatSync: source);
      await ouvrirPoste(t);
      final s = find.byKey(const Key('reglages:bloc-sante'));
      expect(find.descendant(of: s, matching: find.text('Hors ligne')), findsOneWidget);
      expect(find.descendant(of: s, matching: find.text('3')), findsOneWidget, reason: 'opérations en attente d\'envoi');
      expect(find.descendant(of: s, matching: find.text('Depuis')), findsOneWidget);
      // un changement de la source se voit sans rouvrir l'écran
      source.value = const EtatSync(niveau: NiveauSync.synchronise);
      await t.pump();
      expect(find.descendant(of: s, matching: find.text('Synchronisé')), findsOneWidget);
      expect(find.descendant(of: s, matching: find.text('Depuis')), findsNothing, reason: 'rien de « depuis » quand tout est synchronisé');
      source.value = const EtatSync(niveau: NiveauSync.synchronise, aTraiter: 2);
      await t.pump();
      expect(find.descendant(of: s, matching: find.text('2')), findsOneWidget, reason: 'refus à traiter');
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('fileul : aucune activation déclarée, la règle « une seule mère par clinique » est rappelée', (t) async {
      await monter(t, controleur());
      await ouvrirPoste(t);
      final s = find.byKey(const Key('reglages:bloc-sante'));
      expect(find.descendant(of: s, matching: find.byKey(const Key('reglages:sans-activation'))), findsOneWidget);
      expect(find.descendant(of: s, matching: find.text('Une seule mère par clinique : le relais refuse une seconde déclaration en nommant la première.')), findsOneWidget);
      expect(find.descendant(of: s, matching: find.text('Relais déclaré')), findsNothing);
      await t.pump(const Duration(seconds: 10));
    });

    testWidgets('mère après activation : « active depuis », relais déclaré et nom du poste sont lus', (t) async {
      final c = controleur();
      await monter(t, c);
      await ouvrirPoste(t);
      await remplir(t);
      await t.ensureVisible(find.byKey(const Key('activer')));
      await t.tap(find.byKey(const Key('activer')));
      await t.pumpAndSettle();
      if (find.byKey(const Key('reglages:bloc-sante')).evaluate().isEmpty) await ouvrirPoste(t);
      final s = find.byKey(const Key('reglages:bloc-sante'));
      expect(find.descendant(of: s, matching: find.text('Active depuis')), findsOneWidget);
      expect(find.descendant(of: s, matching: find.text('https://relais.test')), findsOneWidget);
      expect(find.descendant(of: s, matching: find.text('Serveur de la clinique')), findsOneWidget);
      expect(c.relais, 'https://relais.test');
      await t.pump(const Duration(seconds: 10));
    });
  });

  testWidgets(
      'les secrets de l\'activation de la mère (secret, clé de clinique) sont masqués et ont chacun leur œil',
      (t) async {
    await monter(t, controleur());
    await ouvrirPoste(t);
    for (final k in ['secret', 'cle']) {
      bool masque() => t.widget<TextField>(find.byKey(Key(k))).obscureText;
      expect(masque(), isTrue, reason: k);
      expect(find.byKey(Key('$k:oeil')), findsOneWidget, reason: k);
      await t.ensureVisible(find.byKey(Key('$k:oeil')));
      await t.tap(find.byKey(Key('$k:oeil')));
      await t.pump();
      expect(masque(), isFalse, reason: k);
    }
    expect(find.byKey(const Key('relais:oeil')), findsNothing);
    expect(find.byKey(const Key('nom:oeil')), findsNothing);
  });
}
