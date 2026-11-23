import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sigh_poste/modules/cfg/cfb_notifications.dart' show CfbAudio, ResultatProcessus;

/// Le test de la sonorisation dit la VÉRITÉ. Avant le lot PETITES-CORR, le poste lançait PowerShell en mode détaché et annonçait « Son de test émis »
/// dès le lancement du processus, sans attendre la lecture ni lire le code retour : un fichier absent, un lecteur en échec ou un périphérique
/// indisponible restaient invisibles. Ces tests posent un FAUX lanceur de processus (un test ne joue jamais de son) ; la lecture réelle est dans le
/// groupe final, lancé à la main avec `SIGH_SON_REEL=1`.
void main() {
  final lanceurInitial = CfbAudio.lanceur;
  final plateformeInitiale = CfbAudio.plateforme;
  final delaiInitial = CfbAudio.delaiMax;

  late List<({String exe, List<String> args, Duration delai})> appels;

  setUp(() {
    appels = [];
    CfbAudio.plateforme = () => 'windows';
  });

  tearDown(() {
    CfbAudio.lanceur = lanceurInitial;
    CfbAudio.plateforme = plateformeInitiale;
    CfbAudio.delaiMax = delaiInitial;
  });

  void faux(ResultatProcessus Function() r) {
    CfbAudio.lanceur = (exe, args, delai) async {
      appels.add((exe: exe, args: args, delai: delai));
      return r();
    };
  }

  test('code retour 0 : le son est joué, la lecture est ATTENDUE (PlaySync, erreurs fatales) et le délai maximal est posé', () async {
    faux(() => const ResultatProcessus(code: 0));
    final r = await CfbAudio.jouerDetail();
    expect(r.joue, isTrue);
    expect(r.motif, isNull);
    expect(appels, hasLength(1));
    final commande = appels.single.args.last;
    expect(commande, contains('PlaySync'));
    expect(commande, contains("ErrorActionPreference='Stop'"));
    expect(commande, isNot(contains('SystemSounds')), reason: 'le son vient du WAV du poste, non du thème du système');
    expect(appels.single.delai, CfbAudio.delaiMax);
    expect(CfbAudio.delaiMax, const Duration(seconds: 20));
  });

  test('code retour 1 : le test ne dit PAS « émis », il nomme le refus, la raison et le geste', () async {
    faux(() => const ResultatProcessus(code: 1, erreur: 'Please be sure a sound file exists\nautre ligne'));
    final r = await CfbAudio.jouerDetail();
    expect(r.joue, isFalse);
    expect(r.motif, contains(CfbAudio.codeRefus));
    expect(CfbAudio.codeRefus, 'SON_NON_JOUE');
    expect(r.motif, contains('Please be sure a sound file exists'));
    expect(r.motif, isNot(contains('autre ligne')), reason: 'raison courte : la première ligne seulement');
    expect(r.motif, contains('volume'));
  });

  test('délai dépassé : refus nommé, et le lanceur reçoit le délai maximal pour tuer le processus', () async {
    CfbAudio.delaiMax = const Duration(seconds: 3);
    faux(() => const ResultatProcessus(delaiDepasse: true));
    final r = await CfbAudio.jouerDetail();
    expect(r.joue, isFalse);
    expect(r.motif, contains('3 s'));
    expect(appels.single.delai, const Duration(seconds: 3));
  });

  test('le lecteur ne se lance pas : refus nommé, jamais une exception qui remonte', () async {
    CfbAudio.lanceur = (exe, args, delai) async => throw const ProcessException('powershell', [], 'introuvable');
    final r = await CfbAudio.jouerDetail();
    expect(r.joue, isFalse);
    expect(r.motif, contains(CfbAudio.codeRefus));
  });

  test('plateforme sans lecteur de son : refus nommé, rien n’est lancé', () async {
    CfbAudio.plateforme = () => 'linux';
    faux(() => const ResultatProcessus(code: 0));
    final r = await CfbAudio.jouerDetail();
    expect(r.joue, isFalse);
    expect(appels, isEmpty);
  });

  test('« Tester la sonorisation » suit le code retour : un code 1 ne produit JAMAIS « joue: true » (le défaut d’avant le lot)', () async {
    final disponibleInitial = CfbAudio.disponible;
    addTearDown(() => CfbAudio.disponible = disponibleInitial);
    CfbAudio.disponible = () => true;
    faux(() => const ResultatProcessus(code: 1, erreur: 'périphérique indisponible'));
    final r = await CfbAudio.tester();
    expect(r.joue, isFalse);
    expect(r.motif, contains('périphérique indisponible'));
  });

  test('le WAV du poste est engendré, valide, et le son grave diffère du son simple', () async {
    faux(() => const ResultatProcessus(code: 0));
    await CfbAudio.jouerDetail(fort: false);
    await CfbAudio.jouerDetail(fort: true);
    expect(appels, hasLength(2));
    final simple = _cheminDe(appels[0].args.last);
    final grave = _cheminDe(appels[1].args.last);
    expect(simple, isNot(grave));
    for (final chemin in [simple, grave]) {
      final octets = File(chemin).readAsBytesSync();
      expect(String.fromCharCodes(octets.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(octets.sublist(8, 12)), 'WAVE');
      expect(octets.length, greaterThan(44));
      expect(ByteData.sublistView(octets).getUint32(4, Endian.little), octets.length - 8, reason: 'taille RIFF cohérente');
    }
  });

  test('un WAV tronqué ou de mauvaise taille est réécrit avant la lecture', () async {
    faux(() => const ResultatProcessus(code: 0));
    await CfbAudio.jouerDetail();
    final chemin = _cheminDe(appels.single.args.last);
    final tailleBonne = File(chemin).lengthSync();
    File(chemin).writeAsBytesSync(Uint8List(10));
    await CfbAudio.jouerDetail();
    expect(File(chemin).lengthSync(), tailleBonne);
  });

  // La lecture RÉELLE, sur le poste réel : `SIGH_SON_REEL=1 flutter test test/cfg_son_test.dart`. Elle joue un son pour de vrai.
  final reel = Platform.environment['SIGH_SON_REEL'] == '1';
  group('lecture réelle (SIGH_SON_REEL=1, Windows)', () {
    test('le son simple et le son grave rendent le code 0 avec le vrai PowerShell', () async {
      CfbAudio.plateforme = () => Platform.operatingSystem;
      final simple = await CfbAudio.jouerDetail();
      final grave = await CfbAudio.jouerDetail(fort: true);
      // ignore: avoid_print
      print('LECTURE REELLE simple=${simple.joue} (${simple.motif}) grave=${grave.joue} (${grave.motif})');
      expect(simple.joue, isTrue, reason: simple.motif);
      expect(grave.joue, isTrue, reason: grave.motif);
    }, timeout: const Timeout(Duration(minutes: 2)), skip: !reel || !Platform.isWindows ? 'SIGH_SON_REEL=1 sous Windows seulement' : false);

    test('un fichier absent rend un code non nul avec le vrai lanceur : l’ancien code aurait annoncé « émis »', () async {
      final r = await CfbAudio.lanceur('powershell', [
        '-NoProfile', '-NonInteractive', '-Command',
        "\$ErrorActionPreference='Stop'; (New-Object System.Media.SoundPlayer 'C:\\\\sigh-absent\\\\inexistant.wav').PlaySync()"
      ], const Duration(seconds: 20));
      // ignore: avoid_print
      print('FICHIER ABSENT code=${r.code} delai=${r.delaiDepasse} erreur=${(r.erreur ?? '').split('\n').first}');
      expect(r.delaiDepasse, isFalse);
      expect(r.code, isNot(0));
    }, timeout: const Timeout(Duration(minutes: 2)), skip: !reel || !Platform.isWindows ? 'SIGH_SON_REEL=1 sous Windows seulement' : false);
  });
}

/// Le chemin du WAV écrit dans la commande PowerShell : le texte entre les deux apostrophes de `SoundPlayer '...'`.
String _cheminDe(String commande) {
  final m = RegExp(r"SoundPlayer '((?:[^']|'')+)'").firstMatch(commande);
  expect(m, isNotNull, reason: commande);
  return m!.group(1)!.replaceAll("''", "'");
}
