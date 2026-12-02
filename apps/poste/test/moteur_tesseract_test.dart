// Le moteur OCR LOCAL Tesseract au poste : détection, lancement en processus (lanceur FAUX : aucun processus sous flutter test), lecture de la sortie TSV, lecture ACTIVE d'office quand le
// moteur est là et qu'aucun réglage n'est posé, désactivée et DITE sinon (jamais un texte inventé), réglage de la clinique qui l'emporte. Un dernier groupe lit une IMAGE RÉELLE avec le
// VRAI moteur s'il est installé dans `installer/ocr` (sinon il le dit et passe sans rien affirmer).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_domaine/sigh_domaine.dart';
import 'package:sigh_poste/donnees/moteur_tesseract.dart';

import 'ocr_poste_test.dart' show Banc, fx, variante;

const tsv = 'level\tpage_num\tblock_num\tpar_num\tline_num\tword_num\tleft\ttop\twidth\theight\tconf\ttext\n'
    '1\t1\t0\t0\t0\t0\t0\t0\t100\t100\t-1\t\n'
    '5\t1\t1\t1\t1\t1\t0\t0\t10\t10\t96.5\tOrdonnance\n'
    '5\t1\t1\t1\t1\t2\t0\t0\t10\t10\t90\t:\n'
    '5\t1\t1\t1\t2\t1\t0\t0\t10\t10\t80\tamoxicilline\n'
    '5\t1\t2\t1\t1\t1\t0\t0\t10\t10\t-1\t\n'
    '5\t1\t2\t1\t1\t2\t0\t0\t10\t10\t70\tRevoir\n';

