import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart' show AccParametresHachage;
import 'package:sigh_poste/core/config_poste.dart';
import 'package:sigh_poste/core/donnees_navigation.dart';
import 'package:sigh_poste/core/identifiants.dart';
import 'package:sigh_poste/core/parametres_poste.dart';
import 'package:sigh_poste/core/service_installation.dart';
import 'package:sigh_poste/donnees/magasin.dart';
import 'package:sigh_poste/kit/kit.dart';
import 'package:sigh_poste/main.dart';
import 'package:sigh_poste/modules/auth/acc_session.dart';
import 'package:sigh_poste/shell/coque.dart';

import 'aide_polices.dart';

/// CAPTURES DES MANUELS (docs/manuels/src/.../captures) : ouvre les écrans du poste de CNT sur le jeu de démonstration livré (anonymisé) et écrit, pour
/// chacun, un PNG et un JSON de repères (rectangles des boutons, des clés, des onglets) qui servent à placer les flèches.
/// Sur demande seulement : `SIGH_CAPTURES=/chemin flutter test test/capture_manuel_test.dart`.
/// Filtres facultatifs : `SIGH_ECRANS=id1,id2` (ou préfixes `m5-`), `SIGH_ROLE=admin`, `SIGH_INSTALLATION=non` (sans les écrans d'installation).
/// HONNÊTETÉ : ce sont les captures d'un POSTE DE DÉMONSTRATION. La mère n'y tourne pas ; ses lectures sont celles d'un poste sans mère démarrée.
final String? _sortie = Platform.environment['SIGH_CAPTURES'];
final String _role = Platform.environment['SIGH_ROLE'] ?? 'admin';
final _donnees = DonneesNavigation.depuisDossier();
final _le = DateTime(2026, 11, 26, 10);
const _taille = Size(1440, 900);
Size _tailleCourante = _taille;
const _secretDemo = 'Demonstration#Natitingou26';

typedef Geste = Future<void> Function(WidgetTester t);

/// Les noms et prénoms du personnel et des patients sont remplacés PARTOUT par « AGENTnn Démo » / « PATIENTnn Démo » avant le rendu. Rend la liste des noms
/// réels (la garde échoue si l'un d'eux reste à l'écran).
List<String> anonymiser(Magasin m, List<String> collections) {
  final remplacements = <String, String>{};
  final reels = <String>[];
  void voir(String prefixe, Iterable<Map<String, Object?>> fiches) {
    var i = 0;
    for (final p in fiches) {
      i++;
      final nom = '${p['nom'] ?? ''}', prenom = '${p['prenom'] ?? ''}';
      final n = '$prefixe${i.toString().padLeft(2, '0')}';
      if ('${p['nomComplet'] ?? ''}'.isNotEmpty) remplacements['${p['nomComplet']}'] = '$n Démo';
      if (nom.isNotEmpty && prenom.isNotEmpty) {
        remplacements['$prenom $nom'] = 'Démo $n';
        remplacements['$nom $prenom'] = '$n Démo';
      }
      if (prenom.length >= 4) {
        remplacements[prenom] = 'Démo';
        reels.add(prenom);
      }
      if (nom.length >= 4) {
        remplacements[nom] = n;
        reels.add(nom);
      }
    }
  }

  voir('AGENT', m.collection('personnel').toutes);
  voir('PATIENT', m.collection('patients').toutes);
  final cles = remplacements.keys.toList()..sort((a, b) => b.length.compareTo(a.length));
  // Une seule passe (expression régulière à alternatives, clés longues d'abord) : des milliers de remplacements successifs sur le jeu entier prenaient une minute par écran.
  final motif = cles.isEmpty ? null : RegExp(cles.map(RegExp.escape).join('|'));
  String neutre(String s) => motif == null ? s : s.replaceAllMapped(motif, (m) => remplacements[m[0]!]!);

  for (final nom in collections) {
    final c = m.collection(nom);
    if (c.toutes.isEmpty) continue;
    final avant = jsonEncode(c.toutes);
    final apres = neutre(avant);
    if (apres != avant) c.remplacerContenu([for (final f in (jsonDecode(apres) as List)) (f as Map).cast<String, Object?>()]);
  }
  return reels;
}

Future<void> _pomper(WidgetTester t, [int n = 4]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 120));
  }
}

Geste toucherCle(String cle) => (t) async {
      final f = find.byKey(Key(cle));
      if (f.evaluate().isEmpty) return;
      await t.ensureVisible(f.first);
      await t.pump();
      await t.tap(f.first, warnIfMissed: false);
      await _pomper(t, 6);
    };

Geste toucherBouton(String libelle) => (t) async {
      final f = find.widgetWithText(BoutonSigh, libelle);
      if (f.evaluate().isEmpty) return;
      await t.ensureVisible(f.first);
      await t.pump();
      await t.tap(f.first, warnIfMissed: false);
      await _pomper(t, 6);
    };

Geste saisir(String cle, String texte) => (t) async {
      final f = find.byKey(Key(cle));
      if (f.evaluate().isEmpty) return;
      await t.enterText(f.first, texte);
      await _pomper(t, 2);
    };

Geste attendre([int n = 8]) => (t) async {
      for (var i = 0; i < n; i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await t.pump(const Duration(milliseconds: 50));
      }
      await _pomper(t, 4);
    };

List<_Cap> _captures() {
  final filtre = (Platform.environment['SIGH_ECRANS'] ?? '').split(',').where((s) => s.isNotEmpty).toList();
  bool retenu(String id) => filtre.isEmpty || filtre.any((f) => id == f || (f.endsWith('-') && id.startsWith(f)));
  final liste = <_Cap>[];
  if (Platform.environment['SIGH_INSTALLATION'] != 'non') {
    liste.addAll([
      const _Cap('ins-01-accueil', null, role: 'admin', mode: ModePoste.fileul, posteNeuf: true),
      _Cap('ins-02-premier-compte', null, role: 'admin', mode: ModePoste.fileul, posteNeuf: true, gestes: [toucherCle('ins:premiere')]),
      _Cap('ins-03-premier-compte-rempli', null, role: 'admin', mode: ModePoste.fileul, posteNeuf: true, gestes: [
        toucherCle('ins:premiere'),
        saisir('ins:nom', 'ADMINISTRATEUR Démonstration'),
        saisir('ins:identifiant', 'admin.demo'),
        saisir('ins:motdepasse', _secretDemo),
        saisir('ins:confirmation', _secretDemo),
      ]),
      _Cap('ins-04-code-secours', null, role: 'admin', mode: ModePoste.fileul, posteNeuf: true, gestes: [
        toucherCle('ins:premiere'),
        saisir('ins:nom', 'ADMINISTRATEUR Démonstration'),
        saisir('ins:identifiant', 'admin.demo'),
        saisir('ins:motdepasse', _secretDemo),
        saisir('ins:confirmation', _secretDemo),
        toucherCle('ins:creer'),
        attendre(),
      ]),
      _Cap('ins-05-rejoindre', null, role: 'admin', mode: ModePoste.fileul, posteNeuf: true, gestes: [toucherCle('ins:rejoindre')]),
      const _Cap('ins-06-connexion', null, role: 'reception', mode: ModePoste.fileul, connexion: true),
    ]);
  }
  for (final e in (jsonDecode(File('assets/donnees/manifeste.json').readAsStringSync()) as Map)['ecrans'] as List) {
    final id = '${(e as Map)['id']}';
    if (!retenu(id)) continue;
    final mere = id.startsWith('mere-') || id.startsWith('hub-mere') || id.startsWith('rls-') || id.startsWith('hub-rls');
    liste.add(_Cap(id, id, role: _role, mode: mere ? ModePoste.mere : ModePoste.fileul));
  }
  return liste;
}

Map<String, Object?> _reperes(WidgetTester t) {
  List<double> rect(Rect r) => [r.left, r.top, r.width, r.height].map((v) => (v * 10).roundToDouble() / 10).toList();
  bool visible(Rect r) => r.width > 0 && r.height > 0 && r.right > 0 && r.bottom > 0 && r.left < _tailleCourante.width && r.top < _tailleCourante.height;
  Rect? boite(Element e) {
    final ro = e.renderObject;
    if (ro is! RenderBox || !ro.hasSize || !ro.attached) return null;
    return ro.localToGlobal(Offset.zero) & ro.size;
  }

  final boutons = <Map<String, Object?>>[];
  for (final e in find.byType(BoutonSigh).evaluate()) {
    final r = boite(e);
    if (r != null && visible(r)) boutons.add({'libelle': (e.widget as BoutonSigh).libelle, 'rect': rect(r)});
  }
  for (final e in find.byType(BoutonIcone).evaluate()) {
    final r = boite(e);
    if (r != null && visible(r)) boutons.add({'libelle': (e.widget as BoutonIcone).libelle, 'icone': true, 'rect': rect(r)});
  }
  final cles = <String, Object?>{};
  for (final e in find.byWidgetPredicate((w) => w.key is ValueKey<String>).evaluate()) {
    final k = (e.widget.key as ValueKey<String>).value;
    if (k.startsWith('[') || cles.containsKey(k)) continue;
    final r = boite(e);
    if (r != null && visible(r)) cles[k] = rect(r);
  }
  final infos = <Map<String, Object?>>[];
  for (final e in find.byType(Tooltip).evaluate()) {
    final w = e.widget as Tooltip;
    final r = boite(e);
    if (r != null && (w.message ?? '').isNotEmpty && visible(r)) infos.add({'message': w.message, 'rect': rect(r)});
  }
  final onglets = <Map<String, Object?>>[];
  for (final e in find.byType(Tab).evaluate()) {
    final r = boite(e);
    if (r != null && visible(r)) onglets.add({'libelle': (e.widget as Tab).text ?? '', 'rect': rect(r)});
  }
  return {'boutons': boutons, 'cles': cles, 'infobulles': infos, 'onglets': onglets};
}