void main() {
  final lanceurOrigine = MoteurTesseract.lanceur;
  final existeOrigine = MoteurTesseract.fichierExiste;
  final progOrigine = MoteurTesseract.dossierProgramme;
  final regleOrigine = MoteurTesseract.cheminRegle;
  final appels = <List<String>>[];
  late Directory tmp;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('sigh-poste-tess-');
    appels.clear();
    MoteurTesseract.dossierProgramme = () => r'C:\SIGH';
    MoteurTesseract.cheminRegle = () => null;
    MoteurTesseract.fichierExiste = (c) => true;
    MoteurTesseract.lanceur = (exe, args, delai) async {
      appels.add([exe, ...args]);
      if (args.contains('--version')) return (code: 0, sortie: '', erreur: 'tesseract v5.4.0.20240606\n leptonica-1.84');
      return (code: 0, sortie: tsv, erreur: '');
    };
  });
  tearDown(() {
    MoteurTesseract.lanceur = lanceurOrigine;
    MoteurTesseract.fichierExiste = existeOrigine;
    MoteurTesseract.dossierProgramme = progOrigine;
    MoteurTesseract.cheminRegle = regleOrigine;
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  group('lecture de la sortie TSV', () {
    test('mots niveau 5 seulement, lignes et paragraphes respectés, confiance de 0 à 1 (les -1 sont ignorés)', () {
      final r = MoteurTesseract.lireTsv(tsv);
      expect(r.texte, 'Ordonnance :\namoxicilline\n\nRevoir');
      expect(r.mots.map((m) => m.mot), ['Ordonnance', ':', 'amoxicilline', 'Revoir']);
      expect(r.mots.first.confiance, closeTo(0.965, 1e-9));
    });
    test('sortie vide ou sans mot : texte vide (le domaine refuse alors AUCUN_TEXTE)', () {
      expect(MoteurTesseract.lireTsv('').texte, '');
    });
  });

  group('détection', () {
    test('absent : pas de moteur, la raison nomme le chemin attendu et dit de réinstaller', () async {
      MoteurTesseract.fichierExiste = (c) => false;
      final d = await MoteurTesseract.detecter();
      expect(d.moteur, isNull);
      expect(d.raison, allOf(contains('Tesseract'), contains('pas installé'), contains(r'C:\SIGH')));
      expect(appels, isEmpty, reason: 'aucun processus quand le moteur est absent');
    });
    test('présent à {app}\\ocr\\tesseract.exe : version lue, langues fra et eng, chemin réglé prioritaire', () async {
      final d = await MoteurTesseract.detecter();
      expect(d.moteur!.version, '5.4.0.20240606');
      expect(d.moteur!.langues, ['fra', 'eng']);
      expect(appels.single.first, contains('ocr'));
      MoteurTesseract.cheminRegle = () => r'D:\outils\tesseract.exe';
      appels.clear();
      await MoteurTesseract.detecter();
      expect(appels.single.first, r'D:\outils\tesseract.exe');
    });
    test('données de langue absentes ou moteur qui ne démarre pas : pas de moteur, raison dite', () async {
      MoteurTesseract.fichierExiste = (c) => c.endsWith('.exe');
      expect((await MoteurTesseract.detecter()).raison, contains('données de langue'));
      MoteurTesseract.fichierExiste = (c) => true;
      MoteurTesseract.lanceur = (e, a, d) async => (code: -1, sortie: '', erreur: 'moteur impossible à lancer');
      final d = await MoteurTesseract.detecter();
      expect(d.moteur, isNull);
      expect(d.raison, contains('ne démarre pas'));
    });
    test('sous flutter test, le lanceur d’origine ne lance AUCUN processus', () async {
      final r = await lanceurOrigine('tesseract.exe', const ['--version'], const Duration(seconds: 1));
      expect(r.code, -1);
    });
  });

  group('lecture d’une page', () {
    test('commande : image, stdout, langue, dossier des données, tsv ; texte et confiance rendus ; fichier temporaire effacé', () async {
      final m = (await MoteurTesseract.detecter()).moteur!;
      appels.clear();
      final r = await m.lire(EntreeOcr(octets: fx('scan.png'), format: 'png', langue: 'fra'));
      final a = appels.single;
      expect(a, containsAllInOrder(['stdout', '-l', 'fra', '--tessdata-dir']));
      expect(a.sublist(a.length - 2), ['-c', 'tessedit_create_tsv=1'], reason: 'pas de configuration nommée « tsv » : le dossier configs n’est pas embarqué');
      expect(a[1], endsWith('.png'));
      expect(File(a[1]).existsSync(), isFalse);
      expect(r.texte, startsWith('Ordonnance'));
      expect(r.moteur, 'tesseract');
      expect(r.confiance, isNotNull);
    });
    test('refus nommés : langue absente, code retour non nul', () async {
      final m = (await MoteurTesseract.detecter()).moteur!;
      await expectLater(m.lire(EntreeOcr(octets: fx('scan.png'), format: 'png', langue: 'deu')), throwsA(isA<ErreurOcr>().having((e) => e.refus.code, 'code', CodeOcr.langueAbsente)));
      MoteurTesseract.lanceur = (e, a, d) async => (code: 1, sortie: '', erreur: 'Error opening data file');
      await expectLater(m.lire(EntreeOcr(octets: fx('scan.png'), format: 'png', langue: 'fra')), throwsA(isA<ErreurOcr>().having((e) => e.refus.code, 'code', CodeOcr.moteurEnEchec)));
    });
  });

  group('au poste : lecture active d’office avec le moteur, désactivée et dite sans lui', () {
    test('moteur détecté, aucun réglage posé : la lecture est ACTIVE, le scan est lu, le texte est conservé marqué à vérifier', () async {
      final b = Banc(tmp);
      addTearDown(b.ocr.arreter);
      expect(b.ocr.pret, isFalse);
      await b.ocr.detecterTesseract();
      expect(b.ocr.pret, isTrue);
      expect(b.ocr.reglage.actif, isTrue);
      expect(b.ocr.reglage.regle, isFalse, reason: 'c’est le défaut de poste, pas un réglage de la clinique');
      expect(b.ocr.defautDePoste, isTrue);
      expect((await b.courrier('C1', variante('scan.png', 1), 'scan.png')).ok, isTrue);
      b.ocr.balayer();
      expect(await b.ocr.vider(), 1);
      final v = b.ocr.versionCourante(b.sha('courriers', 'C1'))!;
      expect(v['moteur'], 'tesseract');
      expect(v['texteBrut'], contains('amoxicilline'));
      expect(v['texteSource'], 'ocr');
    });
    test('moteur absent : lecture désactivée, aucune file, la raison est dite et la lecture est refusée en la nommant', () async {
      MoteurTesseract.fichierExiste = (c) => false;
      final b = Banc(tmp);
      addTearDown(b.ocr.arreter);
      final raison = await b.ocr.detecterTesseract();
      expect(b.ocr.pret, isFalse);
      expect(b.ocr.moteurInstalle, isFalse);
      expect(b.ocr.defautDePoste, isFalse);
      expect(raison, contains('pas installé'));
      expect(b.ocr.raisonMoteur, raison);
      await b.courrier('C1', variante('scan.png', 2), 'scan.png');
      final r = b.ocr.demander(b.sha('courriers', 'C1'));
      expect(r.ok, isFalse);
      expect(r.refus!.code, CodeOcr.moteurAbsent);
      expect(b.ocr.etatDe(b.fichier('courriers', 'C1')).etat, EtatIndexation.nonIndexe);
    });
    test('un réglage posé par la clinique l’emporte sur le défaut : la lecture peut être DÉSACTIVÉE, motivée, journalisée', () async {
      final b = Banc(tmp);
      addTearDown(b.ocr.arreter);
      await b.ocr.detecterTesseract();
      expect(b.ocr.pret, isTrue);
      final r = b.ocr.definirReglage(role: 'admin', actif: false, moteur: 'tesseract', langue: 'fra', motif: 'essai de désactivation');
      expect(r.ok, isTrue, reason: '${r.refus}');
      expect(b.ocr.reglage.regle, isTrue);
      expect(b.ocr.defautDePoste, isFalse);
      expect(b.ocr.pret, isFalse);
    });
    test('activer explicitement avec le moteur par défaut enregistre bien une version datée du réglage', () async {
      final b = Banc(tmp);
      addTearDown(b.ocr.arreter);
      await b.ocr.detecterTesseract();
      final r = b.ocr.definirReglage(role: 'admin', actif: true, moteur: 'tesseract', langue: 'fra', motif: 'confirmation par la Direction');
      expect(r.ok, isTrue, reason: '${r.refus}');
      expect(b.ocr.reglage.regle, isTrue, reason: 'une activation explicite est un réglage posé, pas le défaut');
      expect(b.ocr.defautDePoste, isFalse);
    });
  });

  // LE VRAI MOTEUR : lu sur une image de fixture si `apps/poste/installer/ocr/tesseract.exe` est là. Absent : le test le DIT et n'affirme rien.
  group('moteur réel (si installé dans installer/ocr)', () {
    final exe = '${Directory.current.path}${Platform.pathSeparator}installer${Platform.pathSeparator}ocr${Platform.pathSeparator}tesseract.exe';
    final present = Platform.isWindows && File(exe).existsSync();
    final image = File('../../packages/domaine/test/fixtures/ocr_banc/ordonnance-synthetique.png');
    test('lit l’ordonnance synthétique : le texte attendu y est, avec une confiance mesurée', () async {
      if (!present) {
        // ignore: avoid_print
        print('moteur Tesseract absent de installer/ocr : lecture réelle NON vérifiée ici (le repli « moteur absent » est éprouvé plus haut)');
        return;
      }
      MoteurTesseract.fichierExiste = existeOrigine;
      MoteurTesseract.cheminRegle = () => exe;
      MoteurTesseract.lanceur = (e, a, d) async {
        final p = await Process.run(e, a, stdoutEncoding: utf8, stderrEncoding: utf8).timeout(d);
        return (code: p.exitCode, sortie: '${p.stdout}', erreur: '${p.stderr}');
      };
      final d = await MoteurTesseract.detecter();
      expect(d.moteur, isNotNull, reason: d.raison);
      final r = await d.moteur!.lire(EntreeOcr(octets: image.readAsBytesSync(), format: 'png', langue: 'fra'));
      expect(r.texte.toLowerCase(), allOf(contains('ordonnance'), contains('amoxicilline'), contains('natitingou')));
      expect(r.confiance, isNotNull);
      expect(r.confiance!, greaterThan(0.5));
    }, timeout: const Timeout(Duration(minutes: 2)));
  });
}