void main() {
  setUpAll(() async {
    await chargerPolices();
    ServiceIdentifiants.parametres = AccParametresHachage.tests;
  });
  setUp(() => CoquePoste.panneauOuvertAuDemarrage = false);
  tearDown(ToastsSigh.viderPourTests);

  for (final c in _sortie == null ? const <_Cap>[] : _captures()) {
    testWidgets('capture manuel : ${c.nom}', (t) async {
      _tailleCourante = c.taille;
      t.view.physicalSize = c.taille;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      Magasin m;
      List<String> reels;
      if (c.posteNeuf || c.connexion) {
        const noms = ['audit', 'utilisateurs', 'rbac', 'tentativesConnexion', 'personnel', 'soignants', 'rolesBase', 'support'];
        m = Magasin.depuisDossier(noms);
        reels = anonymiser(m, noms);
        if (c.posteNeuf) await t.runAsync(() => ServiceInstallation.de(m).attacher(StockageMemoire(), const ParametresPoste(uuidPoste: 'poste-demo')));
      } else {
        m = Magasin.depuisDossier(Magasin.collectionsDuJeu);
        reels = anonymiser(m, Magasin.collectionsDuJeu);
      }
      await t.pumpWidget(RepaintBoundary(
          key: const Key('cap-manuel'),
          child: SighPoste(
              key: UniqueKey(),
              donnees: _donnees,
              config: ConfigPoste(mode: c.mode, role: c.role),
              ecranInitial: c.ecran,
              magasin: m,
              session: (c.posteNeuf || c.connexion) ? SessionPoste(exigeConnexion: true, horloge: () => _le) : null,
              horloge: () => _le)));
      await _pomper(t, 6);
      for (final g in c.gestes) {
        await g(t);
      }
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 200)));
      await _pomper(t, 2);
      final textes = [
        for (final e in find.byWidgetPredicate((w) => w is RichText).evaluate()) (e.widget as RichText).text.toPlainText(),
        for (final e in find.byType(EditableText).evaluate()) (e.widget as EditableText).controller.text,
      ].join('\n');
      final trouves = [for (final r in reels) if (textes.contains(r)) r];
      expect(trouves, isEmpty, reason: '${c.nom} : nom(s) réel(s) à l’écran : ${trouves.join(', ')}');
      final reperes = _reperes(t);
      await t.runAsync(() async {
        final RenderRepaintBoundary b = t.renderObject(find.byKey(const Key('cap-manuel')));
        final ui.Image img = await b.toImage(pixelRatio: 1.25);
        final d = await img.toByteData(format: ui.ImageByteFormat.png);
        Directory(_sortie!).createSync(recursive: true);
        File('$_sortie/${c.nom}.png').writeAsBytesSync(d!.buffer.asUint8List());
        File('$_sortie/${c.nom}.json').writeAsStringSync(const JsonEncoder.withIndent(' ').convert({
          'nom': c.nom,
          'ecran': c.ecran,
          'role': c.role,
          'taille': [c.taille.width, c.taille.height],
          'echelle': 1.25,
          ...reperes,
        }));
      });
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 10));
    });
  }
}

class _Cap {
  const _Cap(this.nom, this.ecran, {required this.role, required this.mode, this.gestes = const [], this.posteNeuf = false, this.connexion = false, this.taille = _taille});
  final String nom;
  final String? ecran;
  final String role;
  final ModePoste mode;
  final List<Geste> gestes;
  final bool posteNeuf;
  final bool connexion;
  final Size taille;
}
